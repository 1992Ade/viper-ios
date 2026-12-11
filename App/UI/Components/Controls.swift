// Port of ui/components/LabeledSlider.kt, LabeledSwitch.kt, LabeledDropdown.kt
// and PresetNameResolver.kt (ViPER4Android).

import SwiftUI

struct SliderEdit {
    let displayValue: Double
    let displayRange: ClosedRange<Double>
    let decimals: Int
    var unit = ""
    let onCommit: (Double) -> Void

    init(displayValue: Double, displayRange: ClosedRange<Double>, decimals: Int, unit: String = "",
         onCommit: @escaping (Double) -> Void) {
        self.displayValue = displayValue
        self.displayRange = displayRange
        self.decimals = decimals
        self.unit = unit
        self.onCommit = onCommit
    }
}

struct LabeledSlider: View {
    let label: String
    let value: Float
    let onValueChange: (Float) -> Void
    let valueRange: ClosedRange<Float>
    var steps = 0
    var enabled = true
    var valueLabel: String?
    var edit: SliderEdit?

    @EnvironmentObject private var dialogs: DialogHost

    init(label: String, value: Float, onValueChange: @escaping (Float) -> Void, valueRange: ClosedRange<Float>,
         steps: Int = 0, enabled: Bool = true, valueLabel: String? = nil, edit: SliderEdit? = nil) {
        self.label = label
        self.value = value
        self.onValueChange = onValueChange
        self.valueRange = valueRange
        self.steps = steps
        self.enabled = enabled
        self.valueLabel = valueLabel
        self.edit = edit
    }

    var body: some View {
        let canEdit = enabled && edit != nil
        VStack(spacing: 0) {
            HStack {
                Text(label)
                    .font(VFont.bodyMedium)
                    .foregroundColor(VColor.onSurface.opacity(enabled ? 1 : 0.38))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(valueLabel ?? String(roundToInt(value)))
                    .font(VFont.bodyMedium)
                    .foregroundColor(canEdit ? VColor.primary : VColor.onSurfaceVariant)
                    .padding(.horizontal, UiDimens.medium)
                    .padding(.vertical, UiDimens.xSmall)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        guard canEdit, let edit = edit else { return }
                        var id: UUID?
                        id = dialogs.present {
                            NumberInputDialog(label: label, edit: edit) { if let id = id { dialogs.dismiss(id) } }
                        }
                    }
            }
            M3Slider(value: value, range: valueRange, steps: steps, enabled: enabled, onValueChange: onValueChange)
        }
        .padding(.vertical, UiDimens.xSmall)
    }
}

/// Material slider: steps = number of discrete stops between the ends.
struct M3Slider: View {
    let value: Float
    let range: ClosedRange<Float>
    var steps = 0
    var enabled = true
    let onValueChange: (Float) -> Void

    var body: some View {
        let binding = Binding<Float>(
            get: { value.coerceIn(range.lowerBound, range.upperBound) },
            set: { newValue in
                var v = newValue
                if steps > 0 {
                    let stepSize = (range.upperBound - range.lowerBound) / Float(steps + 1)
                    v = range.lowerBound + ((v - range.lowerBound) / stepSize).rounded() * stepSize
                }
                if v != value { onValueChange(v) }
            }
        )
        Slider(value: binding, in: range)
            .accentColor(VColor.primary)
            .disabled(!enabled)
            .opacity(enabled ? 1 : 0.38)
            .frame(height: 44)
    }
}

struct NumberInputDialog: View {
    let label: String
    let edit: SliderEdit
    let onDismiss: () -> Void

    @State private var text: String

    init(label: String, edit: SliderEdit, onDismiss: @escaping () -> Void) {
        self.label = label
        self.edit = edit
        self.onDismiss = onDismiss
        _text = State(initialValue: Self.format(edit.displayValue, edit.decimals))
    }

    static func format(_ v: Double, _ decimals: Int) -> String {
        decimals <= 0 ? String(roundToInt(v)) : fmt("%.\(decimals)f", v)
    }

    var body: some View {
        let parsed = Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
        let lo = Self.format(edit.displayRange.lowerBound, edit.decimals)
        let hi = Self.format(edit.displayRange.upperBound, edit.decimals)
        let rangeHint = edit.unit.isEmpty
            ? L("dialog_value_range", lo, hi)
            : L("dialog_value_range_unit", lo, hi, edit.unit)
        DialogSurface {
            DialogTitleRow(title: label, onClose: onDismiss)
            OutlinedTextField(
                text: $text, keyboard: .numbersAndPunctuation, isError: parsed == nil,
                suffix: edit.unit.isEmpty ? nil : edit.unit, supportingText: rangeHint
            )
            .padding(.top, UiDimens.standard)
            .padding(.bottom, UiDimens.iconLarge)
            HStack(spacing: UiDimens.medium) {
                M3Button(title: L("android_cancel"), kind: .tonal, action: onDismiss)
                M3Button(title: L("android_ok"), enabled: parsed != nil) {
                    guard let p = parsed else { return }
                    edit.onCommit(p.coerceIn(edit.displayRange.lowerBound, edit.displayRange.upperBound))
                    onDismiss()
                }
            }
        }
    }
}

struct LabeledSwitch: View {
    let label: String
    let checked: Bool
    let onCheckedChange: (Bool) -> Void
    var subtitle: String?
    var enabled = true

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(VFont.bodyMedium).foregroundColor(VColor.onSurface)
                if let s = subtitle {
                    Text(s).font(VFont.bodySmall).foregroundColor(VColor.onSurfaceVariant)
                }
            }
            Spacer()
            M3Switch(checked: checked, onCheckedChange: onCheckedChange, enabled: enabled)
        }
        .padding(.vertical, UiDimens.xSmall)
    }
}

/// ExposedDropdownMenuBox with an outlined read-only field. Options with a
/// delete handler can be long-pressed to delete (confirmation dialog).
struct LabeledDropdown: View {
    let label: String
    let selectedValue: String
    let options: [String]
    let onOptionSelected: (Int, String) -> Void
    var enabled = true
    var onDeleteOption: ((Int, String) -> Void)?
    var isOptionDeletable: ((Int, String) -> Bool)?

    @EnvironmentObject private var dialogs: DialogHost

    var body: some View {
        Button(action: openMenu) {
            ZStack(alignment: .topLeading) {
                HStack {
                    Text(selectedValue)
                        .font(VFont.bodyLarge)
                        .foregroundColor(VColor.onSurface)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.system(size: 10))
                        .foregroundColor(VColor.onSurfaceVariant)
                }
                .padding(.horizontal, 16)
                .frame(height: 56)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(VColor.outline, lineWidth: 1))
                Text(label)
                    .font(VFont.bodySmall)
                    .foregroundColor(VColor.onSurfaceVariant)
                    .padding(.horizontal, 4)
                    .background(VColor.surfaceContainerLow)
                    .offset(x: 12, y: -8)
            }
            .opacity(enabled ? 1 : 0.38)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .padding(.vertical, UiDimens.xSmall)
        .padding(.top, 6)
    }

    private func openMenu() {
        var id: UUID?
        let close = { if let id = id { dialogs.dismiss(id) } }
        id = dialogs.present {
            DropdownMenuDialog(
                title: label,
                options: options,
                selected: selectedValue,
                canDelete: { i, o in onDeleteOption != nil && (isOptionDeletable?(i, o) ?? true) },
                onSelect: { i, o in close(); onOptionSelected(i, o) },
                onLongPress: { i, o in
                    close()
                    var cid: UUID?
                    cid = dialogs.present {
                        ConfirmDialog(
                            title: L("delete_file_title"),
                            body: L("delete_file_message", o),
                            confirmLabel: L("action_delete"),
                            onConfirm: { onDeleteOption?(i, o); if let cid = cid { dialogs.dismiss(cid) } },
                            onDismiss: { if let cid = cid { dialogs.dismiss(cid) } },
                            destructive: true
                        )
                    }
                }
            )
        }
    }
}

private struct DropdownMenuDialog: View {
    let title: String
    let options: [String]
    let selected: String
    let canDelete: (Int, String) -> Bool
    let onSelect: (Int, String) -> Void
    let onLongPress: (Int, String) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text(title)
                .font(VFont.labelLarge)
                .foregroundColor(VColor.onSurfaceVariant)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, UiDimens.standard)
                .padding(.vertical, UiDimens.medium)
            DialogList(maxHeight: 420) {
                ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                    HStack {
                        Text(option)
                            .font(VFont.bodyLarge)
                            .foregroundColor(option == selected ? VColor.primary : VColor.onSurface)
                        Spacer()
                    }
                    .frame(minHeight: UiDimens.switchSlotHeight)
                    .padding(.horizontal, UiDimens.standard)
                    .contentShape(Rectangle())
                    .onTapGesture { onSelect(index, option) }
                    .onLongPressGesture {
                        if canDelete(index, option) {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            onLongPress(index, option)
                        }
                    }
                }
            }
        }
        .padding(.vertical, UiDimens.medium)
        .frame(maxWidth: 420)
        .background(RoundedRectangle(cornerRadius: 4).fill(VColor.surfaceContainer))
        .shadow(color: .black.opacity(0.2), radius: 8, y: 3)
    }
}

// MARK: - PresetNameResolver

func resolvePresetName(_ preset: EqPreset) -> String {
    if let key = preset.nameKey, let res = BuiltinPresets.eqPresetNameRes[key] { return L(res) }
    return preset.name
}

func resolvePresetName(_ preset: DsPreset) -> String {
    if let key = preset.nameKey, let res = BuiltinPresets.dsPresetNameRes[key] { return L(res) }
    return preset.name
}
