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
            AppLogger.shared.log("配置已禁用: \(profile.name)", level: .info)
        } else {
            enabledIds.append(idString)
            tryApplyRoutesForProfile(profile)
            AppLogger.shared.log("配置已启用: \(profile.name)", level: .info)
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
                    AppLogger.shared.log("VPN 已连接，正在重新应用路由", level: .info)
                    self.reapplyAllEnabledRoutes()
                } else {
                    AppLogger.shared.log("VPN 已断开", level: .info)
                    if ConfigManager.shared.config.globalSettings.removeRoutesOnDisconnect {
                        AppLogger.shared.log("断开连接时自动清除路由", level: .info)
                        self.removeAllRoutes()
                    }
                }
                self.lastVPNConnected = nowConnected
                self.lastVPNConnections = connections
                return
            }
            
            if connections != self.lastVPNConnections {
                self.lastVPNConnections = connections
                AppLogger.shared.log("VPN 连接状态变化，重新应用路由", level: .info)
                self.reapplyAllEnabledRoutes()
            }
        }
        
        debounceWorkItem = workItem
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.5, execute: workItem)
    }
    
    private func tryApplyRoutesForProfile(_ profile: VPNProfile) {
        guard !profile.routes.isEmpty else {
            lastError = nil
            return
        }
        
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
            lastError = "未找到指定的 VPN 连接: \(profile.vpnServiceName)"
            return
        }
        
        removeRoutesForProfile(profile)
        
        var appliedRoutes: [RouteEntry] = []
        for route in profile.routes where route.isValidCIDR {
            do {
                try RouteManager.shared.addRoute(network: route.cidr, gateway: conn.gateway, interface: conn.interface)
                appliedRoutes.append(route)
            } catch {
                AppLogger.shared.log("添加路由失败 \(route.cidr) (配置: \(profile.name)): \(error)", level: .error)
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
