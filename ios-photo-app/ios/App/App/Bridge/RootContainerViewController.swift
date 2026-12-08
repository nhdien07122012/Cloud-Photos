import UIKit
import SwiftUI
import Capacitor

extension UIApplication {
    static func topMostViewController(base: UIViewController? = nil) -> UIViewController? {
        let root: UIViewController? = base ?? UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })?.rootViewController

        if let nav = root as? UINavigationController {
            return topMostViewController(base: nav.visibleViewController)
        }
        if let tab = root as? UITabBarController, let selected = tab.selectedViewController {
            return topMostViewController(base: selected)
        }
        if let presented = root?.presentedViewController {
            return topMostViewController(base: presented)
        }
        // Prefer the SwiftUI host (never the headless web engine)
        if let container = root as? RootContainerViewController {
            return container.hostingController
        }
        return root
    }
}

/// Hosts the visible native SwiftUI interface and keeps the Capacitor web engine
/// alive (headless) behind it so MTProto, IndexedDB cache and downloads keep working.
final class RootContainerViewController: UIViewController {
    let capViewController = ViewController()
    private(set) var hostingController: UIHostingController<RootAppView>!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        // Headless web engine: tiny, nearly invisible, never hidden so WebKit keeps running JS/WebSockets.
        addChild(capViewController)
        capViewController.view.frame = CGRect(x: 0, y: 0, width: 10, height: 10)
        capViewController.view.alpha = 0.02
        capViewController.view.isUserInteractionEnabled = false
        view.addSubview(capViewController.view)
        capViewController.didMove(toParent: self)

        // Visible native SwiftUI layer.
        let host = UIHostingController(rootView: RootAppView())
        hostingController = host
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.view.backgroundColor = .clear
        view.addSubview(host.view)
        host.didMove(toParent: self)

        Task { @MainActor in
            CloudDriveStore.shared.attachBridgeViewController(self.capViewController)
        }
    }
}
