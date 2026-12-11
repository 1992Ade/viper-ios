// Port of effect/BuiltinPresets.kt (ViPER4Android).

enum BuiltinPresets {
    struct BuiltinEqPreset {
        let key: String
        let nameRes: String
        let bands10: String
        let bands15: String
        let bands25: String
        let bands31: String
    }

    struct BuiltinDsPreset {
        let key: String
        let nameRes: String
        let xLow: Int
        let xHigh: Int
        let yLow: Int
        let yHigh: Int
        let sideGainLow: Float
        let sideGainHigh: Float
    }

    static let builtinEqPresets: [BuiltinEqPreset] = [
        BuiltinEqPreset(
            key: "eq_preset_acoustic",
            nameRes: "eq_preset_acoustic",
            bands10: "4.5;4.5;3.5;1.2;1.0;0.5;1.4;1.75;3.5;2.5;",
            bands15: "4.5;4.5;4.5;4.0;2.5;1.0;1.0;1.0;0.5;1.0;1.5;2.0;3.0;3.0;2.5;",
            bands25: "4.5;4.5;4.5;4.5;4.0;4.0;3.5;2.5;1.0;1.0;1.0;1.0;0.5;0.5;1.0;1.0;1.5;1.5;2.0;2.5;3.5;3.0;3.0;2.5;2.5;",
            bands31: "4.5;4.5;4.5;4.5;4.5;4.5;4.0;4.0;3.5;2.5;2.0;1.0;1.0;1.0;1.0;1.0;0.5;0.5;1.0;1.0;1.5;1.5;1.5;2.0;2.5;3.0;3.5;3.0;3.0;2.5;2.5;"
        ),
        BuiltinEqPreset(
            key: "eq_preset_bass_booster",
            nameRes: "eq_preset_bass_booster",
            bands10: "6.0;4.0;2.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;",
            bands15: "6.0;5.5;4.0;2.5;1.5;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;",
            bands25: "6.0;6.0;5.5;4.5;3.5;2.5;2.0;1.5;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;",
            bands31: "6.0;6.0;6.0;5.5;4.5;4.0;3.5;2.5;2.0;1.5;0.5;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;"
        ),
        BuiltinEqPreset(
            key: "eq_preset_bass_reducer",
            nameRes: "eq_preset_bass_reducer",
            bands10: "-6.0;-4.0;-2.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;",
            bands15: "-6.0;-5.5;-4.0;-2.5;-1.5;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;",
            bands25: "-6.0;-6.0;-5.5;-4.5;-3.5;-2.5;-2.0;-1.5;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;",
            bands31: "-6.0;-6.0;-6.0;-5.5;-4.5;-4.0;-3.5;-2.5;-2.0;-1.5;-0.5;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;"
        ),
        BuiltinEqPreset(
            key: "eq_preset_classical",
            nameRes: "eq_preset_classical",
            bands10: "0.0;0.0;0.0;0.0;0.0;0.0;-3.0;-3.0;-3.0;-5.0;",
            bands15: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;-2.0;-3.0;-3.0;-3.0;-3.5;-5.0;",
            bands25: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;-1.0;-2.0;-3.0;-3.0;-3.0;-3.0;-3.0;-3.5;-4.5;-5.0;-5.0;",
            bands31: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;-1.0;-2.0;-3.0;-3.0;-3.0;-3.0;-3.0;-3.0;-3.0;-3.5;-4.5;-5.0;-5.0;"
        ),
        BuiltinEqPreset(
            key: "eq_preset_deep",
            nameRes: "eq_preset_deep",
            bands10: "3.0;2.0;1.0;0.5;0.5;0.0;-1.0;-2.0;-3.0;-3.5;",
            bands15: "3.0;2.5;2.0;1.5;1.0;0.5;0.5;0.5;0.0;-0.5;-1.5;-2.0;-2.5;-3.0;-3.5;",
            bands25: "3.0;3.0;2.5;2.5;1.5;1.5;1.0;1.0;0.5;0.5;0.5;0.5;0.0;0.0;-0.5;-0.5;-1.5;-1.5;-2.0;-2.5;-3.0;-3.0;-3.5;-3.5;-3.5;",
            bands31: "3.0;3.0;3.0;2.5;2.5;2.0;1.5;1.5;1.0;1.0;0.5;0.5;0.5;0.5;0.5;0.5;0.0;0.0;-0.5;-0.5;-1.0;-1.5;-1.5;-2.0;-2.5;-2.5;-3.0;-3.0;-3.5;-3.5;-3.5;"
        ),
        BuiltinEqPreset(
            key: "eq_preset_flat",
            nameRes: "eq_preset_flat",
            bands10: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;",
            bands15: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;",
            bands25: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;",
            bands31: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;"
        ),
        BuiltinEqPreset(
            key: "eq_preset_rnb",
            nameRes: "eq_preset_rnb",
            bands10: "3.0;6.0;4.0;1.0;-1.0;-0.5;1.0;1.5;2.5;3.0;",
            bands15: "3.0;4.0;6.0;4.5;3.0;1.0;-0.5;-1.0;-0.5;0.5;1.0;1.5;2.0;2.5;3.0;",
            bands25: "3.0;3.0;4.0;5.0;5.5;4.5;4.0;3.0;1.0;0.5;-0.5;-1.0;-0.5;-0.5;0.0;0.5;1.0;1.5;1.5;2.0;2.5;2.5;3.0;3.0;3.0;",
            bands31: "3.0;3.0;3.0;4.0;5.0;6.0;5.5;4.5;4.0;3.0;2.0;1.0;0.5;-0.5;-1.0;-1.0;-0.5;-0.5;0.0;0.5;1.0;1.0;1.5;1.5;2.0;2.0;2.5;2.5;3.0;3.0;3.0;"
        ),
        BuiltinEqPreset(
            key: "eq_preset_rock",
            nameRes: "eq_preset_rock",
            bands10: "4.0;3.0;1.0;0.0;-0.5;0.0;1.5;2.5;3.5;4.0;",
            bands15: "4.0;3.5;3.0;1.5;0.5;0.0;-0.5;-0.5;0.0;1.0;2.0;2.5;3.0;3.5;4.0;",
            bands25: "4.0;4.0;3.5;3.5;2.5;1.5;1.0;0.5;0.0;0.0;-0.5;-0.5;0.0;0.0;0.5;1.0;2.0;2.0;2.5;3.0;3.5;3.5;4.0;4.0;4.0;",
            bands31: "4.0;4.0;4.0;3.5;3.5;3.0;2.5;1.5;1.0;0.5;0.5;0.0;0.0;-0.5;-0.5;-0.5;0.0;0.0;0.5;1.0;1.5;2.0;2.0;2.5;3.0;3.0;3.5;3.5;4.0;4.0;4.0;"
        ),
        BuiltinEqPreset(
            key: "eq_preset_small_speakers",
            nameRes: "eq_preset_small_speakers",
            bands10: "3.0;2.0;1.5;1.0;0.5;-0.5;-1.5;-2.0;-3.0;-3.5;",
            bands15: "3.0;2.5;2.0;1.5;1.5;1.0;0.5;0.0;-0.5;-1.0;-1.5;-2.0;-2.5;-3.0;-3.5;",
            bands25: "3.0;3.0;2.5;2.5;2.0;1.5;1.5;1.5;1.0;1.0;0.5;0.5;0.0;-0.5;-1.0;-1.0;-1.5;-2.0;-2.0;-2.5;-3.0;-3.0;-3.5;-3.5;-3.5;",
            bands31: "3.0;3.0;3.0;2.5;2.5;2.0;2.0;1.5;1.5;1.5;1.0;1.0;1.0;0.5;0.5;0.0;0.0;-0.5;-1.0;-1.0;-1.5;-1.5;-2.0;-2.0;-2.5;-2.5;-3.0;-3.0;-3.5;-3.5;-3.5;"
        ),
        BuiltinEqPreset(
            key: "eq_preset_treble_booster",
            nameRes: "eq_preset_treble_booster",
            bands10: "0.0;0.0;0.0;0.0;0.0;1.0;2.0;3.0;4.0;5.0;",
            bands15: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.5;1.0;1.5;2.5;3.0;3.5;4.5;5.0;",
            bands25: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.5;1.0;1.5;1.5;2.5;2.5;3.0;3.5;4.0;4.5;4.5;5.0;5.0;",
            bands31: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.5;0.5;1.0;1.5;1.5;2.0;2.5;2.5;3.0;3.5;3.5;4.0;4.5;4.5;5.0;5.0;"
        ),
        BuiltinEqPreset(
            key: "eq_preset_treble_reducer",
            nameRes: "eq_preset_treble_reducer",
            bands10: "0.0;0.0;0.0;0.0;0.0;-1.0;-2.0;-3.0;-4.0;-5.0;",
            bands15: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;-0.5;-1.0;-1.5;-2.5;-3.0;-3.5;-4.5;-5.0;",
            bands25: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;-0.5;-1.0;-1.5;-1.5;-2.5;-2.5;-3.0;-3.5;-4.0;-4.5;-4.5;-5.0;-5.0;",
            bands31: "0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;0.0;-0.5;-0.5;-1.0;-1.5;-1.5;-2.0;-2.5;-2.5;-3.0;-3.5;-3.5;-4.0;-4.5;-4.5;-5.0;-5.0;"
        ),
        BuiltinEqPreset(
            key: "eq_preset_vocal_booster",
            nameRes: "eq_preset_vocal_booster",
            bands10: "-1.0;-0.5;0.0;1.5;3.0;3.0;2.0;1.0;0.0;-1.0;",
            bands15: "-1.0;-1.0;-0.5;0.0;0.5;1.5;2.5;3.0;3.0;2.5;1.5;1.0;0.5;-0.5;-1.0;",
            bands25: "-1.0;-1.0;-1.0;-0.5;-0.5;0.0;0.0;0.5;1.5;2.0;2.5;3.0;3.0;3.0;2.5;2.5;1.5;1.5;1.0;0.5;0.0;-0.5;-0.5;-1.0;-1.0;",
            bands31: "-1.0;-1.0;-1.0;-1.0;-0.5;-0.5;-0.5;0.0;0.0;0.5;1.0;1.5;2.0;2.5;3.0;3.0;3.0;3.0;2.5;2.5;2.0;1.5;1.5;1.0;0.5;0.5;0.0;-0.5;-0.5;-1.0;-1.0;"
        ),
    ]

    static let eqPresetNameRes: [String: String] =
        Dictionary(uniqueKeysWithValues: builtinEqPresets.map { ($0.key, $0.nameRes) })

    static let builtinDsPresets: [BuiltinDsPreset] = [
        BuiltinDsPreset(key: "ds_device_extreme_headphone_v2", nameRes: "ds_device_extreme_headphone_v2", xLow: 140, xHigh: 6200, yLow: 40, yHigh: 60, sideGainLow: 0.10, sideGainHigh: 0.80),
        BuiltinDsPreset(key: "ds_device_high_end_headphone_v2", nameRes: "ds_device_high_end_headphone_v2", xLow: 180, xHigh: 5800, yLow: 55, yHigh: 80, sideGainLow: 0.10, sideGainHigh: 0.70),
        BuiltinDsPreset(key: "ds_device_common_headphone_v2", nameRes: "ds_device_common_headphone_v2", xLow: 300, xHigh: 5600, yLow: 60, yHigh: 105, sideGainLow: 0.10, sideGainHigh: 0.50),
        BuiltinDsPreset(key: "ds_device_low_end_headphone_v2", nameRes: "ds_device_low_end_headphone_v2", xLow: 600, xHigh: 5400, yLow: 60, yHigh: 105, sideGainLow: 0.10, sideGainHigh: 0.20),
        BuiltinDsPreset(key: "ds_device_common_earphone_v2", nameRes: "ds_device_common_earphone_v2", xLow: 100, xHigh: 5600, yLow: 40, yHigh: 80, sideGainLow: 0.50, sideGainHigh: 0.50),
        BuiltinDsPreset(key: "ds_device_extreme_headphone_v1", nameRes: "ds_device_extreme_headphone_v1", xLow: 1200, xHigh: 6200, yLow: 40, yHigh: 80, sideGainLow: 0.0, sideGainHigh: 0.20),
        BuiltinDsPreset(key: "ds_device_high_end_headphone_v1", nameRes: "ds_device_high_end_headphone_v1", xLow: 1000, xHigh: 6200, yLow: 40, yHigh: 80, sideGainLow: 0.0, sideGainHigh: 0.10),
        BuiltinDsPreset(key: "ds_device_common_headphone_v1", nameRes: "ds_device_common_headphone_v1", xLow: 800, xHigh: 6200, yLow: 40, yHigh: 80, sideGainLow: 0.10, sideGainHigh: 0.0),
        BuiltinDsPreset(key: "ds_device_common_earphone_v1", nameRes: "ds_device_common_earphone_v1", xLow: 400, xHigh: 6200, yLow: 40, yHigh: 80, sideGainLow: 0.10, sideGainHigh: 0.0),
    ]

    static let dsPresetNameRes: [String: String] =
        Dictionary(uniqueKeysWithValues: builtinDsPresets.map { ($0.key, $0.nameRes) })

    static let eqGraphLabels10: [String] = ["31", "62", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    static let eqGraphLabels15: [String] = ["25", "40", "63", "100", "160", "250", "400", "630", "1k", "1.6k", "2.5k", "4k", "6.3k", "10k", "16k"]
    static let eqGraphLabels25: [String] = ["20", "31", "40", "50", "80", "100", "125", "160", "250", "315", "400", "500", "800", "1k", "1.25k", "1.6k", "2.5k", "3.15k", "4k", "5k", "8k", "10k", "12.5k", "16k", "20k"]
    static let eqGraphLabels31: [String] = ["20", "25", "31", "40", "50", "63", "80", "100", "125", "160", "200", "250", "315", "400", "500", "630", "800", "1k", "1.25k", "1.6k", "2k", "2.5k", "3.15k", "4k", "5k", "6.3k", "8k", "10k", "12.5k", "16k", "20k"]

    static let eqBandLabels10 = eqGraphLabels10.map { "\($0)Hz" }
    static let eqBandLabels15 = eqGraphLabels15.map { "\($0)Hz" }
    static let eqBandLabels25 = eqGraphLabels25.map { "\($0)Hz" }
    static let eqBandLabels31 = eqGraphLabels31.map { "\($0)Hz" }

    static func eqBandLabelsForCount(_ count: Int) -> [String] {
        switch count {
        case 15: return eqBandLabels15
        case 25: return eqBandLabels25
        case 31: return eqBandLabels31
        default: return eqBandLabels10
        }
    }

    static func eqGraphLabelsForCount(_ count: Int) -> [String] {
        switch count {
        case 15: return eqGraphLabels15
        case 25: return eqGraphLabels25
        case 31: return eqGraphLabels31
        default: return eqGraphLabels10
        }
    }
}
