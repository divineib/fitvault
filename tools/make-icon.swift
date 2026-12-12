// file: make-icon.swift
// what: draws fitvault's app icon: a round vault door with a dumbbell as its handle,
//       as frosted glass on green, with soft green edges and a shadow.
//       it's drawn at 4 times the size and then shrunk, so the edges come out smooth.
//       run: xcrun swiftc -O -o /tmp/make-icon tools/make-icon.swift && /tmp/make-icon fitvault/Assets.xcassets/AppIcon.appiconset/icon-1024.png
//       add "book" at the end to draw the docs icon instead: an open book with the dumbbell cut out of it.
// story: us18
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import Foundation

let size = 1024
let scale: CGFloat = 4          // draw this many times bigger, then shrink at the end
let big = Int(CGFloat(size) * scale)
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
    let c = CGContext(data: nil, width: big, height: big, bitsPerComponent: 8, bytesPerRow: 0,
                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: scale, y: scale)   // so all the numbers below stay in 1024 units
    return c
}

// shadows don't follow scaleBy, so their sizes are scaled by hand
func shadow(_ c: CGContext, dx: CGFloat = 0, dy: CGFloat = 0, blur: CGFloat, _ shade: CGColor?) {
    c.setShadow(offset: CGSize(width: dx * scale, height: dy * scale), blur: blur * scale, color: shade)
}

func circle(_ c: CGContext, _ r: CGFloat, at p: CGPoint = center) {
    c.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
}

func bar(_ c: CGContext, _ rect: CGRect, _ radius: CGFloat) {
    c.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    c.fillPath()
}

// true when drawing the docs icon (the open book)
let drawBook = CommandLine.arguments.count > 2 && CommandLine.arguments[2] == "book"

// the open book for the docs icon: two pages that curve up toward the spine,
// with the dumbbell cut out across the middle
func drawBookSymbol(_ c: CGContext, solid: () -> Void, hole: () -> Void) {
    solid()
    for side in [-1.0, 1.0] as [CGFloat] {
        // each page is lowest at the spine and rises toward its outer edge
        let page = CGMutablePath()
        page.move(to: CGPoint(x: 512 + side * 24, y: 250))                                   // spine, bottom
        page.addQuadCurve(to: CGPoint(x: 512 + side * 340, y: 320), control: CGPoint(x: 512 + side * 190, y: 255))
        page.addLine(to: CGPoint(x: 512 + side * 340, y: 760))                                // outer edge
        page.addQuadCurve(to: CGPoint(x: 512 + side * 24, y: 690), control: CGPoint(x: 512 + side * 190, y: 695))
        page.closeSubpath()
        // fill the page, then its rounded outline, as two separate fills so they don't cancel out
        c.addPath(page)
        c.fillPath()
        c.addPath(page.copy(strokingWithWidth: 36, lineCap: .round, lineJoin: .round, miterLimit: 10))
        c.fillPath()
    }
    // the dumbbell, cut out of the pages
    hole()
    bar(c, CGRect(x: 372, y: 484, width: 280, height: 34), 17)
    for side in [-1.0, 1.0] as [CGFloat] {
        bar(c, CGRect(x: 512 + side * 84 - 31, y: 408, width: 62, height: 186), 21)
        bar(c, CGRect(x: 512 + side * 131 - 20, y: 443, width: 40, height: 116), 16)
    }
}

// the shape of the symbol: a thick ring with 8 bolts, and a dumbbell across the middle.
// "solid" fills the symbol, "hole" fills the small hole in the middle of the dial.
func drawSymbol(_ c: CGContext, solid: () -> Void, hole: () -> Void) {
    if drawBook { drawBookSymbol(c, solid: solid, hole: hole); return }
    solid()
    // the ring
    let ring = CGPath(ellipseIn: CGRect(x: 512 - 340, y: 512 - 340, width: 680, height: 680), transform: nil)
    c.addPath(ring.copy(strokingWithWidth: 64, lineCap: .round, lineJoin: .round, miterLimit: 10))
    c.fillPath()
    // 8 bolts around the inside of the ring
    for i in 0..<8 {
        let angle = CGFloat(i) * .pi / 4 + .pi / 8
        circle(c, 25, at: CGPoint(x: 512 + cos(angle) * 262, y: 512 + sin(angle) * 262))
    }
    // the dumbbell: bar, big plates, small plates
    bar(c, CGRect(x: 332, y: 490, width: 360, height: 44), 22)
    for side in [-1.0, 1.0] as [CGFloat] {
        bar(c, CGRect(x: 512 + side * 108 - 40, y: 392, width: 80, height: 240), 26)
        bar(c, CGRect(x: 512 + side * 168 - 25, y: 437, width: 50, height: 150), 20)
    }
    // the dial in the middle
    circle(c, 74)
    hole()
    circle(c, 28)
}

// 1. a mask: white where the symbol is
let maskContext = CGContext(data: nil, width: big, height: big, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
maskContext.scaleBy(x: scale, y: scale)
maskContext.setFillColor(gray: 0, alpha: 1)
maskContext.fill(full)
drawSymbol(maskContext, solid: { maskContext.setFillColor(gray: 1, alpha: 1) },
           hole: { maskContext.setFillColor(gray: 0, alpha: 1) })
let mask = maskContext.makeImage()!

// 2. the opposite: solid everywhere except the symbol (used to shade the symbol's edges)
// it's a light mint, not black, so its soft edge pixels never leave a dark line around the symbol
let mint = color(0xE6FBEF)
let outside = layer()
outside.setFillColor(mint)
outside.fill(full)
drawSymbol(outside, solid: { outside.setBlendMode(.clear) },
           hole: { outside.setBlendMode(.normal); outside.setFillColor(mint) })
let outsideImage = outside.makeImage()!

// 3. the glass symbol: see-through white, brighter at the top, with a crisp light rim
let symbol = layer()
symbol.clip(to: full, mask: mask)
let frost = [color(0xF4FFF9, 0.78), color(0xCFF5E2, 0.42)] as CFArray
symbol.drawLinearGradient(CGGradient(colorsSpace: space, colors: frost, locations: [0, 1])!,
                          start: CGPoint(x: 0, y: 900), end: CGPoint(x: 0, y: 120), options: [])
// a faint darker glow just inside the edge, so it looks like thick glass
shadow(symbol, blur: 14, color(0x0E4A33, 0.18))
symbol.draw(outsideImage, in: full)
shadow(symbol, blur: 0, nil)
// a crisp rim: the outside nudged inward 5 pixels in every direction, painted a deeper mint
let rim = layer()
rim.clip(to: full, mask: mask)
for step in 0..<48 {
    let angle = CGFloat(step) * .pi / 24
    rim.draw(outsideImage, in: full.offsetBy(dx: cos(angle) * 5, dy: sin(angle) * 5))
}
rim.setBlendMode(.sourceIn)
rim.setFillColor(color(0x9ED6BA, 0.95))
rim.fill(full)
symbol.draw(rim.makeImage()!, in: full)
// light from the top, a little shade at the bottom
shadow(symbol, dy: -6, blur: 7, color(0xE6FBEF, 0.35))
symbol.draw(outsideImage, in: full)
shadow(symbol, dy: 7, blur: 10, color(0x0E4A33, 0.35))
symbol.draw(outsideImage, in: full)
let symbolImage = symbol.makeImage()!

// 4. the icon: a green gradient, a soft glow near the top, then the glass symbol with a shadow under it
let icon = layer()
let greens = [color(0x4CC28C), color(0x1F8C5E), color(0x0F6340)] as CFArray
icon.drawLinearGradient(CGGradient(colorsSpace: space, colors: greens, locations: [0, 0.55, 1])!,
                        start: CGPoint(x: 0, y: 1024), end: .zero, options: [])
let glow = [color(0xFFFFFF, 0.14), color(0xFFFFFF, 0)] as CFArray
icon.drawRadialGradient(CGGradient(colorsSpace: space, colors: glow, locations: [0, 1])!,
                        startCenter: CGPoint(x: 512, y: 860), startRadius: 0,
                        endCenter: CGPoint(x: 512, y: 860), endRadius: 600, options: [])
// a see-through darker green border just outside the symbol, 4 pixels wide, like the edge of thick glass
let solidSymbol = layer()
solidSymbol.clip(to: full, mask: mask)
solidSymbol.setFillColor(color(0xFFFFFF))
solidSymbol.fill(full)
let solidImage = solidSymbol.makeImage()!
let border = layer()
for step in 0..<48 {
    let angle = CGFloat(step) * .pi / 24
    border.draw(solidImage, in: full.offsetBy(dx: cos(angle) * 4, dy: sin(angle) * 4))
}
border.setBlendMode(.sourceIn)
border.setFillColor(color(0x2E8A60, 0.6))
border.fill(full)
let borderImage = border.makeImage()!

shadow(icon, dy: -16, blur: 34, color(0x062A1C, 0.40))
icon.draw(borderImage, in: full)
shadow(icon, blur: 0, nil)
icon.draw(symbolImage, in: full)

// 5. shrink the big drawing down to 1024 x 1024 with smooth scaling
let final = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                      space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
final.interpolationQuality = .high
final.draw(icon.makeImage()!, in: full)

let url = URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL
let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, final.makeImage()!, nil)
CGImageDestinationFinalize(dest)
print("ok")
