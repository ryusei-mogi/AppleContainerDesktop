import AppKit
import Foundation

let outputPath = CommandLine.arguments.dropFirst().first ?? "Assets/AppIcon.png"
let size = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()
let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue

func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(red: red / 255, green: green / 255, blue: blue / 255, alpha: alpha)
}

func drawLinearGradient(
    in context: CGContext,
    path: CGPath,
    colors: [CGColor],
    start: CGPoint,
    end: CGPoint
) {
    context.saveGState()
    context.addPath(path)
    context.clip()
    let gradient = CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: nil)!
    context.drawLinearGradient(gradient, start: start, end: end, options: [])
    context.restoreGState()
}

func roundedRect(_ rect: CGRect, radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func polygon(_ points: [CGPoint]) -> CGPath {
    let path = CGMutablePath()
    guard let first = points.first else { return path }
    path.move(to: first)
    for point in points.dropFirst() {
        path.addLine(to: point)
    }
    path.closeSubpath()
    return path
}

func strokePath(_ context: CGContext, _ path: CGPath, color strokeColor: CGColor, width: CGFloat) {
    context.saveGState()
    context.addPath(path)
    context.setStrokeColor(strokeColor)
    context.setLineWidth(width)
    context.setLineJoin(.round)
    context.strokePath()
    context.restoreGState()
}

func fillPath(_ context: CGContext, _ path: CGPath, color fillColor: CGColor) {
    context.saveGState()
    context.addPath(path)
    context.setFillColor(fillColor)
    context.fillPath()
    context.restoreGState()
}

func drawLine(_ context: CGContext, from start: CGPoint, to end: CGPoint, color lineColor: CGColor, width: CGFloat) {
    context.saveGState()
    context.setStrokeColor(lineColor)
    context.setLineWidth(width)
    context.setLineCap(.round)
    context.move(to: start)
    context.addLine(to: end)
    context.strokePath()
    context.restoreGState()
}

func drawContainerFaceLines(_ context: CGContext) {
    let lineColor = color(207, 250, 255, 0.28)
    let strongLine = color(210, 255, 240, 0.52)

    for index in 0..<5 {
        let offset = CGFloat(index) * 36
        drawLine(
            context,
            from: CGPoint(x: 305, y: 490 - offset),
            to: CGPoint(x: 502, y: 408 - offset),
            color: lineColor,
            width: 7
        )
        drawLine(
            context,
            from: CGPoint(x: 532, y: 408 - offset),
            to: CGPoint(x: 726, y: 490 - offset),
            color: lineColor,
            width: 7
        )
    }

    drawLine(context, from: CGPoint(x: 380, y: 527), to: CGPoint(x: 380, y: 328), color: strongLine, width: 6)
    drawLine(context, from: CGPoint(x: 500, y: 471), to: CGPoint(x: 500, y: 254), color: strongLine, width: 7)
    drawLine(context, from: CGPoint(x: 620, y: 527), to: CGPoint(x: 620, y: 328), color: strongLine, width: 6)
}

let bytesPerRow = size * 4
let data = NSMutableData(length: size * bytesPerRow)!
let context = CGContext(
    data: data.mutableBytes,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: bytesPerRow,
    space: colorSpace,
    bitmapInfo: bitmapInfo
)!

context.setAllowsAntialiasing(true)
context.setShouldAntialias(true)
context.clear(CGRect(x: 0, y: 0, width: size, height: size))

let canvas = CGRect(x: 0, y: 0, width: size, height: size)
let iconRect = CGRect(x: 38, y: 38, width: 948, height: 948)
let iconPath = roundedRect(iconRect, radius: 218)

drawLinearGradient(
    in: context,
    path: iconPath,
    colors: [
        color(17, 23, 31),
        color(21, 50, 62),
        color(24, 111, 122)
    ],
    start: CGPoint(x: 150, y: 1020),
    end: CGPoint(x: 900, y: 40)
)

context.saveGState()
context.addPath(iconPath)
context.clip()

let glowGradient = CGGradient(
    colorsSpace: colorSpace,
    colors: [
        color(35, 244, 213, 0.35),
        color(35, 244, 213, 0.0)
    ] as CFArray,
    locations: [0, 1]
)!
context.drawRadialGradient(
    glowGradient,
    startCenter: CGPoint(x: 330, y: 755),
    startRadius: 0,
    endCenter: CGPoint(x: 330, y: 755),
    endRadius: 610,
    options: []
)

let lowerGlow = CGGradient(
    colorsSpace: colorSpace,
    colors: [
        color(118, 255, 123, 0.26),
        color(118, 255, 123, 0.0)
    ] as CFArray,
    locations: [0, 1]
)!
context.drawRadialGradient(
    lowerGlow,
    startCenter: CGPoint(x: 710, y: 300),
    startRadius: 0,
    endCenter: CGPoint(x: 710, y: 300),
    endRadius: 430,
    options: []
)

context.restoreGState()

strokePath(context, iconPath, color: color(210, 255, 252, 0.18), width: 4)

context.saveGState()
context.setShadow(offset: CGSize(width: 0, height: -34), blur: 46, color: color(0, 0, 0, 0.45))
let base = roundedRect(CGRect(x: 247, y: 207, width: 540, height: 112), radius: 56)
fillPath(context, base, color: color(10, 22, 30, 0.62))
context.restoreGState()

let backTop = polygon([
    CGPoint(x: 332, y: 660),
    CGPoint(x: 506, y: 744),
    CGPoint(x: 700, y: 660),
    CGPoint(x: 523, y: 578)
])
let top = polygon([
    CGPoint(x: 280, y: 576),
    CGPoint(x: 510, y: 692),
    CGPoint(x: 754, y: 576),
    CGPoint(x: 512, y: 468)
])
let left = polygon([
    CGPoint(x: 280, y: 576),
    CGPoint(x: 512, y: 468),
    CGPoint(x: 512, y: 254),
    CGPoint(x: 280, y: 354)
])
let right = polygon([
    CGPoint(x: 512, y: 468),
    CGPoint(x: 754, y: 576),
    CGPoint(x: 754, y: 354),
    CGPoint(x: 512, y: 254)
])

context.saveGState()
context.setShadow(offset: CGSize(width: 0, height: -26), blur: 38, color: color(0, 0, 0, 0.55))
drawLinearGradient(
    in: context,
    path: backTop,
    colors: [color(31, 214, 201), color(30, 95, 117)],
    start: CGPoint(x: 320, y: 755),
    end: CGPoint(x: 730, y: 585)
)
context.restoreGState()

drawLinearGradient(
    in: context,
    path: left,
    colors: [color(41, 197, 190), color(24, 75, 99), color(18, 38, 55)],
    start: CGPoint(x: 230, y: 610),
    end: CGPoint(x: 525, y: 230)
)

drawLinearGradient(
    in: context,
    path: right,
    colors: [color(17, 112, 132), color(19, 64, 86), color(9, 25, 39)],
    start: CGPoint(x: 755, y: 610),
    end: CGPoint(x: 500, y: 235)
)

drawLinearGradient(
    in: context,
    path: top,
    colors: [color(109, 255, 231), color(41, 203, 196), color(30, 84, 110)],
    start: CGPoint(x: 310, y: 710),
    end: CGPoint(x: 760, y: 495)
)

strokePath(context, backTop, color: color(202, 255, 249, 0.20), width: 4)
strokePath(context, left, color: color(218, 255, 250, 0.32), width: 5)
strokePath(context, right, color: color(210, 255, 244, 0.24), width: 5)
strokePath(context, top, color: color(236, 255, 251, 0.38), width: 5)

drawContainerFaceLines(context)

let terminalPlate = roundedRect(CGRect(x: 392, y: 372, width: 186, height: 98), radius: 22)
drawLinearGradient(
    in: context,
    path: terminalPlate,
    colors: [color(8, 18, 27, 0.95), color(16, 42, 54, 0.95)],
    start: CGPoint(x: 390, y: 470),
    end: CGPoint(x: 580, y: 360)
)
strokePath(context, terminalPlate, color: color(132, 255, 224, 0.34), width: 3)
drawLine(context, from: CGPoint(x: 424, y: 437), to: CGPoint(x: 462, y: 419), color: color(125, 255, 133, 0.92), width: 8)
drawLine(context, from: CGPoint(x: 472, y: 414), to: CGPoint(x: 534, y: 414), color: color(194, 248, 255, 0.62), width: 8)
drawLine(context, from: CGPoint(x: 424, y: 390), to: CGPoint(x: 515, y: 390), color: color(194, 248, 255, 0.38), width: 7)

for point in [
    CGPoint(x: 692, y: 404),
    CGPoint(x: 650, y: 386),
    CGPoint(x: 609, y: 368)
] {
    context.saveGState()
    context.setShadow(offset: .zero, blur: 12, color: color(126, 255, 120, 0.70))
    context.setFillColor(color(125, 255, 113))
    context.fillEllipse(in: CGRect(x: point.x - 8, y: point.y - 8, width: 16, height: 16))
    context.restoreGState()
}

let highlight = polygon([
    CGPoint(x: 322, y: 590),
    CGPoint(x: 510, y: 684),
    CGPoint(x: 709, y: 590),
    CGPoint(x: 512, y: 502)
])
context.saveGState()
context.addPath(highlight)
context.setBlendMode(.screen)
context.setFillColor(color(255, 255, 255, 0.08))
context.fillPath()
context.restoreGState()

let innerShine = roundedRect(CGRect(x: 82, y: 82, width: 860, height: 860), radius: 180)
strokePath(context, innerShine, color: color(255, 255, 255, 0.10), width: 2)

guard let image = context.makeImage() else {
    fputs("Failed to create icon image\n", stderr)
    exit(1)
}

let rep = NSBitmapImageRep(cgImage: image)
rep.size = NSSize(width: size, height: size)
guard let png = rep.representation(using: .png, properties: [:]) else {
    fputs("Failed to encode PNG\n", stderr)
    exit(1)
}

let outputURL = URL(fileURLWithPath: outputPath)
try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
try png.write(to: outputURL)
print(outputURL.path)
