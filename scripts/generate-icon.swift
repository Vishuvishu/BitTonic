#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// Generates BitTonic's original cross-platform vector brand logo (1024x1024 PNG).
// Symbol: a clean tonic droplet paired with rounded "bit" accents — representing
// a tiny daily tonic for your screen time and developer workflow (generic across OSes).
//
// Usage:
//   swift scripts/generate-icon.swift <output.png>

let args = CommandLine.arguments
guard args.count == 2 else {
    fputs("Usage: swift scripts/generate-icon.swift <output.png>\n", stderr)
    exit(1)
}

let outputPath = args[1]
let size = 1024
let cgSize = CGSize(width: size, height: size)

guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
      let ctx = CGContext(
          data: nil,
          width: size,
          height: size,
          bitsPerComponent: 8,
          bytesPerRow: 0,
          space: colorSpace,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      ) else {
    fputs("Error: Failed to create graphics context.\n", stderr)
    exit(1)
}

func rgba(_ hex: UInt32, _ alpha: CGFloat = 1.0) -> CGColor {
    let r = CGFloat((hex >> 16) & 0xFF) / 255.0
    let g = CGFloat((hex >> 8) & 0xFF) / 255.0
    let b = CGFloat(hex & 0xFF) / 255.0
    return CGColor(colorSpace: colorSpace, components: [r, g, b, alpha])!
}

ctx.clear(CGRect(origin: .zero, size: cgSize))

// Full-canvas rounded brand mark (works cleanly on macOS, Windows, Linux, GitHub & web)
let canvasRect = CGRect(x: 0, y: 0, width: size, height: size)
let canvasShape = CGPath(roundedRect: canvasRect, cornerWidth: 224, cornerHeight: 224, transform: nil)

ctx.saveGState()
ctx.addPath(canvasShape)
ctx.clip()

// Deep slate-forest gradient backdrop
if let bgGradient = CGGradient(
    colorsSpace: colorSpace,
    colors: [rgba(0x162C28), rgba(0x0B1413)] as CFArray,
    locations: [0.0, 1.0]
) {
    ctx.drawLinearGradient(
        bgGradient,
        start: CGPoint(x: 240, y: 1024),
        end: CGPoint(x: 780, y: 0),
        options: []
    )
}

// Soft luminous ambient glow behind the mark
if let glow = CGGradient(
    colorsSpace: colorSpace,
    colors: [rgba(0x34D399, 0.30), rgba(0x38BDF8, 0.12), rgba(0x0B1413, 0.0)] as CFArray,
    locations: [0.0, 0.45, 1.0]
) {
    ctx.drawRadialGradient(
        glow,
        startCenter: CGPoint(x: 512, y: 480),
        startRadius: 30,
        endCenter: CGPoint(x: 512, y: 480),
        endRadius: 460,
        options: []
    )
}

// Subtle hairline inner border for dark-mode separation
ctx.saveGState()
let rim = CGPath(roundedRect: canvasRect.insetBy(dx: 4, dy: 4), cornerWidth: 220, cornerHeight: 220, transform: nil)
ctx.addPath(rim)
ctx.setStrokeColor(rgba(0xA7F3D0, 0.16))
ctx.setLineWidth(8)
ctx.strokePath()
ctx.restoreGState()

// --- Main Brand Mark: Sculpted Tonic Droplet ---
let dropCenterX: CGFloat = 496
let dropTopY: CGFloat = 782
let dropBottomY: CGFloat = 212
let dropHalfWidth: CGFloat = 224

let droplet = CGMutablePath()
droplet.move(to: CGPoint(x: dropCenterX, y: dropTopY))
// Right side curve down to bottom center
droplet.addCurve(
    to: CGPoint(x: dropCenterX + dropHalfWidth, y: 422),
    control1: CGPoint(x: dropCenterX + 54, y: 688),
    control2: CGPoint(x: dropCenterX + dropHalfWidth, y: 552)
)
droplet.addCurve(
    to: CGPoint(x: dropCenterX, y: dropBottomY),
    control1: CGPoint(x: dropCenterX + dropHalfWidth, y: 292),
    control2: CGPoint(x: dropCenterX + 124, y: dropBottomY)
)
// Left side curve back up to top tip
droplet.addCurve(
    to: CGPoint(x: dropCenterX - dropHalfWidth, y: 422),
    control1: CGPoint(x: dropCenterX - 124, y: dropBottomY),
    control2: CGPoint(x: dropCenterX - dropHalfWidth, y: 292)
)
droplet.addCurve(
    to: CGPoint(x: dropCenterX, y: dropTopY),
    control1: CGPoint(x: dropCenterX - dropHalfWidth, y: 552),
    control2: CGPoint(x: dropCenterX - 54, y: 688)
)
droplet.closeSubpath()

// Soft depth shadow under droplet
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 40, color: rgba(0x000000, 0.38))
ctx.addPath(droplet)
ctx.setFillColor(rgba(0x10B981))
ctx.fillPath()
ctx.restoreGState()

// Vibrant aqua -> emerald -> jade gradient fill
ctx.saveGState()
ctx.addPath(droplet)
ctx.clip()
if let dropGrad = CGGradient(
    colorsSpace: colorSpace,
    colors: [rgba(0x5EEAD4), rgba(0x34D399), rgba(0x059669)] as CFArray,
    locations: [0.0, 0.48, 1.0]
) {
    ctx.drawLinearGradient(
        dropGrad,
        start: CGPoint(x: 330, y: 780),
        end: CGPoint(x: 680, y: 210),
        options: []
    )
}

// Smooth inner specular sheen (top-left)
if let sheen = CGGradient(
    colorsSpace: colorSpace,
    colors: [rgba(0xFFFFFF, 0.42), rgba(0xFFFFFF, 0.0)] as CFArray,
    locations: [0.0, 1.0]
) {
    ctx.drawRadialGradient(
        sheen,
        startCenter: CGPoint(x: 410, y: 610),
        startRadius: 10,
        endCenter: CGPoint(x: 420, y: 540),
        endRadius: 230,
        options: []
    )
}

// Crisp curved glass highlight arc on lower-left curve
ctx.saveGState()
let highlightArc = CGMutablePath()
highlightArc.move(to: CGPoint(x: 356, y: 468))
highlightArc.addCurve(
    to: CGPoint(x: 424, y: 312),
    control1: CGPoint(x: 344, y: 398),
    control2: CGPoint(x: 374, y: 340)
)
ctx.addPath(highlightArc)
ctx.setStrokeColor(rgba(0xFFFFFF, 0.58))
ctx.setLineWidth(26)
ctx.setLineCap(.round)
ctx.strokePath()
ctx.restoreGState()

// Crisp dark-tinted internal 4-point spark/tonic glint (gives unmistakable balance)
ctx.saveGState()
let sparkCX: CGFloat = 534
let sparkCY: CGFloat = 460
let outerR: CGFloat = 76
let innerR: CGFloat = 24
let spark = CGMutablePath()
for i in 0..<8 {
    let angle = CGFloat(i) * (.pi / 4.0) - (.pi / 2.0)
    let r = (i % 2 == 0) ? outerR : innerR
    let p = CGPoint(x: sparkCX + cos(angle) * r, y: sparkCY + sin(angle) * r)
    if i == 0 { spark.move(to: p) } else { spark.addLine(to: p) }
}
spark.closeSubpath()
ctx.addPath(spark)
ctx.setFillColor(rgba(0xECFEFF, 0.92))
ctx.fillPath()
ctx.restoreGState()

// End droplet clip
ctx.restoreGState()

// --- Floating Rounded "Bit" Squares (upper-right) ---
func drawRoundedBit(rect: CGRect, radius: CGFloat, topColor: UInt32, bottomColor: UInt32) {
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: rgba(0x000000, 0.28))
    ctx.addPath(path)
    ctx.setFillColor(rgba(topColor))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    if let g = CGGradient(
        colorsSpace: colorSpace,
        colors: [rgba(topColor), rgba(bottomColor)] as CFArray,
        locations: [0.0, 1.0]
    ) {
        ctx.drawLinearGradient(
            g,
            start: CGPoint(x: rect.minX, y: rect.maxY),
            end: CGPoint(x: rect.maxX, y: rect.minY),
            options: []
        )
    }
    ctx.restoreGState()
}

// Primary floating "bit" pixel
drawRoundedBit(
    rect: CGRect(x: 654, y: 690, width: 108, height: 108),
    radius: 30,
    topColor: 0x67E8F9,
    bottomColor: 0x34D399
)

// Smaller companion "bit" pixel
drawRoundedBit(
    rect: CGRect(x: 750, y: 608, width: 58, height: 58),
    radius: 18,
    topColor: 0xA7F3D0,
    bottomColor: 0x5EEAD4
)

// Restore canvas clip
ctx.restoreGState()

guard let cgImage = ctx.makeImage() else {
    fputs("Error: Failed to render CGImage.\n", stderr)
    exit(1)
}

let rep = NSBitmapImageRep(cgImage: cgImage)
guard let pngData = rep.representation(using: .png, properties: [:]) else {
    fputs("Error: Failed to encode PNG data.\n", stderr)
    exit(1)
}

let outputURL = URL(fileURLWithPath: outputPath)
try FileManager.default.createDirectory(
    at: outputURL.deletingLastPathComponent(),
    withIntermediateDirectories: true
)
try pngData.write(to: outputURL)
print("Generated BitTonic logo: \(outputPath)")
