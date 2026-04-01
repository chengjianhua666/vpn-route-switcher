import Foundation

class RouteManager {
    
    static let shared = RouteManager()
    
    private var appliedRoutes: [RouteEntry] = []
    private var currentGateway: String?
    private var currentInterface: String?
    
    private init() {}
    
    func addRoute(network: String, gateway: String, interface: String? = nil) throws {
        guard RouteEntry.validateCIDR(network) else {
            throw NSError(domain: "RouteManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid CIDR notation: \(network)"])
        }
        
        guard !gateway.isEmpty else {
            throw NSError(domain: "RouteManager", code: 2, userInfo: [NSLocalizedDescriptionKey: "Gateway cannot be empty"])
        }
        
        var args: [String]
        if let interface = interface {
            args = ["add", "-net", network, "-interface", interface]
        } else {
            args = ["add", "-net", network, gateway]
        }
        try executeRoute(args)
    }
    
    func deleteRoute(network: String) throws {
        guard RouteEntry.validateCIDR(network) else {
            throw NSError(domain: "RouteManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid CIDR notation: \(network)"])
        }
        try executeRoute(["delete", "-net", network])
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
                    results.append(.failure(error))
                }
            }
        }
        
        if !successfulRoutes.isEmpty {
            self.appliedRoutes = successfulRoutes
            self.currentGateway = gateway
            self.currentInterface = interface
        }
        
        return results
    }
    
    func removeAppliedRoutes() {
        for entry in appliedRoutes {
            try? deleteRoute(network: entry.cidr)
        }
        appliedRoutes.removeAll()
        currentGateway = nil
        currentInterface = nil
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
        
        for line in lines {
            let parts = line.split(separator: " ").filter { !$0.isEmpty }
            guard parts.count >= 4 else { continue }
            
            let network = String(parts[0])
            let gateway = String(parts[1])
            let interface = parts.count > 3 ? String(parts[3]) : ""
            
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
