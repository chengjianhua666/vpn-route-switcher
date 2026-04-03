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
    
    let cornerRadius = imageSize * 0.22
    let bgPath = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)
    
    let bgColor = NSColor(red: 0.16, green: 0.67, blue: 0.93, alpha: 1.0)
    bgPath.addClip()
    bgColor.setFill()
    bgPath.fill()
    
    let cx = imageSize / 2
    let cy = imageSize / 2
    let globeRadius = imageSize * 0.30
    let lineWidth = max(imageSize * 0.022, 1.5)
    
    NSColor(white: 1.0, alpha: 1.0).setStroke()
    NSColor(white: 1.0, alpha: 0.0).setFill()
    
    let globePath = NSBezierPath(ovalIn: CGRect(
        x: cx - globeRadius,
        y: cy - globeRadius,
        width: globeRadius * 2,
        height: globeRadius * 2
    ))
    globePath.lineWidth = lineWidth
    globePath.stroke()
    
    let innerH = globeRadius * 0.5
    let vertEllipse = NSBezierPath(ovalIn: CGRect(
        x: cx - innerH,
        y: cy - globeRadius,
        width: innerH * 2,
        height: globeRadius * 2
    ))
    vertEllipse.lineWidth = lineWidth
    vertEllipse.stroke()
    
    let innerV = globeRadius * 0.5
    let horiEllipse = NSBezierPath(ovalIn: CGRect(
        x: cx - globeRadius,
        y: cy - innerV,
        width: globeRadius * 2,
        height: innerV * 2
    ))
    horiEllipse.lineWidth = lineWidth
    horiEllipse.stroke()
    
    let equator = NSBezierPath()
    equator.move(to: CGPoint(x: cx - globeRadius, y: cy))
    equator.line(to: CGPoint(x: cx + globeRadius, y: cy))
    equator.lineWidth = lineWidth
    equator.stroke()
    
    let meridian = NSBezierPath()
    meridian.move(to: CGPoint(x: cx, y: cy - globeRadius))
    meridian.line(to: CGPoint(x: cx, y: cy + globeRadius))
    meridian.lineWidth = lineWidth
    meridian.stroke()
    
    image.unlockFocus()
    
    let fileName = "icon_\(size)x\(size).png"
    let fileURL = iconSetURL.appendingPathComponent(fileName)
    
    if let tiffData = image.tiffRepresentation,
       let bitmap = NSBitmapImageRep(data: tiffData),
       let pngData = bitmap.representation(using: .png, properties: [:]) {
        try pngData.write(to: fileURL)
    }
    
    let imageDict: [String: Any] = [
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
