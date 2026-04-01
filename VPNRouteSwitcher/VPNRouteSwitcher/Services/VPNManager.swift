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
            let connectedService = connections.values.first.map { info in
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
                self.vpnGateway = connections.values.first?.gateway
                self.vpnInterface = connections.values.first?.interface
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
        
        do {
            let output = try ShellExecutor.shared.run("scutil", arguments: ["--nwi"])
            let lines = output.components(separatedBy: .newlines)
            
            var currentInterface: String?
            var vpnServer: String?
            
            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                
                let ifaceRegex = try! NSRegularExpression(pattern: #"^(ppp\d+|utun\d+)\s*:"#)
                if let match = ifaceRegex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)) {
                    let range = match.range(at: 1)
                    if let r = Range(range, in: trimmed) {
                        currentInterface = String(trimmed[r])
                        vpnServer = nil
                    }
                }
                
                if line.contains("VPN server") {
                    let parts = line.components(separatedBy: ":")
                    if parts.count > 1 {
                        vpnServer = parts[1].trimmingCharacters(in: .whitespaces)
                    }
                }
                
                if let iface = currentInterface, let server = vpnServer {
                    let matchedService = availableServices.first {
                        $0.device == iface || ($0.device.isEmpty && $0.hardwarePort.lowercased().contains("l2tp"))
                    }
                    let serviceName = matchedService?.name ?? "VPN (\(iface))"
                    connections[serviceName] = VPNConnectionInfo(
                        serviceName: serviceName,
                        gateway: server,
                        interface: iface
                    )
                    currentInterface = nil
                    vpnServer = nil
                }
            }
        } catch {}
        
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
            let portRegex = try! NSRegularExpression(pattern: #"\(Hardware Port:\s*(.+?),\s*Device:\s*(.*?)\)$"#)
            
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
                          let devNS = Range(devRange, in: trimmed) else { continue }
                    
                    let hardwarePort = String(trimmed[portNS])
                    let device = String(trimmed[devNS])
                    
                    let isVPN = hardwarePort.lowercased().contains("l2tp") ||
                               hardwarePort.lowercased().contains("ipsec") ||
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
            AppLogger.shared.log("Failed to fetch VPN services: \(error)", level: .error)
        }
        
        return services
    }
}
