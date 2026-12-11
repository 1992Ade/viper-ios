// Port of viper/ViperParamsSerializer.kt (ViPER4Android).
// Serializes an EffectState to the byte layout of viper::ViPERParams.

import Foundation

enum ViperParamsSerializer {
    static func toByteArray(_ state: EffectState) -> [UInt8] {
        var buf = LEBuffer(size: ViperParamsLayout.size)
        write(&buf, 0, state)
        return buf.bytes
    }

    static func write(_ buf: inout LEBuffer, _ offset: Int, _ state: EffectState) {
        typealias L = ViperParamsLayout
        writeMasterLimiter(&buf, offset + L.masterLimiter, state.out)
        writePlaybackGainControl(&buf, offset + L.playbackGainControl, state.playbackGainControl)
        writeLufs(&buf, offset + L.lufs, state.lufs)
        writeFetCompressor(&buf, offset + L.fetCompressor, state.fetCompressor)
        writeBass(&buf, offset + L.bass, state.bass)
        writeBassMono(&buf, offset + L.bassMono, state.bassMono)
        writePsychoacousticBass(&buf, offset + L.psychoacousticBass, state.psychoacousticBass)
        writeSpectrumExtension(&buf, offset + L.spectrumExtension, state.spectrumExtension)
        writeEqualizer(&buf, offset + L.equalizer, state.eq)
        writeConvolver(&buf, offset + L.convolver, state.convolver)
        writeDdc(&buf, offset + L.ddc, state.ddc)
        writeFieldSurround(&buf, offset + L.fieldSurround, state.fieldSurround)
        writeDiffSurround(&buf, offset + L.diffSurround, state.diffSurround)
        writeStereoImager(&buf, offset + L.stereoImager, state.stereoImager)
        writeHeadphoneSurround(&buf, offset + L.headphoneSurround, state.headphoneSurround)
        writeReverb(&buf, offset + L.reverb, state.reverb)
        writeDynamicSystem(&buf, offset + L.dynamicSystem, state.dynamicSystem)
        writeClarity(&buf, offset + L.clarity, state.clarity)
        writeCure(&buf, offset + L.cure, state.cure)
        writeTubeSimulator(&buf, offset + L.tubeSimulator, state.tubeSimulator)
        writeAnalogX(&buf, offset + L.analogX, state.analogX)
        writeSpeakerCorrection(&buf, offset + L.speakerCorrection, state.speakerCorrection)
        writeMultibandCompressor(&buf, offset + L.multibandCompressor, state.multibandCompressor)
        writeDynamicEq(&buf, offset + L.dynamicEq, state.dynamicEq)
    }

    private static func writeMasterLimiter(_ b: inout LEBuffer, _ base: Int, _ s: OutputState) {
        typealias l = ViperParamsLayout.MasterLimiter
        b.putFloat(base + l.threshold, s.limiter)
        b.putFloat(base + l.outputVolume, s.volume)
        b.putFloat(base + l.channelPan, s.channelPan)
    }

    private static func writePlaybackGainControl(_ b: inout LEBuffer, _ base: Int, _ s: PlaybackGainControlState) {
        typealias l = ViperParamsLayout.PlaybackGainControl
        b.putBool(base + l.enable, s.enable)
        b.putFloat(base + l.strength, s.strength)
        b.putFloat(base + l.maxGain, s.maxGain)
        b.putFloat(base + l.outputThreshold, s.outputThreshold)
    }

    private static func writeLufs(_ b: inout LEBuffer, _ base: Int, _ s: LufsState) {
        typealias l = ViperParamsLayout.Lufs
        b.putBool(base + l.enable, s.enable)
        b.putFloat(base + l.target, s.target)
        b.putFloat(base + l.maxGain, s.maxGain)
        b.putInt(base + l.speed, s.speed)
    }

    private static func writeFetCompressor(_ b: inout LEBuffer, _ base: Int, _ s: FetCompressorState) {
        typealias l = ViperParamsLayout.FetCompressor
        b.putBool(base + l.enable, s.enable)
        b.putFloat(base + l.threshold, s.threshold)
        b.putFloat(base + l.ratio, s.ratio)
        b.putFloat(base + l.knee, s.knee)
        b.putBool(base + l.kneeAuto, s.kneeAuto)
        b.putFloat(base + l.gain, s.gain)
        b.putBool(base + l.gainAuto, s.gainAuto)
        b.putFloat(base + l.attack, s.attack)
        b.putBool(base + l.attackAuto, s.attackAuto)
        b.putFloat(base + l.release, s.release)
        b.putBool(base + l.releaseAuto, s.releaseAuto)
        b.putFloat(base + l.kneeMulti, s.kneeMulti)
        b.putFloat(base + l.maxAttack, s.maxAttack)
        b.putFloat(base + l.maxRelease, s.maxRelease)
        b.putFloat(base + l.crest, s.crest)
        b.putFloat(base + l.adapt, s.adapt)
        b.putBool(base + l.noClip, s.noClip)
    }

    private static func writeBass(_ b: inout LEBuffer, _ base: Int, _ s: BassState) {
        typealias l = ViperParamsLayout.Bass
        b.putBool(base + l.enable, s.enable)
        b.putInt(base + l.mode, s.mode)
        b.putInt(base + l.frequency, s.frequency)
        b.putFloat(base + l.gain, s.gain)
        b.putBool(base + l.antiPop, s.antiPop)
    }

    private static func writeBassMono(_ b: inout LEBuffer, _ base: Int, _ s: BassMonoState) {
        typealias l = ViperParamsLayout.BassMono
        b.putBool(base + l.enable, s.enable)
        b.putInt(base + l.mode, s.mode)
        b.putInt(base + l.frequency, s.frequency)
        b.putFloat(base + l.gain, s.gain)
        b.putBool(base + l.antiPop, s.antiPop)
    }

    private static func writePsychoacousticBass(_ b: inout LEBuffer, _ base: Int, _ s: PsychoacousticBassState) {
        typealias l = ViperParamsLayout.PsychoacousticBass
        b.putBool(base + l.enable, s.enable)
        b.putInt(base + l.cutoff, s.cutoff)
        b.putFloat(base + l.intensity, s.intensity)
        b.putInt(base + l.harmonicOrder, s.harmonicOrder)
        b.putFloat(base + l.originalLevel, s.originalLevel)
    }

    private static func writeSpectrumExtension(_ b: inout LEBuffer, _ base: Int, _ s: SpectrumExtensionState) {
        typealias l = ViperParamsLayout.SpectrumExtension
        b.putBool(base + l.enable, s.enable)
        b.putInt(base + l.strength, s.strength)
        b.putFloat(base + l.exciter, s.exciter)
    }

    private static func writeEqualizer(_ b: inout LEBuffer, _ base: Int, _ s: EqState) {
        typealias l = ViperParamsLayout.Equalizer
        b.putBool(base + l.enable, s.enable)
        b.putInt(base + l.bandCount, s.bandCount)
        for (index, bandDb) in s.bands.enumerated() where index < l.bandLevelsLen {
            b.putFloat(base + l.bandLevels + index * 4, Float(bandDb))
        }
    }

    private static func writeConvolver(_ b: inout LEBuffer, _ base: Int, _ s: ConvolverState) {
        typealias l = ViperParamsLayout.Convolver
        b.putBool(base + l.enable, s.enable)
        b.putFloat(base + l.crossChannel, s.crossChannel)
    }

    private static func writeDdc(_ b: inout LEBuffer, _ base: Int, _ s: DdcState) {
        b.putBool(base + ViperParamsLayout.Ddc.enable, s.enable)
    }

    private static func writeFieldSurround(_ b: inout LEBuffer, _ base: Int, _ s: FieldSurroundState) {
        typealias l = ViperParamsLayout.FieldSurround
        b.putBool(base + l.enable, s.enable)
        b.putFloat(base + l.widening, s.widening)
        b.putFloat(base + l.midImage, s.midImage)
        b.putShort(base + l.depth, s.depth)
    }

    private static func writeDiffSurround(_ b: inout LEBuffer, _ base: Int, _ s: DiffSurroundState) {
        typealias l = ViperParamsLayout.DiffSurround
        b.putBool(base + l.enable, s.enable)
        b.putFloat(base + l.delay, s.delay)
        b.putBool(base + l.reverse, s.reverse)
        b.putFloat(base + l.wetDryMix, s.wetDryMix)
        b.putFloat(base + l.lpCutoff, Float(s.lpCutoff))
    }

    private static func writeStereoImager(_ b: inout LEBuffer, _ base: Int, _ s: StereoImagerState) {
        typealias l = ViperParamsLayout.StereoImager
        b.putBool(base + l.enable, s.enable)
        b.putFloat(base + l.lowWidth, s.lowWidth)
        b.putFloat(base + l.midWidth, s.midWidth)
        b.putFloat(base + l.highWidth, s.highWidth)
        b.putFloat(base + l.lowCrossover, Float(s.lowCrossover))
        b.putFloat(base + l.highCrossover, Float(s.highCrossover))
    }

    private static func writeHeadphoneSurround(_ b: inout LEBuffer, _ base: Int, _ s: HeadphoneSurroundState) {
        typealias l = ViperParamsLayout.HeadphoneSurround
        b.putBool(base + l.enable, s.enable)
        b.putInt(base + l.quality, s.quality)
    }

    private static func writeReverb(_ b: inout LEBuffer, _ base: Int, _ s: ReverbState) {
        typealias l = ViperParamsLayout.Reverb
        b.putBool(base + l.enable, s.enable)
        b.putFloat(base + l.roomSize, s.roomSize)
        b.putFloat(base + l.width, s.width)
        b.putFloat(base + l.damp, s.damp)
        b.putFloat(base + l.wet, s.wet)
        b.putFloat(base + l.dry, s.dry)
    }

    private static func writeDynamicSystem(_ b: inout LEBuffer, _ base: Int, _ s: DynamicSystemState) {
        typealias l = ViperParamsLayout.DynamicSystem
        b.putBool(base + l.enable, s.enable)
        b.putInt(base + l.xCoeffLow, s.xLow)
        b.putInt(base + l.xCoeffHigh, s.xHigh)
        b.putInt(base + l.yCoeffLow, s.yLow)
        b.putInt(base + l.yCoeffHigh, s.yHigh)
        b.putFloat(base + l.sideGainLow, s.sideGainLow)
        b.putFloat(base + l.sideGainHigh, s.sideGainHigh)
        b.putFloat(base + l.strength, s.strength)
    }

    private static func writeClarity(_ b: inout LEBuffer, _ base: Int, _ s: ClarityState) {
        typealias l = ViperParamsLayout.Clarity
        b.putBool(base + l.enable, s.enable)
        b.putInt(base + l.mode, s.mode)
        b.putFloat(base + l.gain, s.gain)
    }

    private static func writeCure(_ b: inout LEBuffer, _ base: Int, _ s: CureState) {
        typealias l = ViperParamsLayout.Cure
        b.putBool(base + l.enable, s.enable)
        b.putInt(base + l.crossfeedPreset, s.crossfeedPreset)
    }

    private static func writeTubeSimulator(_ b: inout LEBuffer, _ base: Int, _ s: TubeSimulatorState) {
        typealias l = ViperParamsLayout.TubeSimulator
        b.putBool(base + l.enable, s.enable)
        b.putInt(base + l.model, s.model)
        b.putFloat(base + l.drive, s.drive)
        b.putFloat(base + l.mix, s.mix)
    }

    private static func writeAnalogX(_ b: inout LEBuffer, _ base: Int, _ s: AnalogXState) {
        typealias l = ViperParamsLayout.AnalogX
        b.putBool(base + l.enable, s.enable)
        b.putInt(base + l.mode, s.mode)
    }

    private static func writeSpeakerCorrection(_ b: inout LEBuffer, _ base: Int, _ s: SpeakerCorrectionState) {
        b.putBool(base + ViperParamsLayout.SpeakerCorrection.enable, s.enable)
    }

    private static func writeMultibandCompressor(_ b: inout LEBuffer, _ base: Int, _ s: MultibandCompressorState) {
        typealias l = ViperParamsLayout.MultibandCompressor
        typealias lb = ViperParamsLayout.MultibandCompressorBand
        b.putBool(base + l.enable, s.enable)

        let bandCount = min(s.bandEnables.count, l.bandsLen)
        b.putInt(base + l.bandCount, bandCount)

        for (i, v) in s.crossovers.enumerated() where i < l.crossoverFrequenciesLen {
            b.putFloat(base + l.crossoverFrequencies + i * 4, Float(v))
        }

        for i in 0..<bandCount {
            let bb = base + l.bands + i * lb.size
            b.putBool(bb + lb.enable, s.bandEnables.orFalse(i))
            b.putFloat(bb + lb.threshold, s.thresholds.orZero(i))
            b.putFloat(bb + lb.ratio, s.ratios.orZero(i))
            b.putFloat(bb + lb.knee, s.knees.orZero(i))
            b.putBool(bb + lb.kneeAuto, s.kneeAutos.orFalse(i))
            b.putFloat(bb + lb.gain, s.gains.orZero(i))
            b.putBool(bb + lb.gainAuto, s.gainAutos.orFalse(i))
            b.putFloat(bb + lb.attack, s.attacks.orZero(i))
            b.putBool(bb + lb.attackAuto, s.attackAutos.orFalse(i))
            b.putFloat(bb + lb.release, s.releases.orZero(i))
            b.putBool(bb + lb.releaseAuto, s.releaseAutos.orFalse(i))
            b.putFloat(bb + lb.kneeMulti, s.kneeMultis.orZero(i))
            b.putFloat(bb + lb.maxAttack, s.maxAttacks.orZero(i))
            b.putFloat(bb + lb.maxRelease, s.maxReleases.orZero(i))
            b.putFloat(bb + lb.crest, s.crests.orZero(i))
            b.putFloat(bb + lb.adapt, s.adapts.orZero(i))
            b.putBool(bb + lb.noClip, s.noClips.orFalse(i))
        }
    }

    private static func writeDynamicEq(_ b: inout LEBuffer, _ base: Int, _ s: DynamicEqState) {
        typealias l = ViperParamsLayout.DynamicEq
        typealias lb = ViperParamsLayout.DynamicEqBand
        b.putBool(base + l.enable, s.enable)

        let bandCount = min(s.bandCount, l.bandsLen)
        b.putInt(base + l.bandCount, bandCount)

        for i in 0..<max(bandCount, 0) {
            let bb = base + l.bands + i * lb.size
            b.putFloat(bb + lb.frequency, Float(s.freqs.orZero(i)))
            b.putFloat(bb + lb.q, s.qs.orZero(i))
            b.putFloat(bb + lb.gain, s.gains.orZero(i))
            b.putFloat(bb + lb.threshold, s.thresholds.orZero(i))
            b.putFloat(bb + lb.attack, s.attacks.orZero(i))
            b.putFloat(bb + lb.release, s.releases.orZero(i))
            b.putInt(bb + lb.filterType, s.filterTypes.orZero(i))
        }
    }
}

/// Fixed-size little-endian buffer (stand-in for java.nio.ByteBuffer).
struct LEBuffer {
    private(set) var bytes: [UInt8]

    init(size: Int) { bytes = [UInt8](repeating: 0, count: size) }

    private mutating func put<T: FixedWidthInteger>(_ off: Int, _ value: T) {
        withUnsafeBytes(of: value.littleEndian) { raw in
            for (i, byte) in raw.enumerated() { bytes[off + i] = byte }
        }
    }

    mutating func putBool(_ off: Int, _ v: Bool) { bytes[off] = v ? 1 : 0 }
    mutating func putInt(_ off: Int, _ v: Int) { put(off, Int32(truncatingIfNeeded: v)) }
    mutating func putShort(_ off: Int, _ v: Int) { put(off, Int16(truncatingIfNeeded: v)) }
    mutating func putFloat(_ off: Int, _ v: Float) { put(off, v.bitPattern) }
}

extension Array where Element == Int {
    func orZero(_ i: Int) -> Int { indices.contains(i) ? self[i] : 0 }
}

extension Array where Element == Float {
    func orZero(_ i: Int) -> Float { indices.contains(i) ? self[i] : 0 }
}

extension Array where Element == Bool {
    func orFalse(_ i: Int) -> Bool { indices.contains(i) ? self[i] : false }
}
