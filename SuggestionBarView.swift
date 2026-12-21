import SwiftUI

/// Barra superior del teclado: [selector de idioma] + [traducción sugerida].
/// Nota: es NUESTRA barra; iOS no permite escribir en la barra QuickType del sistema.
struct SuggestionBarView: View {
    @ObservedObject var vm: KeyboardViewModel
    @State private var pickingLanguage = false

    var body: some View {
        HStack(spacing: 8) {
            languageChip
            if pickingLanguage { languageScroller } else { suggestionContent }
        }
        .padding(.horizontal, 8)
        .animation(.easeInOut(duration: 0.15), value: pickingLanguage)
    }

    // Botón de cambio de idioma de destino
    private var languageChip: some View {
        Button {
            pickingLanguage.toggle()
        } label: {
            HStack(spacing: 4) {
                Text(vm.targetLanguage.flag)
                Text(vm.targetLanguage.id.uppercased())
                    .font(.system(size: 13, weight: .semibold))
                Image(systemName: pickingLanguage ? "chevron.up" : "chevron.down")
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundColor(.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Capsule().fill(Color.keyLetter))
        }
        .buttonStyle(.plain)
    }

    // Selector inline (más fiable en extensiones que Menu/popovers)
    private var languageScroller: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(Language.all) { lang in
                    Button {
                        vm.targetLanguage = lang
                        pickingLanguage = false
                    } label: {
                        Text("\(lang.flag) \(lang.name)")
                            .font(.system(size: 14))
                            .foregroundColor(.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(lang == vm.targetLanguage ? Color.accentColor.opacity(0.35) : Color.keyLetter))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var suggestionContent: some View {
        Group {
            if !vm.hasFullAccess {
                Text("Activa «Permitir acceso completo» en Ajustes para ver traducciones")
                    .font(.footnote).foregroundColor(.secondary).lineLimit(2)
            } else if let error = vm.errorText {
                Button(action: vm.retry) {
                    Text(error).font(.footnote).foregroundColor(.red).lineLimit(2)
                }
                .buttonStyle(.plain)
            } else if !vm.translation.isEmpty {
                Button(action: vm.applySuggestion) {
                    Text(vm.translation)
                        .font(.system(size: 16))
                        .foregroundColor(.primary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                Text(vm.isLoading ? "Traduciendo…" : "La traducción aparecerá aquí")
                    .font(.footnote).foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }
}
