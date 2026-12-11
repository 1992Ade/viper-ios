// ViPER Player — the ViPER tab added to VLC's tab bar, and the Swift boot hook.

import SwiftUI
import UIKit

@objc(ViperBoot)
final class ViperBoot: NSObject {
    /// Called by ViperBootstrap.m on UIApplicationDidFinishLaunchingNotification.
    @objc static func start() {
        DriverLogCapture.shared.start()
        FileLogger.initialize()
        FileLogger.i("App", "ViPER Player started")
        _ = MainViewModel.shared
    }
}

final class ViperTabViewController: UIHostingController<MainScreen> {
    init() {
        super.init(rootView: MainScreen(viewModel: .shared))
        tabBarItem = UITabBarItem(title: "ViPER", image: UIImage(named: "ViperTab"), tag: 0)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }
}
