// file: make-icon.swift
// what: draws fitvault's app icon from plain shapes (a shield with a lock), no symbol fonts.
//       run: xcrun swiftc -o /tmp/make-icon tools/make-icon.swift && /tmp/make-icon fitvault/Assets.xcassets/AppIcon.appiconset/icon-1024.png
// story: us18
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import Foundation

let size = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
// blue gradient background, lighter at the top
let colors = [CGColor(srgbRed: 0.20, green: 0.55, blue: 1.0, alpha: 1),
              CGColor(srgbRed: 0.0, green: 0.30, blue: 0.80, alpha: 1)] as CFArray
ctx.drawLinearGradient(CGGradient(colorsSpace: space, colors: colors, locations: [0, 1])!,
                       start: CGPoint(x: 0, y: 1024), end: .zero, options: [])

// white shield: flat top with soft corners, sides curving to a point at the bottom
let shield = CGMutablePath()
shield.move(to: CGPoint(x: 512, y: 800))                       // top middle
shield.addQuadCurve(to: CGPoint(x: 760, y: 720), control: CGPoint(x: 640, y: 770))
shield.addQuadCurve(to: CGPoint(x: 780, y: 680), control: CGPoint(x: 780, y: 712))
shield.addLine(to: CGPoint(x: 780, y: 470))
shield.addQuadCurve(to: CGPoint(x: 512, y: 210), control: CGPoint(x: 770, y: 300))   // down to the point
shield.addQuadCurve(to: CGPoint(x: 244, y: 470), control: CGPoint(x: 254, y: 300))
shield.addLine(to: CGPoint(x: 244, y: 680))
shield.addQuadCurve(to: CGPoint(x: 264, y: 720), control: CGPoint(x: 244, y: 712))
shield.addQuadCurve(to: CGPoint(x: 512, y: 800), control: CGPoint(x: 384, y: 770))
shield.closeSubpath()
ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
ctx.addPath(shield)
ctx.fillPath()

// blue lock inside the shield: a rounded body and a shackle
let blue = CGColor(srgbRed: 0.10, green: 0.42, blue: 0.90, alpha: 1)
ctx.setFillColor(blue)
ctx.addPath(CGPath(roundedRect: CGRect(x: 402, y: 330, width: 220, height: 180), cornerWidth: 30, cornerHeight: 30, transform: nil))
ctx.fillPath()
ctx.setStrokeColor(blue)
ctx.setLineWidth(42)
let shackle = CGMutablePath()
shackle.move(to: CGPoint(x: 447, y: 505))
shackle.addLine(to: CGPoint(x: 447, y: 580))
shackle.addArc(center: CGPoint(x: 512, y: 580), radius: 65, startAngle: .pi, endAngle: 0, clockwise: true)
shackle.addLine(to: CGPoint(x: 577, y: 505))
ctx.addPath(shackle)
ctx.strokePath()

let url = URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL
let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
CGImageDestinationFinalize(dest)
print("ok")
