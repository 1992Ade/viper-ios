// Port of utils/FileLogger.kt (ViPER4Android).

import Foundation
import os.log

enum FileLogger {
    private static let maxFileSize: UInt64 = 2 * 1024 * 1024
    private static let logFileName = "viper.log"
    private static let oldLogFileName = "viper.old.log"
    private static let queue = DispatchQueue(label: "viper.filelogger")
    private static let osLog = OSLog(subsystem: "ViPER4Android", category: "ViPER")
    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return f
    }()

    private static var logFile: URL?
    private static var handle: FileHandle?
    private static var listener: ((String) -> Void)?

    static func setListener(_ l: ((String) -> Void)?) {
        queue.async { listener = l }
    }

    static func initialize() {
        queue.sync {
            let fm = FileManager.default
            guard let base = try? fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                         appropriateFor: nil, create: true) else { return }
            let dir = base.appendingPathComponent("ViPER/Log", isDirectory: true)
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
            logFile = dir.appendingPathComponent(logFileName)
            openLogFile()
        }
    }

    private static func openLogFile() {
        guard let file = logFile else { return }
        if !FileManager.default.fileExists(atPath: file.path) {
            FileManager.default.createFile(atPath: file.path, contents: nil)
        }
        handle = try? FileHandle(forWritingTo: file)
        handle?.seekToEndOfFile()
    }

    private static func rotateIfNeeded() {
        guard let file = logFile,
              let size = (try? FileManager.default.attributesOfItem(atPath: file.path))?[.size] as? UInt64,
              size > maxFileSize else { return }
        handle?.closeFile()
        let old = file.deletingLastPathComponent().appendingPathComponent(oldLogFileName)
        try? FileManager.default.removeItem(at: old)
        try? FileManager.default.moveItem(at: file, to: old)
        openLogFile()
    }

    private static func writeRaw(_ line: String) {
        queue.async {
            rotateIfNeeded()
            if let data = line.data(using: .utf8) { handle?.write(data) }
            listener?(line.trimmingCharacters(in: CharacterSet(charactersIn: "\n")))
        }
    }

    private static func log(_ level: String, _ category: String, _ message: String) {
        let timestamp = dateFormatter.string(from: Date())
        writeRaw("\(timestamp) [\(category)][\(level)] \(message)\n")
    }

    static func d(_ category: String, _ message: String) {
        os_log("%{public}@", log: osLog, type: .debug, message)
        log("DEBUG", category, message)
    }

    static func i(_ category: String, _ message: String) {
        os_log("%{public}@", log: osLog, type: .info, message)
        log("INFO", category, message)
    }

    static func w(_ category: String, _ message: String) {
        os_log("%{public}@", log: osLog, type: .default, message)
        log("WARN", category, message)
    }

    static func e(_ category: String, _ message: String, _ error: Error? = nil) {
        os_log("%{public}@", log: osLog, type: .error, message)
        if let error = error {
            log("ERROR", category, "\(message): \(error.localizedDescription)")
        } else {
            log("ERROR", category, message)
        }
    }

    static func clearLogs() {
        queue.async {
            handle?.closeFile()
            handle = nil
            guard let file = logFile else { return }
            let old = file.deletingLastPathComponent().appendingPathComponent(oldLogFileName)
            try? FileManager.default.removeItem(at: old)
            try? FileManager.default.removeItem(at: file)
            openLogFile()
        }
    }

    static func getLogFile() -> URL? { logFile }
}
