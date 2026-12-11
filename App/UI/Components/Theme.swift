// Port of ui/theme/Color.kt, ui/theme/Theme.kt and ui/components/UiDimens.kt
// (ViPER4Android). Android 12+ dynamic color has no iOS equivalent, so the
// static Material 3 light/dark schemes of the original are used.

import SwiftUI
import UIKit

private func rgb(_ hex: UInt32) -> UIColor {
    UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

private func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
    Color(UIColor { $0.userInterfaceStyle == .dark ? rgb(dark) : rgb(light) })
}

enum VColor {
    static let primary = dyn(0x6100ED, 0xCFBCFF)
    static let onPrimary = dyn(0xFFFFFF, 0x380095)
    static let primaryContainer = dyn(0xE8DDFF, 0x4F00C9)
    static let onPrimaryContainer = dyn(0x21005E, 0xE8DDFF)
    static let secondary = dyn(0x625B71, 0xCCC2DC)
    static let onSecondary = dyn(0xFFFFFF, 0x332D41)
    static let secondaryContainer = dyn(0xE8DEF8, 0x4A4458)
    static let onSecondaryContainer = dyn(0x1E192B, 0xE8DEF8)
    static let tertiary = dyn(0x7D5260, 0xEFB8C8)
    static let error = dyn(0xB3261E, 0xF2B8B5)
    static let onError = dyn(0xFFFFFF, 0x601410)
    static let errorContainer = dyn(0xF9DEDC, 0x8C1D18)
    static let onErrorContainer = dyn(0x410E0B, 0xF9DEDC)
    static let background = dyn(0xFFFBFE, 0x1C1B1F)
    static let onBackground = dyn(0x1C1B1F, 0xE6E1E5)
    static let surface = dyn(0xFFFBFE, 0x1C1B1F)
    static let onSurface = dyn(0x1C1B1F, 0xE6E1E5)
    static let surfaceVariant = dyn(0xE7E0EC, 0x49454F)
    static let onSurfaceVariant = dyn(0x49454E, 0xCAC4D0)
    static let outline = dyn(0x79747E, 0x938F99)
    static let outlineVariant = dyn(0xCAC4D0, 0x49454F)
    // Material 3 tonal surfaces derived from the scheme above.
    static let surfaceContainerLow = dyn(0xF7F2FA, 0x1D1B20)
    static let surfaceContainer = dyn(0xF3EDF7, 0x211F26)
    static let surfaceContainerHigh = dyn(0xECE6F0, 0x2B2930)
    static let surfaceContainerHighest = dyn(0xE6E0E9, 0x36343B)

    static let masterOnContainer = dyn(0xB8E6C0, 0x2E5D3A)
    static let masterOnOnContainer = dyn(0x0A3818, 0xB8E6C0)
    static let statusActiveGreen = Color(rgb(0x4CAF50))
    static let logSourceApp = Color(rgb(0x66BB6A))
    static let logSourceDriver = Color(rgb(0xAB47BC))
    static let logLevelInfo = Color(rgb(0x42A5F5))
    static let logLevelWarn = Color(rgb(0xFFA726))
    static let logLevelDebug = Color.gray
    static let logLevelError = Color(rgb(0xEF5350))
    static let mdAlertNote = Color(rgb(0x539BF5))
    static let mdAlertTip = Color(rgb(0x57AB5A))
    static let mdAlertImportant = Color(rgb(0x986EE2))
    static let mdAlertWarning = Color(rgb(0xC69026))
    static let mdAlertCaution = Color(rgb(0xE5534B))
}

enum UiDimens {
    static let none: CGFloat = 0
    static let hairline: CGFloat = 1
    static let tiny: CGFloat = 2
    static let mini: CGFloat = 3
    static let xSmall: CGFloat = 4
    static let small: CGFloat = 5
    static let compact: CGFloat = 6
    static let graphLabelSmall: CGFloat = 7
    static let medium: CGFloat = 8
    static let graphLabel: CGFloat = 9
    static let listItemGap: CGFloat = 10
    static let large: CGFloat = 12
    static let xLarge: CGFloat = 14
    static let standard: CGFloat = 16
    static let iconSmall: CGFloat = 18
    static let iconMedium: CGFloat = 20
    static let iconLarge: CGFloat = 24
    static let chipHeight: CGFloat = 28
    static let appIcon: CGFloat = 32
    static let switchSlotHeight: CGFloat = 48
    static let listRowHeight: CGFloat = 52
    static let valueColumnWidth: CGFloat = 56
    static let fabListPadding: CGFloat = 88
    static let dialogCornerRadius: CGFloat = 28
    static let dialogListMaxHeight: CGFloat = 300
    static let eqGraphHeight: CGFloat = 180
    static let eqEditGraphHeight: CGFloat = 160
    static let eqBandListMaxHeight: CGFloat = 260
    static let releaseNotesHeight: CGFloat = 240
}

/// Material 3 type scale (sizes in pt = sp).
enum VFont {
    static let titleLarge = Font.system(size: 22)
    static let titleMedium = Font.system(size: 16, weight: .medium)
    static let titleSmall = Font.system(size: 14, weight: .medium)
    static let bodyLarge = Font.system(size: 16)
    static let bodyMedium = Font.system(size: 14)
    static let bodySmall = Font.system(size: 12)
    static let labelLarge = Font.system(size: 14, weight: .medium)
    static let labelMedium = Font.system(size: 12, weight: .medium)
    static let labelSmall = Font.system(size: 11, weight: .medium)
}

// MARK: - Strings (R.string.* → Viper.strings)

/// stringResource(R.string.key)
private let viperEnglishBundle: Bundle? =
    Bundle.main.path(forResource: "en", ofType: "lproj").flatMap { Bundle(path: $0) }

/// Viper.strings lookup; keys a language does not have fall back to English.
func L(_ key: String) -> String {
    let missing = "\u{1}"
    let s = NSLocalizedString(key, tableName: "Viper", bundle: .main, value: missing, comment: "")
    if s != missing { return s }
    return viperEnglishBundle?.localizedString(forKey: key, value: key, table: "Viper") ?? key
}

/// stringResource(R.string.key, args…) — Android %1$s became %1$@ in Viper.strings.
func L(_ key: String, _ args: CVarArg...) -> String {
    String(format: L(key), locale: Locale.current, arguments: args)
}

/// String.format(Locale.US, …)
func fmt(_ format: String, _ args: CVarArg...) -> String {
    String(format: format, locale: Locale(identifier: "en_US_POSIX"), arguments: args)
}

func roundToInt(_ v: Float) -> Int { Int(v.rounded()) }
func roundToInt(_ v: Double) -> Int { Int(v.rounded()) }

extension Comparable {
    func coerceIn(_ lo: Self, _ hi: Self) -> Self { min(max(self, lo), hi) }
}
