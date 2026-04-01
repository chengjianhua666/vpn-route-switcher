import Foundation
import Security

class ShellExecutor {
    
    enum ShellError: Error, LocalizedError {
        case commandFailed(Int32, String)
        case unsafeCommand(String)
        case authorizationFailed
        
        var errorDescription: String? {
            switch self {
            case .commandFailed(let code, let output):
                return "Command failed with exit code \(code): \(output)"
            case .unsafeCommand(let cmd):
                return "Unsafe command blocked: \(cmd)"
            case .authorizationFailed:
                return "Failed to obtain administrator privileges"
            }
        }
    }
    
    static let shared = ShellExecutor()
    
    private let allowedCommands: Set<String> = ["route", "netstat", "scutil", "networksetup", "ifconfig", "ping"]
    
    private var authorizationRef: AuthorizationRef?
    
    private init() {
        let status = AuthorizationCreate(nil, nil, [], &authorizationRef)
        if status != errAuthorizationSuccess {
            authorizationRef = nil
        }
    }
    
    deinit {
        if let ref = authorizationRef {
            AuthorizationFree(ref, [])
        }
    }
    
    private func sanitizeArgument(_ arg: String) -> String {
        let dangerous = [";", "|", "&", "$", "`", "(", ")", "{", "}", "<", ">", "\n", "\r"]
        var sanitized = arg
        for char in dangerous {
            sanitized = sanitized.replacingOccurrences(of: char, with: "")
        }
        return sanitized.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    func isCommandAllowed(_ command: String) -> Bool {
        allowedCommands.contains(command)
    }
    
    private func ensureAuthorization() throws {
        guard let ref = authorizationRef else {
            throw ShellError.authorizationFailed
        }
        
        var item = kAuthorizationRightExecute.withCString { name in
            AuthorizationItem(name: name, valueLength: 0, value: nil, flags: 0)
        }
        var rights = withUnsafeMutablePointer(to: &item) { ptr in
            AuthorizationRights(count: 1, items: ptr)
        }
        let flags: AuthorizationFlags = [.interactionAllowed, .extendRights, .preAuthorize]
        
        let status = AuthorizationCopyRights(ref, &rights, nil, flags, nil)
        if status != errAuthorizationSuccess {
            throw ShellError.authorizationFailed
        }
    }
    
    @discardableResult
    func run(_ command: String, arguments: [String] = [], withPrivileges: Bool = false) throws -> String {
        guard isCommandAllowed(command) else {
            throw ShellError.unsafeCommand(command)
        }
        
        let sanitizedArgs = arguments.map(sanitizeArgument)
        
        let process = Process()
        let pipe = Pipe()
        let errorPipe = Pipe()
        
        if withPrivileges {
            try ensureAuthorization()
            
            let scriptArgs = ([command] + sanitizedArgs).map { arg in
                arg.replacingOccurrences(of: "\"", with: "\\\"")
            }.joined(separator: " ")
            
            process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            process.arguments = ["-e", "do shell script \"\(scriptArgs)\" with administrator privileges"]
        } else {
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = [command] + sanitizedArgs
        }
        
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
