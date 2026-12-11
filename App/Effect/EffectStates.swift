// Port of effect/EffectStates.kt and effect/CompressorUnits.kt (ViPER4Android).

import Foundation

// MARK: - CompressorUnits

private let logGainPerDb = Float(log(10.0) / 20.0)

func compressorDbToRaw(_ db: Float) -> Float { db * logGainPerDb }
func compressorRawToDb(_ raw: Float) -> Float { raw / logGainPerDb }
func compressorMsToSeconds(_ ms: Float) -> Float { ms / 1000.0 }
func compressorSecondsToMs(_ seconds: Float) -> Float { seconds * 1000.0 }
func compressorRatioToRaw(_ ratio: Float) -> Float { -ratio }
func compressorRawToRatio(_ raw: Float) -> Float { -raw }
func compressorAdaptAmountToSeconds(_ amount: Float) -> Float { Float(pow(4.0, Double(amount))) }

// MARK: - States

struct OutputState: Equatable {
    var volume: Float = 1.0
    var channelPan: Float = 0.0
    var limiter: Float = 1.0
}

struct PlaybackGainControlState: Equatable {
    var enable = false
    var strength: Float = 1.0
    var maxGain: Float = 1.0
    var outputThreshold: Float = 1.0
}

struct LufsState: Equatable {
    var enable = false
    var target: Float = -14.0
    var maxGain: Float = 6.0
    var speed = 1
}

struct FetCompressorState: Equatable {
    var enable = false
    var threshold: Float = compressorDbToRaw(-18.0)
    var ratio: Float = compressorRatioToRaw(1.0)
    var kneeAuto = true
    var knee: Float = 0.0
    var kneeMulti: Float = 0.0
    var gainAuto = true
    var gain: Float = 0.0
    var attackAuto = true
    var attack: Float = compressorMsToSeconds(20.0)
    var maxAttack: Float = compressorMsToSeconds(80.0)
    var releaseAuto = true
    var release: Float = compressorMsToSeconds(50.0)
    var maxRelease: Float = compressorMsToSeconds(100.0)
    var crest: Float = compressorMsToSeconds(100.0)
    var adapt: Float = compressorAdaptAmountToSeconds(0.5)
    var noClip = true
}

struct MultibandCompressorState: Equatable {
    var enable = false
    var bandEnables: [Bool] = [true, true, true, true, true]
    var crossovers: [Int] = [120, 500, 4000, 8000]
    var thresholds: [Float] = Array(repeating: compressorDbToRaw(-18.0), count: 5)
    var ratios: [Float] = Array(repeating: compressorRatioToRaw(0.5), count: 5)
    var gains: [Float] = [0, 0, 0, 0, 0]
    var knees: [Float] = [0, 0, 0, 0, 0]
    var kneeMultis: [Float] = [0, 0, 0, 0, 0]
    var attacks: [Float] = Array(repeating: compressorMsToSeconds(1.0), count: 5)
    var maxAttacks: [Float] = Array(repeating: compressorMsToSeconds(44.0), count: 5)
    var releases: [Float] = Array(repeating: compressorMsToSeconds(100.0), count: 5)
    var maxReleases: [Float] = Array(repeating: compressorMsToSeconds(200.0), count: 5)
    var crests: [Float] = Array(repeating: compressorMsToSeconds(100.0), count: 5)
    var adapts: [Float] = Array(repeating: compressorAdaptAmountToSeconds(0.5), count: 5)
    var kneeAutos: [Bool] = [true, true, true, true, true]
    var gainAutos: [Bool] = [true, true, true, true, true]
    var attackAutos: [Bool] = [true, true, true, true, true]
    var releaseAutos: [Bool] = [true, true, true, true, true]
    var noClips: [Bool] = [true, true, true, true, true]
}

struct DdcState: Equatable {
    var enable = false
    var device = ""
}

struct SpectrumExtensionState: Equatable {
    var enable = false
    var strength = 7600
    var exciter: Float = 0.0
}

struct EqState: Equatable {
    var enable = false
    var bandCount = 10
    var presetId: Int64? = nil
    var bands: [Double] = Array(repeating: 0.0, count: 10)
    var bandsMap: [Int: [Double]] = [10: Array(repeating: 0.0, count: 10)]
    var presets: [EqPreset] = []
}

struct DynamicEqState: Equatable {
    var enable = false
    var bandCount = 3
    var freqs: [Int] = [60, 150, 400]
    var qs: [Float] = [1.0, 1.0, 1.5]
    var gains: [Float] = [0.0, 0.0, 0.0]
    var thresholds: [Float] = [-20.0, -20.0, -20.0]
    var attacks: [Float] = [10.0, 10.0, 10.0]
    var releases: [Float] = [100.0, 100.0, 100.0]
    var filterTypes: [Int] = [0, 0, 0]
}

struct ConvolverState: Equatable {
    var enable = false
    var kernelFile = ""
    var crossChannel: Float = 0.0
}

struct FieldSurroundState: Equatable {
    var enable = false
    var widening: Float = 0.0
    var midImage: Float = 1.5
    var depth = 200
}

struct DiffSurroundState: Equatable {
    var enable = false
    var delay: Float = 5.0
    var reverse = false
    var wetDryMix: Float = 1.0
    var lpCutoff = 0
}

struct StereoImagerState: Equatable {
    var enable = false
    var lowWidth: Float = 1.0
    var midWidth: Float = 1.0
    var highWidth: Float = 1.0
    var lowCrossover = 200
    var highCrossover = 4000
}

struct HeadphoneSurroundState: Equatable {
    var enable = false
    var quality = 0
}

struct ReverbState: Equatable {
    var enable = false
    var roomSize: Float = 0.0
    var width: Float = 0.0
    var damp: Float = 0.5
    var wet: Float = 0.0
    var dry: Float = 1.0
}

struct DynamicSystemState: Equatable {
    var enable = false
    var xLow = 0
    var xHigh = 0
    var yLow = 0
    var yHigh = 0
    var sideGainLow: Float = 0.5
    var sideGainHigh: Float = 0.5
    var strength: Float = 0.5
    var device = 0
    var presetId: Int64? = nil
    var presets: [DsPreset] = []
}

struct PsychoacousticBassState: Equatable {
    var enable = false
    var cutoff = 80
    var intensity: Float = 0.5
    var harmonicOrder = 3
    var originalLevel: Float = 1.0
}

struct BassState: Equatable {
    var enable = false
    var mode = 0
    var frequency = 60
    var gain: Float = 0.5
    var antiPop = false
}

struct BassMonoState: Equatable {
    var enable = false
    var mode = 0
    var frequency = 60
    var gain: Float = 0.5
    var antiPop = false
}

struct ClarityState: Equatable {
    var enable = false
    var mode = 0
    var gain: Float = 0.5
}

struct CureState: Equatable {
    var enable = false
    var crossfeedPreset = 0
}

struct AnalogXState: Equatable {
    var enable = false
    var mode = 0
}

struct TubeSimulatorState: Equatable {
    var enable = false
    var model = 0
    var drive: Float = 0.5
    var mix: Float = 0.3
}

struct SpeakerCorrectionState: Equatable {
    var enable = false
}

struct EffectState: Equatable {
    var masterEnable = false
    var out = OutputState()
    var playbackGainControl = PlaybackGainControlState()
    var lufs = LufsState()
    var fetCompressor = FetCompressorState()
    var multibandCompressor = MultibandCompressorState()
    var ddc = DdcState()
    var spectrumExtension = SpectrumExtensionState()
    var eq = EqState()
    var dynamicEq = DynamicEqState()
    var convolver = ConvolverState()
    var fieldSurround = FieldSurroundState()
    var diffSurround = DiffSurroundState()
    var stereoImager = StereoImagerState()
    var headphoneSurround = HeadphoneSurroundState()
    var reverb = ReverbState()
    var dynamicSystem = DynamicSystemState()
    var psychoacousticBass = PsychoacousticBassState()
    var bass = BassState()
    var bassMono = BassMonoState()
    var clarity = ClarityState()
    var cure = CureState()
    var analogX = AnalogXState()
    var tubeSimulator = TubeSimulatorState()
    var speakerCorrection = SpeakerCorrectionState()
    var activeDeviceName = ""
    var activeDeviceId = ""
}
