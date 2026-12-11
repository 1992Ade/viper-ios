// Port of data/model/*.kt (ViPER4Android). Room entities become Codable rows.

import Foundation

func currentTimeMillis() -> Int64 { Int64(Date().timeIntervalSince1970 * 1000) }

struct Preset: Codable, Equatable, Identifiable {
    var id: Int64 = 0
    var name: String
    var settingsJson: String
    var createdAt: Int64 = currentTimeMillis()
    var updatedAt: Int64 = currentTimeMillis()
}

struct EqPreset: Codable, Equatable, Identifiable {
    var id: Int64 = 0
    var name: String
    var nameKey: String? = nil
    var bandCount: Int
    var bands: String
}

struct DsPreset: Codable, Equatable, Identifiable {
    var id: Int64 = 0
    var name: String
    var nameKey: String? = nil
    var xLow: Int
    var xHigh: Int
    var yLow: Int
    var yHigh: Int
    var sideGainLow: Float
    var sideGainHigh: Float
}

struct DeviceSettings: Codable, Equatable, Identifiable {
    var deviceId: String
    var deviceName: String
    var isHeadphone: Bool
    var settingsJson: String
    var lastConnected: Int64 = currentTimeMillis()

    var id: String { deviceId }
}
