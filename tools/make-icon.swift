// file: make-icon.swift
// what: draws fitvault's app icon: a round vault door with a dumbbell as its handle,
//       in brass on dark green, with soft shading so it looks raised instead of flat.
//       run: xcrun swiftc -o /tmp/make-icon tools/make-icon.swift && /tmp/make-icon fitvault/Assets.xcassets/AppIcon.appiconset/icon-1024.png
// story: us18
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import Foundation

let size = 1024
let full = CGRect(x: 0, y: 0, width: size, height: size)
let center = CGPoint(x: 512, y: 512)
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

// a see-through drawing surface the size of the icon
func layer() -> CGContext {
    CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
              space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}

func circle(_ c: CGContext, _ r: CGFloat, at p: CGPoint = center) {
    c.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
}

func bar(_ c: CGContext, _ rect: CGRect, _ radius: CGFloat) {
    c.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    c.fillPath()
}

// the shape of the symbol: a thick ring with 4 bolts, and a dumbbell across the middle.
// "solid" fills the symbol, "hole" fills the small hole in the middle of the dial.
func drawSymbol(_ c: CGContext, solid: () -> Void, hole: () -> Void) {
    solid()
    // the ring
    let ring = CGPath(ellipseIn: CGRect(x: 512 - 340, y: 512 - 340, width: 680, height: 680), transform: nil)
    c.addPath(ring.copy(strokingWithWidth: 64, lineCap: .round, lineJoin: .round, miterLimit: 10))
    c.fillPath()
    // 4 bolts, two above the dumbbell and two below it
    for degrees in [62.0, 118.0, 242.0, 298.0] as [CGFloat] {
        let angle = degrees * .pi / 180
        circle(c, 28, at: CGPoint(x: 512 + cos(angle) * 248, y: 512 + sin(angle) * 248))
    }
    // the dumbbell: bar, big plates, small plates
    bar(c, CGRect(x: 300, y: 487, width: 424, height: 50), 25)
    for side in [-1.0, 1.0] as [CGFloat] {
        bar(c, CGRect(x: 512 + side * 128 - 44, y: 377, width: 88, height: 270), 32)
        bar(c, CGRect(x: 512 + side * 200 - 28, y: 427, width: 56, height: 170), 24)
    }
    // the dial in the middle
    circle(c, 74)
    hole()
    circle(c, 28)
}

// 1. a mask: white where the symbol is
let maskContext = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
maskContext.setFillColor(gray: 0, alpha: 1)
maskContext.fill(full)
drawSymbol(maskContext, solid: { maskContext.setFillColor(gray: 1, alpha: 1) },
           hole: { maskContext.setFillColor(gray: 0, alpha: 1) })
let mask = maskContext.makeImage()!

// 2. the opposite: solid everywhere except the symbol (used to shade the symbol's edges)
let outside = layer()
outside.setFillColor(color(0x000000))
outside.fill(full)
drawSymbol(outside, solid: { outside.setBlendMode(.clear) },
           hole: { outside.setBlendMode(.normal); outside.setFillColor(color(0x000000)) })
let outsideImage = outside.makeImage()!

// 3. the brass symbol: a gradient, a light edge on top, and a darker edge at the bottom
let symbol = layer()
symbol.clip(to: full, mask: mask)
let brass = [color(0xFBDDA0), color(0xD9A04A), color(0x9A6524)] as CFArray
symbol.drawLinearGradient(CGGradient(colorsSpace: space, colors: brass, locations: [0, 0.5, 1])!,
                          start: CGPoint(x: 0, y: 900), end: CGPoint(x: 0, y: 120), options: [])
symbol.setShadow(offset: CGSize(width: 0, height: -9), blur: 10, color: color(0xFFF6E2, 0.95))
symbol.draw(outsideImage, in: full)
symbol.setShadow(offset: CGSize(width: 0, height: 8), blur: 12, color: color(0x6B4210, 0.6))
symbol.draw(outsideImage, in: full)
let symbolImage = symbol.makeImage()!

// 4. the icon: a dark green gradient, a soft glow near the top, then the symbol with a shadow under it
let icon = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                     space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
let greens = [color(0x2F5E4B), color(0x1A3A2E), color(0x10251D)] as CFArray
icon.drawLinearGradient(CGGradient(colorsSpace: space, colors: greens, locations: [0, 0.55, 1])!,
                        start: CGPoint(x: 0, y: 1024), end: .zero, options: [])
let glow = [color(0xFFFFFF, 0.10), color(0xFFFFFF, 0)] as CFArray
icon.drawRadialGradient(CGGradient(colorsSpace: space, colors: glow, locations: [0, 1])!,
                        startCenter: CGPoint(x: 512, y: 820), startRadius: 0,
                        endCenter: CGPoint(x: 512, y: 820), endRadius: 560, options: [])
icon.setShadow(offset: CGSize(width: 0, height: -22), blur: 40, color: color(0x000000, 0.55))
icon.draw(symbolImage, in: full)

let url = URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL
let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, icon.makeImage()!, nil)
CGImageDestinationFinalize(dest)
print("ok")
