import Foundation

class PrivilegedHelperManager: ObservableObject {
    
    static let shared = PrivilegedHelperManager()
    
    private let sudoersPath = "/etc/sudoers.d/vpnrouteswitcher"
    
    @Published var isInstalled: Bool = false
    
    private init() {
        checkInstalled()
    }
    
    func checkInstalled() {
        isInstalled = FileManager.default.fileExists(atPath: sudoersPath)
    }
    
    func install() throws {
        let username = NSUserName()
        let sudoersContent = "\(username) ALL=(root) NOPASSWD: /sbin/route add *, /sbin/route delete *, /sbin/route change *\n"
        
        let script = """
        do shell script "echo '\(sudoersContent)' > '\(sudoersPath)' && chmod 440 '\(sudoersPath)' && chown root:wheel '\(sudoersPath)'" with administrator privileges
        """
        try ShellExecutor.shared.runAppleScript(script)
        isInstalled = true
        AppLogger.shared.log("已授权 (sudoers 配置已安装)", level: .info)
    }
    
    func uninstall() throws {
        let script = """
        do shell script "rm -f '\(sudoersPath)'" with administrator privileges
        """
        try ShellExecutor.shared.runAppleScript(script)
        isInstalled = false
        AppLogger.shared.log("已清除授权 (sudoers 配置已删除)", level: .info)
    }
    
    @discardableResult
    func runRouteCommand(_ arguments: [String]) throws -> String {
        guard isInstalled else {
            throw ShellExecutor.ShellError.authorizationFailed
        }
        
        let process = Process()
        let pipe = Pipe()
        let errorPipe = Pipe()
        
        process.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
        process.arguments = ["/sbin/route"] + arguments
        process.standardOutput = pipe
        process.standardError = errorPipe
        
        try process.run()
        process.waitUntilExit()
        
        let outputData = pipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
        
        let output = String(data: outputData, encoding: .utf8)?.trimmingCharacters(in: .newlines) ?? ""
        let error = String(data: errorData, encoding: .utf8)?.trimmingCharacters(in: .newlines) ?? ""
        
        if process.terminationStatus != 0 {
            throw ShellExecutor.ShellError.commandFailed(process.terminationStatus, error.isEmpty ? output : error)
        }
        
        return output
    }
}
