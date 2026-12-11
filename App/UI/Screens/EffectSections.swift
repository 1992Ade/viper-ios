// Port of ui/screens/main/EffectSections.kt (ViPER4Android), part 1:
// EffectSection card, Master limiter, Playback gain control, LUFS targeting,
// FET compressor, Multiband compressor, DDC.
// Material icons are mapped to the closest SF Symbols.

import SwiftUI

private let effectHorizontalPadding = UiDimens.standard

func scaleToDb(_ scale: Double) -> Double { 20.0 * log10(scale) }
func scaleToDb(_ scale: Float) -> Double { 20.0 * log10(Double(scale)) }
func dbToScale(_ db: Double) -> Float { Float(pow(10.0, db / 20.0)) }

// MARK: - EffectSection

struct EffectSection<Content: View>: View {
    let title: String
    let enabled: Bool
    let onEnabledChange: (Bool) -> Void
    let descriptionRes: String
    var icon: String?
    var hasEnableSwitch = true
    var toggleOnly = false
    @ViewBuilder let content: () -> Content

    @State private var expanded: Bool
    @EnvironmentObject private var dialogs: DialogHost

    init(title: String, enabled: Bool, onEnabledChange: @escaping (Bool) -> Void, descriptionRes: String,
         icon: String? = nil, hasEnableSwitch: Bool = true, toggleOnly: Bool = false,
         initiallyExpanded: Bool = false, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.enabled = enabled
        self.onEnabledChange = onEnabledChange
        self.descriptionRes = descriptionRes
        self.icon = icon
        self.hasEnableSwitch = hasEnableSwitch
        self.toggleOnly = toggleOnly
        self.content = content
        _expanded = State(initialValue: initiallyExpanded)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 17))
                        .foregroundColor(VColor.onSurfaceVariant)
                        .frame(width: UiDimens.iconMedium, height: UiDimens.iconMedium)
                    Spacer().frame(width: UiDimens.large)
                }
                Text(title)
                    .font(VFont.titleSmall)
                    .foregroundColor(VColor.onSurface)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if hasEnableSwitch {
                    M3Switch(checked: enabled, onCheckedChange: onEnabledChange)
                } else {
                    Spacer().frame(height: UiDimens.switchSlotHeight)
                }
            }
            .padding(.horizontal, effectHorizontalPadding)
            .padding(.vertical, UiDimens.large)
            .contentShape(Rectangle())
            .onTapGesture {
                if !toggleOnly { withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() } }
            }
            .onLongPressGesture {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                showHelp()
            }

            if !toggleOnly && expanded {
                VStack(alignment: .leading, spacing: 0) { content() }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, effectHorizontalPadding)
                    .padding(.bottom, effectHorizontalPadding)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(RoundedRectangle(cornerRadius: 12).fill(VColor.surfaceContainerLow))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, effectHorizontalPadding)
        .padding(.vertical, UiDimens.xSmall)
    }

    private func showHelp() {
        var id: UUID?
        let close = { if let id = id { dialogs.dismiss(id) } }
        id = dialogs.present {
            HelpDialog(title: title, text: L(descriptionRes), onClose: close)
        }
    }
}

/// AlertDialog(title, scrollable RichText, OK)
struct HelpDialog: View {
    let title: String
    let text: String
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title).font(VFont.titleLarge).foregroundColor(VColor.onSurface)
            ScrollView {
                RichText(text: text)
                    .font(VFont.bodyMedium)
                    .foregroundColor(VColor.onSurfaceVariant)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: UIScreen.main.bounds.height / 2)
            HStack {
                Spacer()
                M3Button(title: L("android_ok"), kind: .text, action: onClose)
            }
        }
        .padding(UiDimens.iconLarge)
        .frame(maxWidth: UIScreen.main.bounds.width * 0.9)
        .background(RoundedRectangle(cornerRadius: UiDimens.dialogCornerRadius).fill(VColor.surfaceContainerHigh))
    }
}

/// PrimaryTabRow + Tab(text)
struct M3TabRow: View {
    let titles: [String]
    @Binding var selected: Int
    var scrollable = false

    var body: some View {
        let row = HStack(spacing: 0) {
            ForEach(Array(titles.enumerated()), id: \.offset) { index, title in
                Button { selected = index } label: {
                    VStack(spacing: 0) {
                        Text(title)
                            .font(VFont.titleSmall)
                            .foregroundColor(selected == index ? VColor.primary : VColor.onSurfaceVariant)
                            .lineLimit(1)
                            .padding(.horizontal, scrollable ? 16 : 4)
                            .frame(height: 46)
                        Rectangle()
                            .fill(selected == index ? VColor.primary : Color.clear)
                            .frame(height: 3)
                            .cornerRadius(1.5)
                            .padding(.horizontal, 8)
                    }
                    .frame(maxWidth: scrollable ? nil : .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        VStack(spacing: 0) {
            if scrollable {
                ScrollView(.horizontal, showsIndicators: false) { row }
            } else {
                row
            }
            Rectangle().fill(VColor.surfaceVariant).frame(height: 1)
        }
    }
}

// MARK: - Shared compressor controls (FET + multiband band)

/// The control list shared by FetCompressorSection and MultibandCompressorSection.
/// Raw values are passed in; callbacks receive raw values.
struct CompressorControls: View {
    let threshold: Float
    let ratio: Float
    let kneeAuto: Bool
    let knee: Float
    let kneeMulti: Float
    let gainAuto: Bool
    let gain: Float
    let attackAuto: Bool
    let attack: Float
    let maxAttack: Float
    let releaseAuto: Bool
    let release: Float
    let maxRelease: Float
    let crest: Float
    let adapt: Float
    let noClip: Bool

    let onThreshold: (Float) -> Void
    let onRatio: (Float) -> Void
    let onKneeAuto: (Bool) -> Void
    let onKnee: (Float) -> Void
    let onKneeMulti: (Float) -> Void
    let onGainAuto: (Bool) -> Void
    let onGain: (Float) -> Void
    let onAttackAuto: (Bool) -> Void
    let onAttack: (Float) -> Void
    let onMaxAttack: (Float) -> Void
    let onReleaseAuto: (Bool) -> Void
    let onRelease: (Float) -> Void
    let onMaxRelease: (Float) -> Void
    let onCrest: (Float) -> Void
    let onAdapt: (Float) -> Void
    let onNoClip: (Bool) -> Void

    var body: some View {
        let thresholdDb = compressorRawToDb(threshold)
        let ratioDisplay = compressorRawToRatio(ratio)
        let kneeDb = compressorRawToDb(knee)
        let gainDb = compressorRawToDb(gain)
        let attackMs = compressorSecondsToMs(attack)
        let maxAttackMs = compressorSecondsToMs(maxAttack)
        let releaseMs = compressorSecondsToMs(release)
        let maxReleaseMs = compressorSecondsToMs(maxRelease)
        let crestMs = compressorSecondsToMs(crest)

        Group {
            LabeledSlider(
                label: L("label_threshold"), value: thresholdDb,
                onValueChange: { onThreshold(compressorDbToRaw($0)) }, valueRange: -48...0,
                valueLabel: "\(roundToInt(thresholdDb)) dB",
                edit: SliderEdit(displayValue: Double(thresholdDb), displayRange: -48.0...0.0, decimals: 0, unit: "dB") {
                    onThreshold(compressorDbToRaw(Float($0).coerceIn(-48, 0)))
                }
            )
            LabeledSlider(
                label: L("label_fet_ratio"), value: ratioDisplay,
                onValueChange: { onRatio(compressorRatioToRaw($0)) }, valueRange: 0...2,
                valueLabel: fmt("%.1f", Double(ratioDisplay)),
                edit: SliderEdit(displayValue: Double(ratioDisplay), displayRange: 0.0...2.0, decimals: 1) {
                    onRatio(compressorRatioToRaw(Float($0).coerceIn(0, 2)))
                }
            )
            LabeledSwitch(label: L("label_fet_auto_knee"), checked: kneeAuto, onCheckedChange: onKneeAuto)
            LabeledSlider(
                label: L("label_fet_knee"), value: kneeDb,
                onValueChange: { onKnee(compressorDbToRaw($0)) }, valueRange: 0...12, enabled: !kneeAuto,
                valueLabel: "\(roundToInt(kneeDb)) dB",
                edit: SliderEdit(displayValue: Double(kneeDb), displayRange: 0.0...12.0, decimals: 0, unit: "dB") {
                    onKnee(compressorDbToRaw(Float($0).coerceIn(0, 12)))
                }
            )
            LabeledSlider(
                label: L("label_fet_knee_multi"), value: kneeMulti, onValueChange: onKneeMulti, valueRange: 0...4,
                valueLabel: fmt("%.1fx", Double(kneeMulti)),
                edit: SliderEdit(displayValue: Double(kneeMulti), displayRange: 0.0...4.0, decimals: 1, unit: "x") {
                    onKneeMulti(Float($0).coerceIn(0, 4))
                }
            )
            LabeledSwitch(label: L("label_fet_auto_gain"), checked: gainAuto, onCheckedChange: onGainAuto)
            LabeledSlider(
                label: L("label_gain"), value: gainDb,
                onValueChange: { onGain(compressorDbToRaw($0)) }, valueRange: 0...24, enabled: !gainAuto,
                valueLabel: "\(roundToInt(gainDb)) dB",
                edit: SliderEdit(displayValue: Double(gainDb), displayRange: 0.0...24.0, decimals: 0, unit: "dB") {
                    onGain(compressorDbToRaw(Float($0).coerceIn(0, 24)))
                }
            )
        }
        Group {
            LabeledSwitch(label: L("label_fet_auto_attack"), checked: attackAuto, onCheckedChange: onAttackAuto)
            LabeledSlider(
                label: L("label_attack"), value: attackMs.coerceIn(1, 100),
                onValueChange: { onAttack(compressorMsToSeconds($0)) }, valueRange: 1...100, enabled: !attackAuto,
                valueLabel: "\(roundToInt(attackMs)) ms",
                edit: SliderEdit(displayValue: Double(attackMs), displayRange: 1.0...100.0, decimals: 0, unit: "ms") {
                    onAttack(compressorMsToSeconds(Float($0).coerceIn(1, 100)))
                }
            )
            LabeledSlider(
                label: L("label_fet_max_attack"), value: maxAttackMs.coerceIn(1, 100),
                onValueChange: { onMaxAttack(compressorMsToSeconds($0)) }, valueRange: 1...100,
                valueLabel: "\(roundToInt(maxAttackMs)) ms",
                edit: SliderEdit(displayValue: Double(maxAttackMs), displayRange: 1.0...100.0, decimals: 0, unit: "ms") {
                    onMaxAttack(compressorMsToSeconds(Float($0).coerceIn(1, 100)))
                }
            )
            LabeledSwitch(label: L("label_fet_auto_release"), checked: releaseAuto, onCheckedChange: onReleaseAuto)
            LabeledSlider(
                label: L("label_release"), value: releaseMs.coerceIn(5, 500),
                onValueChange: { onRelease(compressorMsToSeconds($0)) }, valueRange: 5...500, enabled: !releaseAuto,
                valueLabel: "\(roundToInt(releaseMs)) ms",
                edit: SliderEdit(displayValue: Double(releaseMs), displayRange: 5.0...500.0, decimals: 0, unit: "ms") {
                    onRelease(compressorMsToSeconds(Float($0).coerceIn(5, 500)))
                }
            )
            LabeledSlider(
                label: L("label_fet_max_release"), value: maxReleaseMs.coerceIn(5, 500),
                onValueChange: { onMaxRelease(compressorMsToSeconds($0)) }, valueRange: 5...500,
                valueLabel: "\(roundToInt(maxReleaseMs)) ms",
                edit: SliderEdit(displayValue: Double(maxReleaseMs), displayRange: 5.0...500.0, decimals: 0, unit: "ms") {
                    onMaxRelease(compressorMsToSeconds(Float($0).coerceIn(5, 500)))
                }
            )
            LabeledSlider(
                label: L("label_fet_crest"), value: crestMs.coerceIn(5, 300),
                onValueChange: { onCrest(compressorMsToSeconds($0)) }, valueRange: 5...300,
                valueLabel: "\(roundToInt(crestMs)) ms",
                edit: SliderEdit(displayValue: Double(crestMs), displayRange: 5.0...300.0, decimals: 0, unit: "ms") {
                    onCrest(compressorMsToSeconds(Float($0).coerceIn(5, 300)))
                }
            )
            LabeledSlider(
                label: L("label_fet_adapt"), value: adapt, onValueChange: onAdapt, valueRange: 1...16,
                valueLabel: fmt("%.1fs", Double(adapt)),
                edit: SliderEdit(displayValue: Double(adapt), displayRange: 1.0...16.0, decimals: 1, unit: "s") {
                    onAdapt(Float($0).coerceIn(1, 16))
                }
            )
            LabeledSwitch(label: L("label_fet_no_clip"), checked: noClip, onCheckedChange: onNoClip)
        }
    }
}

// MARK: - Master limiter

struct MasterLimiterRows: View {
    let state: EffectState
    @ObservedObject var viewModel: MainViewModel

    var body: some View {
        let outputVolume = state.out.volume
        let channelPan = state.out.channelPan
        let limiter = state.out.limiter
        let gainDb = outputVolume > 0 ? scaleToDb(outputVolume) : -99.9
        let limDb = limiter > 0 ? scaleToDb(limiter) : -99.9
        let left = roundToInt((1.0 - channelPan) * 50.0)
        let right = roundToInt((1.0 + channelPan) * 50.0)
        let e = Effects.masterLimiter

        EffectSection(
            title: L("section_master_limiter"), enabled: true, onEnabledChange: { _ in },
            descriptionRes: "effect_desc_master_limiter", icon: "slider.horizontal.3",
            hasEnableSwitch: false, initiallyExpanded: true
        ) {
            if !ViperPlatform.isStandalone {
                // iOS addition: headroom before ViPER (see README, "Pré-ampli").
                LabeledSlider(
                    label: L("label_pre_gain"), value: viewModel.preGainDb,
                    onValueChange: { viewModel.setPreGain(($0 * 2).rounded() / 2) }, valueRange: -12.0...0.0,
                    enabled: !viewModel.systemMode,
                    valueLabel: fmt("%.1f dB", Double(viewModel.preGainDb)),
                    edit: SliderEdit(displayValue: Double(viewModel.preGainDb), displayRange: -12.0...0.0, decimals: 1, unit: "dB") {
                        viewModel.setPreGain(Float($0).coerceIn(-12, 0))
                    }
                )
                Text(L(viewModel.systemMode ? "pre_gain_hint_system" : "pre_gain_hint"))
                    .font(VFont.bodySmall)
                    .foregroundColor(VColor.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, UiDimens.standard)
                    .padding(.bottom, UiDimens.small)
            }
            LabeledSlider(
                label: L("label_output_volume"), value: outputVolume,
                onValueChange: { viewModel.applyPref(e.outputVolume, $0) }, valueRange: 0.01...2.0,
                valueLabel: fmt("%.1f dB", gainDb),
                edit: SliderEdit(displayValue: gainDb, displayRange: scaleToDb(0.01)...scaleToDb(2.0), decimals: 1, unit: "dB") {
                    viewModel.applyPref(e.outputVolume, dbToScale($0).coerceIn(0.01, 2.0))
                }
            )
            LabeledSlider(
                label: L("label_output_pan"), value: channelPan,
                onValueChange: { viewModel.applyPref(e.channelPan, $0) }, valueRange: -1.0...1.0,
                valueLabel: "\(left):\(right)",
                edit: SliderEdit(displayValue: Double(channelPan), displayRange: -1.0...1.0, decimals: 2) {
                    viewModel.applyPref(e.channelPan, Float($0).coerceIn(-1.0, 1.0))
                }
            )
            LabeledSlider(
                label: L("label_output_limiter"), value: limiter,
                onValueChange: { viewModel.applyPref(e.threshold, $0) }, valueRange: 0.3...1.0,
                valueLabel: fmt("%.1f dB", limDb),
                edit: SliderEdit(displayValue: limDb, displayRange: scaleToDb(0.3)...scaleToDb(1.0), decimals: 1, unit: "dB") {
                    viewModel.applyPref(e.threshold, dbToScale($0).coerceIn(0.3, 1.0))
                }
            )
        }
    }
}

// MARK: - Playback gain control

struct PlaybackGainSection: View {
    let state: EffectState
    let viewModel: MainViewModel

    var body: some View {
        let vals = state.playbackGainControl
        let e = Effects.playbackGainControl
        let threshDb = vals.outputThreshold > 0 ? scaleToDb(vals.outputThreshold) : -99.9
        EffectSection(
            title: L("section_agc"), enabled: vals.enable, onEnabledChange: viewModel.setPlaybackGainControlEnabled,
            descriptionRes: "effect_desc_playback_gain_control", icon: "arrow.up.right"
        ) {
            LabeledSlider(
                label: L("label_strength"), value: vals.strength,
                onValueChange: { viewModel.applyPref(e.strength, $0) }, valueRange: 0.5...3.0,
                valueLabel: fmt("%.1fx", Double(vals.strength)),
                edit: SliderEdit(displayValue: Double(vals.strength), displayRange: 0.5...3.0, decimals: 1, unit: "x") {
                    viewModel.applyPref(e.strength, Float($0).coerceIn(0.5, 3.0))
                }
            )
            LabeledSlider(
                label: L("label_max_gain"), value: vals.maxGain,
                onValueChange: { viewModel.applyPref(e.maxGain, $0) }, valueRange: 1.0...10.0,
                valueLabel: fmt("%.1fx", Double(vals.maxGain)),
                edit: SliderEdit(displayValue: Double(vals.maxGain), displayRange: 1.0...10.0, decimals: 1, unit: "x") {
                    viewModel.applyPref(e.maxGain, Float($0).coerceIn(1.0, 10.0))
                }
            )
            LabeledSlider(
                label: L("label_agc_output_threshold"), value: vals.outputThreshold,
                onValueChange: { viewModel.applyPref(e.outputThreshold, $0) }, valueRange: 0.3...1.0,
                valueLabel: fmt("%.1f dB", threshDb),
                edit: SliderEdit(displayValue: threshDb, displayRange: scaleToDb(0.3)...scaleToDb(1.0), decimals: 1, unit: "dB") {
                    viewModel.applyPref(e.outputThreshold, dbToScale($0).coerceIn(0.3, 1.0))
                }
            )
        }
    }
}

// MARK: - LUFS targeting

struct LUFSTargetingSection: View {
    let state: EffectState
    let viewModel: MainViewModel

    var body: some View {
        let vals = state.lufs
        let e = Effects.lufs
        let speedNames = [L("label_lufs_speed_slow"), L("label_lufs_speed_medium"), L("label_lufs_speed_fast")]
        EffectSection(
            title: L("section_lufs_targeting"), enabled: vals.enable, onEnabledChange: viewModel.setLufsEnabled,
            descriptionRes: "effect_desc_lufs_targeting", icon: "scope"
        ) {
            LabeledSlider(
                label: L("label_lufs_target_lufs"), value: vals.target,
                onValueChange: { viewModel.applyPref(e.target, $0) }, valueRange: -24...(-8),
                valueLabel: fmt("%.1f LUFS", Double(vals.target)),
                edit: SliderEdit(displayValue: Double(vals.target), displayRange: -24.0...(-8.0), decimals: 1, unit: "LUFS") {
                    viewModel.applyPref(e.target, Float($0).coerceIn(-24, -8))
                }
            )
            LabeledSlider(
                label: L("label_max_gain"), value: vals.maxGain,
                onValueChange: { viewModel.applyPref(e.maxGain, $0) }, valueRange: 0...12,
                valueLabel: fmt("%.1f dB", Double(vals.maxGain)),
                edit: SliderEdit(displayValue: Double(vals.maxGain), displayRange: 0.0...12.0, decimals: 1, unit: "dB") {
                    viewModel.applyPref(e.maxGain, Float($0).coerceIn(0, 12))
                }
            )
            LabeledSlider(
                label: L("label_lufs_speed"), value: Float(vals.speed),
                onValueChange: { viewModel.applyPref(e.speed, roundToInt($0)) }, valueRange: 0...2, steps: 1,
                valueLabel: speedNames.indices.contains(vals.speed) ? speedNames[vals.speed] : speedNames[1]
            )
        }
    }
}

// MARK: - FET compressor

struct FetCompressorSection: View {
    let state: EffectState
    let viewModel: MainViewModel

    var body: some View {
        let v = state.fetCompressor
        let e = Effects.fetCompressor
        EffectSection(
            title: L("section_fet_compressor"), enabled: v.enable, onEnabledChange: viewModel.setFetCompressorEnabled,
            descriptionRes: "effect_desc_fet_compressor", icon: "arrow.down.right.and.arrow.up.left"
        ) {
            CompressorControls(
                threshold: v.threshold, ratio: v.ratio, kneeAuto: v.kneeAuto, knee: v.knee, kneeMulti: v.kneeMulti,
                gainAuto: v.gainAuto, gain: v.gain, attackAuto: v.attackAuto, attack: v.attack,
                maxAttack: v.maxAttack, releaseAuto: v.releaseAuto, release: v.release, maxRelease: v.maxRelease,
                crest: v.crest, adapt: v.adapt, noClip: v.noClip,
                onThreshold: { viewModel.applyPref(e.threshold, $0) },
                onRatio: { viewModel.applyPref(e.ratio, $0) },
                onKneeAuto: { viewModel.applyPref(e.kneeAuto, $0) },
                onKnee: { viewModel.applyPref(e.knee, $0) },
                onKneeMulti: { viewModel.applyPref(e.kneeMulti, $0) },
                onGainAuto: { viewModel.applyPref(e.gainAuto, $0) },
                onGain: { viewModel.applyPref(e.gain, $0) },
                onAttackAuto: { viewModel.applyPref(e.attackAuto, $0) },
                onAttack: { viewModel.applyPref(e.attack, $0) },
                onMaxAttack: { viewModel.applyPref(e.maxAttack, $0) },
                onReleaseAuto: { viewModel.applyPref(e.releaseAuto, $0) },
                onRelease: { viewModel.applyPref(e.release, $0) },
                onMaxRelease: { viewModel.applyPref(e.maxRelease, $0) },
                onCrest: { viewModel.applyPref(e.crest, $0) },
                onAdapt: { viewModel.applyPref(e.adapt, $0) },
                onNoClip: { viewModel.applyPref(e.noClip, $0) }
            )
        }
    }
}

// MARK: - Multiband compressor

struct MultibandCompressorSection: View {
    let state: EffectState
    let viewModel: MainViewModel

    @State private var selectedTab = 0

    private static let crossoverDefaults = [120, 500, 4000, 8000]
    private static let tabNames = ["Sub", "Low", "Mid", "Pres", "Air"]

    var body: some View {
        let v = state.multibandCompressor
        let m = Effects.multibandCompressor
        let b = selectedTab
        let defaults = Self.crossoverDefaults
        let crossovers = v.crossovers
        let g = BandGetter(band: b)
        let crossoverAt = { (i: Int, fallback: Int) -> Int in
            crossovers.indices.contains(i) ? crossovers[i] : (defaults.indices.contains(i) ? defaults[i] : fallback)
        }

        EffectSection(
            title: L("section_multiband_compressor"), enabled: v.enable,
            onEnabledChange: viewModel.setMultibandCompressorEnabled,
            descriptionRes: "effect_desc_multiband_compressor", icon: "rectangle.compress.vertical"
        ) {
            M3TabRow(titles: Self.tabNames, selected: $selectedTab)
            let lowFreq = b == 0 ? 20 : crossoverAt(b - 1, 20)
            let highFreq = b < 4 ? crossoverAt(b, 20000) : 20000
            Text("\(lowFreq) - \(b < 4 ? "\(highFreq)" : "20000+") Hz")
                .font(VFont.labelMedium)
                .foregroundColor(VColor.onSurfaceVariant)
                .padding(.top, UiDimens.medium)
                .padding(.bottom, UiDimens.xSmall)
            LabeledSwitch(
                label: L("label_band_enabled"), checked: g(v.bandEnables, true),
                onCheckedChange: { viewModel.applyBandPref(m.bandEnables, b, $0) }
            )
            if b < 4 {
                let hardMin = [30, 80, 300, 2000]
                let hardMax = [300, 2000, 8000, 16000]
                let neighborMin = b > 0 ? crossoverAt(b - 1, 20) + 50 : 30
                let neighborMax = b < 3 ? crossoverAt(b + 1, 20000) - 50 : 16000
                let minCrossover = max(hardMin[b], neighborMin)
                let maxCrossover = min(hardMax[b], neighborMax)
                let current = crossovers.indices.contains(b) ? crossovers[b] : defaults[b]
                LabeledSlider(
                    label: L("label_upper_crossover"),
                    value: Float(current).coerceIn(Float(minCrossover), Float(maxCrossover)),
                    onValueChange: { viewModel.applyBandPref(m.crossovers, b, roundToInt($0)) },
                    valueRange: Float(minCrossover)...Float(max(maxCrossover, minCrossover + 1)),
                    steps: max((maxCrossover - minCrossover) / 5, 1) - 1,
                    valueLabel: "\(current) Hz",
                    edit: SliderEdit(displayValue: Double(current),
                                     displayRange: Double(minCrossover)...Double(max(maxCrossover, minCrossover)),
                                     decimals: 0, unit: "Hz") {
                        viewModel.applyBandPref(m.crossovers, b, roundToInt($0).coerceIn(minCrossover, maxCrossover))
                    }
                )
            }
            CompressorControls(
                threshold: g(v.thresholds, compressorDbToRaw(-18)), ratio: g(v.ratios, compressorRatioToRaw(0.5)),
                kneeAuto: g(v.kneeAutos, true), knee: g(v.knees, 0), kneeMulti: g(v.kneeMultis, 0),
                gainAuto: g(v.gainAutos, true), gain: g(v.gains, 0),
                attackAuto: g(v.attackAutos, true), attack: g(v.attacks, compressorMsToSeconds(1)),
                maxAttack: g(v.maxAttacks, compressorMsToSeconds(44)),
                releaseAuto: g(v.releaseAutos, true), release: g(v.releases, compressorMsToSeconds(100)),
                maxRelease: g(v.maxReleases, compressorMsToSeconds(200)),
                crest: g(v.crests, compressorMsToSeconds(100)), adapt: g(v.adapts, compressorAdaptAmountToSeconds(0.5)),
                noClip: g(v.noClips, true),
                onThreshold: { viewModel.applyBandPref(m.thresholds, b, $0) },
                onRatio: { viewModel.applyBandPref(m.ratios, b, $0) },
                onKneeAuto: { viewModel.applyBandPref(m.kneeAutos, b, $0) },
                onKnee: { viewModel.applyBandPref(m.knees, b, $0) },
                onKneeMulti: { viewModel.applyBandPref(m.kneeMultis, b, $0) },
                onGainAuto: { viewModel.applyBandPref(m.gainAutos, b, $0) },
                onGain: { viewModel.applyBandPref(m.gains, b, $0) },
                onAttackAuto: { viewModel.applyBandPref(m.attackAutos, b, $0) },
                onAttack: { viewModel.applyBandPref(m.attacks, b, $0) },
                onMaxAttack: { viewModel.applyBandPref(m.maxAttacks, b, $0) },
                onReleaseAuto: { viewModel.applyBandPref(m.releaseAutos, b, $0) },
                onRelease: { viewModel.applyBandPref(m.releases, b, $0) },
                onMaxRelease: { viewModel.applyBandPref(m.maxReleases, b, $0) },
                onCrest: { viewModel.applyBandPref(m.crests, b, $0) },
                onAdapt: { viewModel.applyBandPref(m.adapts, b, $0) },
                onNoClip: { viewModel.applyBandPref(m.noClips, b, $0) }
            )
        }
    }
}

/// list.getOrElse(band) { default }
struct BandGetter {
    let band: Int
    func callAsFunction<T>(_ list: [T], _ def: T) -> T { list.indices.contains(band) ? list[band] : def }
}

// MARK: - DDC

struct DdcSection: View {
    let state: EffectState
    @ObservedObject var viewModel: MainViewModel

    var body: some View {
        let vals = state.ddc
        let noneLabel = L("label_none")
        let options = [noneLabel] + viewModel.vdcFileList
        EffectSection(
            title: L("section_ddc"), enabled: vals.enable, onEnabledChange: viewModel.setDdcEnabled,
            descriptionRes: "effect_desc_ddc", icon: "cable.connector"
        ) {
            LabeledDropdown(
                label: L("label_ddc_device"),
                selectedValue: vals.device.isEmpty ? noneLabel : vals.device,
                options: options,
                onOptionSelected: { _, value in viewModel.setDdcDevice(value == noneLabel ? "" : value) },
                onDeleteOption: { _, name in viewModel.deleteVdcFile(name) },
                isOptionDeletable: { _, name in name != noneLabel }
            )
        }
    }
}
