// Port of ui/components/ConfirmDialog.kt, InputDialog.kt, DialogWidgets.kt and
// RichText.kt (ViPER4Android).
//
// Compose's Dialog() floats a card above the screen. SwiftUI has no such
// primitive on iOS 15, so DialogHost keeps a stack of dialogs that MainScreen
// draws over its content with a scrim.

import SwiftUI

final class DialogHost: ObservableObject {
    struct Entry: Identifiable {
        let id = UUID()
        let content: AnyView
        let onDismiss: () -> Void
    }

    @Published private(set) var stack: [Entry] = []
    @Published private(set) var toastText: String?
    private var toastWork: DispatchWorkItem?

    /// Toast.makeText(...).show()
    func toast(_ text: String, long: Bool = false) {
        toastWork?.cancel()
        toastText = text
        let work = DispatchWorkItem { [weak self] in self?.toastText = nil }
        toastWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + (long ? 3.5 : 2.0), execute: work)
    }

    @discardableResult
    func present<V: View>(onDismiss: @escaping () -> Void = {}, @ViewBuilder _ content: () -> V) -> UUID {
        let e = Entry(content: AnyView(content()), onDismiss: onDismiss)
        stack.append(e)
        return e.id
    }

    func dismiss(_ id: UUID) {
        guard let i = stack.firstIndex(where: { $0.id == id }) else { return }
        let e = stack.remove(at: i)
        e.onDismiss()
    }

    func dismissTop() {
        guard let e = stack.popLast() else { return }
        e.onDismiss()
    }
}

struct DialogLayer: View {
    @ObservedObject var host: DialogHost

    var body: some View {
        ZStack {
            ForEach(host.stack) { entry in
                ZStack {
                    Color.black.opacity(0.32)
                        .ignoresSafeArea()
                        .onTapGesture { host.dismiss(entry.id) }
                    entry.content
                        .padding(.horizontal, 24)
                        .padding(.vertical, 40)
                }
                .transition(.opacity)
            }
            if let t = host.toastText {
                VStack {
                    Spacer()
                    Text(t)
                        .font(VFont.bodyMedium)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.black.opacity(0.8)))
                        .padding(.horizontal, 32)
                        .padding(.bottom, 96)
                }
                .allowsHitTesting(false)
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: host.stack.map(\.id))
        .animation(.easeOut(duration: 0.2), value: host.toastText)
    }
}

/// Dialog(...) { Surface(RoundedCornerShape(28), surfaceContainerHigh) { … } }
struct DialogSurface<Content: View>: View {
    var maxWidth: CGFloat = 560
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .padding(UiDimens.iconLarge)
            .frame(maxWidth: maxWidth)
            .background(
                RoundedRectangle(cornerRadius: UiDimens.dialogCornerRadius, style: .continuous)
                    .fill(VColor.surfaceContainerHigh)
            )
            .shadow(color: .black.opacity(0.2), radius: 12, y: 4)
    }
}

/// Title row with the close (X) button used by every custom dialog.
struct DialogTitleRow: View {
    let title: String
    let onClose: () -> Void

    var body: some View {
        HStack {
            Text(title)
                .font(VFont.titleMedium)
                .foregroundColor(VColor.onSurface)
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .regular))
                    .foregroundColor(VColor.onSurfaceVariant)
                    .frame(width: 40, height: 40)
            }
        }
    }
}

/// FilledTonalButton / Button / destructive Button
struct M3Button: View {
    enum Kind { case filled, tonal, destructive, text }

    let title: String
    var kind: Kind = .filled
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(VFont.labelLarge)
                .lineLimit(1)
                .frame(maxWidth: kind == .text ? nil : .infinity)
                .padding(.horizontal, kind == .text ? 12 : 24)
                .frame(height: 40)
                .foregroundColor(foreground.opacity(enabled ? 1 : 0.38))
                .background(
                    Capsule().fill(kind == .text ? Color.clear : background.opacity(enabled ? 1 : 0.12))
                )
        }
        .disabled(!enabled)
    }

    private var foreground: Color {
        switch kind {
        case .filled: return VColor.onPrimary
        case .tonal: return VColor.onSecondaryContainer
        case .destructive: return VColor.onErrorContainer
        case .text: return VColor.primary
        }
    }

    private var background: Color {
        switch kind {
        case .filled: return VColor.primary
        case .tonal: return VColor.secondaryContainer
        case .destructive: return VColor.errorContainer
        case .text: return .clear
        }
    }
}

// MARK: - ConfirmDialog

struct ConfirmDialog: View {
    let title: String
    let body_: String
    let confirmLabel: String
    let onConfirm: () -> Void
    let onDismiss: () -> Void
    var dismissLabel = L("android_cancel")
    var destructive = false

    init(title: String, body: String, confirmLabel: String, onConfirm: @escaping () -> Void,
         onDismiss: @escaping () -> Void, dismissLabel: String = L("android_cancel"), destructive: Bool = false) {
        self.title = title
        body_ = body
        self.confirmLabel = confirmLabel
        self.onConfirm = onConfirm
        self.onDismiss = onDismiss
        self.dismissLabel = dismissLabel
        self.destructive = destructive
    }

    var body: some View {
        DialogSurface {
            DialogTitleRow(title: title, onClose: onDismiss)
            Text(body_)
                .font(VFont.bodyMedium)
                .foregroundColor(VColor.onSurfaceVariant)
                .padding(.top, UiDimens.medium)
                .padding(.bottom, UiDimens.iconLarge)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: UiDimens.medium) {
                M3Button(title: dismissLabel, kind: .tonal, action: onDismiss)
                M3Button(title: confirmLabel, kind: destructive ? .destructive : .filled, action: onConfirm)
            }
        }
    }
}

// MARK: - InputDialog

struct InputDialog: View {
    let title: String
    let confirmLabel: String
    let onConfirm: (String) -> Void
    let onDismiss: () -> Void
    var dismissLabel = L("android_cancel")
    var bodyText: String?
    var placeholder = ""
    var keyboard: UIKeyboardType = .default

    @State private var value: String

    init(title: String, initialValue: String, confirmLabel: String, onConfirm: @escaping (String) -> Void,
         onDismiss: @escaping () -> Void, dismissLabel: String = L("android_cancel"), body: String? = nil,
         placeholder: String = "") {
        self.title = title
        self.confirmLabel = confirmLabel
        self.onConfirm = onConfirm
        self.onDismiss = onDismiss
        self.dismissLabel = dismissLabel
        bodyText = body
        self.placeholder = placeholder
        _value = State(initialValue: initialValue)
    }

    private var trimmed: String { value.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        DialogSurface {
            DialogTitleRow(title: title, onClose: onDismiss)
            if let b = bodyText {
                Text(b)
                    .font(VFont.bodyMedium)
                    .foregroundColor(VColor.onSurfaceVariant)
                    .padding(.top, UiDimens.medium)
                    .fixedSize(horizontal: false, vertical: true)
            }
            OutlinedTextField(text: $value, placeholder: placeholder, keyboard: keyboard)
                .padding(.top, UiDimens.standard)
                .padding(.bottom, UiDimens.iconLarge)
            HStack(spacing: UiDimens.medium) {
                M3Button(title: dismissLabel, kind: .tonal, action: onDismiss)
                M3Button(title: confirmLabel, enabled: !trimmed.isEmpty) {
                    if !trimmed.isEmpty { onConfirm(trimmed) }
                }
            }
        }
    }
}

struct OutlinedTextField: View {
    @Binding var text: String
    var label: String?
    var placeholder = ""
    var keyboard: UIKeyboardType = .default
    var isError = false
    var suffix: String?
    var supportingText: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let label = label {
                Text(label).font(VFont.bodySmall).foregroundColor(isError ? VColor.error : VColor.onSurfaceVariant)
            }
            HStack {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboard)
                    .disableAutocorrection(true)
                    .font(VFont.bodyLarge)
                    .foregroundColor(VColor.onSurface)
                if let s = suffix {
                    Text(s).font(VFont.bodyLarge).foregroundColor(VColor.onSurfaceVariant)
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 56)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(isError ? VColor.error : VColor.outline, lineWidth: 1)
            )
            if let s = supportingText {
                Text(s).font(VFont.bodySmall)
                    .foregroundColor(isError ? VColor.error : VColor.onSurfaceVariant)
                    .padding(.horizontal, 16)
            }
        }
    }
}

// MARK: - DialogWidgets

struct DialogSectionLabel: View {
    let label: String
    var body: some View {
        Text(label)
            .font(VFont.labelLarge)
            .foregroundColor(VColor.primary)
            .padding(.leading, UiDimens.medium)
            .padding(.top, UiDimens.standard)
            .padding(.bottom, UiDimens.compact)
    }
}

struct DialogCard<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(spacing: 0) { content() }
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: UiDimens.standard).fill(VColor.surfaceContainerLow))
            .clipShape(RoundedRectangle(cornerRadius: UiDimens.standard))
    }
}

/// DialogListCard: a card whose LazyColumn content is capped at maxHeight.
struct DialogListCard<Content: View>: View {
    var maxHeight: CGFloat = UiDimens.dialogListMaxHeight
    @ViewBuilder let content: () -> Content
    var body: some View {
        DialogCard { DialogList(maxHeight: maxHeight, content: content) }
    }
}

struct DialogList<Content: View>: View {
    var maxHeight: CGFloat = UiDimens.dialogListMaxHeight
    @ViewBuilder let content: () -> Content
    @State private var contentHeight: CGFloat = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 0) { content() }
                .background(GeometryReader { g in
                    Color.clear.preference(key: HeightKey.self, value: g.size.height)
                })
        }
        .frame(height: min(contentHeight, maxHeight))
        .onPreferenceChange(HeightKey.self) { contentHeight = $0 }
    }
}

struct HeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

struct DialogEmptyState: View {
    let text: String
    var body: some View {
        Text(text)
            .font(VFont.bodyMedium)
            .foregroundColor(VColor.onSurfaceVariant)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, UiDimens.iconLarge)
    }
}

struct RowDivider: View {
    var body: some View {
        Rectangle().fill(VColor.outlineVariant).frame(height: 1)
            .padding(.horizontal, UiDimens.standard)
    }
}

struct ToggleRow: View {
    let label: String
    let checked: Bool
    let onCheckedChange: (Bool) -> Void
    var subtitle: String?

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(VFont.bodyLarge).foregroundColor(VColor.onSurface).lineLimit(1)
                if let s = subtitle {
                    Text(s).font(VFont.bodySmall).foregroundColor(VColor.onSurfaceVariant).lineLimit(2)
                }
            }
            Spacer(minLength: UiDimens.standard)
            M3Switch(checked: checked, onCheckedChange: onCheckedChange)
        }
        .padding(.horizontal, UiDimens.standard)
        .padding(.vertical, UiDimens.large)
    }
}

struct NavRow: View {
    let label: String
    let onClick: () -> Void
    var subtitle: String?
    var leadingIcon: String?
    var statusColor: Color?

    var body: some View {
        Button(action: onClick) {
            HStack(spacing: 0) {
                if let icon = leadingIcon {
                    Image(systemName: icon)
                        .font(.system(size: 20))
                        .foregroundColor(VColor.onSurfaceVariant)
                        .frame(width: UiDimens.iconLarge, height: UiDimens.iconLarge)
                    Spacer().frame(width: UiDimens.large)
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: UiDimens.compact) {
                        if let c = statusColor {
                            Circle().fill(c).frame(width: UiDimens.medium, height: UiDimens.medium)
                        }
                        Text(label).font(VFont.bodyLarge).foregroundColor(VColor.onSurface).lineLimit(1)
                    }
                    if let s = subtitle {
                        Text(s).font(VFont.bodySmall).foregroundColor(VColor.onSurfaceVariant)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(VColor.onSurfaceVariant)
            }
            .contentShape(Rectangle())
            .padding(.horizontal, UiDimens.standard)
            .padding(.vertical, UiDimens.large)
        }
        .buttonStyle(.plain)
    }
}

struct ActionRow: View {
    let label: String
    let subtitle: String
    let onClick: () -> Void
    var icon = "square.and.arrow.down"

    var body: some View {
        Button(action: onClick) {
            HStack(spacing: UiDimens.large) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(VColor.primary)
                    .frame(width: UiDimens.iconMedium, height: UiDimens.iconMedium)
                VStack(alignment: .leading, spacing: 2) {
                    Text(label).font(VFont.bodyLarge).foregroundColor(VColor.onSurface).lineLimit(1)
                    Text(subtitle).font(VFont.bodySmall).foregroundColor(VColor.onSurfaceVariant).lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
            .padding(.horizontal, UiDimens.standard)
            .padding(.vertical, UiDimens.large)
        }
        .buttonStyle(.plain)
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var onClick: (() -> Void)?

    var body: some View {
        let row = HStack {
            Text(label).font(VFont.bodyMedium).foregroundColor(VColor.onSurfaceVariant)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer().frame(width: UiDimens.standard)
            Text(value).font(VFont.bodyMedium).foregroundColor(VColor.onSurface)
                .multilineTextAlignment(.trailing).lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .contentShape(Rectangle())
        .padding(.horizontal, UiDimens.standard)
        .padding(.vertical, UiDimens.large)
        if let onClick = onClick {
            row.onTapGesture(perform: onClick)
        } else {
            row
        }
    }
}

struct IndicatorInfoRow: View {
    let label: String
    let indicatorColor: Color

    var body: some View {
        HStack {
            Text(label).font(VFont.bodyMedium).foregroundColor(VColor.onSurfaceVariant)
            Spacer()
            Circle().fill(indicatorColor).frame(width: UiDimens.medium, height: UiDimens.medium)
        }
        .padding(.horizontal, UiDimens.standard)
        .padding(.vertical, UiDimens.large)
    }
}

struct IconActionItem: View {
    let icon: String
    let label: String
    let onClick: () -> Void
    var enabled = true
    var tint: Color = VColor.onSurfaceVariant

    var body: some View {
        Button(action: onClick) {
            VStack(spacing: UiDimens.xSmall) {
                Image(systemName: icon).font(.system(size: 18)).frame(height: UiDimens.iconMedium)
                Text(label).font(VFont.labelSmall)
            }
            .foregroundColor(tint.opacity(enabled ? 1 : 0.38))
            .padding(UiDimens.medium)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

struct DialogIconActionRow<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        HStack { content() }
            .frame(maxWidth: .infinity)
            .padding(.vertical, UiDimens.medium)
    }
}

// MARK: - RichText (AnnotatedString.fromHtml for <b> and <br>)

struct RichText: View {
    let text: String

    var body: some View {
        Self.parse(text)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Concatenated Text runs (AttributedString needs iOS 15).
    static func parse(_ html: String) -> Text {
        var out = Text("")
        var bold = false
        var rest = Substring(html.replacingOccurrences(of: "<br>", with: "\n")
            .replacingOccurrences(of: "<br/>", with: "\n"))
        while !rest.isEmpty {
            if rest.hasPrefix("<b>") { bold = true; rest = rest.dropFirst(3); continue }
            if rest.hasPrefix("</b>") { bold = false; rest = rest.dropFirst(4); continue }
            let next = rest.firstIndex(of: "<") ?? rest.endIndex
            let chunkEnd = next == rest.startIndex ? rest.index(after: next) : next
            let piece = Text(String(rest[rest.startIndex..<chunkEnd]))
            out = out + (bold ? piece.font(.system(size: 14, weight: .bold)) : piece)
            rest = rest[chunkEnd...]
        }
        return out
    }
}

// MARK: - Switch (Material 3 look)

struct M3Switch: View {
    let checked: Bool
    let onCheckedChange: (Bool) -> Void
    var enabled = true

    var body: some View {
        Toggle("", isOn: Binding(get: { checked }, set: { onCheckedChange($0) }))
            .labelsHidden()
            .toggleStyle(SwitchToggleStyle(tint: VColor.primary))
            .disabled(!enabled)
    }
}
