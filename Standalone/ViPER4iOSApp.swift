// ViPER4iOS — standalone manager for the ViPER system-wide tweak (jailbreak).
// Same interface as ViPER Player's ViPER tab, without the player: it only
// drives the tweak running in mediaserverd.

import SwiftUI

@main
struct ViPER4iOSApp: App {
    init() {
        DriverLogCapture.shared.start()
        FileLogger.initialize()
        FileLogger.i("App", "ViPER4iOS started")
    }

    var body: some Scene {
        WindowGroup {
            MainScreen(viewModel: .shared)
        }
    }
}
