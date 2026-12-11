// AUTO-PORTED from viper/ViperParamsLayout.kt (ViPER4Android), itself generated
// from ViPERDSP/include/ViPERParams.h. Byte offsets of viper::ViPERParams.

enum ViperParamsLayout {
    static let size = 1156
    static let masterLimiter = 0
    static let playbackGainControl = 12
    static let lufs = 28
    static let fetCompressor = 44
    static let bass = 112
    static let bassMono = 132
    static let psychoacousticBass = 152
    static let spectrumExtension = 172
    static let equalizer = 184
    static let convolver = 316
    static let ddc = 324
    static let fieldSurround = 328
    static let diffSurround = 344
    static let stereoImager = 364
    static let headphoneSurround = 388
    static let reverb = 396
    static let dynamicSystem = 420
    static let clarity = 452
    static let cure = 464
    static let tubeSimulator = 472
    static let analogX = 488
    static let speakerCorrection = 496
    static let multibandCompressor = 500
    static let dynamicEq = 868

    enum MasterLimiter {
        static let size = 12
        static let threshold = 0
        static let outputVolume = 4
        static let channelPan = 8
    }

    enum PlaybackGainControl {
        static let size = 16
        static let enable = 0
        static let strength = 4
        static let maxGain = 8
        static let outputThreshold = 12
    }

    enum Lufs {
        static let size = 16
        static let enable = 0
        static let target = 4
        static let maxGain = 8
        static let speed = 12
    }

    enum FetCompressor {
        static let size = 68
        static let enable = 0
        static let threshold = 4
        static let ratio = 8
        static let knee = 12
        static let kneeAuto = 16
        static let gain = 20
        static let gainAuto = 24
        static let attack = 28
        static let attackAuto = 32
        static let release = 36
        static let releaseAuto = 40
        static let kneeMulti = 44
        static let maxAttack = 48
        static let maxRelease = 52
        static let crest = 56
        static let adapt = 60
        static let noClip = 64
    }

    enum Bass {
        static let size = 20
        static let enable = 0
        static let mode = 4
        static let frequency = 8
        static let gain = 12
        static let antiPop = 16
    }

    enum BassMono {
        static let size = 20
        static let enable = 0
        static let mode = 4
        static let frequency = 8
        static let gain = 12
        static let antiPop = 16
    }

    enum PsychoacousticBass {
        static let size = 20
        static let enable = 0
        static let cutoff = 4
        static let intensity = 8
        static let harmonicOrder = 12
        static let originalLevel = 16
    }

    enum SpectrumExtension {
        static let size = 12
        static let enable = 0
        static let strength = 4
        static let exciter = 8
    }

    enum Equalizer {
        static let size = 132
        static let enable = 0
        static let bandCount = 4
        static let bandLevels = 8
        static let bandLevelsLen = 31
    }

    enum Convolver {
        static let size = 8
        static let enable = 0
        static let crossChannel = 4
    }

    enum Ddc {
        static let size = 1
        static let enable = 0
    }

    enum FieldSurround {
        static let size = 16
        static let enable = 0
        static let widening = 4
        static let midImage = 8
        static let depth = 12
    }

    enum DiffSurround {
        static let size = 20
        static let enable = 0
        static let delay = 4
        static let reverse = 8
        static let wetDryMix = 12
        static let lpCutoff = 16
    }

    enum StereoImager {
        static let size = 24
        static let enable = 0
        static let lowWidth = 4
        static let midWidth = 8
        static let highWidth = 12
        static let lowCrossover = 16
        static let highCrossover = 20
    }

    enum HeadphoneSurround {
        static let size = 8
        static let enable = 0
        static let quality = 4
    }

    enum Reverb {
        static let size = 24
        static let enable = 0
        static let roomSize = 4
        static let width = 8
        static let damp = 12
        static let wet = 16
        static let dry = 20
    }

    enum DynamicSystem {
        static let size = 32
        static let enable = 0
        static let xCoeffLow = 4
        static let xCoeffHigh = 8
        static let yCoeffLow = 12
        static let yCoeffHigh = 16
        static let sideGainLow = 20
        static let sideGainHigh = 24
        static let strength = 28
    }

    enum Clarity {
        static let size = 12
        static let enable = 0
        static let mode = 4
        static let gain = 8
    }

    enum Cure {
        static let size = 8
        static let enable = 0
        static let crossfeedPreset = 4
    }

    enum TubeSimulator {
        static let size = 16
        static let enable = 0
        static let model = 4
        static let drive = 8
        static let mix = 12
    }

    enum AnalogX {
        static let size = 8
        static let enable = 0
        static let mode = 4
    }

    enum SpeakerCorrection {
        static let size = 1
        static let enable = 0
    }

    enum MultibandCompressorBand {
        static let size = 68
        static let enable = 0
        static let threshold = 4
        static let ratio = 8
        static let knee = 12
        static let kneeAuto = 16
        static let gain = 20
        static let gainAuto = 24
        static let attack = 28
        static let attackAuto = 32
        static let release = 36
        static let releaseAuto = 40
        static let kneeMulti = 44
        static let maxAttack = 48
        static let maxRelease = 52
        static let crest = 56
        static let adapt = 60
        static let noClip = 64
    }

    enum MultibandCompressor {
        static let size = 368
        static let enable = 0
        static let bandCount = 4
        static let crossoverFrequencies = 8
        static let crossoverFrequenciesLen = 5
        static let bands = 28
        static let bandsLen = 5
    }

    enum DynamicEqBand {
        static let size = 28
        static let frequency = 0
        static let q = 4
        static let gain = 8
        static let threshold = 12
        static let attack = 16
        static let release = 20
        static let filterType = 24
    }

    enum DynamicEq {
        static let size = 288
        static let enable = 0
        static let bandCount = 4
        static let bands = 8
        static let bandsLen = 10
    }
}
