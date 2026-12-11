// Port of effect/EffectPrefs.kt (ViPER4Android).
// Kotlin get/set lambdas become WritableKeyPaths on EffectState.

import Foundation

class EffectPref {
    let effectKey: String
    let paramId: Int
    let jsonKey: String
    let prefKey: String

    init(effectKey: String, paramId: Int, jsonKey: String, prefKeyOverride: String? = nil) {
        self.effectKey = effectKey
        self.paramId = paramId
        self.jsonKey = jsonKey
        if let o = prefKeyOverride {
            prefKey = o
        } else if paramId != -1 {
            prefKey = String(paramId)
        } else if effectKey.isEmpty {
            prefKey = jsonKey
        } else {
            prefKey = "\(effectKey)_\(jsonKey)"
        }
    }
}

final class IntPref: EffectPref {
    let defaultValue: Int
    let keyPath: WritableKeyPath<EffectState, Int>
    let range: ClosedRange<Int>?

    init(_ effectKey: String, _ paramId: Int, _ jsonKey: String, _ defaultValue: Int,
         _ keyPath: WritableKeyPath<EffectState, Int>, range: ClosedRange<Int>? = nil) {
        self.defaultValue = defaultValue
        self.keyPath = keyPath
        self.range = range
        super.init(effectKey: effectKey, paramId: paramId, jsonKey: jsonKey)
    }

    func get(_ s: EffectState) -> Int { s[keyPath: keyPath] }
    func set(_ s: EffectState, _ v: Int) -> EffectState { var c = s; c[keyPath: keyPath] = v; return c }
    func clamp(_ v: Int) -> Int { range.map { min(max(v, $0.lowerBound), $0.upperBound) } ?? v }
}

final class FloatPref: EffectPref {
    let defaultValue: Float
    let keyPath: WritableKeyPath<EffectState, Float>
    let range: ClosedRange<Float>?

    init(_ effectKey: String, _ paramId: Int, _ jsonKey: String, _ defaultValue: Float,
         _ keyPath: WritableKeyPath<EffectState, Float>, range: ClosedRange<Float>? = nil) {
        self.defaultValue = defaultValue
        self.keyPath = keyPath
        self.range = range
        super.init(effectKey: effectKey, paramId: paramId, jsonKey: jsonKey)
    }

    func get(_ s: EffectState) -> Float { s[keyPath: keyPath] }
    func set(_ s: EffectState, _ v: Float) -> EffectState { var c = s; c[keyPath: keyPath] = v; return c }
    func clamp(_ v: Float) -> Float { range.map { min(max(v, $0.lowerBound), $0.upperBound) } ?? v }
}

final class BoolPref: EffectPref {
    let defaultValue: Bool
    let keyPath: WritableKeyPath<EffectState, Bool>

    init(_ effectKey: String, _ paramId: Int, _ jsonKey: String, _ defaultValue: Bool,
         _ keyPath: WritableKeyPath<EffectState, Bool>, prefKeyOverride: String? = nil) {
        self.defaultValue = defaultValue
        self.keyPath = keyPath
        super.init(effectKey: effectKey, paramId: paramId, jsonKey: jsonKey, prefKeyOverride: prefKeyOverride)
    }

    func get(_ s: EffectState) -> Bool { s[keyPath: keyPath] }
    func set(_ s: EffectState, _ v: Bool) -> EffectState { var c = s; c[keyPath: keyPath] = v; return c }
}

final class StringPref: EffectPref {
    let defaultValue: String
    let keyPath: WritableKeyPath<EffectState, String>

    init(_ effectKey: String, _ paramId: Int, _ jsonKey: String, _ defaultValue: String,
         _ keyPath: WritableKeyPath<EffectState, String>) {
        self.defaultValue = defaultValue
        self.keyPath = keyPath
        super.init(effectKey: effectKey, paramId: paramId, jsonKey: jsonKey)
    }

    func get(_ s: EffectState) -> String { s[keyPath: keyPath] }
    func set(_ s: EffectState, _ v: String) -> EffectState { var c = s; c[keyPath: keyPath] = v; return c }
}

final class NullableLongPref: EffectPref {
    let keyPath: WritableKeyPath<EffectState, Int64?>

    init(_ effectKey: String, _ jsonKey: String, _ keyPath: WritableKeyPath<EffectState, Int64?>) {
        self.keyPath = keyPath
        super.init(effectKey: effectKey, paramId: -1, jsonKey: jsonKey)
    }

    func get(_ s: EffectState) -> Int64? { s[keyPath: keyPath] }
    func set(_ s: EffectState, _ v: Int64?) -> EffectState { var c = s; c[keyPath: keyPath] = v; return c }
}

final class IntListPref: EffectPref {
    let defaultValue: [Int]
    let keyPath: WritableKeyPath<EffectState, [Int]>
    let range: ClosedRange<Int>?
    let padValue = 0

    init(_ effectKey: String, _ paramId: Int, _ jsonKey: String, _ defaultValue: [Int],
         _ keyPath: WritableKeyPath<EffectState, [Int]>, range: ClosedRange<Int>? = nil) {
        self.defaultValue = defaultValue
        self.keyPath = keyPath
        self.range = range
        super.init(effectKey: effectKey, paramId: paramId, jsonKey: jsonKey)
    }

    func get(_ s: EffectState) -> [Int] { s[keyPath: keyPath] }
    func set(_ s: EffectState, _ v: [Int]) -> EffectState { var c = s; c[keyPath: keyPath] = v; return c }
    func clampElement(_ v: Int) -> Int { range.map { min(max(v, $0.lowerBound), $0.upperBound) } ?? v }
}

final class FloatListPref: EffectPref {
    let defaultValue: [Float]
    let keyPath: WritableKeyPath<EffectState, [Float]>
    let range: ClosedRange<Float>?
    let padValue: Float = 0.0

    init(_ effectKey: String, _ paramId: Int, _ jsonKey: String, _ defaultValue: [Float],
         _ keyPath: WritableKeyPath<EffectState, [Float]>, range: ClosedRange<Float>? = nil) {
        self.defaultValue = defaultValue
        self.keyPath = keyPath
        self.range = range
        super.init(effectKey: effectKey, paramId: paramId, jsonKey: jsonKey)
    }

    func get(_ s: EffectState) -> [Float] { s[keyPath: keyPath] }
    func set(_ s: EffectState, _ v: [Float]) -> EffectState { var c = s; c[keyPath: keyPath] = v; return c }
    func clampElement(_ v: Float) -> Float { range.map { min(max(v, $0.lowerBound), $0.upperBound) } ?? v }
}

final class BoolListPref: EffectPref {
    let defaultValue: [Bool]
    let keyPath: WritableKeyPath<EffectState, [Bool]>
    let padValue = true

    init(_ effectKey: String, _ paramId: Int, _ jsonKey: String, _ defaultValue: [Bool],
         _ keyPath: WritableKeyPath<EffectState, [Bool]>) {
        self.defaultValue = defaultValue
        self.keyPath = keyPath
        super.init(effectKey: effectKey, paramId: paramId, jsonKey: jsonKey)
    }

    func get(_ s: EffectState) -> [Bool] { s[keyPath: keyPath] }
    func set(_ s: EffectState, _ v: [Bool]) -> EffectState { var c = s; c[keyPath: keyPath] = v; return c }
}

final class DoubleListPref: EffectPref {
    let defaultValue: [Double]
    let keyPath: WritableKeyPath<EffectState, [Double]>
    let range: ClosedRange<Double>?

    init(_ effectKey: String, _ paramId: Int, _ jsonKey: String, _ defaultValue: [Double],
         _ keyPath: WritableKeyPath<EffectState, [Double]>, range: ClosedRange<Double>? = nil) {
        self.defaultValue = defaultValue
        self.keyPath = keyPath
        self.range = range
        super.init(effectKey: effectKey, paramId: paramId, jsonKey: jsonKey)
    }

    func get(_ s: EffectState) -> [Double] { s[keyPath: keyPath] }
    func set(_ s: EffectState, _ v: [Double]) -> EffectState { var c = s; c[keyPath: keyPath] = v; return c }
    func clampElement(_ v: Double) -> Double { range.map { min(max(v, $0.lowerBound), $0.upperBound) } ?? v }
    func toFloatArray(_ v: [Double]) -> [Float] { v.map { Float($0) } }
}

// MARK: - Registries

let EFFECT_PREFS: [EffectPref] = [Effects.masterEnable] + EFFECT_GROUPS.flatMap { $0.prefs }

let ENABLE_PREF_BY_EFFECT_KEY: [String: BoolPref] = {
    var out = [String: BoolPref]()
    for group in EFFECT_GROUPS {
        if let enable = group.prefs.first(where: { $0.jsonKey == "enable" }) as? BoolPref {
            out[group.effectKey] = enable
        }
    }
    return out
}()

private func ensureBandCount(_ rawBands: [Double], _ expectedCount: Int) -> [Double] {
    rawBands.count != expectedCount ? Array(repeating: 0.0, count: expectedCount) : rawBands
}

// MARK: - ';'-joined list encoding (same format as the Android DataStore values)

private func spJoinInts(_ list: [Int]) -> String { list.map(String.init).joined(separator: ";") }

private func spJoinFloats(_ list: [Float]) -> String {
    list.map { String(format: "%.4f", locale: Locale(identifier: "en_US_POSIX"), $0) }.joined(separator: ";")
}

private func spParts(_ s: String) -> [String]? {
    if s.trimmingCharacters(in: .whitespaces).isEmpty { return nil }
    let parts = s.split(separator: ";").map(String.init).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    return parts.isEmpty ? nil : parts
}

private func spSplitInts(_ s: String, _ def: [Int]) -> [Int] {
    guard let parts = spParts(s) else { return def }
    return parts.compactMap { Int($0) }
}

private func spSplitFloats(_ s: String, _ def: [Float]) -> [Float] {
    guard let parts = spParts(s) else { return def }
    return parts.compactMap { Float($0) }
}

private func spJoinBools(_ list: [Bool]) -> String { list.map { $0 ? "1" : "0" }.joined(separator: ";") }

private func spSplitBools(_ s: String, _ def: [Bool]) -> [Bool] {
    guard let parts = spParts(s) else { return def }
    return parts.map { $0 == "1" }
}

private func spJoinDoubles(_ list: [Double]) -> String {
    list.map { String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), $0) }.joined(separator: ";")
}

private func spSplitDoubles(_ s: String, _ def: [Double]) -> [Double] {
    guard let parts = spParts(s) else { return def }
    return parts.compactMap { Double($0) }
}

// MARK: - Old preset schema conversion

private func convertOldPresetFloat(_ pref: EffectPref, _ value: Float, _ sourceSchema: Double) -> Float {
    if sourceSchema >= PRESET_SCHEMA_VERSION { return value }
    typealias P = ViperParams
    switch pref.paramId {
    case P.paramFetCompressorThreshold, P.paramMultibandCompressorBandThreshold:
        return compressorDbToRaw(value)
    case P.paramFetCompressorRatio, P.paramMultibandCompressorBandRatio:
        return compressorRatioToRaw(value / 100.0)
    case P.paramFetCompressorKnee, P.paramFetCompressorGain,
         P.paramMultibandCompressorBandKnee, P.paramMultibandCompressorBandGain:
        return compressorDbToRaw(value)
    case P.paramFetCompressorAttack, P.paramFetCompressorMaxAttack, P.paramFetCompressorRelease,
         P.paramFetCompressorMaxRelease, P.paramFetCompressorCrest,
         P.paramMultibandCompressorBandAttack, P.paramMultibandCompressorBandMaxAttack,
         P.paramMultibandCompressorBandRelease, P.paramMultibandCompressorBandMaxRelease,
         P.paramMultibandCompressorBandCrest:
        return compressorMsToSeconds(value)
    case P.paramFetCompressorAdapt, P.paramMultibandCompressorBandAdapt:
        return compressorAdaptAmountToSeconds(value / 100.0)
    case P.paramMasterLimiterOutputVolume, P.paramMasterLimiterChannelPan, P.paramMasterLimiterThreshold,
         P.paramPlaybackGainControlStrength, P.paramPlaybackGainControlMaxGain,
         P.paramPlaybackGainControlOutputThreshold, P.paramConvolverCrossChannel,
         P.paramDiffSurroundWetDryMix, P.paramStereoImagerLowWidth, P.paramStereoImagerMidWidth,
         P.paramStereoImagerHighWidth, P.paramReverbWet, P.paramReverbDry,
         P.paramDynamicSystemSideGainLow, P.paramDynamicSystemSideGainHigh,
         P.paramPsychoacousticBassIntensity, P.paramPsychoacousticBassOriginalLevel,
         P.paramBassGain, P.paramBassMonoGain, P.paramClarityGain:
        return value / 100.0
    case P.paramLufsTarget: return value / -10.0
    case P.paramLufsMaxGain: return value / 10.0
    case P.paramFetCompressorKneeMulti: return value / 25.0
    case P.paramMultibandCompressorBandKneeMulti: return value / 25.0
    case P.paramDynamicEqBandQ: return value / 100.0
    case P.paramDynamicEqBandGain, P.paramDynamicEqBandThreshold: return value / 10.0
    case P.paramSpectrumExtensionExciter: return value / 100.0 * 5.6
    case P.paramDynamicSystemStrength: return value / 100.0
    case P.paramFieldSurroundMidImage: return value / 10.0 + 1.0
    case P.paramReverbRoomSize, P.paramReverbWidth, P.paramReverbDamp: return value / 10.0
    default: return value
    }
}

private func convertOldPresetInt(_ pref: EffectPref, _ value: Int, _ sourceSchema: Double) -> Int {
    if sourceSchema >= PRESET_SCHEMA_VERSION { return value }
    switch pref.paramId {
    case ViperParams.paramBassFrequency, ViperParams.paramBassMonoFrequency: return value + 15
    case ViperParams.paramFieldSurroundDepth: return value * 75 + 200
    default: return value
    }
}

// MARK: - Persistence (UserDefaults stands in for the Android DataStore)

func loadEffectStateFromPrefs(_ repository: ViperRepository, _ state: EffectState = EffectState()) -> EffectState {
    var s = state
    for pref in EFFECT_PREFS {
        switch pref {
        case let p as IntPref:
            s = p.set(s, repository.getIntPreference(p.prefKey, p.defaultValue))
        case let p as FloatPref:
            s = p.set(s, p.clamp(repository.getFloatPreference(p.prefKey, p.defaultValue)))
        case let p as BoolPref:
            s = p.set(s, repository.getBooleanPreference(p.prefKey, p.defaultValue))
        case let p as StringPref:
            s = p.set(s, repository.getStringPreference(p.prefKey, p.defaultValue))
        case let p as NullableLongPref:
            let raw = repository.getIntPreference(p.prefKey, -1)
            s = p.set(s, raw < 0 ? nil : Int64(raw))
        case let p as IntListPref:
            let raw = repository.getStringPreference(p.prefKey, spJoinInts(p.defaultValue))
            s = p.set(s, spSplitInts(raw, p.defaultValue))
        case let p as FloatListPref:
            let raw = repository.getStringPreference(p.prefKey, spJoinFloats(p.defaultValue))
            s = p.set(s, spSplitFloats(raw, p.defaultValue))
        case let p as BoolListPref:
            let raw = repository.getStringPreference(p.prefKey, spJoinBools(p.defaultValue))
            s = p.set(s, spSplitBools(raw, p.defaultValue))
        case let p as DoubleListPref:
            let raw = repository.getStringPreference(p.prefKey, spJoinDoubles(p.defaultValue))
            s = p.set(s, spSplitDoubles(raw, p.defaultValue))
        default:
            break
        }
    }
    s.eq.bands = ensureBandCount(s.eq.bands, s.eq.bandCount)
    return s
}

func saveEffectPrefs(_ repository: ViperRepository, _ state: EffectState) {
    repository.editPreferences { prefs in
        for pref in EFFECT_PREFS {
            switch pref {
            case let p as IntPref: prefs[p.prefKey] = p.get(state)
            case let p as FloatPref: prefs[p.prefKey] = p.get(state)
            case let p as BoolPref: prefs[p.prefKey] = p.get(state)
            case let p as StringPref: prefs[p.prefKey] = p.get(state)
            case let p as NullableLongPref: prefs[p.prefKey] = p.get(state).map { Int($0) } ?? -1
            case let p as IntListPref: prefs[p.prefKey] = spJoinInts(p.get(state))
            case let p as FloatListPref: prefs[p.prefKey] = spJoinFloats(p.get(state))
            case let p as BoolListPref: prefs[p.prefKey] = spJoinBools(p.get(state))
            case let p as DoubleListPref: prefs[p.prefKey] = spJoinDoubles(p.get(state))
            default: break
            }
        }
    }
}

// MARK: - JSON presets

let PRESET_SCHEMA_VERSION = 2.1
private let KEY_SCHEMA_VERSION = "schemaVersion"
private let KEY_NAME = "name"
private let KEY_CREATED_AT = "createdAt"

func serializeEffectPrefs(_ state: EffectState, name: String? = nil, createdAt: Int64? = nil) -> [String: Any] {
    var root = [String: Any]()
    root[KEY_SCHEMA_VERSION] = PRESET_SCHEMA_VERSION
    if let name = name { root[KEY_NAME] = name }
    if let createdAt = createdAt { root[KEY_CREATED_AT] = createdAt }
    for group in EFFECT_GROUPS {
        var obj = [String: Any]()
        for pref in group.prefs { putPrefValue(&obj, pref, state) }
        root[group.effectKey] = obj
    }
    return root
}

private func putPrefValue(_ obj: inout [String: Any], _ pref: EffectPref, _ state: EffectState) {
    switch pref {
    case let p as IntPref: obj[p.jsonKey] = p.get(state)
    case let p as FloatPref: obj[p.jsonKey] = Double(p.get(state))
    case let p as BoolPref: obj[p.jsonKey] = p.get(state)
    case let p as StringPref: obj[p.jsonKey] = p.get(state)
    case let p as NullableLongPref: obj[p.jsonKey] = p.get(state).map { NSNumber(value: $0) } ?? NSNull()
    case let p as IntListPref: obj[p.jsonKey] = p.get(state)
    case let p as FloatListPref: obj[p.jsonKey] = p.get(state).map { Double($0) }
    case let p as BoolListPref: obj[p.jsonKey] = p.get(state)
    case let p as DoubleListPref: obj[p.jsonKey] = p.get(state)
    default: break
    }
}

func deserializeEffectPrefs(_ obj: [String: Any], _ state: EffectState) -> EffectState {
    let sourceSchema = jsonDouble(obj[KEY_SCHEMA_VERSION]) ?? 0.0
    var s = state
    for group in EFFECT_GROUPS {
        guard let sub = obj[group.effectKey] as? [String: Any] else { continue }
        for pref in group.prefs {
            s = applyPrefFromJson(s, pref, sub, sourceSchema)
        }
    }
    return s
}

private func applyPrefFromJson(_ state: EffectState, _ pref: EffectPref, _ obj: [String: Any],
                               _ sourceSchema: Double) -> EffectState {
    guard let value = obj[pref.jsonKey] else { return state }
    switch pref {
    case let p as IntPref:
        let raw = jsonInt(value) ?? p.get(state)
        return p.set(state, p.clamp(convertOldPresetInt(p, raw, sourceSchema)))
    case let p as FloatPref:
        let raw = Float(jsonDouble(value) ?? Double(p.get(state)))
        return p.set(state, p.clamp(convertOldPresetFloat(p, raw, sourceSchema)))
    case let p as BoolPref:
        return p.set(state, jsonBool(value) ?? p.get(state))
    case let p as StringPref:
        return p.set(state, (value as? String) ?? (value is NSNull ? p.get(state) : "\(value)"))
    case let p as NullableLongPref:
        if value is NSNull { return p.set(state, nil) }
        let raw = jsonInt(value) ?? -1
        return p.set(state, raw < 0 ? nil : Int64(raw))
    case let p as IntListPref:
        guard let arr = value as? [Any] else { return state }
        return p.set(state, arr.map { p.clampElement(jsonInt($0) ?? 0) })
    case let p as FloatListPref:
        guard let arr = value as? [Any] else { return state }
        return p.set(state, arr.map {
            p.clampElement(convertOldPresetFloat(p, Float(jsonDouble($0) ?? 0.0), sourceSchema))
        })
    case let p as BoolListPref:
        guard let arr = value as? [Any] else { return state }
        return p.set(state, arr.map { jsonBool($0) ?? false })
    case let p as DoubleListPref:
        guard let arr = value as? [Any] else { return state }
        return p.set(state, arr.map { p.clampElement(jsonDouble($0) ?? 0.0) })
    default:
        return state
    }
}

// org.json opt* coercions
func jsonDouble(_ v: Any?) -> Double? {
    switch v {
    case let n as NSNumber: return n.doubleValue
    case let s as String: return Double(s)
    default: return nil
    }
}

func jsonInt(_ v: Any?) -> Int? {
    switch v {
    case let n as NSNumber: return n.intValue
    case let s as String: return Int(s) ?? Double(s).map { Int($0) }
    default: return nil
    }
}

func jsonBool(_ v: Any?) -> Bool? {
    switch v {
    case let n as NSNumber: return n.boolValue
    case let s as String:
        if s.lowercased() == "true" { return true }
        if s.lowercased() == "false" { return false }
        return nil
    default: return nil
    }
}
