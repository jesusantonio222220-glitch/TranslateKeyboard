import UIKit
import SwiftUI

/// Punto de entrada de la extensión. Aloja la UI SwiftUI y conecta con textDocumentProxy.
final class KeyboardViewController: UIInputViewController {

    // ⚠️ Antes era `KeyboardViewModel!`. El sistema puede llamar a textDidChange(_:)
    // ANTES de viewDidLoad() y eso dejaba `viewModel` en nil → crash al cargar.
    // Con `lazy` siempre existe cuando se necesita.
    private lazy var viewModel = KeyboardViewModel(controller: self)
    private var host: UIHostingController<KeyboardRootView>?
    private var didSetupUI = false

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUIIfNeeded()
    }

    private func setupUIIfNeeded() {
        guard !didSetupUI else { return }
        didSetupUI = true

        let host = UIHostingController(rootView: KeyboardRootView(vm: viewModel))
        host.view.translatesAutoresizingMaskIntoConstraints = false
        host.view.backgroundColor = .clear

        addChild(host)
        view.addSubview(host.view)
        host.didMove(toParent: self)

        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])

        // Altura fija con prioridad 999 para evitar conflictos con el sistema.
        let height = view.heightAnchor.constraint(equalToConstant: KeyboardMetrics.totalHeight)
        height.priority = UILayoutPriority(999)
        height.isActive = true

        self.host = host
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        setupUIIfNeeded()
        viewModel.refresh()          // lee hasFullAccess y el texto actual
    }

    /// El sistema avisa cuando cambia el texto/selección por causas externas.
    /// Puede llegar antes de viewDidLoad: por eso viewModel es lazy.
    override func textDidChange(_ textInput: UITextInput?) {
        viewModel.textDidChange()
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        viewModel.handleMemoryWarning()
    }
}
