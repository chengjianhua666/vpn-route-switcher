import Foundation
import SystemConfiguration
import Combine

struct VPNConnectionInfo: Equatable {
    let serviceName: String
    let gateway: String
    let interface: String
}

struct VPNService: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let type: String
    let hardwarePort: String
    let device: String
    let isEnabled: Bool
    
    var displayName: String { name }
}

class VPNManager: ObservableObject {
    
    static let shared = VPNManager()
    
    @Published var availableServices: [VPNService] = []
    @Published var connectedVPNService: VPNService?
    @Published var vpnGateway: String?
    @Published var vpnInterface: String?
    @Published var allVPNConnections: [String: VPNConnectionInfo] = [:]
    
    private var store: SCDynamicStore?
    private var runLoopSource: CFRunLoopSource?
    private let queue = DispatchQueue(label: "com.vpnrouteswitcher.vpnmanager", qos: .utility)
    
    private init() {
        refreshServices()
        startVPNMonitor()
    }
    
    deinit {
        stopVPNMonitor()
    }
    
    func refreshServices() {
        queue.async { [weak self] in
            guard let self else { return }
            let services = self.fetchVPNServices()
            let connections = self.parseVPNConnections()
            
            let firstConn = connections.values.first
            let connectedService = firstConn.map { info in
                services.first { $0.name == info.serviceName } ?? VPNService(
                    id: info.interface,
                    name: info.serviceName,
                    type: "VPN",
                    hardwarePort: "",
                    device: info.interface,
                    isEnabled: true
                )
            }
            
            DispatchQueue.main.async {
                self.availableServices = services
                self.allVPNConnections = connections
                self.connectedVPNService = connectedService
                self.vpnGateway = firstConn?.gateway
                self.vpnInterface = firstConn?.interface
            }
        }
    }
    
    func connectVPN(_ service: VPNService) {
        let script = """
        tell application "System Events"
            tell current location of network preferences
                connect service "\(service.name)"
            end tell
        end tell
        """
        try? ShellExecutor.shared.runAppleScript(script)
    }
    
    func disconnectVPN(_ service: VPNService) {
        let script = """
        tell application "System Events"
            tell current location of network preferences
                disconnect service "\(service.name)"
            end tell
        end tell
        """
        try? ShellExecutor.shared.runAppleScript(script)
    }
    
    func getInterfaceForService(_ serviceName: String) -> String? {
        availableServices.first { $0.name == serviceName }?.device
    }
    
    func getAllVPNConnections() -> [String: VPNConnectionInfo] {
        parseVPNConnections()
    }
    
    private func startVPNMonitor() {
        let callback: SCDynamicStoreCallBack = { (_, _, _) in
            VPNManager.shared.refreshServices()
        }
        
        var context = SCDynamicStoreContext(version: 0, info: nil, retain: nil, release: nil, copyDescription: nil)
        store = SCDynamicStoreCreate(kCFAllocatorDefault, "com.vpnrouteswitcher.monitor" as CFString, callback, &context)
        
        guard let store = store else { return }
        
        let keysToWatch: [String] = [
            "State:/Network/Global/IPv4",
            "State:/Network/PPP",
            "State:/Network/IPSec"
        ]
        SCDynamicStoreSetNotificationKeys(store, nil, keysToWatch as CFArray)
        
        runLoopSource = SCDynamicStoreCreateRunLoopSource(kCFAllocatorDefault, store, 0)
        if let source = runLoopSource {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        }
    }
    
    private func stopVPNMonitor() {
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            runLoopSource = nil
        }
        store = nil
    }
    
    private func parseVPNConnections() -> [String: VPNConnectionInfo] {
        var connections: [String: VPNConnectionInfo] = [:]
        
        for service in availableServices {
            do {
                let statusOutput = try ShellExecutor.shared.run("scutil", arguments: ["--nc", "status", service.name])
                
                if statusOutput.hasPrefix("Connected") {
                    let ifaceRegex = try NSRegularExpression(pattern: #"InterfaceName\s*:\s*(\w+)"#)
                    let serverRegex = try NSRegularExpression(pattern: #"ServerAddress\s*:\s*([\d.]+)"#)
                    
                    var iface: String?
                    var gateway: String?
                    
                    if let match = ifaceRegex.firstMatch(in: statusOutput, range: NSRange(statusOutput.startIndex..., in: statusOutput)) {
                        if let range = Range(match.range(at: 1), in: statusOutput) {
                            iface = String(statusOutput[range])
                        }
                    }
                    
                    if let match = serverRegex.firstMatch(in: statusOutput, range: NSRange(statusOutput.startIndex..., in: statusOutput)) {
                        if let range = Range(match.range(at: 1), in: statusOutput) {
                            gateway = String(statusOutput[range])
                        }
                    }
                    
                    if let i = iface, let g = gateway {
                        connections[service.name] = VPNConnectionInfo(
                            serviceName: service.name,
                            gateway: g,
                            interface: i
                        )
                    }
                }
            } catch {
                // 未连接，忽略
            }
        }
        
        return connections
    }
    
    private func fetchVPNServices() -> [VPNService] {
        var services: [VPNService] = []
        
        do {
            let orderOutput = try ShellExecutor.shared.run("networksetup", arguments: ["-listnetworkserviceorder"])
            let allOutput = try ShellExecutor.shared.run("networksetup", arguments: ["-listallnetworkservices"])
            
            let disabledNames = Set(allOutput.components(separatedBy: .newlines)
                .filter { $0.hasPrefix("*") }
                .map { String($0.dropFirst()).trimmingCharacters(in: .whitespaces) })
            
            let nameRegex = try! NSRegularExpression(pattern: #"^\(\d+\)\s+(.+)$"#)
            let portRegex = try! NSRegularExpression(pattern: #"\(Hardware Port:\s*([^,]+),\s*Device:\s*(.*)\)"#)
            
            let lines = orderOutput.components(separatedBy: .newlines)
            var currentName: String?
            
            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                
                if let match = nameRegex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)) {
                    if let r = Range(match.range(at: 1), in: trimmed) {
                        currentName = String(trimmed[r])
                    }
                }
                
                if let match = portRegex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
                   let name = currentName {
                    let portRange = match.range(at: 1)
                    let devRange = match.range(at: 2)
                    
                    guard let portNS = Range(portRange, in: trimmed),
                          let devNS = Range(devRange, in: trimmed) else {
                        currentName = nil
                        continue
                    }
                    
                    let hardwarePort = String(trimmed[portNS]).trimmingCharacters(in: .whitespaces)
                    let device = String(trimmed[devNS]).trimmingCharacters(in: .whitespaces)
                    
                    let isVPN = hardwarePort.lowercased().contains("l2tp") ||
                               hardwarePort.lowercased().contains("ipsec") ||
                               hardwarePort.lowercased().contains("ikev2") ||
                               hardwarePort.lowercased().contains("pptp") ||
                               hardwarePort.lowercased().contains("tailscale") ||
                               hardwarePort.lowercased().contains("wireguard") ||
                               name.lowercased().contains("vpn")
                    
                    if isVPN {
                        let isEnabled = !disabledNames.contains(name)
                        services.append(VPNService(
                            id: name,
                            name: name,
                            type: hardwarePort,
                            hardwarePort: hardwarePort,
                            device: device,
                            isEnabled: isEnabled
                        ))
                    }
                    
                    currentName = nil
                }
            }
        } catch {
            AppLogger.shared.log("获取 VPN 服务失败: \(error)", level: .error)
        }
        
        return services
    }
}
