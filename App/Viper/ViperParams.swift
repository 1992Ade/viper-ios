// Port of viper/ViperParams.kt (ViPER4Android).

enum ViperParams {
    static let paramGetEnabled: Int = 1
    static let paramGetConfigure: Int = 2
    static let paramGetProcessedFrames: Int = 3
    static let paramGetSamplingRate: Int = 4
    static let paramGetConvolutionKernelId: Int = 5
    static let paramGetDriverVersionCode: Int = 6
    static let paramGetDriverVersionName: Int = 7
    static let paramGetArchitecture: Int = 8

    static let paramResetAllEffects: Int = 0x10101
    static let paramSetFullParams: Int = 0x10102

    static let paramMasterLimiterThreshold: Int = 0x10110
    static let paramMasterLimiterOutputVolume: Int = 0x10111
    static let paramMasterLimiterChannelPan: Int = 0x10112

    static let paramPlaybackGainControlEnable: Int = 0x10120
    static let paramPlaybackGainControlStrength: Int = 0x10121
    static let paramPlaybackGainControlMaxGain: Int = 0x10122
    static let paramPlaybackGainControlOutputThreshold: Int = 0x10123

    static let paramLufsEnable: Int = 0x10130
    static let paramLufsTarget: Int = 0x10131
    static let paramLufsMaxGain: Int = 0x10132
    static let paramLufsSpeed: Int = 0x10133

    static let paramFetCompressorEnable: Int = 0x10140
    static let paramFetCompressorThreshold: Int = 0x10141
    static let paramFetCompressorRatio: Int = 0x10142
    static let paramFetCompressorKnee: Int = 0x10143
    static let paramFetCompressorKneeAuto: Int = 0x10144
    static let paramFetCompressorGain: Int = 0x10145
    static let paramFetCompressorGainAuto: Int = 0x10146
    static let paramFetCompressorAttack: Int = 0x10147
    static let paramFetCompressorAttackAuto: Int = 0x10148
    static let paramFetCompressorRelease: Int = 0x10149
    static let paramFetCompressorReleaseAuto: Int = 0x1014A
    static let paramFetCompressorKneeMulti: Int = 0x1014B
    static let paramFetCompressorMaxAttack: Int = 0x1014C
    static let paramFetCompressorMaxRelease: Int = 0x1014D
    static let paramFetCompressorCrest: Int = 0x1014E
    static let paramFetCompressorAdapt: Int = 0x1014F
    static let paramFetCompressorNoClip: Int = 0x10150

    static let paramBassEnable: Int = 0x10160
    static let paramBassMode: Int = 0x10161
    static let paramBassFrequency: Int = 0x10162
    static let paramBassGain: Int = 0x10163
    static let paramBassAntiPop: Int = 0x10164

    static let paramBassMonoEnable: Int = 0x10170
    static let paramBassMonoMode: Int = 0x10171
    static let paramBassMonoFrequency: Int = 0x10172
    static let paramBassMonoGain: Int = 0x10173
    static let paramBassMonoAntiPop: Int = 0x10174

    static let paramPsychoacousticBassEnable: Int = 0x10180
    static let paramPsychoacousticBassCutoff: Int = 0x10181
    static let paramPsychoacousticBassIntensity: Int = 0x10182
    static let paramPsychoacousticBassHarmonicOrder: Int = 0x10183
    static let paramPsychoacousticBassOriginalLevel: Int = 0x10184

    static let paramSpectrumExtensionEnable: Int = 0x10190
    static let paramSpectrumExtensionStrength: Int = 0x10191
    static let paramSpectrumExtensionExciter: Int = 0x10192

    static let paramEqualizerEnable: Int = 0x101A0
    static let paramEqualizerBandLevel: Int = 0x101A1
    static let paramEqualizerBandCount: Int = 0x101A2
    static let paramEqualizerBandLevels: Int = 0x101A3
    static let paramConvolverEnable: Int = 0x101B0
    static let paramConvolverSetKernel: Int = 0x101B1
    static let paramConvolverPrepareBuffer: Int = 0x101B2
    static let paramConvolverSetBuffer: Int = 0x101B3
    static let paramConvolverCommitBuffer: Int = 0x101B4
    static let paramConvolverCrossChannel: Int = 0x101B5

    static let paramDdcEnable: Int = 0x101C0
    static let paramDdcCoefficients: Int = 0x101C1

    static let paramFieldSurroundEnable: Int = 0x101D0
    static let paramFieldSurroundWidening: Int = 0x101D1
    static let paramFieldSurroundMidImage: Int = 0x101D2
    static let paramFieldSurroundDepth: Int = 0x101D3

    static let paramDiffSurroundEnable: Int = 0x101E0
    static let paramDiffSurroundDelay: Int = 0x101E1
    static let paramDiffSurroundReverse: Int = 0x101E2
    static let paramDiffSurroundWetDryMix: Int = 0x101E3
    static let paramDiffSurroundLpCutoff: Int = 0x101E4

    static let paramStereoImagerEnable: Int = 0x101F0
    static let paramStereoImagerLowWidth: Int = 0x101F1
    static let paramStereoImagerMidWidth: Int = 0x101F2
    static let paramStereoImagerHighWidth: Int = 0x101F3
    static let paramStereoImagerLowCrossover: Int = 0x101F4
    static let paramStereoImagerHighCrossover: Int = 0x101F5

    static let paramHeadphoneSurroundEnable: Int = 0x10200
    static let paramHeadphoneSurroundQuality: Int = 0x10201

    static let paramReverbEnable: Int = 0x10210
    static let paramReverbRoomSize: Int = 0x10211
    static let paramReverbWidth: Int = 0x10212
    static let paramReverbDamp: Int = 0x10213
    static let paramReverbWet: Int = 0x10214
    static let paramReverbDry: Int = 0x10215

    static let paramDynamicSystemEnable: Int = 0x10220
    static let paramDynamicSystemXLow: Int = 0x10221
    static let paramDynamicSystemXHigh: Int = 0x10222
    static let paramDynamicSystemYLow: Int = 0x10223
    static let paramDynamicSystemYHigh: Int = 0x10224
    static let paramDynamicSystemSideGainLow: Int = 0x10225
    static let paramDynamicSystemSideGainHigh: Int = 0x10226
    static let paramDynamicSystemStrength: Int = 0x10227

    static let paramClarityEnable: Int = 0x10230
    static let paramClarityMode: Int = 0x10231
    static let paramClarityGain: Int = 0x10232
    static let paramCureEnable: Int = 0x10240
    static let paramCureCrossfeedPreset: Int = 0x10241

    static let paramTubeSimulatorEnable: Int = 0x10250
    static let paramTubeSimulatorModel: Int = 0x10251
    static let paramTubeSimulatorDrive: Int = 0x10252
    static let paramTubeSimulatorMix: Int = 0x10253

    static let paramAnalogXEnable: Int = 0x10260
    static let paramAnalogXMode: Int = 0x10261

    static let paramSpeakerCorrectionEnable: Int = 0x10270

    static let paramMultibandCompressorEnable: Int = 0x10280
    static let paramMultibandCompressorBandCount: Int = 0x10281
    static let paramMultibandCompressorCrossoverFrequency: Int = 0x10282
    static let paramMultibandCompressorBandThreshold: Int = 0x10283
    static let paramMultibandCompressorBandRatio: Int = 0x10284
    static let paramMultibandCompressorBandKnee: Int = 0x10285
    static let paramMultibandCompressorBandKneeAuto: Int = 0x10286
    static let paramMultibandCompressorBandGain: Int = 0x10287
    static let paramMultibandCompressorBandGainAuto: Int = 0x10288
    static let paramMultibandCompressorBandAttack: Int = 0x10289
    static let paramMultibandCompressorBandAttackAuto: Int = 0x1028A
    static let paramMultibandCompressorBandRelease: Int = 0x1028B
    static let paramMultibandCompressorBandReleaseAuto: Int = 0x1028C
    static let paramMultibandCompressorBandKneeMulti: Int = 0x1028D
    static let paramMultibandCompressorBandMaxAttack: Int = 0x1028E
    static let paramMultibandCompressorBandMaxRelease: Int = 0x1028F
    static let paramMultibandCompressorBandCrest: Int = 0x10290
    static let paramMultibandCompressorBandAdapt: Int = 0x10291
    static let paramMultibandCompressorBandNoClip: Int = 0x10292
    static let paramMultibandCompressorBandEnable: Int = 0x10293

    static let paramDynamicEqEnable: Int = 0x102A0
    static let paramDynamicEqBandCount: Int = 0x102A1
    static let paramDynamicEqBandFrequency: Int = 0x102A2
    static let paramDynamicEqBandQ: Int = 0x102A3
    static let paramDynamicEqBandGain: Int = 0x102A4
    static let paramDynamicEqBandThreshold: Int = 0x102A5
    static let paramDynamicEqBandAttack: Int = 0x102A6
    static let paramDynamicEqBandRelease: Int = 0x102A7
    static let paramDynamicEqBandFilterType: Int = 0x102A8
}
