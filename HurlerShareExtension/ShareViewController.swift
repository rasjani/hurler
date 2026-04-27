import SafariServices
import SwiftUI
import UIKit

final class ShareViewController: UIViewController {
    private let viewModel = ShareViewModel()
    private var hostingController: UIHostingController<ShareExtensionView>?

    override func viewDidLoad() {
        super.viewDidLoad()

        let rootView = ShareExtensionView(
            viewModel: viewModel,
            onOpen: { [weak self] url in
                self?.open(url)
            },
            onCopy: { url in
                UIPasteboard.general.string = url.absoluteString
            },
            onDone: { [weak self] in
                self?.extensionContext?.completeRequest(returningItems: nil)
            }
        )

        let hostingController = UIHostingController(rootView: rootView)
        self.hostingController = hostingController

        addChild(hostingController)
        view.addSubview(hostingController.view)
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            hostingController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hostingController.view.topAnchor.constraint(equalTo: view.topAnchor),
            hostingController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        hostingController.didMove(toParent: self)

        Task {
            await viewModel.process(extensionContext: extensionContext)
        }
    }

    private func open(_ url: URL) {
        viewModel.setOpenError(nil)
        let safariViewController = SFSafariViewController(url: url)
        present(safariViewController, animated: true)
    }
}
