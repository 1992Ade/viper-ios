// Port of ui/screens/debug/LogEntry.kt, DebugLogState.kt and DebugLogDialog.kt
// (ViPER4Android).
//
// Android reads driver logs from `su logcat`. Here the driver is ViPERDSP in
// this process, which writes "[ViPER][LEVEL] …" lines to stderr, so
// DriverLogCapture tees stderr and turns those lines into driver entries.

import SwiftUI

enum LogSource { case app, driver }
enum LogLevel { case info, debug, warn, error, unknown }

struct LogEntry: Identifiable {
    let id = UUID()
    let source: LogSource
    let level: LogLevel
    let category: String?
    let tag: String?
    let message: String
    let raw: String
}

enum LogParser {
    private static let appHeader = try! NSRegularExpression(
        pattern: #"^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3} \[([^\]]+)\]\[([^\]]+)\] (.*)$"#)
    private static let driverHeader = try! NSRegularExpression(
        pattern: #"^\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3}\s+([VDIWEF])/([^(]+?)\s*\(\s*\d+\):\s?(.*)$"#)

    private static func groups(_ re: NSRegularExpression, _ line: String) -> [String]? {
        let ns = line as NSString
        guard let m = re.firstMatch(in: line, range: NSRange(location: 0, length: ns.length)) else { return nil }
        return (1..<m.numberOfRanges).map { ns.substring(with: m.range(at: $0)) }
    }

    static func parseApp(_ line: String) -> LogEntry {
        guard let g = groups(appHeader, line) else {
            return LogEntry(source: .app, level: .unknown, category: nil, tag: nil, message: line, raw: line)
        }
        return LogEntry(source: .app, level: mapAppLevel(g[1]), category: g[0], tag: nil, message: g[2], raw: line)
    }

    static func parseDriver(_ line: String) -> LogEntry? {
        guard let g = groups(driverHeader, line) else { return nil }
        return LogEntry(source: .driver, level: mapDriverLevel(g[0]), category: nil,
                        tag: g[1].trimmingCharacters(in: .whitespaces), message: g[2], raw: line)
    }

    private static func mapAppLevel(_ t: String) -> LogLevel {
        switch t.uppercased() {
        case "ERROR": return .error
        case "WARN": return .warn
        case "INFO": return .info
        case "DEBUG": return .debug
        default: return .unknown
        }
    }

    private static func mapDriverLevel(_ t: String) -> LogLevel {
        switch t {
        case "E", "F": return .error
        case "W": return .warn
        case "I": return .info
        case "D", "V": return .debug
        default: return .unknown
        }
    }
}

/// Tees the process stderr and keeps the ViPERDSP lines, logcat-formatted.
final class DriverLogCapture {
    static let shared = DriverLogCapture()

    private let lock = NSLock()
    private var buffer: [String] = []
    private var listener: ((String) -> Void)?
    private var started = false
    private let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "MM-dd HH:mm:ss.SSS"
        return f
    }()

    func start() {
        guard !started else { return }
        started = true
        var fds: [Int32] = [0, 0]
        guard pipe(&fds) == 0 else { return }
        let original = dup(STDERR_FILENO)
        dup2(fds[1], STDERR_FILENO)
        close(fds[1])
        let readFd = fds[0]
        let pid = getpid()
        Thread.detachNewThread { [weak self] in
            var pending = Data()
            var chunk = [UInt8](repeating: 0, count: 4096)
            while true {
                let n = read(readFd, &chunk, chunk.count)
                if n <= 0 { break }
                _ = chunk.withUnsafeBytes { write(original, $0.baseAddress, n) }
                pending.append(contentsOf: chunk[0..<n])
                while let nl = pending.firstIndex(of: 0x0A) {
                    let lineData = pending[pending.startIndex..<nl]
                    pending.removeSubrange(pending.startIndex...nl)
                    if let line = String(data: lineData, encoding: .utf8) { self?.ingest(line, pid) }
                }
            }
        }
    }

    private func ingest(_ line: String, _ pid: Int32) {
        // "[ViPER][LEVEL] message" from ViPERDSP/include/log.h
        guard line.hasPrefix("[ViPER][") else { return }
        let rest = line.dropFirst("[ViPER][".count)
        guard let close = rest.firstIndex(of: "]") else { return }
        let level = rest[rest.startIndex..<close]
        let message = rest[rest.index(after: close)...].trimmingCharacters(in: .whitespaces)
        let code: String = {
            switch level {
            case "ERROR": return "E"
            case "WARN": return "W"
            case "DEBUG": return "D"
            default: return "I"
            }
        }()
        let formatted = "\(formatter.string(from: Date())) \(code)/ViPER   (\(pid)): \(message)"
        lock.lock()
        buffer.append(formatted)
        if buffer.count > 2000 { buffer.removeFirst(buffer.count - 2000) }
        let l = listener
        lock.unlock()
        l?(formatted)
    }

    func attach(_ l: ((String) -> Void)?, replay: Bool) -> [String] {
        lock.lock()
        defer { lock.unlock() }
        listener = l
        return replay ? buffer : []
    }

    func clear() {
        lock.lock()
        buffer.removeAll()
        lock.unlock()
    }
}

final class DebugLogState: ObservableObject {
    private static let maxBufferedEntries = 2000

    @Published private(set) var visibleEntries: [LogEntry] = []
    @Published private(set) var totalCount = 0
    @Published private(set) var appStreamError: String?
    @Published private(set) var driverStreamError: String?

    private var pending: [LogEntry] = []
    private let lock = NSLock()
    private var timer: Timer?

    func start(includeFileHistory: Bool) {
        FileLogger.setListener { [weak self] line in self?.enqueue(LogParser.parseApp(line)) }
        if includeFileHistory { loadAppHistory() }
        let history = DriverLogCapture.shared.attach({ [weak self] line in
            if let e = LogParser.parseDriver(line) { self?.enqueue(e) }
        }, replay: includeFileHistory)
        history.compactMap(LogParser.parseDriver).forEach(enqueue)
        timer = Timer.scheduledTimer(withTimeInterval: 0.032, repeats: true) { [weak self] _ in self?.commit() }
    }

    func clear() {
        FileLogger.clearLogs()
        DriverLogCapture.shared.clear()
        lock.lock()
        pending.removeAll()
        lock.unlock()
        visibleEntries.removeAll()
        totalCount = 0
    }

    func shutdown() {
        FileLogger.setListener(nil)
        _ = DriverLogCapture.shared.attach(nil, replay: false)
        timer?.invalidate()
        timer = nil
    }

    private func enqueue(_ e: LogEntry) {
        lock.lock()
        pending.append(e)
        lock.unlock()
    }

    private func loadAppHistory() {
        guard let file = FileLogger.getLogFile() else { return }
        DispatchQueue.global(qos: .utility).async { [weak self] in
            do {
                let text = try String(contentsOf: file, encoding: .utf8)
                for line in text.components(separatedBy: "\n") where !line.trimmingCharacters(in: .whitespaces).isEmpty {
                    self?.enqueue(LogParser.parseApp(line))
                }
            } catch {
                DispatchQueue.main.async { self?.appStreamError = error.localizedDescription }
            }
        }
    }

    private func commit() {
        lock.lock()
        let batch = pending
        pending.removeAll()
        lock.unlock()
        guard !batch.isEmpty else { return }
        visibleEntries.append(contentsOf: batch)
        let overflow = visibleEntries.count - Self.maxBufferedEntries
        if overflow > 0 { visibleEntries.removeFirst(overflow) }
        totalCount = visibleEntries.count
    }
}

private enum SourceFilter: CaseIterable { case all, app, driver }
private enum LevelFilter: CaseIterable { case all, info, debug, warn, error }

struct DebugLogDialog: View {
    let onDisableDebug: () -> Void
    let onDismiss: () -> Void

    @StateObject private var state = DebugLogState()
    @State private var sourceFilter = SourceFilter.all
    @State private var levelFilter = LevelFilter.all
    @State private var searchQuery = ""
    @EnvironmentObject private var dialogs: DialogHost

    private var filtered: [LogEntry] {
        state.visibleEntries.filter { e in
            matchesSource(e) && matchesLevel(e)
                && (searchQuery.isEmpty || e.raw.range(of: searchQuery, options: .caseInsensitive) != nil)
        }
    }

    var body: some View {
        let entries = filtered
        WideAlertFrame {
            HStack {
                Text(L("debug_log_title")).font(.system(size: 24)).foregroundColor(VColor.onSurface)
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark").font(.system(size: 18)).foregroundColor(VColor.onSurfaceVariant)
                        .frame(width: 40, height: 40)
                }
            }
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").font(.system(size: 14)).foregroundColor(VColor.onSurfaceVariant)
                    TextField(L("debug_search_hint"), text: $searchQuery)
                        .font(VFont.bodySmall)
                        .disableAutocorrection(true)
                        .autocapitalization(.none)
                }
                .padding(.horizontal, 12)
                .frame(height: 44)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(VColor.outline.opacity(0.5), lineWidth: 1))
                .padding(.bottom, UiDimens.medium)
                chipRow(SourceFilter.allCases, selected: sourceFilter, label: sourceLabel, color: colorForSource) {
                    sourceFilter = $0
                }
                chipRow(LevelFilter.allCases, selected: levelFilter, label: levelLabel, color: colorForLevel) {
                    levelFilter = $0
                }
                if state.appStreamError != nil || state.driverStreamError != nil {
                    VStack(alignment: .leading) {
                        if let e = state.appStreamError { Text("App log: \(e)").font(VFont.labelSmall).foregroundColor(VColor.error) }
                        if let e = state.driverStreamError { Text("Driver log: \(e)").font(VFont.labelSmall).foregroundColor(VColor.error) }
                    }
                    .padding(.bottom, UiDimens.xSmall)
                }
                Text("\(entries.count) / \(state.totalCount)")
                    .font(VFont.labelSmall)
                    .foregroundColor(VColor.onSurfaceVariant)
                    .padding(.bottom, UiDimens.xSmall)
                DialogCard {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 0) {
                                ForEach(entries) { entry in
                                    Text(entry.raw)
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(colorForEntry(entry))
                                        .padding(.vertical, UiDimens.hairline)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .id(entry.id)
                                }
                            }
                            .padding(UiDimens.large)
                        }
                        .onChange(of: entries.count) { _ in
                            if let last = entries.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                        }
                    }
                    .frame(height: UIScreen.main.bounds.height * 0.4)
                }
            }
        } buttons: {
            HStack {
                IconActionItem(icon: "xmark.circle", label: L("action_clear"), onClick: state.clear)
                    .frame(maxWidth: .infinity)
                IconActionItem(icon: "square.and.arrow.down", label: L("debug_export_action"), onClick: confirmExport)
                    .frame(maxWidth: .infinity)
                IconActionItem(icon: "nosign", label: L("debug_disable_debug"), onClick: onDisableDebug, tint: VColor.error)
                    .frame(maxWidth: .infinity)
            }
        }
        .onAppear { state.start(includeFileHistory: true) }
        .onDisappear { state.shutdown() }
    }

    private func chipRow<T: Hashable>(_ options: [T], selected: T, label: @escaping (T) -> String,
                                      color: @escaping (T) -> Color?, onSelect: @escaping (T) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: UiDimens.xSmall) {
                ForEach(options, id: \.self) { option in
                    let isSel = option == selected
                    let c = color(option) ?? VColor.onSecondaryContainer
                    Button { onSelect(option) } label: {
                        HStack(spacing: 4) {
                            if isSel { Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)) }
                            Text(label(option)).font(VFont.labelSmall)
                        }
                        .foregroundColor(isSel ? c : VColor.onSurfaceVariant)
                        .padding(.horizontal, 10)
                        .frame(height: UiDimens.chipHeight)
                        .background(RoundedRectangle(cornerRadius: 8).fill(isSel ? c.opacity(0.2) : Color.clear))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(isSel ? Color.clear : VColor.outline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.bottom, UiDimens.xSmall)
    }

    private func confirmExport() {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd_HHmmss"
        let ts = f.string(from: Date())
        var id: UUID?
        let close = { if let id = id { dialogs.dismiss(id) } }
        id = dialogs.present {
            ConfirmDialog(
                title: L("debug_export_title"),
                body: L("debug_export_confirm", "\(ts).app.log", "\(ts).driver.log"),
                confirmLabel: L("debug_export_action"),
                onConfirm: { exportLogs(ts); close() }, onDismiss: close
            )
        }
    }

    /// Written to Documents/ViPER-logs so the files show up in the Files app.
    private func exportLogs(_ ts: String) {
        let fm = FileManager.default
        guard let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let dir = docs.appendingPathComponent("ViPER-logs", isDirectory: true)
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            try state.visibleEntries.filter { $0.source == .app }.map(\.raw).joined(separator: "\n")
                .write(to: dir.appendingPathComponent("\(ts).app.log"), atomically: true, encoding: .utf8)
            try state.visibleEntries.filter { $0.source == .driver }.map(\.raw).joined(separator: "\n")
                .write(to: dir.appendingPathComponent("\(ts).driver.log"), atomically: true, encoding: .utf8)
            dialogs.toast(L("debug_export_done", dir.path), long: true)
        } catch {
            dialogs.toast(L("debug_export_failed"))
        }
    }

    private func matchesSource(_ e: LogEntry) -> Bool {
        switch sourceFilter {
        case .all: return true
        case .app: return e.source == .app
        case .driver: return e.source == .driver
        }
    }

    private func matchesLevel(_ e: LogEntry) -> Bool {
        switch levelFilter {
        case .all: return true
        case .info: return e.level == .info
        case .debug: return e.level == .debug
        case .warn: return e.level == .warn
        case .error: return e.level == .error
        }
    }

    private func sourceLabel(_ o: SourceFilter) -> String {
        switch o {
        case .all: return L("debug_filter_all")
        case .app: return L("debug_filter_app")
        case .driver: return L("debug_filter_driver")
        }
    }

    private func levelLabel(_ o: LevelFilter) -> String {
        switch o {
        case .all: return L("debug_filter_all")
        case .info: return L("debug_filter_info")
        case .debug: return L("debug_filter_debug")
        case .warn: return L("debug_filter_warn")
        case .error: return L("debug_filter_error")
        }
    }

    private func colorForSource(_ o: SourceFilter) -> Color? {
        switch o {
        case .all: return nil
        case .app: return VColor.logSourceApp
        case .driver: return VColor.logSourceDriver
        }
    }

    private func colorForLevel(_ o: LevelFilter) -> Color? {
        switch o {
        case .all: return nil
        case .info: return VColor.logLevelInfo
        case .debug: return VColor.logLevelDebug
        case .warn: return VColor.logLevelWarn
        case .error: return VColor.logLevelError
        }
    }

    private func colorForEntry(_ e: LogEntry) -> Color {
        switch e.level {
        case .error: return VColor.logLevelError
        case .warn: return VColor.logLevelWarn
        case .info: return VColor.logLevelInfo
        case .debug: return VColor.logLevelDebug
        case .unknown: return VColor.onSurface
        }
    }
}
