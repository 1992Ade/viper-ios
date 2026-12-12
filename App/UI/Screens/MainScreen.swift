// Port of ui/screens/main/MainScreen.kt and ui/screens/settings/SettingsDialog.kt
// (ViPER4Android).
//
// Not ported (no iOS meaning): excluded apps, global mode, auto start, AIDL
// indicator, update checker. SAF pickers become .fileImporter.

import SwiftUI
import UniformTypeIdentifiers

struct MainScreen: View {
    @ObservedObject var viewModel: MainViewModel
    @StateObject private var dialogs = DialogHost()
    @State private var importKind: ImportKind?

    enum ImportKind { case preset, kernel, vdc }

    private var appVersionName: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }

    var body: some View {
        let state = viewModel.uiState
        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
                topBar(state)
                effectList(state)
            }
            .background(VColor.surface.ignoresSafeArea())

            DialogLayer(host: dialogs)
        }
        .environmentObject(dialogs)
        .fileImporter(
            isPresented: Binding(get: { importKind != nil }, set: { if !$0 { importKind = nil } }),
            allowedContentTypes: importKind == .preset ? [.json] : [.item],
            allowsMultipleSelection: true
        ) { result in
            let kind = importKind
            importKind = nil
            guard case let .success(urls) = result, !urls.isEmpty, let kind = kind else { return }
            let done: (Bool) -> Void = { ok in dialogs.toast(ok ? L("import_success") : L("import_failed")) }
            switch kind {
            case .preset: viewModel.importPresetFiles(urls, onResult: done)
            case .kernel: viewModel.importKernels(urls, onResult: done)
            case .vdc: viewModel.importVdcs(urls, onResult: done)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
            viewModel.saveSettingsOnBackground()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            viewModel.syncFromPeer()
            viewModel.checkTweakPresence()
        }
    }

    // MARK: Top app bar

    private func topBar(_ state: EffectState) -> some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L("app_name"))
                    .font(VFont.titleLarge)
                    .foregroundColor(VColor.onPrimaryContainer)
                if !state.activeDeviceName.isEmpty {
                    HStack(spacing: UiDimens.small) {
                        Circle()
                            .fill(state.masterEnable ? VColor.statusActiveGreen : VColor.onSurfaceVariant)
                            .frame(width: UiDimens.small, height: UiDimens.small)
                        Text(state.activeDeviceName)
                            .font(VFont.labelSmall)
                            .foregroundColor(VColor.onPrimaryContainer)
                    }
                }
            }
            .padding(.leading, 16)
            Spacer()
            if viewModel.debugModeEnabled {
                barButton("ladybug") {
                    present { close in
                        DebugLogDialog(onDisableDebug: { viewModel.disableDebugMode(); close() }, onDismiss: close)
                    }
                }
            }
            masterButton(state.masterEnable)
            barButton("hifispeaker.2") { present { DeviceDialog(viewModel: viewModel, onDismiss: $0) } }
            barButton("iphone.radiowaves.left.and.right",
                      tint: viewModel.systemMode ? VColor.primary : VColor.onPrimaryContainer) {
                present { SystemModeDialog(viewModel: viewModel, onDismiss: $0) }
            }
            barButton("music.note.list") {
                present { close in
                    PresetDialog(
                        viewModel: viewModel,
                        onLoad: { id in viewModel.loadPreset(id); close() },
                        onClearAll: {
                            viewModel.clearAllPresets { count in dialogs.toast("\(L("preset_cleared")): \(count)") }
                        },
                        onDismiss: close
                    )
                }
            }
            barButton("gearshape") {
                viewModel.queryDriverStatus()
                present { close in
                    SettingsDialog(
                        viewModel: viewModel,
                        appVersionName: appVersionName,
                        onImportPreset: { importKind = .preset },
                        onImportKernel: { importKind = .kernel },
                        onImportVdc: { importKind = .vdc },
                        onDismiss: close
                    )
                }
            }
        }
        .padding(.trailing, 4)
        .frame(height: ViperPlatform.isStandalone ? 64 : 44) // Player: same height as VLC's bars
        .background(VColor.primaryContainer.ignoresSafeArea(edges: .top))
    }

    private func barButton(_ icon: String, tint: Color = VColor.onPrimaryContainer,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 19))
                .foregroundColor(tint)
                .frame(width: 44, height: 44)
        }
    }

    /// Presents a dialog whose builder receives its own close action.
    private func present<V: View>(_ build: @escaping (@escaping () -> Void) -> V) {
        var id: UUID?
        let close = { if let id = id { dialogs.dismiss(id) } }
        id = dialogs.present { build(close) }
    }

    // MARK: Master switch
    // The Android FAB sat under VLC's mini player, so it lives in the bar.

    private func masterButton(_ masterOn: Bool) -> some View {
        Button { viewModel.setMasterEnabled(!masterOn) } label: {
            Image(systemName: "power")
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(masterOn ? VColor.masterOnOnContainer : VColor.onErrorContainer)
                .frame(width: 34, height: 34)
                .background(Circle().fill(masterOn ? VColor.masterOnContainer : VColor.errorContainer))
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel(L("master_enable"))
    }

    // MARK: Effect list

    private func effectList(_ state: EffectState) -> some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                Spacer().frame(height: UiDimens.medium)
                Group {
                MasterLimiterRows(state: state, viewModel: viewModel)
                PlaybackGainSection(state: state, viewModel: viewModel)
                LUFSTargetingSection(state: state, viewModel: viewModel)
                MultibandCompressorSection(state: state, viewModel: viewModel)
                FetCompressorSection(state: state, viewModel: viewModel)
                DdcSection(state: state, viewModel: viewModel)
                SpectrumExtensionSection(state: state, viewModel: viewModel)
                EqualizerSection(state: state, viewModel: viewModel)
                }
                Group {
                DynamicEqSection(state: state, viewModel: viewModel)
                ConvolverSection(state: state, viewModel: viewModel)
                FieldSurroundSection(state: state, viewModel: viewModel)
                DiffSurroundSection(state: state, viewModel: viewModel)
                StereoImagerSection(state: state, viewModel: viewModel)
                HeadphoneSurroundSection(state: state, viewModel: viewModel)
                ReverberationSection(state: state, viewModel: viewModel)
                DynamicSystemSection(state: state, viewModel: viewModel)
                }
                Group {
                TubeSimulatorSection(state: state, viewModel: viewModel)
                PsychoacousticBassSection(state: state, viewModel: viewModel)
                ViperBassSection(state: state, viewModel: viewModel)
                ViperBassMonoSection(state: state, viewModel: viewModel)
                ViperClaritySection(state: state, viewModel: viewModel)
                AuditoryProtectionSection(state: state, viewModel: viewModel)
                AnalogXSection(state: state, viewModel: viewModel)
                SpeakerOptSection(state: state, viewModel: viewModel)
                }
            }
            .padding(.bottom, UiDimens.fabListPadding)
        }
        .opacity(state.masterEnable ? 1 : 0.38)
        .animation(.easeInOut(duration: 0.2), value: state.masterEnable)
    }
}

// MARK: - SettingsDialog

struct SettingsDialog: View {
    @ObservedObject var viewModel: MainViewModel
    let appVersionName: String
    let onImportPreset: () -> Void
    let onImportKernel: () -> Void
    let onImportVdc: () -> Void
    let onDismiss: () -> Void

    @State private var tapCount = 0
    @EnvironmentObject private var dialogs: DialogHost

    var body: some View {
        let s = viewModel.driverStatus
        WideAlertFrame {
            HStack {
                Text(L("menu_settings")).font(.system(size: 24)).foregroundColor(VColor.onSurface)
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark").font(.system(size: 18)).foregroundColor(VColor.onSurfaceVariant)
                        .frame(width: 40, height: 40)
                }
            }
        } content: {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    DialogSectionLabel(label: L("settings_files_section"))
                    DialogCard {
                        ActionRow(label: L("settings_import_preset"), subtitle: L("settings_import_preset_desc")) {
                            onDismiss(); onImportPreset()
                        }
                        RowDivider()
                        ActionRow(label: L("settings_import_kernel"), subtitle: L("settings_import_kernel_desc")) {
                            onDismiss(); onImportKernel()
                        }
                        RowDivider()
                        ActionRow(label: L("settings_import_vdc"), subtitle: L("settings_import_vdc_desc")) {
                            onDismiss(); onImportVdc()
                        }
                    }
                    DialogSectionLabel(label: L("settings_about_section"))
                    DialogCard {
                        InfoRow(label: L("settings_driver_version"), value: s.installed ? s.versionName : "—") {
                            if viewModel.debugModeEnabled {
                                dialogs.toast(L("debug_already_enabled"))
                            } else {
                                tapCount += 1
                                if tapCount >= 7 {
                                    tapCount = 0
                                    viewModel.enableDebugMode()
                                    dialogs.toast(L("debug_mode_enabled"))
                                }
                            }
                        }
                        RowDivider()
                        InfoRow(label: L("settings_driver_arch"), value: s.installed ? s.architecture : "—")
                        RowDivider()
                        InfoRow(label: L("settings_app_version"), value: appVersionName)
                    }
                }
            }
            .frame(maxHeight: UIScreen.main.bounds.height * 0.6)
        } buttons: {
            EmptyView()
        }
    }
}
