import Foundation
import AppKit

class ConfigManager: ObservableObject {
    
    static let shared = ConfigManager()
    
    @Published var config: VPNConfigFile
    
    private init() {
        let configURL = AppPaths.shared.configFileURL
        
        if let loaded = try? Data(contentsOf: configURL) {
            let decoder = JSONDecoder()
            if let decoded = try? decoder.decode(VPNConfigFile.self, from: loaded) {
                self.config = decoded
                return
            }
        }
        
        let bundleURL = Bundle.main.bundleURL.deletingLastPathComponent()
        let bundledConfig = bundleURL.appendingPathComponent("routes.json")
        
        if FileManager.default.fileExists(atPath: bundledConfig.path) {
            if let bundledData = try? Data(contentsOf: bundledConfig) {
                let decoder = JSONDecoder()
                if let decoded = try? decoder.decode(VPNConfigFile.self, from: bundledData) {
                    self.config = decoded
                    saveConfig()
                    return
                }
            }
        }
        
        self.config = VPNConfigFile(
            profiles: [],
            globalSettings: GlobalSettings(
                autoApplyOnConnect: true,
                removeRoutesOnDisconnect: true,
                logLevel: "info"
            )
        )
        saveConfig()
    }
    
    func addProfile(_ profile: VPNProfile) {
        config.profiles.append(profile)
        saveConfig()
    }
    
    func removeProfile(_ profile: VPNProfile) {
        config.profiles.removeAll { $0.id == profile.id }
        config.enabledProfileIds.removeAll { $0 == profile.id.uuidString }
        saveConfig()
    }
    
    func updateProfile(_ profile: VPNProfile) {
        if let index = config.profiles.firstIndex(where: { $0.id == profile.id }) {
            config.profiles[index] = profile
            saveConfig()
        }
    }
    
    func profile(named name: String) -> VPNProfile? {
        config.profiles.first { $0.name == name }
    }
    
    func exportConfig() -> URL? {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "routes.json"
        
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(config)
            try data.write(to: url)
            return url
        } catch {
            AppLogger.shared.log("导出配置失败: \(error)", level: .error)
            return nil
        }
    }
    
    func importConfig(from url: URL) -> Bool {
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            let newConfig = try decoder.decode(VPNConfigFile.self, from: data)
            config = newConfig
            saveConfig()
            return true
        } catch {
            AppLogger.shared.log("导入配置失败: \(error)", level: .error)
            return false
        }
    }
    
    func saveConfig() {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(config)
            try data.write(to: AppPaths.shared.configFileURL, options: .atomic)
        } catch {
            AppLogger.shared.log("保存配置失败: \(error)", level: .error)
        }
    }
}
