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

// MARK: - Library navigation (Playlists, Browse and Settings in the top bar)

/// VLC's Playlists, Network ("Browse") and Settings tabs are removed; they
/// open from the top bar of the Video and Audio tabs instead.
enum ViperLibraryNav {
    enum Destination { case playlists, browse, settings }

    /// Bar items for a Video/Audio root page (left: playlists, browse).
    static func leftItems(for owner: MediaViewController) -> [UIBarButtonItem] {
        [item("music.note.list", .playlists, owner), item("magnifyingglass", .browse, owner)]
    }

    static func settingsItem(for owner: MediaViewController) -> UIBarButtonItem {
        item("gearshape", .settings, owner)
    }

    static func open(_ destination: Destination, service: MediaLibraryService,
                     in navigationController: UINavigationController?) {
        guard let nav = navigationController else { return }
        let vc: UIViewController
        switch destination {
        case .playlists:
            vc = PlaylistViewController(mediaLibraryService: service)
        case .browse:
            vc = VLCServerListViewController(medialibraryService: service)
        case .settings:
            vc = SettingsController(mediaLibraryService: service)
        }
        // Settings puts "About" on the left: keep the back button beside it.
        vc.navigationItem.leftItemsSupplementBackButton = true
        nav.pushViewController(vc, animated: true)
    }

    private static func item(_ symbol: String, _ destination: Destination,
                             _ owner: MediaViewController) -> UIBarButtonItem {
        let action = UIAction { [weak owner] _ in
            guard let owner = owner else { return }
            open(destination, service: owner.mediaLibraryService, in: owner.navigationController)
        }
        let image = UIImage(systemName: symbol,
                            withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .regular))
        let button = UIBarButtonItem(image: image, primaryAction: action)
        switch destination {
        case .playlists: button.accessibilityLabel = NSLocalizedString("PLAYLISTS", comment: "")
        case .browse: button.accessibilityLabel = NSLocalizedString("NETWORK", comment: "")
        case .settings: button.accessibilityLabel = NSLocalizedString("Settings", comment: "")
        }
        return button
    }
}

// MARK: - About

/// Replaces VLC's About page: ViPER Player name, VLC base, both credits,
/// licence summary.
final class ViperAboutController: UIHostingController<ViperAboutView> {
    init() {
        super.init(rootView: ViperAboutView())
        title = L("about_title")
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: L("about_done"), style: .done, target: self, action: #selector(close))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func close() { dismiss(animated: true) }

    /// Presented by VLC's Settings "About" button.
    static func present(from presenter: UIViewController) {
        let nav = UINavigationController(rootViewController: ViperAboutController())
        presenter.present(nav, animated: true)
    }
}

struct ViperAboutView: View {
    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    private let vlcVersion = Bundle.main.object(forInfoDictionaryKey: "VLCBaseVersion") as? String ?? ""

    private let credits: [(String, String)] = [
        ("ViPER Player", "1992Ade — GPL-3.0"),
        ("ViPER4Android", "likelikeslike & contributors — GPL-3.0"),
        ("ViPERDSP / ViPERFX_RE", "© Zhuhang, ViPER520 — non-commercial"),
        ("VLC for iOS, VLCKit", "VideoLAN & VLC authors — MPL-2.0 / GPL-2.0+"),
        ("fishhook", "Facebook — BSD"),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    Image("LaunchCone")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 64, height: 64)
                    Text("ViPER Player").font(.system(size: 24, weight: .semibold))
                        .foregroundColor(VColor.onSurface)
                    Text(version).font(VFont.bodyMedium).foregroundColor(VColor.onSurfaceVariant)
                    Text(L("about_tagline")).font(VFont.bodyMedium)
                        .foregroundColor(VColor.onSurface).multilineTextAlignment(.center)
                    Text(L("about_based_on", vlcVersion)).font(VFont.bodyMedium)
                        .foregroundColor(VColor.onSurfaceVariant).multilineTextAlignment(.center)
                }
                .padding(.top, 24)

                card {
                    Text(L("about_license")).font(VFont.bodyMedium).foregroundColor(VColor.onSurface)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("VLC and the VLC cone are trademarks of VideoLAN. ViPER Player is not affiliated with or endorsed by VideoLAN.")
                        .font(VFont.bodySmall).foregroundColor(VColor.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)
                }

                card {
                    Text(L("about_credits")).font(VFont.titleMedium).foregroundColor(VColor.primary)
                    ForEach(credits, id: \.0) { name, detail in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(name).font(VFont.bodyLarge).foregroundColor(VColor.onSurface)
                            Text(detail).font(VFont.bodySmall).foregroundColor(VColor.onSurfaceVariant)
                        }
                    }
                }

                VStack(spacing: 10) {
                    link(L("about_source"), "https://github.com/1992Ade/viper-ios")
                    link("VLC for iOS — videolan.org", "https://www.videolan.org/vlc/download-ios.html")
                }
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 16)
        }
        .background(VColor.surface.edgesIgnoringSafeArea(.all))
    }

    private func card<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(VColor.surfaceContainer)
            .cornerRadius(16)
    }

    private func link(_ title: String, _ url: String) -> some View {
        Button(title) {
            if let u = URL(string: url) { UIApplication.shared.open(u) }
        }
        .font(VFont.labelLarge)
        .foregroundColor(VColor.primary)
    }
}
