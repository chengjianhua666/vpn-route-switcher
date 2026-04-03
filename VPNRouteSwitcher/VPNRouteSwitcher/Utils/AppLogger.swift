import Foundation
import os.log

enum LogLevel: String {
    case debug = "DEBUG"
    case info = "INFO"
    case warning = "WARNING"
    case error = "ERROR"
}

class AppLogger {
    
    static let shared = AppLogger()
    
    private let subsystem = "com.vpnrouteswitcher"
    private let logFileURL: URL
    
    private init() {
        logFileURL = AppPaths.shared.logDirectory.appendingPathComponent("app.log")
    }
    
    func log(_ message: String, level: LogLevel = .info, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = (file as NSString).lastPathComponent
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let logEntry = "[\(timestamp)] [\(level.rawValue)] [\(fileName):\(line)] \(function) - \(message)\n"
        
        if level == .error || level == .warning {
            os_log("%{public}s", log: OSLog(subsystem: subsystem, category: level.rawValue), type: level == .error ? .error : .default, message)
        }
        
        appendToFile(logEntry)
    }
    
    private func appendToFile(_ entry: String) {
        guard let data = entry.data(using: .utf8) else { return }
        
        if let handle = try? FileHandle(forWritingTo: logFileURL) {
            handle.seekToEndOfFile()
            handle.write(data)
            handle.closeFile()
        } else {
            try? data.write(to: logFileURL)
        }
    }
    
    func getRecentLogs(count: Int = 100) -> [String] {
        guard let content = try? String(contentsOf: logFileURL, encoding: .utf8) else {
            return []
        }
        let lines = content.split(omittingEmptySubsequences: true) { $0.isNewline }
            .map { String($0) }
        return Array(lines.suffix(count))
    }
    
    func clearLog() {
        try? FileManager.default.removeItem(at: logFileURL)
    }
}
