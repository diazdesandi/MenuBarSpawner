import SwiftUI

struct AboutView: View {
    @AppStorage("showDockIcon") private var showDockIcon = false
    @State private var launchAtLogin = LaunchAtLogin.isEnabled

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }
    private var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }

    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 96, height: 96)
            } else {
                Image(systemName: "menubar.rectangle")
                    .font(.system(size: 64))
                    .foregroundStyle(.tint)
            }

            Text("MenuBarSpawner")
                .font(.title2.weight(.semibold))
            Text("Version \(version) (\(build))")
                .font(.callout)
                .foregroundStyle(.secondary)

            Text(
                "MenuBarSpawner is a debugging companion for Thaw. It spawns, updates, " +
                "and removes menu bar status items — symbols, custom images, and spacers — " +
                "on demand, either from this window or from scripts driving its local " +
                "control socket, so Thaw's hide/show and layout behavior can be exercised " +
                "without waiting on real system menu extras."
            )
            .font(.callout)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: 460)

            options

            Spacer()

            Text("Control socket: ~/Library/Application Support/MenuBarSpawner/control.sock")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .textSelection(.enabled)
                .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(32)
        .onAppear { launchAtLogin = LaunchAtLogin.isEnabled }
    }

    private var options: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Launch MenuBarSpawner at login", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { _, newValue in LaunchAtLogin.set(newValue) }
            Toggle("Show MenuBarSpawner in Dock", isOn: $showDockIcon)
        }
        .toggleStyle(.checkbox)
        .font(.callout)
        .padding(.top, 8)
    }
}

#if DEBUG
#Preview("About") {
    AboutView()
        .frame(width: 900, height: 640)
}
#endif
