import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @Bindable var settings: Settings
    var hasLid = true
    @State private var mayShowActivity = CGPreflightPostEventAccess()
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginProblem: String?

    var body: some View {
        Form {
            Section {
                HStack(spacing: 16) {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 72, height: 72).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Dark Roast").font(.title2.bold())
                        Text("Click the cup in the menu bar to keep your Mac awake. Right-click it for the menu.")
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            Section("While Active") {
                Picker("Default duration", selection: $settings.defaultMinutes) {
                    ForEach(Durations.choices, id: \.self) { Text(Durations.title($0)).tag($0) }
                }
                Toggle(isOn: $settings.displayMayTurnOff) {
                    Text("Let the display turn off")
                    Text("After the time set in System Settings › Lock Screen.")
                }
                Toggle(isOn: $settings.keepAppsActive) {
                    Text("Keep apps active")
                    Text(keepAppsActiveNote)
                }
                .disabled(settings.displayMayTurnOff)
                .onChange(of: settings.keepAppsActive) { _, on in if on { mayShowActivity = CGRequestPostEventAccess() } }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    mayShowActivity = CGPreflightPostEventAccess()
                }
                if hasLid {
                    Toggle(isOn: $settings.ignoreLid) {
                        Text("Stay awake with the lid closed")
                        Text("When plugged in with an external display, even if that display is switched off.")
                    }
                }
            }
            Section("General") {
                Toggle("Open at login", isOn: $opensAtLogin)
                    .onChange(of: opensAtLogin) { _, on in setOpensAtLogin(on) }
                Toggle("Activate when Dark Roast opens", isOn: $settings.activateAtLaunch)
                Toggle("Deactivate when the Mac is put to sleep", isOn: $settings.deactivateOnSleep)
                Toggle("Show this window when Dark Roast opens", isOn: $settings.showAtLaunch)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
        .alert("Open at login could not be changed", isPresented: .constant(loginProblem != nil)) {
            Button("OK") { loginProblem = nil }
        } message: {
            Text(loginProblem ?? "")
        }
    }

    private var keepAppsActiveNote: String {
        if settings.displayMayTurnOff { return "Only works while the display is kept on." }
        if settings.keepAppsActive, !mayShowActivity { return "Allow Dark Roast in System Settings › Privacy & Security › Accessibility." }
        return "Apps such as chat and meetings do not show you as away."
    }

    private func setOpensAtLogin(_ on: Bool) {
        let app = SMAppService.mainApp
        guard on != (app.status == .enabled) else { return }
        do {
            if on { try app.register() } else { try app.unregister() }
        } catch {
            loginProblem = error.localizedDescription
            opensAtLogin = app.status == .enabled
        }
    }
}
