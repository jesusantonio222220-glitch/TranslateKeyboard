import UIKit
import SwiftUI

final class KeyboardViewModel: ObservableObject {
    enum Mode { case letters, numbers, symbols }
    enum Shift { case off, once, caps }

    // MARK: Estado publicado
    @Published var translation = ""
    @Published var isLoading = false
    @Published var errorText: String?
    @Published var mode: Mode = .letters
    @Published var shift: Shift = .off
    @Published var hasFullAccess = false
    @Published var targetLanguage: Language {
        didSet {
            guard oldValue != targetLanguage else { return }
            SharedSettings.targetLanguageID = targetLanguage.id
            suppressedSegment = nil
            translation = ""
            scheduleTranslation()
        }
    }

    // MARK: Dependencias / privado
    weak var controller: UIInputViewController?
    private var proxy: UITextDocumentProxy? { controller?.textDocumentProxy }
    private let service = TranslationService.shared
    private let haptic = UIImpactFeedbackGenerator(style: .light)

    private var translateTask: Task<Void, Never>?
    private var suppressedSegment: String?      // evita re-traducir lo que acabamos de insertar
    private var lastShiftTap = Date.distantPast
    private var repeatStart: DispatchWorkItem?
    private var repeatTimer: Timer?

    init(controller: UIInputViewController) {
        self.controller = controller
        self.targetLanguage = Language.byID(SharedSettings.targetLanguageID)
    }

    // MARK: - Ciclo de vida

    func refresh() {
        Breadcrumb.mark("R1: leyendo hasFullAccess")
        hasFullAccess = controller?.hasFullAccess ?? false
        Breadcrumb.mark("R2: leyendo idioma guardado (SharedSettings)")
        let saved = Language.byID(SharedSettings.targetLanguageID)
        Breadcrumb.mark("R3: asignando targetLanguage")
        targetLanguage = saved
        Breadcrumb.mark("R4: updateAutoShift()")
        updateAutoShift()
        Breadcrumb.mark("R5: scheduleTranslation()")
        scheduleTranslation()
        Breadcrumb.mark("R6: refresh() terminado")
    }

    func textDidChange() {
        updateAutoShift()
        scheduleTranslation()
    }

    func handleMemoryWarning() {
        service.clearCache()
        translateTask?.cancel()
    }

    // MARK: - Teclas

    func type(_ key: String) {
        tick()
        proxy?.insertText(mode == .letters && shift != .off ? key.uppercased() : key)
        if shift == .once { shift = .off }
        scheduleTranslation()
    }

    func space() {
        tick()
        proxy?.insertText(" ")
        updateAutoShift()
        scheduleTranslation()
    }

    func returnKey() {
        tick()
        proxy?.insertText("\n")
        updateAutoShift()
        scheduleTranslation()
    }

    func backspace() {
        proxy?.deleteBackward()
        updateAutoShift()
        scheduleTranslation()
    }

    /// Borrado continuo al mantener pulsada la tecla.
    func beginBackspace() {
        tick()
        backspace()
        repeatStart?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { [weak self] _ in
                self?.backspace()
            }
        }
        repeatStart = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }

    func endBackspace() {
        repeatStart?.cancel()
        repeatTimer?.invalidate()
        repeatTimer = nil
    }

    func tapShift() {
        tick()
        let now = Date()
        if now.timeIntervalSince(lastShiftTap) < 0.3 {
            shift = .caps                          // doble toque = bloq mayús
        } else {
            shift = (shift == .off) ? .once : .off
        }
        lastShiftTap = now
    }

    func setMode(_ newMode: Mode) {
        tick()
        mode = newMode
    }

    private func tick() {
        if hasFullAccess { haptic.impactOccurred() }   // el háptico requiere acceso completo
    }

    private func updateAutoShift() {
        // Versión simplificada (diagnóstico): NO lee rasgos del proxy como autocapitalizationType.
        guard mode == .letters, shift != .caps else { return }
        Breadcrumb.mark("S1: leyendo documentContextBeforeInput")
        let before = proxy?.documentContextBeforeInput ?? ""
        let atSentenceStart = before.isEmpty || before.hasSuffix("\n")
            || before.hasSuffix(". ") || before.hasSuffix("? ") || before.hasSuffix("! ")
        if atSentenceStart { shift = .once } else if shift == .once { shift = .off }
    }

    // MARK: - Traducción

    /// Texto a traducir: la línea actual (después del último salto de línea),
    /// limitada a 280 caracteres. `documentContextBeforeInput` solo devuelve
    /// el contexto cercano al cursor, no todo el documento.
    private func currentSegment() -> String {
        let before = proxy?.documentContextBeforeInput ?? ""
        var line = before.components(separatedBy: "\n").last ?? ""
        if line.count > 280 { line = String(line.suffix(280)) }
        return line
    }

    /// Diagnóstico: antes leía keyboardType / textContentType / isSecureTextEntry del proxy.
    /// Se desactiva temporalmente para descartar que esas lecturas provoquen el crash.
    /// (Los campos de contraseña ya usan siempre el teclado del sistema.)
    private var shouldTranslateHere: Bool {
        return proxy != nil
    }

    /// Debounce de 450 ms: cancela la petición anterior en cada pulsación.
    func scheduleTranslation() {
        Breadcrumb.mark("T1: cancel + currentSegment()")
        translateTask?.cancel()

        let segment = currentSegment()
        let trimmed = segment.trimmingCharacters(in: .whitespacesAndNewlines)

        if let suppressed = suppressedSegment {
            if suppressed == segment { resetSuggestion(); return }
            suppressedSegment = nil
        }
        Breadcrumb.mark("T2: comprobando condiciones")
        guard hasFullAccess, shouldTranslateHere, trimmed.count >= 2 else {
            resetSuggestion(); return
        }

        let target = targetLanguage
        Breadcrumb.mark("T3: creando Task de traducción")
        translateTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 450_000_000)
            guard let self = self, !Task.isCancelled else { return }

            self.isLoading = true
            self.errorText = nil
            do {
                let result = try await self.service.translate(trimmed, to: target)
                // Descarta resultados obsoletos si el usuario siguió escribiendo.
                guard !Task.isCancelled, self.currentSegment() == segment else { return }
                self.translation = result.caseInsensitiveCompare(trimmed) == .orderedSame ? "" : result
                self.isLoading = false
            } catch {
                guard !Task.isCancelled else { return }
                self.translation = ""
                self.errorText = "No se pudo traducir · toca para reintentar"
                self.isLoading = false
            }
        }
    }

    func retry() {
        errorText = nil
        scheduleTranslation()
    }

    private func resetSuggestion() {
        translation = ""
        errorText = nil
        isLoading = false
    }

    /// Al tocar la sugerencia: borra lo escrito y lo reemplaza por la traducción.
    func applySuggestion() {
        guard !translation.isEmpty, let proxy = proxy else { return }
        tick()
        let segment = currentSegment()
        for _ in 0..<segment.count { proxy.deleteBackward() }

        let inserted = translation + " "
        proxy.insertText(inserted)
        suppressedSegment = inserted
        resetSuggestion()
        updateAutoShift()
    }
}
