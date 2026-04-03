import Foundation

class RouteManager {
    
    static let shared = RouteManager()
    
    private var appliedRoutes: [RouteEntry] = []
    private var currentGateway: String?
    private var currentInterface: String?
    
    private init() {}
    
    func addRoute(network: String, gateway: String, interface: String? = nil) throws {
        guard RouteEntry.validateCIDR(network) else {
            throw NSError(domain: "RouteManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "无效的路由网段: \(network)"])
        }
        
        guard !gateway.isEmpty else {
            throw NSError(domain: "RouteManager", code: 2, userInfo: [NSLocalizedDescriptionKey: "网关不能为空"])
        }
        
        let ipPattern = #"^((25[0-5]|2[0-4]\d|[01]?\d\d?)\.){3}(25[0-5]|2[0-4]\d|[01]?\d\d?)$"#
        guard gateway.range(of: ipPattern, options: .regularExpression) != nil else {
            throw NSError(domain: "RouteManager", code: 3, userInfo: [NSLocalizedDescriptionKey: "无效的网关地址: \(gateway)"])
        }
        
        if let interface = interface {
            let ifPattern = #"^[a-zA-Z0-9]+$"#
            guard interface.range(of: ifPattern, options: .regularExpression) != nil else {
                throw NSError(domain: "RouteManager", code: 4, userInfo: [NSLocalizedDescriptionKey: "无效的接口名: \(interface)"])
            }
        }
        
        var args: [String]
        if let interface = interface {
            args = ["add", "-net", network, "-interface", interface]
        } else {
            args = ["add", "-net", network, gateway]
        }
        try executeRoute(args)
        AppLogger.shared.log("已添加路由: \(network) 网关: \(gateway)\(interface.map { " 接口: \($0)" } ?? "")", level: .info)
    }
    
    func deleteRoute(network: String) throws {
        guard RouteEntry.validateCIDR(network) else {
            throw NSError(domain: "RouteManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid CIDR notation: \(network)"])
        }
        try executeRoute(["delete", "-net", network])
        AppLogger.shared.log("已删除路由: \(network)", level: .info)
    }
    
    func applyRoutes(_ entries: [RouteEntry], gateway: String, interface: String? = nil) -> [Result<RouteEntry, Error>] {
        let validEntries = entries.filter { $0.isValidCIDR }
        
        removeAppliedRoutes()
        
        var results: [Result<RouteEntry, Error>] = []
        var successfulRoutes: [RouteEntry] = []
        
        for entry in validEntries {
            do {
                try addRoute(network: entry.cidr, gateway: gateway, interface: interface)
                successfulRoutes.append(entry)
                results.append(.success(entry))
            } catch {
                if let shellError = error as? ShellExecutor.ShellError,
                   case .commandFailed(_, let output) = shellError,
                   output.contains("File exists") {
                    successfulRoutes.append(entry)
                    results.append(.success(entry))
                } else {
                    AppLogger.shared.log("应用路由失败 \(entry.cidr): \(error)", level: .error)
                    results.append(.failure(error))
                }
            }
        }
        
        if !successfulRoutes.isEmpty {
            self.appliedRoutes = successfulRoutes
            self.currentGateway = gateway
            self.currentInterface = interface
            AppLogger.shared.log("已应用 \(successfulRoutes.count) 条路由，网关: \(gateway)", level: .info)
        }
        
        return results
    }
    
    func removeAppliedRoutes() {
        let count = appliedRoutes.count
        for entry in appliedRoutes {
            try? deleteRoute(network: entry.cidr)
        }
        appliedRoutes.removeAll()
        currentGateway = nil
        currentInterface = nil
        if count > 0 {
            AppLogger.shared.log("已清除 \(count) 条已应用路由", level: .info)
        }
    }
    
    var hasAppliedRoutes: Bool {
        !appliedRoutes.isEmpty
    }
    
    var currentlyAppliedRoutes: [RouteEntry] {
        appliedRoutes
    }
    
    func getCurrentRoutes() -> [RouteStatus] {
        do {
            let output = try ShellExecutor.shared.run("netstat", arguments: ["-rn", "-f", "inet"])
            return parseNetstatOutput(output)
        } catch {
            AppLogger.shared.log("获取路由表失败: \(error)", level: .error)
            return []
        }
    }
    
    // MARK: - Private
    
    @discardableResult
    private func executeRoute(_ arguments: [String]) throws -> String {
        try PrivilegedHelperManager.shared.runRouteCommand(arguments)
    }
    
    private func parseNetstatOutput(_ output: String) -> [RouteStatus] {
        var routes: [RouteStatus] = []
        let lines = output.components(separatedBy: .newlines)
        
        var pastHeader = false
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                continue
            }
            if !pastHeader {
                if trimmed.hasPrefix("Destination") || trimmed.hasPrefix("Routing") || trimmed.hasPrefix("Internet") {
                    pastHeader = true
                }
                continue
            }
            
            let parts = line.split(separator: " ").filter { !$0.isEmpty }
            guard parts.count >= 4 else { continue }
            
            let network = String(parts[0])
            let gateway = String(parts[1])
            let interface = parts.count > 3 ? String(parts[3]) : ""
            
            guard !network.isEmpty && !gateway.isEmpty else { continue }
            guard network != "Destination" else { continue }
            
            routes.append(RouteStatus(
                network: network,
                gateway: gateway,
                interface: interface,
                isActive: true
            ))
        }
        
        return routes
    }
}
