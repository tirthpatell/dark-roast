import AppKit

/// Asks GitHub for the newest release, only when told to.
enum Updates {
    struct Release: Decodable {
        let tag_name: String
        let html_url: URL
    }

    private static let latest = URL(string: "https://api.github.com/repos/tirthpatell/dark-roast/releases/latest")!

    static func isNewer(_ tag: String, than current: String) -> Bool {
        let tag = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        return tag.compare(current, options: .numeric) == .orderedDescending
    }

    @MainActor
    static func check() async {
        let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        let alert = NSAlert()
        var page: URL?
        do {
            let (data, response) = try await URLSession.shared.data(from: latest)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            let release = try JSONDecoder().decode(Release.self, from: data)
            if isNewer(release.tag_name, than: current) {
                page = release.html_url
                alert.messageText = "Dark Roast \(release.tag_name.trimmingPrefix("v")) is available"
                alert.informativeText = "You have \(current)."
                alert.addButton(withTitle: "Download…")
                alert.addButton(withTitle: "Later")
            } else {
                alert.messageText = "Dark Roast is up to date"
                alert.informativeText = "You have \(current), the newest version."
            }
        } catch {
            alert.messageText = "Could not check for updates"
            alert.informativeText = error.localizedDescription
        }
        NSApp.activate()
        if alert.runModal() == .alertFirstButtonReturn, let page { NSWorkspace.shared.open(page) }
    }
}
