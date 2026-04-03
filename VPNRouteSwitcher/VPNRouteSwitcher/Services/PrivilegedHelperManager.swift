import Foundation

class PrivilegedHelperManager: ObservableObject {
    
    static let shared = PrivilegedHelperManager()
    
    private let sudoersPath = "/etc/sudoers.d/vpnrouteswitcher"
    private let allowedRouteActions: Set<String> = ["add", "delete", "change"]
    
    @Published var isInstalled: Bool = false
    
    private init() {
        checkInstalled()
    }
    
    func checkInstalled() {
        isInstalled = FileManager.default.fileExists(atPath: sudoersPath)
    }
    
    func install() throws {
        let username = NSUserName()
        guard username.rangeOfCharacter(from: CharacterSet.alphanumerics.inverted) == nil else {
            throw NSError(domain: "PrivilegedHelper", code: -1, userInfo: [NSLocalizedDescriptionKey: "无效的用户名"])
        }
        
        let sudoersContent = "\(username) ALL=(root) NOPASSWD: /sbin/route add *, /sbin/route delete *, /sbin/route change *\n"
        let command = "echo '\(sudoersContent)' > '\(sudoersPath)' && chmod 440 '\(sudoersPath)' && chown root:wheel '\(sudoersPath)'"
        try runWithAdminPrivileges(command)
        isInstalled = true
        AppLogger.shared.log("已授权 (sudoers 配置已安装)", level: .info)
    }
    
    func uninstall() throws {
        let command = "rm -f '\(sudoersPath)'"
        try runWithAdminPrivileges(command)
        isInstalled = false
        AppLogger.shared.log("已清除授权 (sudoers 配置已删除)", level: .info)
    }
    
    private func runWithAdminPrivileges(_ command: String) throws {
        guard !command.isEmpty else {
            throw NSError(domain: "PrivilegedHelper", code: -1, userInfo: [NSLocalizedDescriptionKey: "命令不能为空"])
        }
        
        let escapedCommand = command.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
        let script = "do shell script \"\(escapedCommand)\" with administrator privileges"
        
        var error: NSDictionary?
        let appleScript = NSAppleScript(source: script)
        let result = appleScript?.executeAndReturnError(&error)
        
        if result == nil {
            let errorMsg = error?[NSAppleScript.errorMessage] as? String ?? "未知错误"
            AppLogger.shared.log("授权操作失败: \(errorMsg)", level: .error)
            throw NSError(domain: "PrivilegedHelper", code: -1, userInfo: [NSLocalizedDescriptionKey: errorMsg])
        }
    }
    
    @discardableResult
    func runRouteCommand(_ arguments: [String]) throws -> String {
        guard isInstalled else {
            throw ShellExecutor.ShellError.authorizationFailed
        }
        
        guard !arguments.isEmpty else {
            throw ShellExecutor.ShellError.unsafeCommand("empty arguments")
        }
        
        guard let action = arguments.first, allowedRouteActions.contains(action) else {
            throw ShellExecutor.ShellError.unsafeCommand("route \(arguments.joined(separator: " "))")
        }
        
        for arg in arguments {
            let dangerous = [";", "|", "&", "$", "`", "(", ")", "{", "}", "<", ">", "\n", "\r", "'", "\"", "\\"]
            for char in dangerous {
                if arg.contains(char) {
                    throw ShellExecutor.ShellError.unsafeCommand("route \(arguments.joined(separator: " "))")
                }
            }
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
