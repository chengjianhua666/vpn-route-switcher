import Foundation

struct VPNProfile: Codable, Identifiable, Equatable, Hashable {
    let id: UUID
    var name: String
    var vpnServiceName: String
    var routes: [RouteEntry]
    var autoConnect: Bool
    
    init(id: UUID = UUID(), name: String, vpnServiceName: String, routes: [RouteEntry], autoConnect: Bool = false) {
        self.id = id
        self.name = name
        self.vpnServiceName = vpnServiceName
        self.routes = routes
        self.autoConnect = autoConnect
    }
}

struct VPNConfigFile: Codable {
    var profiles: [VPNProfile]
    var globalSettings: GlobalSettings
    var enabledProfileIds: [String]
    
    init(profiles: [VPNProfile] = [], globalSettings: GlobalSettings = GlobalSettings(), enabledProfileIds: [String] = []) {
        self.profiles = profiles
        self.globalSettings = globalSettings
        self.enabledProfileIds = enabledProfileIds
    }
}

struct GlobalSettings: Codable {
    var autoApplyOnConnect: Bool
    var removeRoutesOnDisconnect: Bool
    var logLevel: String
    
    init(autoApplyOnConnect: Bool = true, removeRoutesOnDisconnect: Bool = true, logLevel: String = "info") {
        self.autoApplyOnConnect = autoApplyOnConnect
        self.removeRoutesOnDisconnect = removeRoutesOnDisconnect
        self.logLevel = logLevel
    }
}
