import AppKit
import SwiftUI
import XCTest
@testable import DarkRoast

/// Draws the settings and the menu bar icon into PNG files, with DARK_ROAST_PICTURES=<folder>. Nothing appears on the screen.
@MainActor
final class Pictures: XCTestCase {
    func testDraw() throws {
        guard let folder = ProcessInfo.processInfo.environment["DARK_ROAST_PICTURES"] else { throw XCTSkip("no folder given") }
        if let icon = NSImage(contentsOfFile: "docs/icon.png") { NSApplication.shared.applicationIconImage = icon }
        let settings = Settings(store: UserDefaults(suiteName: "me.tirth.darkroast.pictures")!)
        for dark in [false, true] {
            let name = dark ? "dark" : "light"
            try draw(SettingsView(settings: settings), dark: dark).write(to: URL(filePath: "\(folder)/settings-\(name).png"))
            (settings.displayMayTurnOff, settings.keepAppsActive) = (false, true)
            try draw(SettingsView(settings: settings), dark: dark).write(to: URL(filePath: "\(folder)/permission-\(name).png"))
            (settings.displayMayTurnOff, settings.keepAppsActive) = (true, false)
            let cups = HStack(spacing: 24) {
                ForEach([false, true], id: \.self) { Image(nsImage: CupImage.make(active: $0)).renderingMode(.template) }
            }
            .padding(12)
            try draw(cups, dark: dark).write(to: URL(filePath: "\(folder)/cups-\(name).png"))
        }
    }

    private func draw(_ view: some View, dark: Bool) throws -> Data {
        let host = NSHostingView(rootView: view.background(Color(nsColor: .windowBackgroundColor)).environment(\.controlActiveState, .key))
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: host.fittingSize), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: .now + 0.3)
        let size = host.bounds.size, scale = 2.0
        let bitmap = try XCTUnwrap(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale), bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ))
        bitmap.size = size
        host.cacheDisplay(in: host.bounds, to: bitmap)
        return try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
    }
}
