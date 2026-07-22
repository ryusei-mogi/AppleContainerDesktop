import SwiftUI

@main
struct AppleContainerDesktopApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .frame(minWidth: 900, minHeight: 640)
        }
        .defaultSize(width: 1180, height: 760)
        .commands {
            CommandMenu("Container") {
                Button("Refresh") {
                    Task { await store.refreshAll() }
                }
                .keyboardShortcut("r", modifiers: [.command])

                Divider()

                Button("Start Services") {
                    Task { await store.startSystem() }
                }
                .disabled(store.isBusy || store.summary.health == .ready)

                Button("Stop Services") {
                    Task { await store.stopSystem() }
                }
                .disabled(store.isBusy || store.summary.health != .ready)
            }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 190, ideal: 220)
        } detail: {
            Group {
                switch store.selection {
                case .dashboard:
                    DashboardView()
                case .containers:
                    ContainersView()
                case .images:
                    ImagesView()
                case .volumes:
                    VolumesView()
                case .networks:
                    NetworksView()
                case .builds:
                    BuildView()
                case .registries:
                    RegistriesView()
                case .commandCenter:
                    CommandCenterView()
                case .diagnostics:
                    DiagnosticsView()
                case .settings:
                    SettingsView()
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    if store.isBusy || store.isRefreshing {
                        HStack(spacing: 7) {
                            ProgressView()
                                .controlSize(.small)
                            Text(store.activityText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel(store.activityText)
                    }

                    Button {
                        if store.summary.health == .missingCLI {
                            store.selection = .settings
                        } else {
                            store.selection = store.lastError?.nilIfBlank == nil && store.summary.health == .ready ? .dashboard : .diagnostics
                        }
                    } label: {
                        if store.lastError?.nilIfBlank != nil {
                            AttentionPill(title: store.errorTitle)
                        } else {
                            StatusPill(summary: store.summary)
                        }
                    }
                    .buttonStyle(.plain)
                    .help(store.lastError?.nilIfBlank == nil && store.summary.health == .ready ? "Open Dashboard" : "Open Diagnostics")

                    Button {
                        Task { await store.refreshAll() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .help("Refresh")
                    .disabled(store.isRefreshing)
                    .accessibilityLabel("Refresh all data")
                }
            }
        }
        .onAppear {
            store.appear()
        }
    }
}

struct SidebarView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        List(selection: $store.selection) {
            navigationRow(.dashboard)

            Section("Resources") {
                ForEach([SidebarSection.containers, .images, .volumes, .networks]) { section in
                    navigationRow(section)
                }
            }

            Section("Tools") {
                ForEach([SidebarSection.builds, .registries, .commandCenter]) { section in
                    navigationRow(section)
                }
            }

            Section("Support") {
                ForEach([SidebarSection.diagnostics, .settings]) { section in
                    navigationRow(section)
                }
            }
        }
        .navigationTitle("Apple Container")
        .safeAreaInset(edge: .bottom) {
            Button {
                store.selection = store.summary.health == .ready ? .dashboard : .diagnostics
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Circle()
                            .fill(store.summary.health.tint)
                            .frame(width: 8, height: 8)
                        Text(store.summary.health.title)
                            .font(.caption)
                            .fontWeight(.medium)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    Text(cliVersionLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(store.summary.cliPath.nilIfBlank ?? "CLI path not set")
        }
    }

    private func navigationRow(_ section: SidebarSection) -> some View {
        Label(section.title, systemImage: section.systemImage)
            .tag(section)
            .accessibilityLabel(section.title)
    }

    private var cliVersionLabel: String {
        let parts = store.summary.version.split(separator: " ")
        if let versionIndex = parts.firstIndex(of: "version"), parts.indices.contains(versionIndex + 1) {
            return "CLI \(parts[versionIndex + 1])"
        }
        return store.summary.cliPath.nilIfBlank == nil ? "CLI not configured" : "Apple container CLI"
    }
}
