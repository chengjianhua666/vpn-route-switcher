import SwiftUI

struct GlassBackgroundStyle: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 15.0, *) {
            content
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            content
                .background(Color(nsColor: NSColor.windowBackgroundColor))
        }
    }
}

struct GlassPanelStyle: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 15.0, *) {
            content
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        } else {
            content
                .background(Color.gray.opacity(0.04))
        }
    }
}

struct GlassHeaderStyle: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 15.0, *) {
            content
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        } else {
            content
                .background(Color.gray.opacity(0.06))
        }
    }
}

extension View {
    func glassBackground() -> some View {
        modifier(GlassBackgroundStyle())
    }
    
    func glassPanel() -> some View {
        modifier(GlassPanelStyle())
    }
    
    func glassHeader() -> some View {
        modifier(GlassHeaderStyle())
    }
}
