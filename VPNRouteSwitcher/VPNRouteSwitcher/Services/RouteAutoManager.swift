import Foundation
import Combine

class RouteAutoManager: ObservableObject {
    
    static let shared = RouteAutoManager()
    
    @Published var routesApplied: Bool = false
    @Published var lastError: String?
    @Published var isVPNConnected: Bool = false
    
    private var lastVPNConnected: Bool = false
    private var lastVPNConnections: [String: VPNConnectionInfo] = [:]
    private var appliedRoutesByProfile: [String: [RouteEntry]] = [:]
    private var cancellables = Set<AnyCancellable>()
    private var debounceWorkItem: DispatchWorkItem?
    
    private init() {
        observeVPNChanges()
    }
    
    private func observeVPNChanges() {
        VPNManager.shared.$allVPNConnections
            .receive(on: DispatchQueue.main)
            .sink { [weak self] connections in
                self?.handleVPNConnectionsChanged(connections)
            }
            .store(in: &cancellables)
    }
    
    var enabledProfiles: [VPNProfile] {
        let enabledIds = Set(ConfigManager.shared.config.enabledProfileIds)
        return ConfigManager.shared.config.profiles.filter { enabledIds.contains($0.id.uuidString) }
    }
    
    func toggleProfile(_ profile: VPNProfile) {
        var enabledIds = ConfigManager.shared.config.enabledProfileIds
        let idString = profile.id.uuidString
        
        if enabledIds.contains(idString) {
            enabledIds.removeAll { $0 == idString }
            removeRoutesForProfile(profile)
        } else {
            enabledIds.append(idString)
            tryApplyRoutesForProfile(profile)
        }
        
        ConfigManager.shared.config.enabledProfileIds = enabledIds
        ConfigManager.shared.saveConfig()
        updateAppliedState()
    }
    
    func isProfileEnabled(_ profile: VPNProfile) -> Bool {
        ConfigManager.shared.config.enabledProfileIds.contains(profile.id.uuidString)
    }
    
    private func handleVPNConnectionsChanged(_ connections: [String: VPNConnectionInfo]) {
        let nowConnected = !connections.isEmpty
        isVPNConnected = nowConnected
        
        debounceWorkItem?.cancel()
        
        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            
            if nowConnected != self.lastVPNConnected {
                if nowConnected {
                    self.reapplyAllEnabledRoutes()
                } else {
                    if ConfigManager.shared.config.globalSettings.removeRoutesOnDisconnect {
                        self.removeAllRoutes()
                    }
                }
                self.lastVPNConnected = nowConnected
                self.lastVPNConnections = connections
                return
            }
            
            if connections != self.lastVPNConnections {
                self.lastVPNConnections = connections
                self.reapplyAllEnabledRoutes()
            }
        }
        
        debounceWorkItem = workItem
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.5, execute: workItem)
    }
    
    private func tryApplyRoutesForProfile(_ profile: VPNProfile) {
        guard !profile.routes.isEmpty else { return }
        
        let connections = VPNManager.shared.getAllVPNConnections()
        guard !connections.isEmpty else {
            lastError = "没有可用的 VPN 连接"
            return
        }
        
        let targetConn: VPNConnectionInfo?
        if !profile.vpnServiceName.isEmpty {
            targetConn = connections[profile.vpnServiceName]
        } else {
            targetConn = connections.values.first
        }
        
        guard let conn = targetConn else {
            return
        }
        
        var appliedRoutes: [RouteEntry] = []
        for route in profile.routes where route.isValidCIDR {
            do {
                try RouteManager.shared.addRoute(network: route.cidr, gateway: conn.gateway, interface: conn.interface)
                appliedRoutes.append(route)
            } catch {
                AppLogger.shared.log("Failed to add route \(route.cidr) for profile \(profile.name): \(error)", level: .error)
            }
        }
        
        if !appliedRoutes.isEmpty {
            appliedRoutesByProfile[profile.id.uuidString] = appliedRoutes
        }
        
        lastError = nil
        updateAppliedState()
    }
    
    private func removeRoutesForProfile(_ profile: VPNProfile) {
        if let routes = appliedRoutesByProfile[profile.id.uuidString] {
            for route in routes {
                try? RouteManager.shared.deleteRoute(network: route.cidr)
            }
            appliedRoutesByProfile.removeValue(forKey: profile.id.uuidString)
        }
        updateAppliedState()
    }
    
    private func reapplyAllEnabledRoutes() {
        removeAllRoutes()
        for profile in enabledProfiles {
            tryApplyRoutesForProfile(profile)
        }
    }
    
    private func removeAllRoutes() {
        for (_, routes) in appliedRoutesByProfile {
            for route in routes {
                try? RouteManager.shared.deleteRoute(network: route.cidr)
            }
        }
        appliedRoutesByProfile.removeAll()
        updateAppliedState()
    }
    
    private func updateAppliedState() {
        routesApplied = !appliedRoutesByProfile.isEmpty
    }
    
    func removeAllEnabledRoutes() {
        removeAllRoutes()
    }
}
