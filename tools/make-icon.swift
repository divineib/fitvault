// file: make-icon.swift
// what: draws fitvault's app icon from plain shapes, no symbol fonts.
//       a round vault door with bolts around the edge, and a dumbbell as its handle.
//       run: xcrun swiftc -o /tmp/make-icon tools/make-icon.swift && /tmp/make-icon fitvault/Assets.xcassets/AppIcon.appiconset/icon-1024.png
// story: us18
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import Foundation

let size = 1024
let center = CGPoint(x: 512, y: 512)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!

func color(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

let green = color(0x1D3B30)      // background, dark evergreen
let door = color(0x264D3F)       // the vault door, a bit lighter
let brass = color(0xD9A04A)      // ring, bolts, and dumbbell
let brassDark = color(0xA8742C)  // the shadow side of the brass

// background
ctx.setFillColor(green)
ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))

// the door: a circle with a thick brass ring
let doorRadius: CGFloat = 350
ctx.setFillColor(door)
ctx.fillEllipse(in: CGRect(x: center.x - doorRadius, y: center.y - doorRadius,
                           width: doorRadius * 2, height: doorRadius * 2))
ctx.setStrokeColor(brass)
ctx.setLineWidth(34)
ctx.strokeEllipse(in: CGRect(x: center.x - doorRadius, y: center.y - doorRadius,
                             width: doorRadius * 2, height: doorRadius * 2))

// 8 bolts just inside the ring
let boltRadius: CGFloat = 22
for i in 0..<8 {
    let angle = CGFloat(i) * .pi / 4 + .pi / 8
    let x = center.x + cos(angle) * 282
    let y = center.y + sin(angle) * 282
    ctx.setFillColor(brass)
    ctx.fillEllipse(in: CGRect(x: x - boltRadius, y: y - boltRadius, width: boltRadius * 2, height: boltRadius * 2))
}

// the handle: a dumbbell across the middle of the door
func roundedBar(_ rect: CGRect, radius: CGFloat, fill: CGColor) {
    ctx.setFillColor(fill)
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    ctx.fillPath()
}

// the bar
roundedBar(CGRect(x: 300, y: 494, width: 424, height: 36), radius: 18, fill: brass)
// big plates, then small plates, on each side
for side in [-1.0, 1.0] as [CGFloat] {
    let bigX = center.x + side * 128 - 34
    roundedBar(CGRect(x: bigX, y: 392, width: 68, height: 240), radius: 22, fill: brass)
    let smallX = center.x + side * 196 - 24
    roundedBar(CGRect(x: smallX, y: 432, width: 48, height: 160), radius: 18, fill: brassDark)
}
// the hub in the middle, like a vault dial
ctx.setFillColor(brass)
ctx.fillEllipse(in: CGRect(x: center.x - 62, y: center.y - 62, width: 124, height: 124))
ctx.setFillColor(door)
ctx.fillEllipse(in: CGRect(x: center.x - 26, y: center.y - 26, width: 52, height: 52))

let url = URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL
let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
CGImageDestinationFinalize(dest)
print("ok")
