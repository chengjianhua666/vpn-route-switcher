#!/usr/bin/env swift
import AppKit

let sizes = [16, 32, 64, 128, 256, 512, 1024]
let iconSetURL = URL(fileURLWithPath: "VPNRouteSwitcher/VPNRouteSwitcher/Assets.xcassets/AppIcon.appiconset")

try? FileManager.default.createDirectory(at: iconSetURL, withIntermediateDirectories: true)

var contents: [String: Any] = ["images": [], "info": ["version": 1, "author": "xcode"]]
var images: [[String: Any]] = []

for size in sizes {
    let imageSize = CGFloat(size)
    let rect = CGRect(x: 0, y: 0, width: imageSize, height: imageSize)
    
    let image = NSImage(size: rect.size)
    image.lockFocus()
    
    let context = NSGraphicsContext.current!
    
    let bgGradient = NSGradient(colors: [
        NSColor(red: 0.2, green: 0.5, blue: 0.9, alpha: 1.0),
        NSColor(red: 0.1, green: 0.3, blue: 0.7, alpha: 1.0)
    ])!
    bgGradient.draw(in: rect, angle: 135)
    
    let cornerRadius = imageSize * 0.18
    let bgPath = NSBezierPath(roundedRect: rect.insetBy(dx: imageSize * 0.04, dy: imageSize * 0.04), xRadius: cornerRadius, yRadius: cornerRadius)
    NSColor(white: 1.0, alpha: 0.15).setFill()
    bgPath.fill()
    
    let iconSize = imageSize * 0.5
    let iconRect = CGRect(
        x: (imageSize - iconSize) / 2,
        y: (imageSize - iconSize) / 2 + imageSize * 0.05,
        width: iconSize,
        height: iconSize
    )
    
    let globePath = NSBezierPath(ovalIn: iconRect)
    let globeGradient = NSGradient(colors: [
        NSColor(white: 1.0, alpha: 0.95),
        NSColor(white: 0.85, alpha: 0.9)
    ])!
    globeGradient.draw(in: iconRect, angle: 135)
    globePath.fill()
    
    NSColor(white: 1.0, alpha: 0.3).setStroke()
    globePath.lineWidth = imageSize * 0.015
    globePath.stroke()
    
    let lineWidth = imageSize * 0.012
    let lineAlpha: CGFloat = 0.4
    
    let equatorRect = CGRect(
        x: iconRect.minX + iconRect.width * 0.1,
        y: iconRect.midY - lineWidth / 2,
        width: iconRect.width * 0.8,
        height: lineWidth
    )
    NSColor(white: 0.2, alpha: lineAlpha).setFill()
    NSBezierPath(rect: equatorRect).fill()
    
    let meridianPath = NSBezierPath()
    meridianPath.move(to: CGPoint(x: iconRect.midX, y: iconRect.minY + iconRect.height * 0.1))
    meridianPath.curve(
        to: CGPoint(x: iconRect.midX, y: iconRect.maxY - iconRect.height * 0.1),
        controlPoint1: CGPoint(x: iconRect.midX + iconRect.width * 0.25, y: iconRect.midY - iconRect.height * 0.15),
        controlPoint2: CGPoint(x: iconRect.midX + iconRect.width * 0.25, y: iconRect.midY + iconRect.height * 0.15)
    )
    NSColor(white: 0.2, alpha: lineAlpha).setStroke()
    meridianPath.lineWidth = lineWidth
    meridianPath.stroke()
    
    let meridianPath2 = NSBezierPath()
    meridianPath2.move(to: CGPoint(x: iconRect.midX, y: iconRect.minY + iconRect.height * 0.1))
    meridianPath2.curve(
        to: CGPoint(x: iconRect.midX, y: iconRect.maxY - iconRect.height * 0.1),
        controlPoint1: CGPoint(x: iconRect.midX - iconRect.width * 0.25, y: iconRect.midY - iconRect.height * 0.15),
        controlPoint2: CGPoint(x: iconRect.midX - iconRect.width * 0.25, y: iconRect.midY + iconRect.height * 0.15)
    )
    meridianPath2.lineWidth = lineWidth
    meridianPath2.stroke()
    
    let arrowSize = iconRect.width * 0.25
    let arrowY = iconRect.maxY - iconRect.height * 0.22
    let arrowPath = NSBezierPath()
    arrowPath.move(to: CGPoint(x: iconRect.midX, y: arrowY + arrowSize / 2))
    arrowPath.line(to: CGPoint(x: iconRect.midX - arrowSize / 2, y: arrowY - arrowSize / 2))
    arrowPath.line(to: CGPoint(x: iconRect.midX + arrowSize / 2, y: arrowY - arrowSize / 2))
    arrowPath.close()
    NSColor(red: 0.2, green: 0.5, blue: 0.9, alpha: 0.9).setFill()
    arrowPath.fill()
    
    let routeDots: [(CGFloat, CGFloat)] = [
        (0.2, 0.75), (0.35, 0.65), (0.5, 0.55), (0.65, 0.45), (0.8, 0.35)
    ]
    
    for (dx, dy) in routeDots {
        let dotRect = CGRect(
            x: iconRect.minX + iconRect.width * dx - imageSize * 0.015,
            y: iconRect.minY + iconRect.height * dy - imageSize * 0.015,
            width: imageSize * 0.03,
            height: imageSize * 0.03
        )
        NSColor(white: 1.0, alpha: 0.7).setFill()
        NSBezierPath(ovalIn: dotRect).fill()
    }
    
    image.unlockFocus()
    
    let fileName = "icon_\(size)x\(size).png"
    let fileURL = iconSetURL.appendingPathComponent(fileName)
    
    if let tiffData = image.tiffRepresentation,
       let bitmap = NSBitmapImageRep(data: tiffData),
       let pngData = bitmap.representation(using: .png, properties: [:]) {
        try pngData.write(to: fileURL)
    }
    
    var imageDict: [String: Any] = [
        "size": "\(size)x\(size)",
        "idiom": "mac",
        "filename": fileName,
        "scale": "1x"
    ]
    images.append(imageDict)
    
    if size == 16 || size == 32 || size == 128 {
        let scaledSize = size * 2
        let scaledRect = CGRect(x: 0, y: 0, width: CGFloat(scaledSize), height: CGFloat(scaledSize))
        let scaledImage = NSImage(size: scaledRect.size)
        scaledImage.lockFocus()
        image.draw(in: scaledRect)
        scaledImage.unlockFocus()
        
        let scaledFileName = "icon_\(size)x\(size)@2x.png"
        let scaledFileURL = iconSetURL.appendingPathComponent(scaledFileName)
        
        if let tiffData = scaledImage.tiffRepresentation,
           let bitmap = NSBitmapImageRep(data: tiffData),
           let pngData = bitmap.representation(using: .png, properties: [:]) {
            try pngData.write(to: scaledFileURL)
        }
        
        images.append([
            "size": "\(size)x\(size)",
            "idiom": "mac",
            "filename": scaledFileName,
            "scale": "2x"
        ])
    }
}

contents["images"] = images

let contentsURL = iconSetURL.appendingPathComponent("Contents.json")
let jsonData = try JSONSerialization.data(withJSONObject: contents, options: .prettyPrinted)
try jsonData.write(to: contentsURL)

print("Icon set generated at \(iconSetURL.path)")
print("Generated \(images.count) icon files")
