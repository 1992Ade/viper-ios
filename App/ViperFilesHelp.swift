// ViPER Player — replaces VLC's "Learn more" / first-launch guide (which ends
// on a VLC donation page) with a short explanation of where to put files.

import UIKit

@objc(ViperFilesHelp)
final class ViperFilesHelp: NSObject {
    @objc static func present(from presenter: UIViewController?) {
        guard var top = presenter else { return }
        while let presented = top.presentedViewController { top = presented }
        let alert = UIAlertController(title: L("files_help_title"), message: L("files_help_message"),
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: L("android_ok"), style: .default))
        top.present(alert, animated: true)
    }
}
