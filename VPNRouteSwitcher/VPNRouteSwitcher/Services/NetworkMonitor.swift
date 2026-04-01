import Foundation
import Network

class NetworkMonitor: ObservableObject {
    
    static let shared = NetworkMonitor()
    
    @Published var isVPNConnected: Bool = false
    @Published var currentInterface: String?
    
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitor")
    
    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isVPNConnected = path.usesInterfaceType(.other)
                self?.currentInterface = self?.detectActiveVPNInterface()
            }
        }
        monitor.start(queue: queue)
    }
    
    private func detectActiveVPNInterface() -> String? {
        do {
            let output = try ShellExecutor.shared.run("scutil", arguments: ["--nwi"])
            let lines = output.components(separatedBy: .newlines)
            
            for line in lines {
                if line.contains("VPN") && line.contains("Connected: YES") {
                    return "utun0"
                }
            }
        } catch {
            return nil
        }
        return nil
    }
}
