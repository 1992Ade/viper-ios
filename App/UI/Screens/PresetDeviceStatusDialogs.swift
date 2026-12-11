// Port of ui/screens/preset/PresetDialog.kt, ui/screens/device/DeviceDialog.kt
// and ui/screens/status/DriverStatusDialog.kt (ViPER4Android).

import SwiftUI

/// AlertDialog(modifier = fillMaxWidth(0.9f), usePlatformDefaultWidth = false)
struct WideAlertFrame<Title: View, Content: View, Buttons: View>: View {
    @ViewBuilder let title: () -> Title
    @ViewBuilder let content: () -> Content
    @ViewBuilder let buttons: () -> Buttons

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            title()
            content()
            buttons()
        }
        .padding(UiDimens.iconLarge)
        .frame(maxWidth: min(UIScreen.main.bounds.width * 0.9, 600))
        .background(RoundedRectangle(cornerRadius: UiDimens.dialogCornerRadius).fill(VColor.surfaceContainerHigh))
    }
}

private struct ListTitle: View {
    let title: String
    let onClose: () -> Void
    var body: some View {
        HStack {
            Text(title).font(.system(size: 24)).foregroundColor(VColor.onSurface)
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark").font(.system(size: 18)).foregroundColor(VColor.onSurfaceVariant)
                    .frame(width: 40, height: 40)
            }
        }
    }
}

private struct DetailTitle: View {
    let title: String
    let onBack: () -> Void
    let onRename: () -> Void
    var body: some View {
        HStack(spacing: 0) {
            Button(action: onBack) {
                Image(systemName: "arrow.left").font(.system(size: 18)).foregroundColor(VColor.onSurfaceVariant)
                    .frame(width: 40, height: 40)
            }
            Text(title).font(.system(size: 24)).foregroundColor(VColor.onSurface).lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onRename) {
                Image(systemName: "pencil").font(.system(size: 18)).foregroundColor(VColor.onSurfaceVariant)
                    .frame(width: 40, height: 40)
            }
        }
    }
}

private let dateFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateFormat = "yyyy-MM-dd HH:mm"
    return f
}()

private func formatMillis(_ ms: Int64) -> String {
    dateFormatter.string(from: Date(timeIntervalSince1970: TimeInterval(ms) / 1000))
}

// MARK: - PresetDialog

struct PresetDialog: View {
    @ObservedObject var viewModel: MainViewModel
    let onLoad: (Int64) -> Void
    let onClearAll: () -> Void
    let onDismiss: () -> Void

    @State private var selectedPresetId: Int64 = -1
    @EnvironmentObject private var dialogs: DialogHost

    var body: some View {
        let presets = viewModel.presetList
        let selected = presets.first { $0.id == selectedPresetId }
        WideAlertFrame {
            if let p = selected {
                DetailTitle(title: p.name, onBack: { selectedPresetId = -1 }) {
                    showInput(title: L("preset_rename_title"), initial: p.name, confirm: L("action_rename")) {
                        viewModel.renamePreset(p.id, $0)
                    }
                }
            } else {
                ListTitle(title: L("menu_presets"), onClose: onDismiss)
            }
        } content: {
            if let p = selected {
                DialogCard {
                    InfoRow(label: L("preset_label_created"), value: formatMillis(p.createdAt))
                    RowDivider()
                    InfoRow(label: L("preset_label_updated"), value: formatMillis(p.updatedAt))
                    RowDivider()
                    DialogIconActionRow {
                        Spacer()
                        IconActionItem(icon: "clock.arrow.circlepath", label: L("action_load")) {
                            confirm(L("preset_load_title"), L("preset_load_confirm", p.name), L("action_load")) {
                                onLoad(p.id)
                            }
                        }
                        Spacer()
                        IconActionItem(icon: "arrow.triangle.2.circlepath", label: L("action_update")) {
                            confirm(L("preset_update_title"), L("preset_update_confirm", p.name), L("action_update")) {
                                viewModel.updatePreset(p.id)
                            }
                        }
                        Spacer()
                        IconActionItem(icon: "trash", label: L("action_delete"), onClick: {
                            confirm(L("preset_delete_title"), L("preset_delete_confirm", p.name), L("action_delete"),
                                    destructive: true) {
                                viewModel.deletePreset(p.id)
                                if selectedPresetId == p.id { selectedPresetId = -1 }
                            }
                        }, tint: VColor.error)
                        Spacer()
                    }
                }
            } else if presets.isEmpty {
                DialogEmptyState(text: L("preset_empty"))
            } else {
                DialogListCard {
                    ForEach(presets) { preset in
                        NavRow(label: preset.name, onClick: { selectedPresetId = preset.id },
                               subtitle: L("preset_tap_for_details"))
                        if preset.id != presets.last?.id { RowDivider() }
                    }
                }
            }
        } buttons: {
            if selected == nil {
                HStack(spacing: UiDimens.medium) {
                    Button {
                        confirm(L("preset_clear_all_title"), L("preset_clear_all_confirm", presets.count),
                                L("preset_clear_all"), destructive: true, onConfirm: onClearAll)
                    } label: {
                        Text(L("preset_clear_all"))
                            .font(VFont.labelLarge)
                            .foregroundColor(VColor.error.opacity(presets.isEmpty ? 0.38 : 1))
                            .frame(maxWidth: .infinity).frame(height: 40)
                            .overlay(Capsule().stroke(VColor.outline, lineWidth: 1))
                    }
                    .disabled(presets.isEmpty)
                    M3Button(title: L("preset_save_current")) {
                        showInput(title: L("preset_save_title"), initial: "", confirm: L("action_save"),
                                  placeholder: L("preset_name_hint")) { viewModel.savePreset($0) }
                    }
                }
            }
        }
    }

    private func confirm(_ title: String, _ body: String, _ label: String, destructive: Bool = false,
                         onConfirm: @escaping () -> Void) {
        var id: UUID?
        let close = { if let id = id { dialogs.dismiss(id) } }
        id = dialogs.present {
            ConfirmDialog(title: title, body: body, confirmLabel: label,
                          onConfirm: { close(); onConfirm() }, onDismiss: close, destructive: destructive)
        }
    }

    private func showInput(title: String, initial: String, confirm: String, placeholder: String = "",
                           onConfirm: @escaping (String) -> Void) {
        var id: UUID?
        let close = { if let id = id { dialogs.dismiss(id) } }
        id = dialogs.present {
            InputDialog(title: title, initialValue: initial, confirmLabel: confirm,
                        onConfirm: { onConfirm($0); close() }, onDismiss: close, placeholder: placeholder)
        }
    }
}

// MARK: - DeviceDialog

private let builtinDeviceIds: Set<String> = [AudioDevice.idSpeaker, AudioDevice.idWired]

struct DeviceDialog: View {
    @ObservedObject var viewModel: MainViewModel
    let onDismiss: () -> Void

    @State private var selectedDeviceId: String?
    @EnvironmentObject private var dialogs: DialogHost

    var body: some View {
        let devices = viewModel.deviceSettingsList
        let activeDeviceId = viewModel.uiState.activeDeviceId
        let selected = selectedDeviceId.flatMap { id in devices.first { $0.deviceId == id } }
        WideAlertFrame {
            if let d = selected {
                DetailTitle(title: d.deviceName, onBack: { selectedDeviceId = nil }) {
                    var id: UUID?
                    let close = { if let id = id { dialogs.dismiss(id) } }
                    id = dialogs.present {
                        InputDialog(title: L("device_rename_title"), initialValue: d.deviceName,
                                    confirmLabel: L("action_rename"),
                                    onConfirm: { viewModel.renameDevice(d.deviceId, $0); close() }, onDismiss: close)
                    }
                }
            } else {
                ListTitle(title: L("device_dialog_title"), onClose: onDismiss)
            }
        } content: {
            if let d = selected {
                detailView(d, isActive: d.deviceId == activeDeviceId)
            } else if devices.isEmpty {
                DialogEmptyState(text: L("device_no_devices"))
            } else {
                let sorted = devices.sorted {
                    let a0 = $0.deviceId == activeDeviceId, a1 = $1.deviceId == activeDeviceId
                    if a0 != a1 { return a0 }
                    return $0.lastConnected > $1.lastConnected
                }
                DialogCard {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(Array(sorted.enumerated()), id: \.element.deviceId) { index, device in
                                let isActive = device.deviceId == activeDeviceId
                                NavRow(
                                    label: device.deviceName,
                                    onClick: { selectedDeviceId = device.deviceId },
                                    subtitle: isActive ? L("status_active") : relativeTime(device.lastConnected),
                                    leadingIcon: device.isHeadphone ? "headphones" : "hifispeaker",
                                    statusColor: isActive ? VColor.statusActiveGreen : nil
                                )
                                if index != sorted.count - 1 { RowDivider() }
                            }
                        }
                    }
                    .frame(maxHeight: UIScreen.main.bounds.height * 0.5)
                }
            }
        } buttons: {
            EmptyView()
        }
    }

    private func relativeTime(_ ms: Int64) -> String {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .full
        let date = Date(timeIntervalSince1970: TimeInterval(ms) / 1000)
        if Date().timeIntervalSince(date) < 60 { return f.localizedString(fromTimeInterval: 0) }
        return f.localizedString(for: date, relativeTo: Date())
    }

    private func typeName(_ d: DeviceSettings) -> String {
        if d.deviceId == AudioDevice.idSpeaker { return L("device_type_speaker") }
        if d.deviceId == AudioDevice.idWired { return L("device_type_wired") }
        if d.isHeadphone { return L("device_type_bluetooth") }
        return L("device_type_speaker")
    }

    private func detailView(_ d: DeviceSettings, isActive: Bool) -> some View {
        let canDelete = !isActive && !builtinDeviceIds.contains(d.deviceId)
        return DialogCard {
            InfoRow(label: L("device_label_type"), value: typeName(d))
            RowDivider()
            InfoRow(label: L("device_label_address"), value: builtinDeviceIds.contains(d.deviceId) ? "-" : d.deviceId)
            RowDivider()
            InfoRow(label: L("label_mode"), value: d.isHeadphone ? L("device_mode_headphone") : L("device_mode_speaker"))
            RowDivider()
            InfoRow(label: L("device_label_last_conn"), value: isActive ? "-" : formatMillis(d.lastConnected))
            RowDivider()
            DialogIconActionRow {
                Spacer()
                IconActionItem(icon: "clock.arrow.circlepath", label: L("action_load")) {
                    confirm(L("device_load_title"), L("device_load_confirm", d.deviceName), L("action_load")) {
                        viewModel.loadDevicePreset(d.deviceId)
                    }
                }
                Spacer()
                IconActionItem(icon: "arrow.triangle.2.circlepath", label: L("action_update")) {
                    confirm(L("device_update_title"), L("device_update_confirm", d.deviceName), L("action_update")) {
                        viewModel.saveDevicePreset(d.deviceId)
                    }
                }
                Spacer()
                IconActionItem(
                    icon: "trash", label: L("action_delete"),
                    onClick: {
                        confirm(L("device_delete_title"), L("device_delete_confirm", d.deviceName), L("action_delete"),
                                destructive: true) {
                            viewModel.deleteDeviceSettings(d.deviceId)
                            selectedDeviceId = nil
                        }
                    },
                    enabled: canDelete,
                    tint: canDelete ? VColor.error : VColor.onSurface.opacity(0.38)
                )
                Spacer()
            }
        }
    }

    private func confirm(_ title: String, _ body: String, _ label: String, destructive: Bool = false,
                         onConfirm: @escaping () -> Void) {
        var id: UUID?
        let close = { if let id = id { dialogs.dismiss(id) } }
        id = dialogs.present {
            ConfirmDialog(title: title, body: body, confirmLabel: label,
                          onConfirm: { close(); onConfirm() }, onDismiss: close, destructive: destructive)
        }
    }
}

// MARK: - SystemModeDialog
// iOS: the Android driver status button becomes the switch for the
// system-wide jailbreak tweak, with the status of both engines.

struct SystemModeDialog: View {
    @ObservedObject var viewModel: MainViewModel
    let onDismiss: () -> Void

    private let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    private var targetLabels: [String] {
        [L("system_target_auto"), L("system_target_output"), L("system_target_both"), L("system_target_probe")]
    }

    private func db(_ v: Float?) -> String {
        guard let v = v else { return L("status_silence") }
        return fmt("%.1f dB", Double(v))
    }

    var body: some View {
        let t = viewModel.tweakStatus
        let s = viewModel.driverStatus
        WideAlertFrame {
            ListTitle(title: L("system_mode_title"), onClose: onDismiss)
        } content: {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if !ViperPlatform.isStandalone || t == nil {
                        Text(L(ViperPlatform.isStandalone ? "system_tweak_missing" : "system_mode_desc"))
                            .font(VFont.bodyMedium).foregroundColor(VColor.onSurfaceVariant)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if !ViperPlatform.isStandalone {
                        DialogCard {
                            ToggleRow(
                                label: L("system_mode_enable"),
                                checked: viewModel.systemMode,
                                onCheckedChange: { on in
                                    if on && t == nil { return }
                                    viewModel.setSystemMode(on)
                                },
                                subtitle: t == nil ? L("system_tweak_missing") : nil
                            )
                        }
                        if t == nil {
                            // iOS: install the bundled tweak through Sileo/Zebra/Filza.
                            Text(L(TweakInstaller.isBundled ? "system_install_hint" : "system_install_missing"))
                                .font(VFont.bodySmall).foregroundColor(VColor.onSurfaceVariant)
                                .fixedSize(horizontal: false, vertical: true)
                            if TweakInstaller.isBundled {
                                M3Button(title: L("system_install_roothide"), kind: .filled) {
                                    TweakInstaller.share(.roothide)
                                }
                                M3Button(title: L("system_install_rootless"), kind: .tonal) {
                                    TweakInstaller.share(.rootless)
                                }
                            }
                        }
                    }
                    if let t = t {
                        DialogSectionLabel(label: L("system_tweak_section"))
                        DialogCard {
                            InfoRow(label: L("system_tweak_provider"),
                                    value: t.provider == Int(VIPER_PROVIDER_STANDALONE) ? "ViPER4iOS"
                                        : (t.provider == Int(VIPER_PROVIDER_PLAYER) ? "ViPER Player" : L("status_unknown")))
                            RowDivider()
                            InfoRow(label: L("system_tweak_version"), value: String(t.version))
                            RowDivider()
                            InfoRow(label: L("system_settings_received"),
                                    value: viewModel.systemMode ? (t.settingsReceived ? L("status_yes") : L("status_no")) : "—")
                            RowDivider()
                            InfoRow(label: L("system_hooked"), value: t.hooked ? L("status_yes") : L("status_no"))
                            RowDivider()
                            InfoRow(label: L("driver_streaming"),
                                    value: t.unsupported ? L("system_format_unsupported")
                                        : (t.processing ? L("status_active") : L("status_inactive")))
                            RowDivider()
                            InfoRow(label: L("driver_sampling_rate"),
                                    value: t.sampleRate > 0 ? "\(t.sampleRate) Hz" : L("status_unknown"))
                            RowDivider()
                            InfoRow(label: L("system_peak_in"), value: db(t.peakInDb))
                            RowDivider()
                            InfoRow(label: L("system_peak_out"), value: db(t.peakOutDb))
                        }
                        Text(L("system_peak_hint")).font(VFont.bodySmall).foregroundColor(VColor.onSurfaceVariant)
                            .fixedSize(horizontal: false, vertical: true)
                        LabeledDropdown(
                            label: L("system_target"),
                            selectedValue: targetLabels[max(0, min(3, viewModel.systemTarget))],
                            options: targetLabels,
                            onOptionSelected: { i, _ in viewModel.setSystemTarget(i) }
                        )
                        M3Button(title: L("system_probe"), kind: .tonal) { viewModel.requestProbeReport() }
                        if !viewModel.probeReport.isEmpty {
                            Text(viewModel.probeReport)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(VColor.onSurface)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(8)
                                .background(RoundedRectangle(cornerRadius: 8).fill(VColor.surfaceContainerLow))
                            M3Button(title: L("system_probe_copy"), kind: .text) {
                                UIPasteboard.general.string = viewModel.probeReport
                            }
                        }
                    }
                    if !ViperPlatform.isStandalone {
                        DialogSectionLabel(label: L("system_player_section"))
                        DialogCard {
                            if viewModel.systemMode {
                                InfoRow(label: L("driver_streaming"), value: L("system_player_bypassed"))
                            } else if !s.installed {
                                InfoRow(label: L("menu_driver_status"), value: L("driver_not_found"))
                            } else {
                                InfoRow(label: L("driver_version_name"), value: s.versionName)
                                RowDivider()
                                InfoRow(label: L("driver_architecture"), value: s.architecture)
                                RowDivider()
                                InfoRow(label: L("driver_streaming"),
                                        value: viewModel.systemMode ? L("system_player_bypassed")
                                            : (s.streaming ? L("status_active") : L("status_inactive")))
                                RowDivider()
                                InfoRow(label: L("driver_sampling_rate"),
                                        value: s.samplingRate > 0 ? "\(s.samplingRate) Hz" : L("status_unknown"))
                            }
                        }
                    }
                }
            }
            .frame(maxHeight: UIScreen.main.bounds.height * 0.65)
        } buttons: {
            EmptyView()
        }
        .onReceive(timer) { _ in viewModel.queryDriverStatus(); viewModel.queryTweakStatus() }
        .onAppear { viewModel.queryDriverStatus(); viewModel.queryTweakStatus() }
    }
}
