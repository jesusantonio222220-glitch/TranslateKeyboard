import UIKit
import SwiftUI
import os

/// Punto de entrada de la extensión.
///
/// DIAGNÓSTICO DE CRASH: en cada carga se escriben "migas de pan" (etapas) en un archivo.
/// Si la carga anterior murió, esta vez el teclado arranca en MODO SEGURO (solo UIKit, sin SwiftUI)
/// y muestra en qué etapa se interrumpió. Si ni siquiera el modo seguro aparece, el problema
/// no es de código sino de empaquetado/firma (Info.plist, signing, dyld).
final class KeyboardViewController: UIInputViewController {

    private var vm: KeyboardViewModel?
    private var host: UIHostingController<KeyboardRootView>?
    private var safeStack: UIStackView?
    private let fixedHeight: CGFloat = 265

    // MARK: - Ciclo de vida

    override func viewDidLoad() {
        super.viewDidLoad()

        let h = view.heightAnchor.constraint(equalToConstant: fixedHeight)
        h.priority = UILayoutPriority(999)
        h.isActive = true

        if let last = Breadcrumb.read(), last != "OK" {
            buildSafeModeUI(lastTrail: last)      // la carga anterior murió: modo seguro
        } else {
            startSwiftUI()
        }
    }

    private func startSwiftUI() {
        Breadcrumb.mark("A: creando KeyboardViewModel")
        let vm = KeyboardViewModel(controller: self)
        self.vm = vm

        Breadcrumb.mark("B: creando UIHostingController(KeyboardRootView)")
        let host = UIHostingController(rootView: KeyboardRootView(vm: vm))
        host.view.translatesAutoresizingMaskIntoConstraints = false
        host.view.backgroundColor = .clear

        Breadcrumb.mark("C: añadiendo el hosting a la jerarquía")
        addChild(host)
        view.addSubview(host.view)
        host.didMove(toParent: self)

        Breadcrumb.mark("D: constraints")
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        self.host = host
        Breadcrumb.mark("E: esperando viewWillAppear")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard let vm = vm else { return }
        Breadcrumb.mark("F: vm.refresh()")
        vm.refresh()
        Breadcrumb.mark("G: primer render de SwiftUI")
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard vm != nil else { return }
        // Si sobrevive 1 s tras aparecer, la carga se considera correcta.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { Breadcrumb.markOK() }
    }

    override func textDidChange(_ textInput: UITextInput?) {
        vm?.textDidChange()          // puede llegar antes de viewDidLoad → vm opcional
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        vm?.handleMemoryWarning()
    }

    // MARK: - Modo seguro (solo UIKit)

    private func buildSafeModeUI(lastTrail: String) {
        let freeMB = os_proc_available_memory() / 1_048_576

        let label = UILabel()
        label.numberOfLines = 0
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 13)
        label.text = "MODO SEGURO\nLa carga anterior se interrumpió en:\n«\(lastTrail)»\nMemoria disponible ahora: \(freeMB) MB"

        let retry = UIButton(type: .system)
        retry.setTitle("Reintentar teclado completo", for: .normal)
        retry.addAction(UIAction { [weak self] _ in self?.retryFull() }, for: .touchUpInside)

        let globe = UIButton(type: .system)
        globe.setImage(UIImage(systemName: "globe"), for: .normal)
        globe.addTarget(self, action: #selector(UIInputViewController.handleInputModeList(from:with:)),
                        for: .allTouchEvents)

        let stack = UIStackView(arrangedSubviews: [label, retry, globe])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
        safeStack = stack
    }

    private func retryFull() {
        Breadcrumb.enabled = true
        safeStack?.removeFromSuperview()
        safeStack = nil
        startSwiftUI()
        vm?.refresh()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { Breadcrumb.markOK() }
    }
}
