// ViPER Player — hands the bundled jailbreak tweak (.deb) to a package
// manager (Sileo, Zebra, Filza…) through the iOS share sheet.

import UIKit

enum TweakInstaller {
    enum Scheme: String { case roothide, rootless }

    static func packageURL(_ scheme: Scheme) -> URL? {
        Bundle.main.url(forResource: "ViPERPlayerSystem-\(scheme.rawValue)", withExtension: "payload")
    }

    static var isBundled: Bool { packageURL(.roothide) != nil || packageURL(.rootless) != nil }

    /// Copies the package to tmp (so the share sheet offers "Open in…") and presents it.
    @discardableResult
    static func share(_ scheme: Scheme) -> Bool {
        guard let src = packageURL(scheme) else { return false }
        let dst = FileManager.default.temporaryDirectory
            .appendingPathComponent("com.1992ade.viperplayer.system-\(scheme.rawValue).deb")
        try? FileManager.default.removeItem(at: dst)
        // The bundled file is "VIPERDEB" + the .deb: the header keeps Xcode
        // from treating the ar archive as a library and stripping it.
        guard let data = try? Data(contentsOf: src), data.count > 8,
              data.prefix(8) == Data("VIPERDEB".utf8),
              (try? data.dropFirst(8).write(to: dst)) != nil else { return false }
        guard let root = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.windows.first { $0.isKeyWindow } }).first?.rootViewController
        else { return false }
        var top = root
        while let presented = top.presentedViewController { top = presented }
        let sheet = UIActivityViewController(activityItems: [dst], applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = top.view
        sheet.popoverPresentationController?.sourceRect =
            CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
        top.present(sheet, animated: true)
        return true
    }
}
