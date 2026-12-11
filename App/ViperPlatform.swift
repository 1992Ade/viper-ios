// Which app this code runs in: ViPER Player (VLC + ViPER tab, sandboxed) or
// ViPER4iOS (standalone jailbreak manager, unsandboxed, built with
// VIPER_STANDALONE), and where each keeps its files.

import Foundation

enum ViperPlatform {
    #if VIPER_STANDALONE
    static let isStandalone = true
    #else
    static let isStandalone = false
    #endif

    /// Jailbreak root, derived from <jbroot>/Applications/ViPER4iOS.app
    /// (/var/jb on rootless, the .jbroot-… folder on roothide).
    static let jbroot: String = {
        let root = ((Bundle.main.bundlePath as NSString).deletingLastPathComponent as NSString)
            .deletingLastPathComponent
        return root == "/" ? "" : root
    }()

    /// Base folder for the app's own data (presets, kernels, DDC, database).
    static var appSupport: URL {
        let fm = FileManager.default
        let url: URL
        if isStandalone {
            url = URL(fileURLWithPath: jbroot + "/var/mobile/Library/ViPER4iOS", isDirectory: true)
        } else {
            url = (try? fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                               appropriateFor: nil, create: true)) ?? fm.temporaryDirectory
        }
        try? fm.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Folder holding the command files and settings snapshot for the tweak.
    static var linkDirectory: URL {
        let url = isStandalone
            ? URL(fileURLWithPath: jbroot + VIPER_JB_LINK_DIR + "/standalone", isDirectory: true)
            : appSupport.appendingPathComponent("ViPER/System", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
