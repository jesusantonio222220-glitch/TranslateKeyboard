import UIKit
import SwiftUI

/// Punto de entrada de la extensión. Aloja la UI SwiftUI y conecta con textDocumentProxy.
final class KeyboardViewController: UIInputViewController {

    private var viewModel: KeyboardViewModel!
    private var host: UIHostingController<KeyboardRootView>!

    override func viewDidLoad() {
        super.viewDidLoad()

        viewModel = KeyboardViewModel(controller: self)
        host = UIHostingController(rootView: KeyboardRootView(vm: viewModel))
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

        // Altura fija con prioridad 999 para evitar warnings de constraints con el sistema.
        let height = view.heightAnchor.constraint(equalToConstant: KeyboardMetrics.totalHeight)
        height.priority = UILayoutPriority(999)
        height.isActive = true
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.refresh()          // lee hasFullAccess y el texto actual
    }

    /// El sistema avisa cuando cambia el texto/selección por causas externas
    /// (cambio de campo, mover el cursor, pegar, etc.).
    override func textDidChange(_ textInput: UITextInput?) {
        viewModel.textDidChange()
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        viewModel.handleMemoryWarning()
    }
}
