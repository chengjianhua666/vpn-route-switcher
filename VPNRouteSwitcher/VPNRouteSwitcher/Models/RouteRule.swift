import Foundation

enum RouteAction {
    case add
    case delete
}

struct RouteStatus: Equatable, Hashable {
    let network: String
    let gateway: String
    let interface: String
    let isActive: Bool
}

struct RouteEntry: Codable, Identifiable, Equatable, Hashable {
    let id: UUID
    var network: String
    var description: String
    
    var cidr: String {
        network
    }
    
    var isValidCIDR: Bool {
        Self.validateCIDR(network)
    }
    
    init(id: UUID = UUID(), network: String, description: String = "") {
        self.id = id
        self.network = network
        self.description = description
    }
    
    static func validateCIDR(_ cidr: String) -> Bool {
        let components = cidr.split(separator: "/")
        guard components.count == 2 else { return false }
        
        guard let ipString = components.first.map(String.init),
              let maskString = components.last.map(String.init),
              let mask = Int(maskString) else {
            return false
        }
        
        guard mask >= 0 && mask <= 32 else { return false }
        
        let octets = ipString.split(separator: ".")
        guard octets.count == 4 else { return false }
        
        for octet in octets {
            guard let value = Int(octet), value >= 0 && value <= 255 else {
                return false
            }
        }
        
        return true
    }
    
    static func parseCIDR(_ cidr: String) -> (network: UInt32, mask: UInt32)? {
        guard validateCIDR(cidr) else { return nil }
        
        let components = cidr.split(separator: "/")
        let ipString = String(components[0])
        let mask = Int(components[1])!
        
        let octets = ipString.split(separator: ".").compactMap { UInt32($0) }
        guard octets.count == 4 else { return nil }
        
        let network = (octets[0] << 24) | (octets[1] << 16) | (octets[2] << 8) | octets[3]
        let maskValue: UInt32 = mask == 0 ? 0 : (~UInt32(0) << (32 - mask))
        
        return (network & maskValue, maskValue)
    }
}
