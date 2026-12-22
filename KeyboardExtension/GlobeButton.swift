import SwiftUI
import UIKit

/// Tecla 🌐 obligatoria. Toque = siguiente teclado; mantener = lista de teclados.
/// `handleInputModeList(from:with:)` necesita un UIView + UIEvent reales, por eso
/// se usa un UIButton envuelto (un Button de SwiftUI no puede pasar el UIEvent).
struct GlobeButton: UIViewRepresentable {
    weak var controller: UIInputViewController?

    func makeUIView(context: Context) -> UIButton {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "globe"), for: .normal)
        button.setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: 18), forImageIn: .normal)
        button.tintColor = .label
        if let controller = controller {
            button.addTarget(controller,
                             action: #selector(UIInputViewController.handleInputModeList(from:with:)),
                             for: .allTouchEvents)
        }
        return button
    }

    func updateUIView(_ uiView: UIButton, context: Context) {}
}

struct GlobeKey: View {
    weak var controller: UIInputViewController?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5)
                .fill(Color.keySpecial)
                .shadow(color: Color.black.opacity(0.25), radius: 0, x: 0, y: 1)
            GlobeButton(controller: controller)
        }
        .padding(.horizontal, 2.5)
        .padding(.vertical, 5)
    }
}
