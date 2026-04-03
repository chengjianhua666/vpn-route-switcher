import Foundation

class ShellExecutor {
    
    enum ShellError: Error, LocalizedError {
        case commandFailed(Int32, String)
        case unsafeCommand(String)
        case authorizationFailed
        
        var errorDescription: String? {
            switch self {
            case .commandFailed(let code, let output):
                return "命令执行失败 (退出码 \(code)): \(output)"
            case .unsafeCommand(let cmd):
                return "不安全的命令已被阻止: \(cmd)"
            case .authorizationFailed:
                return "未授权，请先进行授权操作"
            }
        }
    }
    
    static let shared = ShellExecutor()
    
    private let allowedCommands: Set<String> = ["netstat", "networksetup", "ifconfig", "ping", "scutil"]
    
    private init() {}
    
    private func validateArgument(_ arg: String) throws {
        guard !arg.isEmpty else {
            throw ShellError.unsafeCommand("参数不能为空")
        }
        
        let dangerous = [";", "|", "&", "$", "`", "(", ")", "{", "}", "<", ">", "\n", "\r", "'", "\"", "\\"]
        for char in dangerous {
            if arg.contains(char) {
                throw ShellError.unsafeCommand("参数包含危险字符: \(arg)")
            }
        }
    }
    
    func isCommandAllowed(_ command: String) -> Bool {
        allowedCommands.contains(command)
    }
    
    @discardableResult
    func run(_ command: String, arguments: [String] = []) throws -> String {
        guard isCommandAllowed(command) else {
            throw ShellError.unsafeCommand(command)
        }
        
        for arg in arguments {
            try validateArgument(arg)
        }
        
        let process = Process()
        let pipe = Pipe()
        let errorPipe = Pipe()
        
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = [command] + arguments
        
        process.standardOutput = pipe
        process.standardError = errorPipe
        
        try process.run()
        process.waitUntilExit()
        
        let outputData = pipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
        
        let output = String(data: outputData, encoding: .utf8)?.trimmingCharacters(in: .newlines) ?? ""
        let error = String(data: errorData, encoding: .utf8)?.trimmingCharacters(in: .newlines) ?? ""
        
        if process.terminationStatus != 0 {
            throw ShellError.commandFailed(process.terminationStatus, error.isEmpty ? output : error)
        }
        
        return output
    }
    
    func runAppleScript(_ script: String) throws -> String {
        let process = Process()
        let pipe = Pipe()
        let errorPipe = Pipe()
        
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", script]
        process.standardOutput = pipe
        process.standardError = errorPipe
        
        try process.run()
        process.waitUntilExit()
        
        let outputData = pipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
        
        let output = String(data: outputData, encoding: .utf8)?.trimmingCharacters(in: .newlines) ?? ""
        let error = String(data: errorData, encoding: .utf8)?.trimmingCharacters(in: .newlines) ?? ""
        
        if process.terminationStatus != 0 {
            throw ShellError.commandFailed(process.terminationStatus, error.isEmpty ? output : error)
        }
        
        return output
    }
}
