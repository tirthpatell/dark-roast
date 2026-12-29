// Makes AppIcon.icns (the fallback for macOS that does not read Assets.car) from AppIcon.icon.
// Usage: swift packaging/make_icns.swift (needs Xcode)
import AppKit

let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("dark-roast-icns-\(getpid())")
let iconset = tmp.appendingPathComponent("AppIcon.iconset")
try! FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: tmp) }

func run(_ tool: String, _ args: [String]) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: tool)
    p.arguments = args
    p.standardOutput = FileHandle.nullDevice
    try! p.run(); p.waitUntilExit()
    precondition(p.terminationStatus == 0, "\(tool) failed")
}

// ictool draws the tile edge to edge; the system only accepts it without a plate
// when it sits in Apple's icon template (824 px tile, 100 px margin, drop shadow on 1024).
let developer = String(decoding: { let p = Process(); let o = Pipe()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/xcode-select"); p.arguments = ["-p"]; p.standardOutput = o
    try! p.run(); p.waitUntilExit(); return o.fileHandleForReading.readDataToEndOfFile() }(), as: UTF8.self)
    .trimmingCharacters(in: .whitespacesAndNewlines)
let ictool = URL(fileURLWithPath: developer).deletingLastPathComponent()
    .appendingPathComponent("Applications/Icon Composer.app/Contents/Executables/ictool").path
let tile = tmp.appendingPathComponent("tile.png")
run(ictool, [dir.appendingPathComponent("AppIcon.icon").path, "--export-image", "--output-file", tile.path,
             "--platform", "macOS", "--rendition", "Default", "--width", "1024", "--height", "1024", "--scale", "1"])
let art = NSBitmapImageRep(data: try! Data(contentsOf: tile))!.cgImage!

for (points, scales) in [(16, [1, 2]), (32, [1, 2]), (128, [1, 2]), (256, [1, 2]), (512, [1, 2])] {
    for scale in scales {
        let px = points * scale, k = CGFloat(px) / 1024
        let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.interpolationQuality = .high
        ctx.setShadow(offset: CGSize(width: 0, height: -10 * k), blur: 20 * k, color: CGColor(gray: 0, alpha: 0.3))
        ctx.draw(art, in: CGRect(x: 100 * k, y: 100 * k, width: 824 * k, height: 824 * k))
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try! NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
            .write(to: iconset.appendingPathComponent(name))
    }
}
run("/usr/bin/iconutil", ["-c", "icns", iconset.path, "-o", dir.appendingPathComponent("AppIcon.icns").path])
print("wrote", dir.appendingPathComponent("AppIcon.icns").path)
