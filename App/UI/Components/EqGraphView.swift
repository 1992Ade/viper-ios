// Port of ui/components/EqGraphView.kt (ViPER4Android).

import SwiftUI

private let dbMin: Float = -12
private let dbMax: Float = 12
private let dbGridLines: [Float] = [-12, -6, 0, 6, 12]

struct EqCurveGraph: View {
    let bands: [Float]
    let onClick: () -> Void
    var height: CGFloat = UiDimens.eqGraphHeight
    var bandCount = 10

    var body: some View {
        let freqLabels = BuiltinPresets.eqGraphLabelsForCount(bandCount)
        // Path shapes + positioned labels instead of Canvas (iOS 15) so the
        // app keeps an iOS 14 deployment target.
        GeometryReader { geo in
            let size = geo.size
            let paddingLeft = UiDimens.chipHeight
            let paddingRight = UiDimens.standard
            let paddingTop = UiDimens.iconLarge
            let paddingBottom = UiDimens.chipHeight
            let graphWidth = size.width - paddingLeft - paddingRight
            let graphHeight = size.height - paddingTop - paddingBottom
            let gridY: (Float) -> CGFloat = { db in paddingTop + graphHeight * CGFloat(1 - (db - dbMin) / (dbMax - dbMin)) }
            let hasCurve = bands.count >= bandCount && bandCount > 1
            let points: [CGPoint] = hasCurve ? bands.prefix(bandCount).enumerated().map { i, db in
                CGPoint(x: paddingLeft + graphWidth * CGFloat(i) / CGFloat(bandCount - 1),
                        y: paddingTop + graphHeight * CGFloat(1 - (db.coerceIn(dbMin, dbMax) - dbMin) / (dbMax - dbMin)))
            } : []
            let labelStep: Int = {
                switch bandCount {
                case 31: return 5
                case 25: return 4
                case 15: return 2
                default: return 1
                }
            }()
            let showValues = bandCount <= 15
            let radius = bandCount > 15 ? UiDimens.tiny : UiDimens.mini

            ZStack(alignment: .topLeading) {
                Path { p in
                    for db in dbGridLines {
                        p.move(to: CGPoint(x: paddingLeft, y: gridY(db)))
                        p.addLine(to: CGPoint(x: size.width - paddingRight, y: gridY(db)))
                    }
                }
                .stroke(Color.white.opacity(25.0 / 255), lineWidth: 1)
                ForEach(dbGridLines, id: \.self) { db in
                    Text(db > 0 ? "+\(Int(db))" : (db == 0 ? "0" : "\(Int(db))"))
                        .font(.system(size: UiDimens.medium)).foregroundColor(Color.white.opacity(120.0 / 255))
                        .fixedSize()
                        .frame(width: 40, alignment: .trailing)
                        .position(x: paddingLeft - UiDimens.xSmall - 20, y: gridY(db))
                }
                if hasCurve {
                    let curve = buildSplinePath(points)
                    Path { p in
                        p.addPath(curve)
                        p.addLine(to: CGPoint(x: points.last!.x, y: paddingTop + graphHeight))
                        p.addLine(to: CGPoint(x: points.first!.x, y: paddingTop + graphHeight))
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(
                        gradient: Gradient(colors: [VColor.primary.opacity(0.35), .clear]),
                        startPoint: UnitPoint(x: 0, y: paddingTop / max(size.height, 1)),
                        endPoint: UnitPoint(x: 0, y: (paddingTop + graphHeight) / max(size.height, 1))
                    ))
                    curve.stroke(VColor.primary, lineWidth: UiDimens.tiny)
                    ForEach(0..<points.count, id: \.self) { i in
                        let pt = points[i]
                        Circle().fill(VColor.primary)
                            .frame(width: radius * 2, height: radius * 2)
                            .position(pt)
                        if i % labelStep == 0 {
                            Text(freqLabels.indices.contains(i) ? freqLabels[i] : "")
                                .font(.system(size: bandCount > 15 ? UiDimens.graphLabelSmall : UiDimens.graphLabel))
                                .foregroundColor(VColor.onSurfaceVariant)
                                .fixedSize()
                                .frame(height: 30, alignment: .bottom)
                                .position(x: pt.x, y: paddingTop + graphHeight + UiDimens.xLarge - 15)
                        }
                        if showValues {
                            Text(fmt("%.1f", Double(bands[i])))
                                .font(.system(size: UiDimens.medium, weight: .bold))
                                .foregroundColor(VColor.primary)
                                .fixedSize()
                                .frame(height: 30, alignment: .bottom)
                                .position(x: pt.x, y: pt.y - UiDimens.compact - 15)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(RoundedRectangle(cornerRadius: UiDimens.large).fill(VColor.surfaceContainerHighest))
        .clipShape(RoundedRectangle(cornerRadius: UiDimens.large))
        .contentShape(Rectangle())
        .onTapGesture(perform: onClick)
    }

    private func buildSplinePath(_ points: [CGPoint]) -> Path {
        var path = Path()
        let n = points.count
        if n == 0 { return path }
        path.move(to: points[0])
        if n == 1 { return path }
        if n == 2 { path.addLine(to: points[1]); return path }
        let tension: CGFloat = 0.3
        let damping: CGFloat = 0.15
        for i in 0..<(n - 1) {
            let prev = points[max(0, i - 1)]
            let curr = points[i]
            let next = points[i + 1]
            let afterNext = points[min(n - 1, i + 2)]
            var t1 = tension
            if (curr.y <= prev.y && curr.y <= next.y) || (curr.y >= prev.y && curr.y >= next.y) { t1 = damping }
            var t2 = tension
            if (next.y <= curr.y && next.y <= afterNext.y) || (next.y >= curr.y && next.y >= afterNext.y) { t2 = damping }
            let cp1 = CGPoint(x: curr.x + (next.x - prev.x) * t1, y: curr.y + (next.y - prev.y) * t1)
            let cp2 = CGPoint(x: next.x - (afterNext.x - curr.x) * t2, y: next.y - (afterNext.y - curr.y) * t2)
            path.addCurve(to: next, control1: cp1, control2: cp2)
        }
        return path
    }
}

struct EqEditDialog: View {
    let bands: [Float]
    let onBandsChange: ([Double]) -> Void
    let presetId: Int64?
    let presets: [EqPreset]
    let onPresetSelect: (Int64) -> Void
    let onPresetAdd: (String) -> Void
    let onPresetDelete: (Int64) -> Void
    let onReset: () -> Void
    let onDismiss: () -> Void
    var bandCount = 10

    @State private var localBands: [Float] = []
    @EnvironmentObject private var dialogs: DialogHost

    var body: some View {
        let presetNames = presets.map(resolvePresetName)
        let selectedPresetName = presets.first { $0.id == presetId }.map(resolvePresetName) ?? L("label_custom")
        let bandLabels = BuiltinPresets.eqBandLabelsForCount(bandCount)

        VStack(alignment: .leading, spacing: 0) {
            Text(L("section_equalizer"))
                .font(VFont.titleMedium)
                .foregroundColor(VColor.onSurface)
                .padding(.bottom, 16)
            EqCurveGraph(bands: localBands, onClick: {}, height: UiDimens.eqEditGraphHeight, bandCount: bandCount)
            Spacer().frame(height: UiDimens.large)
            LabeledDropdown(
                label: L("label_preset"), selectedValue: selectedPresetName, options: presetNames,
                onOptionSelected: { i, _ in onPresetSelect(presets[i].id) }
            )
            Spacer().frame(height: UiDimens.xSmall)
            HStack(spacing: UiDimens.medium) {
                textIconButton("plus", L("action_save"), action: showSave)
                textIconButton("trash", L("action_delete"), enabled: presetId != nil) {
                    if let id = presetId { confirmDelete(id) }
                }
                textIconButton("arrow.counterclockwise", L("action_reset")) {
                    localBands = localBands.map { _ in 0 }
                    onReset()
                }
            }
            Spacer().frame(height: UiDimens.medium)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(bandLabels.enumerated()), id: \.offset) { index, label in
                        if index < localBands.count {
                            bandRow(index, label)
                        }
                    }
                }
            }
            .frame(maxHeight: UiDimens.eqBandListMaxHeight)
            HStack {
                Spacer()
                M3Button(title: L("android_ok"), kind: .text, action: onDismiss)
            }
            .padding(.top, 16)
        }
        .padding(UiDimens.iconLarge)
        .frame(maxWidth: 560)
        .background(RoundedRectangle(cornerRadius: UiDimens.dialogCornerRadius).fill(VColor.surfaceContainerHigh))
        .onAppear { localBands = Array(bands.prefix(bandCount)) }
        .onChange(of: bands) { newBands in
            let incoming = Array(newBands.prefix(bandCount))
            if incoming != localBands { localBands = incoming }
        }
    }

    private func applyBandChange(_ index: Int, _ newVal: Float) {
        guard localBands.indices.contains(index) else { return }
        localBands[index] = newVal.coerceIn(dbMin, dbMax)
        onBandsChange(localBands.map { Double(fmt("%.1f", Double($0))) ?? Double($0) })
    }

    private func bandRow(_ index: Int, _ label: String) -> some View {
        HStack(spacing: 0) {
            Text(label)
                .font(VFont.bodySmall)
                .foregroundColor(VColor.onSurface)
                .frame(width: UiDimens.switchSlotHeight, alignment: .leading)
            M3Slider(value: localBands[index], range: dbMin...dbMax) { applyBandChange(index, $0) }
            Spacer().frame(width: UiDimens.large)
            Text("\(fmt("%.1f", Double(localBands[index])))dB")
                .font(VFont.bodySmall)
                .foregroundColor(VColor.primary)
                .lineLimit(1)
                .frame(width: UiDimens.valueColumnWidth, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture {
                    var id: UUID?
                    id = dialogs.present {
                        NumberInputDialog(
                            label: label,
                            edit: SliderEdit(displayValue: Double(localBands[index]),
                                             displayRange: Double(dbMin)...Double(dbMax), decimals: 1, unit: "dB") {
                                applyBandChange(index, Float($0))
                            }
                        ) { if let id = id { dialogs.dismiss(id) } }
                    }
                }
        }
        .frame(height: UiDimens.listRowHeight)
    }

    private func textIconButton(_ icon: String, _ title: String, enabled: Bool = true,
                                action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: UiDimens.xSmall) {
                Image(systemName: icon).font(.system(size: 14))
                Text(title).font(VFont.labelLarge)
            }
            .foregroundColor(VColor.primary.opacity(enabled ? 1 : 0.38))
            .padding(.horizontal, 12)
            .frame(height: 40)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func showSave() {
        var id: UUID?
        let close = { if let id = id { dialogs.dismiss(id) } }
        id = dialogs.present {
            InputDialog(
                title: L("preset_save_title"), initialValue: "", confirmLabel: L("android_ok"),
                onConfirm: { name in onPresetAdd(name); close() }, onDismiss: close,
                placeholder: L("preset_name_hint")
            )
        }
    }

    private func confirmDelete(_ targetId: Int64) {
        let targetName = presets.first { $0.id == targetId }.map(resolvePresetName) ?? L("label_custom")
        var id: UUID?
        let close = { if let id = id { dialogs.dismiss(id) } }
        id = dialogs.present {
            ConfirmDialog(
                title: L("preset_delete_title"), body: L("preset_delete_confirm", targetName),
                confirmLabel: L("action_delete"),
                onConfirm: { onPresetDelete(targetId); close() }, onDismiss: close, destructive: true
            )
        }
    }
}
