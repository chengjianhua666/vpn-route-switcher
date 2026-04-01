import Foundation

class AppPaths {
    
    static let shared = AppPaths()
    
    let configDirectory: URL
    let configFileURL: URL
    let logDirectory: URL
    
    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        configDirectory = appSupport.appendingPathComponent("com.vpnrouteswitcher", isDirectory: true)
        configFileURL = configDirectory.appendingPathComponent("config.json")
        
        let logs = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first!
            .appendingPathComponent("Logs", isDirectory: true)
        logDirectory = logs.appendingPathComponent("com.vpnrouteswitcher", isDirectory: true)
        
        try? FileManager.default.createDirectory(at: configDirectory, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: logDirectory, withIntermediateDirectories: true)
    }
}
