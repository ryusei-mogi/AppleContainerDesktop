import SwiftUI

@main
struct AppleContainerDesktopApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .frame(minWidth: 1180, minHeight: 760)
        }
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

                Button("Stop Services") {
                    Task { await store.stopSystem() }
                }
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
                    StatusPill(summary: store.summary)
                    Button {
                        Task { await store.refreshAll() }
                    } label: {
                        Image(systemName: store.isRefreshing ? "arrow.triangle.2.circlepath.circle" : "arrow.clockwise")
                    }
                    .help("Refresh")
                    .disabled(store.isRefreshing)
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
        List(SidebarSection.allCases, selection: $store.selection) { section in
            Label(section.title, systemImage: section.systemImage)
                .tag(section)
        }
        .navigationTitle("Apple Container")
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Circle()
                        .fill(store.summary.health.tint)
                        .frame(width: 8, height: 8)
                    Text(store.summary.health.title)
                        .font(.caption)
                        .fontWeight(.medium)
                }
                Text(store.summary.cliPath.isEmpty ? "CLI path not set" : store.summary.cliPath)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
