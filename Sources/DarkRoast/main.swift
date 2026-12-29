import AppKit

/// For the shortcuts in the settings window; a menu bar app shows no menus of its own.
@MainActor
private func mainMenu(_ delegate: AppDelegate) -> NSMenu {
    let app = NSMenu()
    app.addItem(withTitle: "Settings…", action: #selector(AppDelegate.showSettings), keyEquivalent: ",").target = delegate
    app.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    app.addItem(withTitle: "Quit Dark Roast", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    let main = NSMenu(), item = NSMenuItem()
    item.submenu = app
    main.addItem(item)
    return main
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.mainMenu = mainMenu(delegate)
app.setActivationPolicy(.accessory)
app.run()
