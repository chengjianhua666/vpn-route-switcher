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
    
    let cornerRadius = imageSize * 0.2
    
    let bgRect = rect.insetBy(dx: 0, dy: 0)
    let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: cornerRadius, yRadius: cornerRadius)
    
    let bgGradient = NSGradient(colors: [
        NSColor(red: 0.15, green: 0.45, blue: 0.85, alpha: 1.0),
        NSColor(red: 0.1, green: 0.35, blue: 0.75, alpha: 1.0)
    ])!
    bgPath.addClip()
    bgGradient.draw(in: bgRect, angle: 135)
    
    let padding = imageSize * 0.2
    let iconRect = rect.insetBy(dx: padding, dy: padding)
    let centerX = iconRect.midX
    let centerY = iconRect.midY
    
    let networkCircleRadius = imageSize * 0.22
    let networkCircle = NSBezierPath(ovalIn: CGRect(
        x: centerX - networkCircleRadius,
        y: centerY - networkCircleRadius,
        width: networkCircleRadius * 2,
        height: networkCircleRadius * 2
    ))
    NSColor(white: 1.0, alpha: 0.95).setFill()
    networkCircle.fill()
    
    let innerCircleRadius = imageSize * 0.12
    let innerCircle = NSBezierPath(ovalIn: CGRect(
        x: centerX - innerCircleRadius,
        y: centerY - innerCircleRadius,
        width: innerCircleRadius * 2,
        height: innerCircleRadius * 2
    ))
    NSColor(red: 0.15, green: 0.45, blue: 0.85, alpha: 1.0).setFill()
    innerCircle.fill()
    
    let dotRadius = imageSize * 0.045
    let dotDistance = imageSize * 0.16
    let angles: [CGFloat] = [0, 2.094, 4.189]
    
    for angle in angles {
        let dotX = centerX + cos(angle) * dotDistance
        let dotY = centerY + sin(angle) * dotDistance
        
        let dotRect = CGRect(
            x: dotX - dotRadius,
            y: dotY - dotRadius,
            width: dotRadius * 2,
            height: dotRadius * 2
        )
        let dotPath = NSBezierPath(ovalIn: dotRect)
        NSColor(white: 1.0, alpha: 0.9).setFill()
        dotPath.fill()
        
        let lineWidth = imageSize * 0.025
        let linePath = NSBezierPath()
        linePath.move(to: CGPoint(x: centerX, y: centerY))
        linePath.line(to: CGPoint(x: dotX, y: dotY))
        NSColor(white: 1.0, alpha: 0.5).setStroke()
        linePath.lineWidth = lineWidth
        linePath.lineCapStyle = .round
        linePath.stroke()
    }
    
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
