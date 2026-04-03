import Foundation

enum LogLevel: String {
    case info
    case warning
    case error
    case debug
}

class AppLogger {
    
    static let shared = AppLogger()
    
    private static let dateFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    
    let logDirectory: URL
    private let logFileURL: URL
    private let logQueue = DispatchQueue(label: "com.vpnrouteswitcher.logger", qos: .utility)
    
    private init() {
        logDirectory = AppPaths.shared.logDirectory
        logFileURL = logDirectory.appendingPathComponent("app.log")
    }
    
    func log(_ message: String, level: LogLevel = .info, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = (file as NSString).lastPathComponent
        let timestamp = Self.dateFormatter.string(from: Date())
        let entry = "[\(timestamp)] [\(level.rawValue.uppercased())] [\(fileName):\(line)] \(function) - \(message)\n"
        
        logQueue.async { [weak self] in
            self?.appendToFile(entry)
        }
    }
    
    private func appendToFile(_ entry: String) {
        guard let data = entry.data(using: .utf8) else { return }
        
        if let handle = try? FileHandle(forWritingTo: logFileURL) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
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
