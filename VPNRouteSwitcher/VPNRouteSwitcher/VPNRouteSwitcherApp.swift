import SwiftUI
import AppKit

class WindowController: ObservableObject {
    static let shared = WindowController()
    
    private var settingsWindow: NSWindow?
    private var routesWindow: NSWindow?
    private var debugWindow: NSWindow?
    private var aboutWindow: NSWindow?
    
    private init() {}
    
    func openSettings() {
        if let window = settingsWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 420),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "设置"
        window.center()
        window.isReleasedWhenClosed = false
        if #available(macOS 15.0, *) {
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.styleMask.insert(.fullSizeContentView)
        }
        window.contentView = NSHostingView(rootView: SettingsView())
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow = window
    }
    
    func openRoutes() {
        if let window = routesWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 680, height: 450),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "当前路由表"
        window.center()
        window.isReleasedWhenClosed = false
        if #available(macOS 15.0, *) {
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.styleMask.insert(.fullSizeContentView)
        }
        window.contentView = NSHostingView(rootView: RoutesWindowView())
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        routesWindow = window
    }
    
    func openDebug() {
        if let window = debugWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 800, height: 550),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "调试信息"
        window.center()
        window.isReleasedWhenClosed = false
        if #available(macOS 15.0, *) {
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.styleMask.insert(.fullSizeContentView)
        }
        window.contentView = NSHostingView(rootView: DebugView())
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        debugWindow = window
    }
    
    func openAbout() {
        if let window = aboutWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 380),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "关于"
        window.center()
        window.isReleasedWhenClosed = false
        if #available(macOS 15.0, *) {
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.styleMask.insert(.fullSizeContentView)
        }
        window.contentView = NSHostingView(rootView: AboutView())
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        aboutWindow = window
    }
}

@main
struct VPNRouteSwitcherApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        MenuBarExtra("VPN 路由", systemImage: "network") {
            MenuBarContent()
        }
        .menuBarExtraStyle(.window)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        VPNManager.shared.refreshServices()
        NSApp.setActivationPolicy(.accessory)
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        if ConfigManager.shared.config.globalSettings.removeRoutesOnDisconnect {
            RouteManager.shared.removeAppliedRoutes()
        }
    }
}

struct HoverableMenuItem: View {
    let icon: String
    let title: String
    let action: () -> Void
    var color: Color = .primary
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .frame(width: 16)
                Text(title)
                Spacer()
            }
            .foregroundColor(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(isHovered ? Color.gray.opacity(0.15) : Color.clear)
            .cornerRadius(4)
            .onHover { hovering in
                isHovered = hovering
            }
        }
        .buttonStyle(.plain)
    }
}

struct MenuBarContent: View {
    @ObservedObject var configManager = ConfigManager.shared
    @ObservedObject var vpnManager = VPNManager.shared
    @ObservedObject var autoManager = RouteAutoManager.shared
    @ObservedObject var helperManager = PrivilegedHelperManager.shared
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !helperManager.isInstalled {
                AuthorizationPromptView()
                Divider()
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
            }
            
            if configManager.config.profiles.isEmpty {
                Text("暂无配置，请在设置中添加")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            } else {
                ForEach(configManager.config.profiles) { profile in
                    ProfileMenuItem(profile: profile)
                }
                
                if autoManager.routesApplied {
                    Divider()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                    HoverableMenuItem(
                        icon: "trash",
                        title: "清除所有路由",
                        action: { autoManager.removeAllEnabledRoutes() },
                        color: .red
                    )
                }
                
                Divider()
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                
                let connections = vpnManager.allVPNConnections
                if connections.isEmpty {
                    Text("VPN 未连接")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                } else {
                    ForEach(Array(connections.keys.sorted()), id: \.self) { name in
                        if let conn = connections[name] {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 6, height: 6)
                                Text(conn.serviceName)
                                    .font(.subheadline)
                                    .foregroundColor(.green)
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                        }
                    }
                }
                
                Divider()
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                
                HoverableMenuItem(
                    icon: "arrow.triangle.branch",
                    title: "查看路由表",
                    action: { WindowController.shared.openRoutes() }
                )
            }
            
            Divider()
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            
            HoverableMenuItem(
                icon: "gearshape",
                title: "设置",
                action: { WindowController.shared.openSettings() }
            )
            
            HoverableMenuItem(
                icon: "ladybug",
                title: "调试信息",
                action: { WindowController.shared.openDebug() }
            )
            
            HoverableMenuItem(
                icon: "info.circle",
                title: "关于",
                action: { WindowController.shared.openAbout() }
            )
            
            if helperManager.isInstalled {
                Divider()
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                HoverableMenuItem(
                    icon: "lock.open",
                    title: "清除授权",
                    action: { try? PrivilegedHelperManager.shared.uninstall() },
                    color: .orange
                )
            }
            
            Divider()
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            
            HoverableMenuItem(
                icon: "power",
                title: "退出",
                action: { NSApplication.shared.terminate(nil) }
            )
        }
        .padding(4)
        .frame(minWidth: 200)
    }
}

struct AuthorizationPromptView: View {
    @ObservedObject var helperManager = PrivilegedHelperManager.shared
    @State private var isAuthorizing = false
    @State private var error: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "lock.shield")
                    .font(.title2)
                    .foregroundColor(.blue)
                VStack(alignment: .leading, spacing: 2) {
                    Text("需要授权")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text("首次使用需授权，只需一次即可管理路由")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            
            Button(action: authorize) {
                HStack {
                    if isAuthorizing {
                        ProgressView()
                            .scaleEffect(0.7)
                    }
                    Text(isAuthorizing ? "授权中..." : "点击授权")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .disabled(isAuthorizing)
            
            if let error = error {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
        .padding(10)
        .background(Color.gray.opacity(0.08))
        .cornerRadius(6)
        .padding(.horizontal, 2)
    }
    
    private func authorize() {
        isAuthorizing = true
        error = nil
        
        DispatchQueue.global().async {
            do {
                try PrivilegedHelperManager.shared.install()
                DispatchQueue.main.async {
                    isAuthorizing = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.error = "授权失败: \(error.localizedDescription)"
                    isAuthorizing = false
                }
            }
        }
    }
}

struct DebugView: View {
    var body: some View {
        TabView {
            VPNServicesTab()
                .tabItem {
                    Label("VPN 服务", systemImage: "network")
                }
            LogTab()
                .tabItem {
                    Label("应用日志", systemImage: "doc.text")
                }
        }
        .frame(width: 800, height: 550)
    }
}

struct VPNServicesTab: View {
    @State private var output: String = ""
    @State private var isLoading = true
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            Image(systemName: "list.bullet.clipboard")
                                .font(.title3)
                                .foregroundColor(.blue)
                            Text("可用 VPN 服务")
                                .font(.headline)
                        }
                        
                        HStack {
                            Text("\(VPNManager.shared.availableServices.count) 个服务")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    
                    if VPNManager.shared.availableServices.isEmpty {
                        HStack {
                            Spacer()
                            VStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle")
                                    .font(.system(size: 32))
                                    .foregroundColor(.orange)
                                Text("未检测到 VPN 服务")
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 40)
                    } else {
                        VStack(spacing: 8) {
                            ForEach(VPNManager.shared.availableServices, id: \.id) { service in
                                HStack(spacing: 12) {
                                    Image(systemName: service.isEnabled ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .foregroundColor(service.isEnabled ? .green : .red)
                                        .font(.title3)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(service.name)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        Text(service.hardwarePort)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    if !service.isEnabled {
                                        Text("已禁用")
                                            .font(.caption)
                                            .foregroundColor(.red)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 2)
                                            .background(Color.red.opacity(0.1))
                                            .cornerRadius(4)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.gray.opacity(0.05))
                                .cornerRadius(8)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    
                    Divider()
                        .padding(.horizontal, 16)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: "terminal")
                                .foregroundColor(.secondary)
                            Text("networksetup 原始输出")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        if isLoading {
                            HStack {
                                Spacer()
                                ProgressView("加载中...")
                                Spacer()
                            }
                            .padding(.vertical, 20)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                Text(output)
                                    .font(.system(.caption, design: .monospaced))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(12)
                                    .background(Color.gray.opacity(0.08))
                                    .cornerRadius(8)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
        }
        .onAppear {
            loadDebugInfo()
        }
    }
    
    private func loadDebugInfo() {
        isLoading = true
        DispatchQueue.global().async {
            do {
                let output = try ShellExecutor.shared.run("networksetup", arguments: ["-listnetworkserviceorder"])
                DispatchQueue.main.async {
                    self.output = output
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.output = "错误: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
}

struct LogEntry: Identifiable {
    let id = UUID()
    let time: String
    let level: String
    let levelText: String
    let source: String
    let message: String
    let levelColor: Color
    
    init(from line: String) {
        let parts = line.split(separator: " ", maxSplits: 4)
        
        if parts.count >= 5 {
            let rawTimestamp = String(parts[0]).replacingOccurrences(of: "[", with: "").replacingOccurrences(of: "]", with: "")
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: rawTimestamp) {
                let displayFormatter = DateFormatter()
                displayFormatter.dateFormat = "MM-dd HH:mm:ss"
                time = displayFormatter.string(from: date)
            } else {
                formatter.formatOptions = [.withInternetDateTime]
                if let date = formatter.date(from: rawTimestamp) {
                    let displayFormatter = DateFormatter()
                    displayFormatter.dateFormat = "MM-dd HH:mm:ss"
                    time = displayFormatter.string(from: date)
                } else {
                    time = rawTimestamp
                }
            }
            
            level = String(parts[1]).replacingOccurrences(of: "[", with: "").replacingOccurrences(of: "]", with: "")
            source = String(parts[2]).replacingOccurrences(of: "[", with: "").replacingOccurrences(of: "]", with: "")
            let rawMessage = String(parts[4])
            if rawMessage.hasPrefix("- ") {
                message = String(rawMessage.dropFirst(2))
            } else {
                message = rawMessage
            }
        } else {
            time = ""
            level = ""
            source = ""
            message = line
        }
        
        switch level {
        case "ERROR":
            levelText = "ERROR"
            levelColor = .red
        case "WARNING":
            levelText = "WARNING"
            levelColor = .orange
        case "DEBUG":
            levelText = "DEBUG"
            levelColor = .secondary
        default:
            levelText = "INFO"
            levelColor = .blue
        }
    }
}

struct LogTab: View {
    @State private var logEntries: [LogEntry] = []
    @State private var isLoading = true
    @State private var selectedLevel: String = "全部"
    @State private var lastLogCount: Int = 0
    @State private var refreshTask: Task<Void, Never>?
    
    private let levels: [String] = ["全部", "ERROR", "WARNING", "INFO", "DEBUG"]
    
    private var filteredEntries: [LogEntry] {
        guard selectedLevel != "全部" else { return logEntries }
        return logEntries.filter { $0.level == selectedLevel }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "doc.text")
                    .font(.title3)
                    .foregroundColor(.blue)
                Text("应用日志")
                    .font(.headline)
                Spacer()
                Button(action: refreshLogs) {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.plain)
                .help("刷新日志")
                Button(action: clearLogs) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.plain)
                .help("清除日志")
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(levels, id: \.self) { level in
                        Button(action: { selectedLevel = level }) {
                            Text(level)
                                .font(.caption)
                                .fontWeight(selectedLevel == level ? .semibold : .regular)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(selectedLevel == level ? Color.blue.opacity(0.15) : Color.gray.opacity(0.08))
                                .foregroundColor(selectedLevel == level ? .blue : .primary)
                                .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            
            Divider()
                .padding(.vertical, 8)
            
            if isLoading {
                Spacer()
                ProgressView("加载日志...")
                Spacer()
            } else if logEntries.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "doc.text.slash")
                        .font(.system(size: 32))
                        .foregroundColor(.secondary)
                    Text("暂无日志记录")
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        Text("级别")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .frame(width: 50, alignment: .leading)
                        Text("时间")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .frame(width: 130, alignment: .leading)
                        Text("来源")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .frame(width: 130, alignment: .leading)
                        Text("详情")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.gray.opacity(0.06))
                    
                    Divider()
                    
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(filteredEntries.reversed())) { entry in
                                LogEntryRow(entry: entry)
                            }
                        }
                    }
                }
                .background(Color(nsColor: NSColor.controlBackgroundColor))
            }
            
            Divider()
            
            HStack {
                Text("共 \(filteredEntries.count) 条日志")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Text(AppPaths.shared.logDirectory.appendingPathComponent("app.log").path)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(Color.secondary.opacity(0.6))
                    .lineLimit(1)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .task {
            loadLogs()
            startAutoRefresh()
        }
    }
    
    private func loadLogs() {
        isLoading = true
        let lines = AppLogger.shared.getRecentLogs(count: 500)
        let entries = lines.compactMap { line -> LogEntry? in
            guard line.hasPrefix("[") else { return nil }
            return LogEntry(from: line)
        }
        self.logEntries = entries
        self.lastLogCount = entries.count
        self.isLoading = false
    }
    
    private func startAutoRefresh() {
        refreshTask?.cancel()
        refreshTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                guard !Task.isCancelled else { return }
                refreshIfChanged()
            }
        }
    }
    
    private func refreshIfChanged() {
        let lines = AppLogger.shared.getRecentLogs(count: 500)
        let newCount = lines.count
        guard newCount != lastLogCount else { return }
        
        let entries = lines.compactMap { line -> LogEntry? in
            guard line.hasPrefix("[") else { return nil }
            return LogEntry(from: line)
        }
        Task { @MainActor in
            self.logEntries = entries
            self.lastLogCount = newCount
        }
    }
    
    private func refreshLogs() {
        loadLogs()
    }
    
    private func clearLogs() {
        AppLogger.shared.clearLog()
        logEntries = []
        lastLogCount = 0
    }
}

struct LogEntryRow: View {
    let entry: LogEntry
    
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(entry.levelText)
                .font(.system(.caption, design: .monospaced))
                .fontWeight(.semibold)
                .foregroundColor(entry.levelColor)
                .frame(width: 50, alignment: .leading)
            
            Text(entry.time)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 130, alignment: .leading)
            
            Text(entry.source)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(Color.secondary.opacity(0.6))
                .frame(width: 130, alignment: .leading)
                .lineLimit(1)
            
            Text(entry.message)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.gray.opacity(0.04))
    }
}

struct ProfileMenuItem: View {
    let profile: VPNProfile
    @ObservedObject var vpnManager = VPNManager.shared
    @ObservedObject var autoManager = RouteAutoManager.shared
    
    private var isEnabled: Bool {
        autoManager.isProfileEnabled(profile)
    }
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: {
            autoManager.toggleProfile(profile)
        }) {
            HStack(spacing: 8) {
                Image(systemName: isEnabled ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isEnabled ? .green : .secondary)
                    .frame(width: 16)
                VStack(alignment: .leading) {
                    Text(profile.name)
                        .font(.body)
                    if !profile.routes.isEmpty {
                        Text("\(profile.routes.count) 条路由")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
            }
            .foregroundColor(.primary)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(isHovered ? Color.gray.opacity(0.15) : Color.clear)
            .cornerRadius(4)
            .onHover { hovering in
                isHovered = hovering
            }
        }
        .buttonStyle(.plain)
    }
}

struct SettingsView: View {
    @ObservedObject var configManager = ConfigManager.shared
    @ObservedObject var vpnManager = VPNManager.shared
    @State private var selectedProfileId: UUID?
    @State private var showingAddProfile = false
    @State private var editingProfile: VPNProfile?
    
    var selectedProfile: VPNProfile? {
        guard let id = selectedProfileId else { return nil }
        return configManager.config.profiles.first { $0.id == id }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            List(configManager.config.profiles, selection: $selectedProfileId) { profile in
                HStack {
                    VStack(alignment: .leading) {
                        Text(profile.name)
                            .font(.headline)
                        if profile.vpnServiceName.isEmpty {
                            Text("无 VPN（仅路由规则）")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else {
                            Text(profile.vpnServiceName)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                    Text("\(profile.routes.count) 条路由")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 2)
                .tag(profile.id)
            }
            .listStyle(.inset)
            
            Divider()
            
            HStack {
                Button("添加配置") {
                    showingAddProfile = true
                }
                Button("编辑") {
                    if let p = selectedProfile {
                        editingProfile = p
                    }
                }
                .disabled(selectedProfile == nil)
                
                Button("删除") {
                    if let p = selectedProfile {
                        configManager.removeProfile(p)
                        selectedProfileId = nil
                    }
                }
                .disabled(selectedProfile == nil)
                
                Spacer()
                
                Button("导入配置") {
                    let panel = NSOpenPanel()
                    panel.allowedContentTypes = [.json]
                    if panel.runModal() == .OK, let url = panel.url {
                        _ = configManager.importConfig(from: url)
                    }
                }
                
                Button("导出配置") {
                    _ = configManager.exportConfig()
                }
            }
            .padding()
        }
        .frame(width: 600, height: 400)
        .sheet(isPresented: $showingAddProfile) {
            ProfileEditorView(profile: nil) { newProfile in
                configManager.addProfile(newProfile)
                showingAddProfile = false
            }
        }
        .sheet(item: $editingProfile) { profile in
            ProfileEditorView(profile: profile) { updatedProfile in
                configManager.updateProfile(updatedProfile)
                editingProfile = nil
            }
        }
    }
}

struct ProfileEditorView: View {
    @Environment(\.dismiss) var dismiss
    
    @State var name: String
    @State var vpnServiceName: String
    @State var routes: [RouteEntry]
    @State var autoConnect: Bool
    @State var newRouteNetwork: String = ""
    @State var newRouteDescription: String = ""
    @State var profileId: UUID
    
    let onSave: (VPNProfile) -> Void
    
    init(profile: VPNProfile?, onSave: @escaping (VPNProfile) -> Void) {
        self.onSave = onSave
        if let p = profile {
            _name = State(initialValue: p.name)
            _vpnServiceName = State(initialValue: p.vpnServiceName)
            _routes = State(initialValue: p.routes)
            _autoConnect = State(initialValue: p.autoConnect)
            _profileId = State(initialValue: p.id)
        } else {
            _name = State(initialValue: "")
            _vpnServiceName = State(initialValue: "")
            _routes = State(initialValue: [])
            _autoConnect = State(initialValue: false)
            _profileId = State(initialValue: UUID())
        }
    }
    
    var body: some View {
        VStack {
            Form {
                TextField("配置名称（如：公司 VPN）", text: $name)
                
                VPNServicePicker(selectedName: $vpnServiceName)
                
                Section("路由规则") {
                    if routes.isEmpty {
                        Text("暂无路由规则，请添加")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    
                    ForEach(Array(routes.enumerated()), id: \.element.id) { index, route in
                        HStack {
                            Text(route.network)
                                .font(.system(.body, design: .monospaced))
                            if !route.description.isEmpty {
                                Text(route.description)
                                    .foregroundColor(.secondary)
                                    .font(.caption)
                            }
                            Spacer()
                            Button(action: {
                                routes.remove(at: index)
                            }) {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundColor(.red)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    
                    Divider()
                    
                    HStack {
                        TextField("网段（如 10.0.0.0/8）", text: $newRouteNetwork)
                            .textFieldStyle(.roundedBorder)
                        TextField("描述", text: $newRouteDescription)
                            .textFieldStyle(.roundedBorder)
                        Button(action: addRoute) {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.blue)
                        }
                        .buttonStyle(.plain)
                        .disabled(newRouteNetwork.isEmpty || !RouteEntry.validateCIDR(newRouteNetwork.trimmingCharacters(in: .whitespaces)))
                    }
                    
                    if !newRouteNetwork.isEmpty && !RouteEntry.validateCIDR(newRouteNetwork.trimmingCharacters(in: .whitespaces)) {
                        Text("网段格式无效，请使用 CIDR 格式（如 10.0.0.0/8）")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }
            .padding()
            
            HStack {
                Spacer()
                Button("取消") {
                    dismiss()
                }
                Button("保存") {
                    let profile = VPNProfile(
                        id: profileId,
                        name: name,
                        vpnServiceName: vpnServiceName,
                        routes: routes,
                        autoConnect: autoConnect
                    )
                    onSave(profile)
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding()
        }
        .frame(width: 500)
    }
    
    private func addRoute() {
        let trimmed = newRouteNetwork.trimmingCharacters(in: .whitespaces)
        guard RouteEntry.validateCIDR(trimmed) else {
            return
        }
        
        let route = RouteEntry(
            network: trimmed,
            description: newRouteDescription.trimmingCharacters(in: .whitespaces)
        )
        routes.append(route)
        newRouteNetwork = ""
        newRouteDescription = ""
    }
}

struct VPNServicePicker: View {
    @Binding var selectedName: String
    @ObservedObject var vpnManager: VPNManager
    
    init(selectedName: Binding<String>) {
        self._selectedName = selectedName
        self.vpnManager = VPNManager.shared
    }
    
    var body: some View {
        Section("VPN 服务") {
            Text("从下方选择，或手动输入名称（留空表示不连接 VPN）")
                .font(.caption)
                .foregroundColor(.secondary)
            
            TextField("VPN 服务名称", text: $selectedName)
                .textFieldStyle(.roundedBorder)
            
            if vpnManager.availableServices.isEmpty {
                Divider()
                Text("未检测到系统 VPN 服务")
                    .font(.caption)
                    .foregroundColor(.orange)
                Text("请在「系统设置 > 网络」中添加 VPN")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Divider()
                Text("系统 VPN 服务（点击选择）：")
                    .font(.caption)
                    .foregroundColor(.secondary)
                ForEach(vpnManager.availableServices, id: \.id) { service in
                    Button(action: {
                        selectedName = service.name
                    }) {
                        HStack {
                            Image(systemName: selectedName == service.name ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(selectedName == service.name ? .blue : .secondary)
                            VStack(alignment: .leading) {
                                Text(service.name)
                                    .font(.body)
                                Text(service.hardwarePort)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if !service.isEnabled {
                                Text("已禁用")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, 2)
                }
            }
        }
    }
}

struct RoutesWindowView: View {
    @State private var routes: [RouteStatus] = []
    @State private var isLoading = false
    @State private var searchText = ""
    
    private var filteredRoutes: [RouteStatus] {
        guard !searchText.isEmpty else { return routes }
        let query = searchText.lowercased()
        return routes.filter {
            $0.network.lowercased().contains(query) ||
            $0.gateway.lowercased().contains(query) ||
            $0.interface.lowercased().contains(query)
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("搜索网段、网关或接口", text: $searchText)
                        .textFieldStyle(.plain)
                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.gray.opacity(0.08))
                .cornerRadius(8)
                
                Spacer()
                
                Button(action: loadRoutes) {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.plain)
                .help("刷新")
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)
            
            if isLoading {
                Spacer()
                ProgressView("加载中...")
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(Array(filteredRoutes.enumerated()), id: \.offset) { index, route in
                            RouteRowView(route: route, isEven: index % 2 == 0)
                        }
                    }
                    .padding(.horizontal, 12)
                }
                .background(Color(nsColor: NSColor.controlBackgroundColor))
            }
            
            Divider()
            
            HStack {
                Text("共 \(filteredRoutes.count) 条路由")
                    .font(.caption)
                    .foregroundColor(.secondary)
                if !searchText.isEmpty {
                    Text("(筛选自 \(routes.count) 条)")
                        .font(.caption)
                        .foregroundColor(Color.secondary.opacity(0.6))
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .frame(width: 680, height: 450)
        .onAppear(perform: loadRoutes)
    }
    
    private func loadRoutes() {
        isLoading = true
        DispatchQueue.global().async {
            routes = RouteManager.shared.getCurrentRoutes()
            DispatchQueue.main.async {
                isLoading = false
            }
        }
    }
}

struct RouteRowView: View {
    let route: RouteStatus
    let isEven: Bool
    
    var body: some View {
        HStack(spacing: 16) {
            Text(route.network)
                .font(.system(.body, design: .monospaced))
                .fontWeight(.medium)
                .frame(minWidth: 140, alignment: .leading)
            
            Spacer()
            
            Text(route.gateway)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(minWidth: 110, alignment: .leading)
            
            Text(route.interface)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(minWidth: 70, alignment: .leading)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(isEven ? Color.clear : Color.gray.opacity(0.04))
        .cornerRadius(4)
    }
}

struct AboutTab: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "network")
                .font(.system(size: 48))
                .foregroundColor(.blue)
            
            Text("VPN 路由切换器")
                .font(.title)
            
            Text("版本 1.0.0")
                .foregroundColor(.secondary)
            
            Text("通过菜单栏快速切换 VPN 路由规则")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
            
            Divider()
            
            VStack(spacing: 8) {
                Text("安全特性")
                    .font(.headline)
                VStack(alignment: .leading, spacing: 4) {
                    Text("• 退出应用时自动清除路由")
                    Text("• 仅允许白名单内的系统命令")
                    Text("• 网段输入格式验证")
                    Text("• 所有路由变更可追踪、可回滚")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
            
            Divider()
            
            VStack(spacing: 8) {
                Text("配置文件位置")
                    .font(.caption)
                Text(AppPaths.shared.configFileURL.path)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
            }
        }
        .padding()
    }
}

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(systemName: "network")
                        .font(.system(size: 36))
                        .foregroundColor(.blue)
                    VStack(alignment: .leading) {
                        Text("VPN 路由切换器")
                            .font(.title2)
                            .fontWeight(.semibold)
                        Text("版本 1.0.0")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Divider()
                
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        Image(systemName: "doc.badge.gearshape")
                            .foregroundColor(.blue)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("配置文件")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("存储所有 VPN 配置和路由规则")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(AppPaths.shared.configFileURL.path)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    HStack(spacing: 10) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .foregroundColor(.orange)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("日志文件")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("记录应用运行时的关键事件和错误")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(AppPaths.shared.logDirectory.path)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    HStack(spacing: 10) {
                        Image(systemName: "lock.shield")
                            .foregroundColor(.green)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("授权文件")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("sudoers 配置，允许无密码执行路由命令")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("/etc/sudoers.d/vpnrouteswitcher")
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Divider()
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("安全特性")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    VStack(alignment: .leading, spacing: 4) {
                        Label("退出应用时自动清除路由", systemImage: "checkmark.circle.fill")
                        Label("仅允许白名单内的系统命令", systemImage: "checkmark.circle.fill")
                        Label("网段输入格式验证", systemImage: "checkmark.circle.fill")
                        Label("事件驱动监控，零轮询", systemImage: "checkmark.circle.fill")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
            }
            .padding()
        }
        .frame(width: 460, height: 360)
    }
}
