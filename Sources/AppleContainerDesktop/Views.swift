import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: AppStore

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: 180), spacing: 12)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader("Dashboard", subtitle: "Runtime overview") {
                    ControlGroup {
                        Button {
                            Task { await store.startSystem() }
                        } label: {
                            Label("Start", systemImage: "play.fill")
                        }
                        .disabled(store.isBusy || store.summary.health == .ready)

                        Button {
                            Task { await store.stopSystem() }
                        } label: {
                            Label("Stop", systemImage: "stop.fill")
                        }
                    }
                    .controlSize(.small)
                }

                RuntimeOverviewCard()

                LazyVGrid(columns: columns, spacing: 12) {
                    HealthCheckCard(
                        title: "Workloads",
                        status: workloadStatus,
                        value: "\(store.runningContainers)/\(store.containers.count)",
                        systemImage: "shippingbox",
                        tint: workloadTint,
                        help: "Open container details"
                    ) {
                        store.selection = .containers
                    }
                    HealthCheckCard(
                        title: "Images",
                        status: store.images.isEmpty ? "Empty" : "OK",
                        value: "\(store.images.count)",
                        systemImage: "square.stack.3d.up",
                        tint: store.images.isEmpty ? .gray : .green,
                        help: "Open image details"
                    ) {
                        store.selection = .images
                    }
                    HealthCheckCard(
                        title: "Storage",
                        status: store.volumes.isEmpty ? "Empty" : "OK",
                        value: "\(store.volumes.count)",
                        systemImage: "externaldrive",
                        tint: store.volumes.isEmpty ? .gray : .green,
                        help: "Open volume details"
                    ) {
                        store.selection = .volumes
                    }
                    HealthCheckCard(
                        title: "Network",
                        status: store.networks.isEmpty ? "Empty" : "OK",
                        value: "\(store.networks.count)",
                        systemImage: "network",
                        tint: store.networks.isEmpty ? .gray : .green,
                        help: "Open network details"
                    ) {
                        store.selection = .networks
                    }
                }
            }
            .pagePadding()
        }
    }

    private var workloadStatus: String {
        guard store.summary.health == .ready else { return "Blocked" }
        return store.runningContainers > 0 ? "Active" : "Idle"
    }

    private var workloadTint: Color {
        guard store.summary.health == .ready else { return .orange }
        return store.runningContainers > 0 ? .green : .gray
    }

}

struct RuntimeOverviewCard: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        Card {
            HStack(alignment: .center, spacing: 18) {
                ZStack {
                    Circle()
                        .fill(overviewTint.opacity(0.14))
                    Image(systemName: iconName)
                        .font(.system(size: 28))
                        .foregroundStyle(overviewTint)
                }
                .frame(width: 58, height: 58)

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(title)
                            .font(.title3)
                            .fontWeight(.semibold)
                        if hasActionIssue {
                            AttentionPill(title: "Review")
                        } else {
                            StatusPill(summary: store.summary)
                        }
                    }
                    MiniStatusStrip(items: statusItems)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 8) {
                    RuntimeFact(label: "Checked", value: store.summary.lastUpdated?.formatted(date: .omitted, time: .standard) ?? "-")
                    Button {
                        store.selection = store.summary.health == .missingCLI && !hasActionIssue ? .settings : .diagnostics
                    } label: {
                        Label(store.summary.health == .missingCLI ? "Setup" : "Details", systemImage: "chevron.right")
                            .labelStyle(.titleAndIcon)
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }
            }
        }
    }

    private var title: String {
        if hasActionIssue {
            return "Attention needed"
        }
        return switch store.summary.health {
        case .ready:
            "All systems normal"
        case .stopped:
            "Attention needed"
        case .missingCLI:
            "Setup required"
        case .warning:
            "Review runtime"
        }
    }

    private var iconName: String {
        if hasActionIssue {
            return "exclamationmark.triangle.fill"
        }
        return switch store.summary.health {
        case .ready:
            "checkmark.circle.fill"
        case .missingCLI:
            "xmark.octagon.fill"
        case .stopped, .warning:
            "exclamationmark.triangle.fill"
        }
    }

    private var statusItems: [MiniStatusItem] {
        [
            MiniStatusItem(label: "Runtime", value: store.summary.health == .ready ? "Ready" : "Stopped", tint: store.summary.health.tint),
            MiniStatusItem(label: "Workloads", value: "\(store.runningContainers)/\(store.containers.count)", tint: store.runningContainers > 0 ? .green : .secondary),
            MiniStatusItem(label: "Inventory", value: inventoryStatus, tint: inventoryTint)
        ]
    }

    private var hasActionIssue: Bool {
        store.lastError?.nilIfBlank != nil
    }

    private var overviewTint: Color {
        hasActionIssue ? .orange : store.summary.health.tint
    }

    private var inventoryStatus: String {
        store.images.isEmpty && store.volumes.isEmpty && store.networks.isEmpty ? "Empty" : "Synced"
    }

    private var inventoryTint: Color {
        inventoryStatus == "Synced" ? .green : .secondary
    }
}

struct RuntimeFact: View {
    var label: String
    var value: String

    var body: some View {
        VStack(alignment: .trailing, spacing: 3) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value.isEmpty ? "-" : value)
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(1)
        }
        .frame(minWidth: 96, alignment: .trailing)
    }
}

struct MiniStatusItem: Identifiable {
    let id = UUID()
    var label: String
    var value: String
    var tint: Color
}

struct MiniStatusStrip: View {
    var items: [MiniStatusItem]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(items) { item in
                HStack(spacing: 5) {
                    Circle()
                        .fill(item.tint)
                        .frame(width: 6, height: 6)
                    Text(item.label)
                        .foregroundStyle(.secondary)
                    Text(item.value)
                        .fontWeight(.medium)
                }
                .font(.caption)
            }
        }
    }
}

struct HealthCheckCard: View {
    var title: String
    var status: String
    var value: String
    var systemImage: String
    var tint: Color
    var help: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Card {
                HStack(spacing: 12) {
                    Image(systemName: systemImage)
                        .font(.title3)
                        .foregroundStyle(tint)
                        .frame(width: 32, height: 32)
                        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                    VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(value)
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    }

                    Spacer(minLength: 6)

                    VStack(alignment: .trailing, spacing: 8) {
                        Text(status)
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundStyle(tint)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(tint.opacity(0.12), in: Capsule())
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(DashboardCardButtonStyle())
        .help(help)
        .accessibilityLabel("\(title), \(value), \(status)")
        .frame(minHeight: 84)
    }
}

struct CommandHistoryRow: View {
    var command: RecentCommand

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(command.commandLine)
                    .font(.system(.caption, design: .monospaced))
                    .lineLimit(1)
                Spacer()
                Text("exit \(command.exitCode)")
                    .font(.caption2)
                    .foregroundStyle(command.exitCode == 0 ? Color.secondary : Color.red)
            }
            if !command.outputPreview.isEmpty {
                Text(command.outputPreview)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
    }
}

struct ContainersView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showingRunSheet = false
    @State private var showingPruneConfirmation = false
    @State private var execCommand = "uname -a"

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                PageHeader("Containers", subtitle: "Run, inspect, and operate container VMs") {
                    HStack {
                        Button {
                            showingRunSheet = true
                        } label: {
                            Label("Run", systemImage: "plus")
                        }
                        .disabled(store.isBusy)

                        Button {
                            showingPruneConfirmation = true
                        } label: {
                            Label("Prune", systemImage: "trash")
                        }
                        .disabled(store.isBusy || store.containers.isEmpty)
                    }
                }

                if store.visibleContainers.isEmpty {
                    EmptyStateView(title: "No containers", message: "Start the Apple container service or run a new container.", systemImage: "shippingbox")
                } else {
                    List(selection: $store.selectedContainerID) {
                        ForEach(store.visibleContainers) { container in
                            ContainerRow(container: container)
                                .tag(container.id)
                        }
                    }
                    .listStyle(.inset)
                }
            }
            .pagePadding()

            Divider()

            ContainerInspector(execCommand: $execCommand)
        }
        .sheet(isPresented: $showingRunSheet) {
            RunContainerSheet()
                .environmentObject(store)
        }
        .confirmationDialog(
            "Remove all unused containers?",
            isPresented: $showingPruneConfirmation,
            titleVisibility: .visible
        ) {
            Button("Prune Containers", role: .destructive) {
                Task { await store.pruneContainers() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Running containers are not removed.")
        }
    }
}

struct ContainerRow: View {
    var container: ContainerRecord

    var body: some View {
        HStack(spacing: 12) {
            if container.isTransient {
                ProgressView()
                    .controlSize(.small)
                    .frame(width: 12, height: 12)
            } else {
                Circle()
                    .fill(container.isRunning ? .green : .gray)
                    .frame(width: 9, height: 9)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(container.displayName)
                        .font(.headline)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .layoutPriority(1)
                    if container.displayName != container.shortID {
                        Text(container.shortID)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                if let image = container.image.nilIfBlank {
                    Text(image)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(container.status.isEmpty ? container.state : container.status)
                    .font(.caption)
                    .foregroundStyle(container.isTransient ? .orange : (container.isRunning ? .green : .secondary))
                Text(container.ports.isEmpty ? "-" : container.ports)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 5)
    }
}

private enum ContainerInspectorSection: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case logs = "Logs"
    case exec = "Exec"
    case inspect = "Inspect"

    var id: String { rawValue }
}

struct ContainerInspector: View {
    @EnvironmentObject private var store: AppStore
    @Binding var execCommand: String
    @State private var startAttach = false
    @State private var startInteractive = false
    @State private var stopSignal = ""
    @State private var stopTime = "10"
    @State private var killSignal = ""
    @State private var logLines = "300"
    @State private var followLogs = false
    @State private var execDetach = false
    @State private var exportPath = ""
    @State private var section: ContainerInspectorSection = .overview
    @State private var deleteTarget: ContainerRecord?

    var body: some View {
        InspectorShell("Container") {
            if let container = store.selectedContainer {
                if container.isTransient {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 10) {
                            ProgressView()
                                .controlSize(.small)
                            Text(container.status)
                                .font(.headline)
                        }
                        KeyValueGrid(rows: [
                            ("Image", container.image),
                            ("Command", container.command.isEmpty ? "Image default" : container.command),
                            ("Ports", container.ports.isEmpty ? "-" : container.ports)
                        ])
                        Text("The container is being created. It will be replaced by the live record after startup completes.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    containerSummary(container)

                    Picker("Detail", selection: $section) {
                        ForEach(ContainerInspectorSection.allCases) { section in
                            Text(section.rawValue).tag(section)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)

                    switch section {
                    case .overview:
                        overview(container)
                    case .logs:
                        logs(container)
                    case .exec:
                        exec(container)
                    case .inspect:
                        inspect(container)
                    }
                }
            } else {
                EmptyStateView(title: "Select a container", message: "Choose a container to view details.", systemImage: "sidebar.right")
            }
        }
        .confirmationDialog(
            "Delete \(deleteTarget?.displayName ?? "this container")?",
            isPresented: deleteConfirmationBinding,
            titleVisibility: .visible
        ) {
            Button("Delete Container", role: .destructive) {
                guard let container = deleteTarget else { return }
                deleteTarget = nil
                Task { await store.deleteContainer(container) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The container will be force deleted. This cannot be undone.")
        }
        .onChange(of: store.selectedContainerID) { _, _ in
            store.logsOutput = ""
            store.inspectOutput = ""
            store.execOutput = ""
            store.exportOutput = ""
            section = .overview
        }
    }

    private func containerSummary(_ container: ContainerRecord) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Circle()
                .fill(container.isRunning ? Color.green : Color.secondary)
                .frame(width: 9, height: 9)
            VStack(alignment: .leading, spacing: 2) {
                Text(container.displayName)
                    .font(.headline)
                    .lineLimit(1)
                Text(container.image.nilIfBlank ?? "No image information")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer()
            Text(container.isRunning ? "Running" : "Stopped")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(container.isRunning ? Color.green : Color.secondary)
        }
    }

    @ViewBuilder
    private func overview(_ container: ContainerRecord) -> some View {
        KeyValueGrid(rows: [
            ("ID", container.id),
            ("State", container.state),
            ("Status", container.status),
            ("CPU", container.snapshot.cpu),
            ("Memory", container.snapshot.memory),
            ("Ports", container.ports)
        ])

        Divider()

        HStack(spacing: 8) {
            Button {
                Task { await store.startContainer(container, attach: startAttach, interactive: startInteractive) }
            } label: {
                Image(systemName: "play.fill")
            }
            .help("Start")
            .accessibilityLabel("Start container")
            .disabled(container.isRunning || store.isBusy)

            Button {
                Task { await store.stopContainer(container, signal: stopSignal, time: stopTime) }
            } label: {
                Image(systemName: "stop.fill")
            }
            .help("Stop")
            .accessibilityLabel("Stop container")
            .disabled(!container.isRunning || store.isBusy)

            Button {
                Task { await store.killContainer(container, signal: killSignal) }
            } label: {
                Image(systemName: "bolt.fill")
            }
            .help("Force stop")
            .accessibilityLabel("Force stop container")
            .disabled(!container.isRunning || store.isBusy)

            Spacer()

            Button(role: .destructive) {
                deleteTarget = container
            } label: {
                Image(systemName: "trash")
            }
            .help("Delete")
            .accessibilityLabel("Delete container")
            .disabled(store.isBusy)
        }
        .buttonStyle(.bordered)

        DisclosureGroup("Lifecycle options") {
            VStack(alignment: .leading, spacing: 8) {
                Toggle("Start attached", isOn: $startAttach)
                Toggle("Start interactive", isOn: $startInteractive)
                TextField("Stop signal", text: $stopSignal)
                TextField("Stop timeout", text: $stopTime)
                TextField("Kill signal", text: $killSignal)
            }
            .padding(.top, 6)
        }

        VStack(alignment: .leading, spacing: 8) {
            Text("Export filesystem")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                TextField("Output tar path", text: $exportPath)
                Button {
                    Task { await store.exportContainer(container, outputPath: exportPath) }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .help("Export filesystem")
                .disabled(store.isBusy)
            }
            if store.exportOutput.nilIfBlank != nil {
                OutputView(text: store.exportOutput)
                    .frame(height: 92)
            }
        }
    }

    private var deleteConfirmationBinding: Binding<Bool> {
        Binding(
            get: { deleteTarget != nil },
            set: { if !$0 { deleteTarget = nil } }
        )
    }

    @ViewBuilder
    private func logs(_ container: ContainerRecord) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("Lines", text: $logLines)
                    .frame(maxWidth: 100)
                Toggle("Follow", isOn: $followLogs)
                Spacer()
            }
            HStack {
                Button {
                    Task { await store.fetchLogs(for: container, follow: followLogs, lines: logLines) }
                } label: {
                    Label("Load", systemImage: "text.alignleft")
                }
                .buttonStyle(.borderedProminent)

                Button {
                    Task { await store.fetchLogs(for: container, boot: true, follow: followLogs, lines: logLines) }
                } label: {
                    Label("Boot", systemImage: "power")
                }
            }
            .disabled(store.isBusy)

            OutputView(text: store.logsOutput, placeholder: "Load logs to see output.")
                .frame(minHeight: 280)
        }
    }

    @ViewBuilder
    private func exec(_ container: ContainerRecord) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("Command", text: $execCommand)
                    .onSubmit {
                        guard !store.isBusy, execCommand.nilIfBlank != nil else { return }
                        Task { await store.execShell(container, command: execCommand, detach: execDetach) }
                    }
                Button {
                    Task { await store.execShell(container, command: execCommand, detach: execDetach) }
                } label: {
                    Image(systemName: "terminal")
                }
                .buttonStyle(.borderedProminent)
                .help("Run command")
                .accessibilityLabel("Run command")
                .disabled(store.isBusy || execCommand.nilIfBlank == nil)
            }
            Toggle("Run detached", isOn: $execDetach)
            OutputView(text: store.execOutput, placeholder: "Run a command to see output.")
                .frame(minHeight: 260)
        }
    }

    @ViewBuilder
    private func inspect(_ container: ContainerRecord) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                Task { await store.inspectContainer(container) }
            } label: {
                Label("Load Inspect Data", systemImage: "arrow.clockwise")
            }
            .disabled(store.isBusy)

            OutputView(text: store.inspectOutput, placeholder: "Load inspect data to see JSON.")
                .frame(minHeight: 320)
        }
    }
}

struct RunContainerSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var options = RunOptions()
    @State private var createOnly = false
    @State private var imageSearch = ""
    @State private var imageFilter: ImageCatalogFilter = .recommended
    @State private var isPulling = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(createOnly ? "Create Container" : "Run Container")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Picker("Mode", selection: $createOnly) {
                    Text("Run").tag(false)
                    Text("Create").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 180)
            }

            CommandPreviewView(command: store.runContainerPreview(options: options, createOnly: createOnly))

            TabView {
                Form {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            TextField("Image", text: $options.image)
                            Button {
                                Task {
                                    isPulling = true
                                    await store.pullImage(reference: options.image, platform: options.platform)
                                    isPulling = false
                                }
                            } label: {
                                if isPulling {
                                    HStack(spacing: 6) {
                                        ProgressView()
                                            .controlSize(.small)
                                        Text("Pulling")
                                    }
                                } else {
                                    Label("Pull", systemImage: "arrow.down.to.line")
                                }
                            }
                            .disabled(options.image.nilIfBlank == nil || store.isBusy)
                        }

                        ImageCatalogBrowser(
                            reference: $options.image,
                            searchText: $imageSearch,
                            filter: $imageFilter,
                            height: 190
                        ) { image in
                            applyImagePreset(image)
                        }
                    }
                    TextField("Name", text: $options.name)
                    TextField("Command", text: $options.command)
                    HStack {
                        Toggle("Detached", isOn: $options.detached)
                        Toggle("Remove on stop", isOn: $options.removeWhenStopped)
                        Toggle("Interactive", isOn: $options.interactive)
                        Toggle("TTY", isOn: $options.tty)
                    }
                }
                .tabItem { Label("Basic", systemImage: "shippingbox") }

                Form {
                    TextField("CPUs (--cpus)", text: $options.cpus)
                    TextField("Memory (--memory)", text: $options.memory)
                    RunOptionTextEditor(title: "Ulimits (--ulimit)", text: $options.ulimits, placeholder: "nofile=1024:2048")
                }
                .tabItem { Label("Resources", systemImage: "memorychip") }

                Form {
                    RunOptionTextEditor(title: "Environment (--env)", text: $options.env, placeholder: "KEY=value")
                    TextField("Environment file (--env-file)", text: $options.envFile)
                    TextField("User (--user)", text: $options.user)
                    TextField("UID (--uid)", text: $options.uid)
                    TextField("GID (--gid)", text: $options.gid)
                    TextField("Workdir (--workdir)", text: $options.workdir)
                    TextField("Entrypoint (--entrypoint)", text: $options.entrypoint)
                }
                .tabItem { Label("Process", systemImage: "person.crop.circle") }

                Form {
                    RunOptionTextEditor(title: "Ports (--publish)", text: $options.ports, placeholder: "8080:80")
                    RunOptionTextEditor(title: "Networks (--network)", text: $options.networks, placeholder: "default")
                    RunOptionTextEditor(title: "Published sockets (--publish-socket)", text: $options.publishSockets, placeholder: "unix:/tmp/app.sock:/tmp/app.sock")
                    RunOptionTextEditor(title: "DNS (--dns)", text: $options.dns, placeholder: "1.1.1.1")
                    TextField("DNS domain (--dns-domain)", text: $options.dnsDomain)
                    RunOptionTextEditor(title: "DNS options (--dns-option)", text: $options.dnsOptions, placeholder: "ndots:0")
                    RunOptionTextEditor(title: "DNS search (--dns-search)", text: $options.dnsSearch, placeholder: "local")
                    Toggle("No DNS (--no-dns)", isOn: $options.noDNS)
                }
                .tabItem { Label("Network", systemImage: "network") }

                Form {
                    RunOptionTextEditor(title: "Volumes (--volume)", text: $options.volumes, placeholder: "name:/data or /host:/container:ro")
                    RunOptionTextEditor(title: "Mounts (--mount)", text: $options.mounts, placeholder: "type=bind,src=/host,dst=/container")
                    RunOptionTextEditor(title: "Tmpfs (--tmpfs)", text: $options.tmpfs, placeholder: "/run:size=64m")
                    Toggle("Read-only root (--read-only)", isOn: $options.readOnly)
                }
                .tabItem { Label("Storage", systemImage: "externaldrive") }

                Form {
                    TextField("Platform (--platform)", text: $options.platform)
                    TextField("Arch (--arch)", text: $options.arch)
                    TextField("OS (--os)", text: $options.os)
                    TextField("Runtime (--runtime)", text: $options.runtime)
                    TextField("Kernel (--kernel)", text: $options.kernel)
                    TextField("Init image (--init-image)", text: $options.initImage)
                    HStack {
                        Toggle("Rosetta", isOn: $options.enableRosetta)
                        Toggle("Init", isOn: $options.initProcess)
                        Toggle("SSH agent", isOn: $options.ssh)
                        Toggle("Virtualization", isOn: $options.virtualization)
                    }
                    RunOptionTextEditor(title: "Capabilities add (--cap-add)", text: $options.capAdd, placeholder: "CAP_NET_RAW")
                    RunOptionTextEditor(title: "Capabilities drop (--cap-drop)", text: $options.capDrop, placeholder: "ALL")
                }
                .tabItem { Label("Runtime", systemImage: "lock.shield") }

                Form {
                    RunOptionTextEditor(title: "Labels (--label)", text: $options.labels, placeholder: "com.example.role=web")
                    TextField("CID file (--cidfile)", text: $options.cidfile)
                    TextField("Registry scheme (--scheme)", text: $options.scheme)
                    TextField("Progress (--progress)", text: $options.progress)
                    TextField("Max concurrent downloads", text: $options.maxConcurrentDownloads)
                }
                .tabItem { Label("Fetch", systemImage: "arrow.down.circle") }
            }
            .frame(minHeight: 450, idealHeight: 500)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .disabled(isPulling)
                Button(createOnly ? "Create" : "Run") {
                    let submittedOptions = options
                    let submittedCreateOnly = createOnly
                    dismiss()
                    Task {
                        if submittedCreateOnly {
                            await store.createContainer(options: submittedOptions)
                        } else {
                            await store.runContainer(options: submittedOptions)
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(options.image.nilIfBlank == nil || store.isBusy)
            }
        }
        .padding(22)
        .frame(minWidth: 720, idealWidth: 860, maxWidth: 980, minHeight: 620, idealHeight: 680)
        .interactiveDismissDisabled(isPulling)
    }

    private func applyImagePreset(_ image: PopularContainerImage) {
        options.image = image.reference
        options.ports = image.defaultPorts
        options.env = image.defaultEnv
        options.command = image.defaultCommand
        options.platform = image.preferredPlatform
        options.enableRosetta = image.enableRosetta

        let foregroundTool = image.defaultPorts.isEmpty && image.defaultCommand.isEmpty
        options.detached = !foregroundTool
        options.interactive = foregroundTool
        options.tty = foregroundTool
    }
}

enum ImageCatalogFilter: String, CaseIterable, Identifiable {
    case recommended = "Recommended"
    case all = "All"
    case caution = "Caution"

    var id: String { rawValue }
}

struct ImageCatalogBrowser: View {
    @Binding var reference: String
    @Binding var searchText: String
    @Binding var filter: ImageCatalogFilter
    var height: CGFloat = 190
    var onSelect: (PopularContainerImage) -> Void

    private var images: [PopularContainerImage] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return PopularImageCatalog.all.filter { image in
            let matchesFilter: Bool
            switch filter {
            case .recommended:
                matchesFilter = image.isRecommendedForMac
            case .all:
                matchesFilter = true
            case .caution:
                matchesFilter = !image.isRecommendedForMac
            }

            guard matchesFilter else { return false }
            guard !query.isEmpty else { return true }

            return [
                image.name,
                image.reference,
                image.category,
                image.summary
            ].contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Image Library")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(images.count)/\(PopularImageCatalog.all.count)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            HStack {
                TextField("Search images", text: $searchText)
                Picker("Filter", selection: $filter) {
                    ForEach(ImageCatalogFilter.allCases) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .frame(width: 250)
            }

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                    ForEach(images) { image in
                        ImageCatalogCard(
                            image: image,
                            isSelected: reference == image.reference
                        ) {
                            onSelect(image)
                        }
                    }
                }
                .padding(.vertical, 1)
            }
            .frame(height: height)
        }
    }
}

struct ImageCatalogCard: View {
    var image: PopularContainerImage
    var isSelected: Bool
    var action: () -> Void
    @State private var showingDetails = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: categorySymbol)
                    .font(.body)
                    .foregroundStyle(tint)
                Spacer()
                statusBadge
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(image.name)
                    .font(.headline)
                    .lineLimit(1)
                Text(image.reference)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            HStack {
                Text(image.category)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                Button {
                    showingDetails = true
                } label: {
                    Label("Details", systemImage: "info.circle")
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.borderless)
                .help("Show details")
                .accessibilityLabel("Show details for \(image.name)")
                .popover(isPresented: $showingDetails, arrowEdge: .trailing) {
                    ImageCatalogDetailPanel(image: image)
                        .padding(14)
                        .frame(width: 340)
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .leading)
        .background(background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isSelected ? Color.accentColor : Color.secondary.opacity(0.18), lineWidth: isSelected ? 1.5 : 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onTapGesture {
            action()
        }
    }

    @ViewBuilder
    private var statusBadge: some View {
        if image.macWarning != nil {
            HStack(spacing: 4) {
                Image(systemName: "exclamationmark.triangle.fill")
                Text("Not rec.")
            }
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundStyle(.orange)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(.orange.opacity(0.12), in: Capsule())
        } else {
            Image(systemName: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(.green)
        }
    }

    private var background: Color {
        isSelected ? Color.accentColor.opacity(0.13) : Color(nsColor: .controlBackgroundColor)
    }

    private var tint: Color {
        switch image.category {
        case "Base":
            .gray
        case "Web", "API":
            .blue
        case "Language", "Dev":
            .mint
        case "Data", "Storage":
            .teal
        case "Messaging":
            .orange
        case "Observability":
            .purple
        case "AI":
            .pink
        case "Auth":
            .indigo
        default:
            .secondary
        }
    }

    private var categorySymbol: String {
        switch image.category {
        case "Base":
            "shippingbox"
        case "Web", "API":
            "globe"
        case "Language":
            "curlybraces"
        case "Data":
            "externaldrive"
        case "Messaging":
            "arrow.left.arrow.right"
        case "Storage":
            "tray.2"
        case "Ops", "Tools":
            "wrench.and.screwdriver"
        case "Observability":
            "waveform.path.ecg"
        case "Dev":
            "hammer"
        case "AI":
            "brain"
        case "Auth":
            "lock.shield"
        default:
            "square.stack.3d.up"
        }
    }
}

struct ImageCatalogDetailPanel: View {
    var image: PopularContainerImage

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: image.isRecommendedForMac ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.title3)
                    .foregroundStyle(image.isRecommendedForMac ? Color.green : Color.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text(image.name)
                        .font(.headline)
                    Text(image.reference)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Text(image.category)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(image.summary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 7) {
                ImageDetailRow(label: "Ports", value: compact(image.defaultPorts, fallback: "None"))
                ImageDetailRow(label: "Env", value: compact(image.defaultEnv, fallback: "None"), monospace: !image.defaultEnv.isEmpty)
                ImageDetailRow(label: "Command", value: image.defaultCommand.isEmpty ? "Image default" : image.defaultCommand, monospace: !image.defaultCommand.isEmpty)
                ImageDetailRow(label: "Platform", value: platformText)
            }

            if let warning = image.macWarning {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                    Text(warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.caption)
                .foregroundStyle(.orange)
                .padding(9)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(12)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(image.isRecommendedForMac ? Color.secondary.opacity(0.18) : Color.orange.opacity(0.35), lineWidth: 1)
        )
    }

    private var platformText: String {
        if image.preferredPlatform.isEmpty && !image.enableRosetta {
            return "Auto"
        }

        var parts: [String] = []
        if !image.preferredPlatform.isEmpty {
            parts.append(image.preferredPlatform)
        }
        if image.enableRosetta {
            parts.append("Rosetta")
        }
        return parts.joined(separator: " + ")
    }

    private func compact(_ text: String, fallback: String) -> String {
        let value = text
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        return value.isEmpty ? fallback : value
    }
}

struct ImageDetailRow: View {
    var label: String
    var value: String
    var monospace = false

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 2) {
            GridRow(alignment: .top) {
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(width: 58, alignment: .leading)
                Text(value)
                    .font(monospace ? .system(.caption, design: .monospaced) : .caption)
                    .lineLimit(3)
                    .textSelection(.enabled)
            }
        }
    }
}

struct RunOptionTextEditor: View {
    var title: String
    @Binding var text: String
    var placeholder: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            ZStack(alignment: .topLeading) {
                TextEditor(text: $text)
                    .font(.system(.caption, design: .monospaced))
                    .accessibilityLabel(title)
                if text.isEmpty {
                    Text(placeholder)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 7)
                        .allowsHitTesting(false)
                }
            }
            .frame(minHeight: 58)
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(.quaternary)
            )
            .help("Enter one value per line or separate values with commas.")
        }
    }
}

struct ImagesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showingPullSheet = false
    @State private var showingPruneConfirmation = false
    @State private var deleteTarget: ImageRecord?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                PageHeader("Images", subtitle: "Pull, inspect, and clean local OCI images") {
                    HStack {
                        Button {
                            showingPullSheet = true
                        } label: {
                            Label("Pull", systemImage: "arrow.down.to.line")
                        }
                        .disabled(store.isBusy)

                        Button {
                            showingPruneConfirmation = true
                        } label: {
                            Label("Prune", systemImage: "trash")
                        }
                        .disabled(store.isBusy || store.images.isEmpty)
                    }
                }

                if store.images.isEmpty {
                    EmptyStateView(title: "No images", message: "Pull an image or build one from the Build page.", systemImage: "square.stack.3d.up")
                } else {
                    List(selection: $store.selectedImageID) {
                        ForEach(store.images) { image in
                            ImageRow(image: image)
                                .tag(image.id)
                        }
                    }
                    .listStyle(.inset)
                }
            }
            .pagePadding()

            Divider()

            InspectorShell("Image") {
                if let image = store.selectedImage {
                    KeyValueGrid(rows: [
                        ("Reference", image.displayName),
                        ("ID", image.id),
                        ("Digest", image.digest),
                        ("Size", image.size),
                        ("Created", image.created)
                    ])
                    HStack {
                        Button("Inspect") {
                            Task { await store.inspectImage(image) }
                        }
                        .disabled(store.isBusy)
                        Button(role: .destructive) {
                            deleteTarget = image
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        .disabled(store.isBusy)
                    }
                    if store.inspectOutput.nilIfBlank != nil {
                        OutputView(text: store.inspectOutput)
                            .frame(minHeight: 260)
                    }
                } else {
                    EmptyStateView(title: "Select an image", message: "Choose an image to view details.", systemImage: "sidebar.right")
                }
            }
        }
        .sheet(isPresented: $showingPullSheet) {
            PullImageSheet()
                .environmentObject(store)
        }
        .confirmationDialog("Prune unused images?", isPresented: $showingPruneConfirmation, titleVisibility: .visible) {
            Button("Prune Images", role: .destructive) {
                Task { await store.pruneImages(all: false) }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Delete \(deleteTarget?.displayName ?? "this image")?", isPresented: imageDeleteConfirmationBinding, titleVisibility: .visible) {
            Button("Delete Image", role: .destructive) {
                guard let image = deleteTarget else { return }
                deleteTarget = nil
                Task { await store.deleteImage(image) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Containers that depend on this image may no longer start.")
        }
        .onChange(of: store.selectedImageID) { _, _ in
            store.inspectOutput = ""
        }
    }

    private var imageDeleteConfirmationBinding: Binding<Bool> {
        Binding(
            get: { deleteTarget != nil },
            set: { if !$0 { deleteTarget = nil } }
        )
    }
}

struct ImageRow: View {
    var image: ImageRecord

    var body: some View {
        HStack {
            Image(systemName: "square.stack.3d.up")
                .foregroundStyle(.purple)
            VStack(alignment: .leading, spacing: 4) {
                Text(image.displayName)
                    .font(.headline)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .layoutPriority(1)
                Text(image.id)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(image.size.isEmpty ? "-" : image.size)
                    .font(.caption)
                Text(image.created)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 5)
    }
}

struct PullImageSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var reference = "alpine:latest"
    @State private var platform = ""
    @State private var imageSearch = ""
    @State private var imageFilter: ImageCatalogFilter = .recommended
    @State private var isPulling = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Pull Image")
                .font(.title2)
                .fontWeight(.semibold)
            TextField("Image reference", text: $reference)
            TextField("Platform, optional", text: $platform)
            ImageCatalogBrowser(
                reference: $reference,
                searchText: $imageSearch,
                filter: $imageFilter,
                height: 250
            ) { image in
                reference = image.reference
                platform = image.preferredPlatform
            }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .disabled(isPulling)
                Button {
                    Task {
                        isPulling = true
                        let succeeded = await store.pullImage(reference: reference, platform: platform)
                        isPulling = false
                        if succeeded {
                            dismiss()
                        }
                    }
                } label: {
                    if isPulling {
                        HStack(spacing: 6) {
                            ProgressView()
                                .controlSize(.small)
                            Text("Pulling")
                        }
                    } else {
                        Text("Pull")
                    }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(reference.nilIfBlank == nil || store.isBusy)
            }
        }
        .padding(22)
        .frame(minWidth: 620, idealWidth: 760, maxWidth: 860, minHeight: 520)
        .interactiveDismissDisabled(isPulling)
    }
}

struct BuildView: View {
    @EnvironmentObject private var store: AppStore
    @State private var options = BuildOptions()
    @State private var builderCPUs = "2"
    @State private var builderMemory = "2048M"
    @State private var builderDNS = ""
    @State private var builderDNSDomain = ""
    @State private var builderDNSOptions = ""
    @State private var builderDNSSearch = ""
    @State private var showingBuilderDeleteConfirmation = false

    private var buildColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 420), spacing: 12, alignment: .top)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader("Build", subtitle: "Build OCI images through Apple container BuildKit") {
                    HStack {
                        Button {
                            Task { await store.startBuilder(cpus: builderCPUs, memory: builderMemory, dns: builderDNS, dnsDomain: builderDNSDomain, dnsOptions: builderDNSOptions, dnsSearch: builderDNSSearch) }
                        } label: {
                            Label("Start Builder", systemImage: "play.fill")
                        }
                        .disabled(store.isBusy)
                        Button {
                            Task { await store.stopBuilder() }
                        } label: {
                            Label("Stop", systemImage: "stop.fill")
                        }
                        .disabled(store.isBusy)
                    }
                }

                LazyVGrid(columns: buildColumns, alignment: .leading, spacing: 12) {
                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Image Build")
                                .font(.headline)
                            TextField("Context path", text: $options.contextPath)
                            TextField("Tag", text: $options.tag)
                            TextField("Dockerfile path, optional", text: $options.dockerfilePath)
                            TextField("Platform, optional", text: $options.platform)
                            HStack {
                                TextField("CPUs", text: $options.cpus)
                                TextField("Memory", text: $options.memory)
                            }
                            HStack {
                                Toggle("No cache", isOn: $options.noCache)
                                Toggle("Pull base images", isOn: $options.pullBaseImages)
                                Toggle("Quiet", isOn: $options.quiet)
                            }

                            DisclosureGroup("Advanced build options") {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        TextField("Arch", text: $options.arch)
                                        TextField("OS", text: $options.os)
                                    }
                                    TextField("Output config", text: $options.output)
                                    TextField("Progress", text: $options.progress)
                                    TextField("Target stage", text: $options.target)
                                    TextField("Vsock port", text: $options.vsockPort)
                                    TextField("DNS domain", text: $options.dnsDomain)
                                    RunOptionTextEditor(title: "Build args", text: $options.buildArgs, placeholder: "VERSION=1.0")
                                    RunOptionTextEditor(title: "Labels", text: $options.labels, placeholder: "org.opencontainers.image.title=app")
                                    RunOptionTextEditor(title: "Secrets", text: $options.secrets, placeholder: "id=npmrc,src=/path/.npmrc")
                                    RunOptionTextEditor(title: "DNS servers", text: $options.dns, placeholder: "1.1.1.1")
                                    RunOptionTextEditor(title: "DNS options", text: $options.dnsOptions, placeholder: "ndots:0")
                                    RunOptionTextEditor(title: "DNS search", text: $options.dnsSearch, placeholder: "local")
                                }
                                .padding(.top, 8)
                            }

                            Button {
                                Task { await store.buildImage(options: options) }
                            } label: {
                                Label("Build Image", systemImage: "hammer")
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(options.tag.nilIfBlank == nil || store.isBusy)
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Builder")
                                .font(.headline)
                            TextField("CPUs", text: $builderCPUs)
                            TextField("Memory", text: $builderMemory)
                            TextField("DNS domain", text: $builderDNSDomain)
                            DisclosureGroup("DNS options") {
                                VStack(alignment: .leading, spacing: 10) {
                                    RunOptionTextEditor(title: "DNS servers", text: $builderDNS, placeholder: "1.1.1.1")
                                    RunOptionTextEditor(title: "Resolver options", text: $builderDNSOptions, placeholder: "ndots:0")
                                    RunOptionTextEditor(title: "Search domains", text: $builderDNSSearch, placeholder: "local")
                                }
                                .padding(.top, 8)
                            }
                            HStack {
                                Button("Refresh") {
                                    Task { await store.refreshAll() }
                                }
                                .disabled(store.isBusy)
                                Button(role: .destructive) {
                                    showingBuilderDeleteConfirmation = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .disabled(store.isBusy)
                            }
                            OutputView(text: store.builderStatus)
                                .frame(height: 190)
                        }
                    }
                }

                Text("Build Output")
                    .font(.headline)
                OutputView(text: store.buildOutput)
                    .frame(minHeight: 220)
            }
            .pagePadding()
        }
        .confirmationDialog("Delete the builder?", isPresented: $showingBuilderDeleteConfirmation, titleVisibility: .visible) {
            Button("Delete Builder", role: .destructive) {
                Task { await store.deleteBuilder(force: true) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The builder VM and its temporary state will be removed.")
        }
    }
}

private enum AssetDestructiveAction: Equatable {
    case prune
    case deleteAll
    case deleteSelected
}

struct VolumesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var name = ""
    @State private var size = ""
    @State private var labels = ""
    @State private var opts = ""
    @State private var showingCreateForm = false
    @State private var destructiveAction: AssetDestructiveAction?
    @State private var selectedDeleteTarget: VolumeRecord?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                PageHeader("Volumes", subtitle: "Create, inspect, and prune persistent volumes") {
                    HStack {
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                showingCreateForm.toggle()
                            }
                        } label: {
                            Label("New", systemImage: "plus")
                        }
                        .disabled(store.isBusy)

                        Menu {
                            Button("Prune Unused") {
                                destructiveAction = .prune
                            }
                            Divider()
                            Button("Delete All User Networks", role: .destructive) {
                                destructiveAction = .deleteAll
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .help("Volume actions")
                        .disabled(store.isBusy || store.volumes.isEmpty)
                    }
                }

                if showingCreateForm {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("New Volume")
                                .font(.headline)
                            HStack {
                                TextField("Volume name", text: $name)
                                TextField("Size, optional", text: $size)
                            }
                            HStack(alignment: .top) {
                                RunOptionTextEditor(title: "Labels", text: $labels, placeholder: "com.example.role=data")
                                RunOptionTextEditor(title: "Options", text: $opts, placeholder: "key=value")
                            }
                            HStack {
                                Spacer()
                                Button("Cancel") {
                                    showingCreateForm = false
                                }
                                Button("Create Volume") {
                                    Task {
                                        let succeeded = await store.createVolume(name: name, size: size, labels: labels, opts: opts)
                                        if succeeded {
                                            name = ""
                                            size = ""
                                            labels = ""
                                            opts = ""
                                            showingCreateForm = false
                                        }
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(name.nilIfBlank == nil || store.isBusy)
                            }
                        }
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                if store.volumes.isEmpty {
                    EmptyStateView(title: "No volumes", message: "Create a named volume or run a container with a volume mount.", systemImage: "externaldrive")
                } else {
                    List(selection: $store.selectedVolumeName) {
                        ForEach(store.volumes) { volume in
                            SimpleAssetRow(icon: "externaldrive", title: volume.name, subtitle: volume.mountPoint, trailing: volume.size)
                                .tag(volume.name)
                        }
                    }
                    .listStyle(.inset)
                }
            }
            .pagePadding()

            Divider()

            InspectorShell("Volume") {
                if let volume = store.volumes.first(where: { $0.name == store.selectedVolumeName }) {
                    KeyValueGrid(rows: [
                        ("Name", volume.name),
                        ("Driver", volume.driver),
                        ("Size", volume.size),
                        ("Mount", volume.mountPoint),
                        ("Created", volume.created)
                    ])
                    HStack {
                        Button("Inspect") { Task { await store.inspectVolume(volume) } }
                            .disabled(store.isBusy)
                        Button(role: .destructive) {
                            selectedDeleteTarget = volume
                            destructiveAction = .deleteSelected
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        .disabled(store.isBusy)
                    }
                    if store.inspectOutput.nilIfBlank != nil {
                        OutputView(text: store.inspectOutput)
                            .frame(minHeight: 240)
                    }
                } else {
                    EmptyStateView(title: "Select a volume", message: "Choose a volume to view details.", systemImage: "sidebar.right")
                }
            }
        }
        .confirmationDialog(volumeConfirmationTitle, isPresented: volumeConfirmationBinding, titleVisibility: .visible) {
            Button(volumeConfirmationButtonTitle, role: .destructive) {
                performVolumeDestructiveAction()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(volumeConfirmationMessage)
        }
        .onChange(of: store.selectedVolumeName) { _, _ in
            store.inspectOutput = ""
        }
    }

    private var volumeConfirmationBinding: Binding<Bool> {
        Binding(
            get: { destructiveAction != nil },
            set: {
                if !$0 {
                    destructiveAction = nil
                    selectedDeleteTarget = nil
                }
            }
        )
    }

    private var volumeConfirmationTitle: String {
        switch destructiveAction {
        case .prune: "Prune unused volumes?"
        case .deleteAll: "Delete all volumes?"
        case .deleteSelected: "Delete \(selectedDeleteTarget?.name ?? "this volume")?"
        case nil: "Confirm Volume Action"
        }
    }

    private var volumeConfirmationButtonTitle: String {
        switch destructiveAction {
        case .prune: "Prune Volumes"
        case .deleteAll: "Delete All Volumes"
        case .deleteSelected: "Delete Volume"
        case nil: "Continue"
        }
    }

    private var volumeConfirmationMessage: String {
        destructiveAction == .deleteAll
            ? "All persistent volume data will be removed. This cannot be undone."
            : "Persistent data in the affected volume may be removed permanently."
    }

    private func performVolumeDestructiveAction() {
        let action = destructiveAction
        destructiveAction = nil
        switch action {
        case .prune:
            Task { await store.pruneVolumes() }
        case .deleteAll:
            Task { await store.deleteVolume(nil, all: true) }
        case .deleteSelected:
            guard let volume = selectedDeleteTarget else { return }
            selectedDeleteTarget = nil
            Task { await store.deleteVolume(volume) }
        case nil:
            break
        }
    }
}

struct NetworksView: View {
    @EnvironmentObject private var store: AppStore
    @State private var name = ""
    @State private var subnet = ""
    @State private var subnetV6 = ""
    @State private var plugin = ""
    @State private var pluginVariant = ""
    @State private var labels = ""
    @State private var internalOnly = false
    @State private var showingCreateForm = false
    @State private var destructiveAction: AssetDestructiveAction?
    @State private var selectedDeleteTarget: NetworkRecord?

    private var formColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 190), spacing: 10)]
    }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                PageHeader("Networks", subtitle: "Manage macOS 26 container networks") {
                    HStack {
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                showingCreateForm.toggle()
                            }
                        } label: {
                            Label("New", systemImage: "plus")
                        }
                        .disabled(store.isBusy)

                        Menu {
                            Button("Prune Unused") {
                                destructiveAction = .prune
                            }
                            Divider()
                            Button("Delete All", role: .destructive) {
                                destructiveAction = .deleteAll
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .help("Network actions")
                        .disabled(store.isBusy || store.networks.isEmpty)
                    }
                }

                if showingCreateForm {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("New Network")
                                .font(.headline)
                            LazyVGrid(columns: formColumns, alignment: .leading, spacing: 10) {
                                TextField("Network name", text: $name)
                                TextField("IPv4 subnet, optional", text: $subnet)
                                TextField("IPv6 prefix, optional", text: $subnetV6)
                                TextField("Plugin, optional", text: $plugin)
                                TextField("Plugin variant", text: $pluginVariant)
                                Toggle("Internal only", isOn: $internalOnly)
                            }
                            RunOptionTextEditor(title: "Labels", text: $labels, placeholder: "com.example.network=dev")
                            HStack {
                                Spacer()
                                Button("Cancel") {
                                    showingCreateForm = false
                                }
                                Button("Create Network") {
                                    Task {
                                        let succeeded = await store.createNetwork(name: name, subnet: subnet, internalOnly: internalOnly, subnetV6: subnetV6, plugin: plugin, pluginVariant: pluginVariant, labels: labels)
                                        if succeeded {
                                            name = ""
                                            subnet = ""
                                            subnetV6 = ""
                                            plugin = ""
                                            pluginVariant = ""
                                            labels = ""
                                            internalOnly = false
                                            showingCreateForm = false
                                        }
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(name.nilIfBlank == nil || store.isBusy)
                            }
                        }
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                if store.networks.isEmpty {
                    EmptyStateView(title: "No networks", message: "Create a user-defined network for grouped containers.", systemImage: "network")
                } else {
                    List(selection: $store.selectedNetworkName) {
                        ForEach(store.networks) { network in
                            SimpleAssetRow(icon: "network", title: network.name, subtitle: network.subnet, trailing: network.driver)
                                .tag(network.name)
                        }
                    }
                    .listStyle(.inset)
                }
            }
            .pagePadding()

            Divider()

            InspectorShell("Network") {
                if let network = store.networks.first(where: { $0.name == store.selectedNetworkName }) {
                    KeyValueGrid(rows: [
                        ("Name", network.name),
                        ("Driver", network.driver),
                        ("Subnet", network.subnet),
                        ("Gateway", network.gateway),
                        ("Created", network.created)
                    ])
                    HStack {
                        Button("Inspect") { Task { await store.inspectNetwork(network) } }
                            .disabled(store.isBusy)
                        Button(role: .destructive) {
                            selectedDeleteTarget = network
                            destructiveAction = .deleteSelected
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        .disabled(store.isBusy || network.name == "default")
                        .help(network.name == "default" ? "The default network is managed by the runtime" : "Delete network")
                    }
                    if store.inspectOutput.nilIfBlank != nil {
                        OutputView(text: store.inspectOutput)
                            .frame(minHeight: 240)
                    }
                } else {
                    EmptyStateView(title: "Select a network", message: "Choose a network to view details.", systemImage: "sidebar.right")
                }
            }
        }
        .confirmationDialog(networkConfirmationTitle, isPresented: networkConfirmationBinding, titleVisibility: .visible) {
            Button(networkConfirmationButtonTitle, role: .destructive) {
                performNetworkDestructiveAction()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(networkConfirmationMessage)
        }
        .onChange(of: store.selectedNetworkName) { _, _ in
            store.inspectOutput = ""
        }
    }

    private var networkConfirmationBinding: Binding<Bool> {
        Binding(
            get: { destructiveAction != nil },
            set: {
                if !$0 {
                    destructiveAction = nil
                    selectedDeleteTarget = nil
                }
            }
        )
    }

    private var networkConfirmationTitle: String {
        switch destructiveAction {
        case .prune: "Prune unused networks?"
        case .deleteAll: "Delete all user networks?"
        case .deleteSelected: "Delete \(selectedDeleteTarget?.name ?? "this network")?"
        case nil: "Confirm Network Action"
        }
    }

    private var networkConfirmationButtonTitle: String {
        switch destructiveAction {
        case .prune: "Prune Networks"
        case .deleteAll: "Delete User Networks"
        case .deleteSelected: "Delete Network"
        case nil: "Continue"
        }
    }

    private var networkConfirmationMessage: String {
        destructiveAction == .deleteAll
            ? "Containers attached only to these networks may lose connectivity."
            : "The affected network will no longer be available to containers."
    }

    private func performNetworkDestructiveAction() {
        let action = destructiveAction
        destructiveAction = nil
        switch action {
        case .prune:
            Task { await store.pruneNetworks() }
        case .deleteAll:
            Task { await store.deleteNetwork(nil, all: true) }
        case .deleteSelected:
            guard let network = selectedDeleteTarget else { return }
            selectedDeleteTarget = nil
            Task { await store.deleteNetwork(network) }
        case nil:
            break
        }
    }
}

struct SimpleAssetRow: View {
    var icon: String
    var title: String
    var subtitle: String
    var trailing: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle.isEmpty ? "-" : subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(trailing.isEmpty ? "-" : trailing)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 5)
    }
}

struct RegistriesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var server = "ghcr.io"
    @State private var username = ""
    @State private var password = ""
    @State private var showingLoginForm = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PageHeader("Registries", subtitle: "Registry credentials") {
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        showingLoginForm.toggle()
                    }
                } label: {
                    Label("Login", systemImage: "key")
                }
                .disabled(store.isBusy)
            }

            if showingLoginForm {
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Registry Login")
                            .font(.headline)
                        TextField("Server", text: $server)
                        TextField("Username", text: $username)
                        SecureField("Password or token", text: $password)
                        HStack {
                            Text("Credentials are stored by the Apple container CLI.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("Cancel") {
                                showingLoginForm = false
                            }
                            Button("Login") {
                                Task {
                                    let succeeded = await store.registryLogin(server: server, username: username, password: password)
                                    if succeeded {
                                        password = ""
                                        showingLoginForm = false
                                    }
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(server.nilIfBlank == nil || password.nilIfBlank == nil || store.isBusy)
                        }
                    }
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            if store.registries.isEmpty {
                EmptyStateView(title: "No registry logins", message: "Log in to pull private images.", systemImage: "key")
            } else {
                List {
                    ForEach(store.registries) { registry in
                        HStack {
                            Image(systemName: "key.fill")
                                .foregroundStyle(.yellow)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(registry.server)
                                    .font(.headline)
                                Text(registry.username.isEmpty ? registry.scheme : registry.username)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Logout") {
                                Task { await store.registryLogout(registry) }
                            }
                            .disabled(store.isBusy)
                        }
                        .padding(.vertical, 5)
                    }
                }
                .listStyle(.inset)
            }
        }
        .pagePadding()
    }
}

struct DiagnosticsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var command = "container system status --format json"

    private var diagnosticColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 340), spacing: 12, alignment: .top)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader("Diagnostics", subtitle: "Status, history, and targeted checks") {
                    EmptyView()
                }

                if let error = store.lastError?.nilIfBlank {
                    ErrorBanner(message: error)
                }

                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Command Runner")
                            .font(.headline)
                        HStack {
                            TextField("container ...", text: $command)
                                .onSubmit {
                                    guard !store.isBusy, command.nilIfBlank != nil else { return }
                                    Task { await store.runCustomCommand(command) }
                                }
                            Button {
                                Task { await store.runCustomCommand(command) }
                            } label: {
                                Label("Run", systemImage: "terminal")
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(store.isBusy || command.nilIfBlank == nil)
                        }
                        OutputView(text: store.diagnosticsOutput)
                            .frame(height: store.diagnosticsOutput.nilIfBlank == nil ? 96 : 220)
                    }
                }

                LazyVGrid(columns: diagnosticColumns, alignment: .leading, spacing: 12) {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("System Status")
                                .font(.headline)
                            OutputView(text: ContainerOutputParser.prettyJSONOrRaw(store.summary.rawStatus))
                                .frame(height: 240)
                        }
                    }
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Recent Commands")
                                .font(.headline)
                            if store.recentCommands.isEmpty {
                                Text("No command history yet.")
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(store.recentCommands) { command in
                                    CommandHistoryRow(command: command)
                                    Divider()
                                }
                            }
                        }
                    }
                }
            }
            .pagePadding()
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var cliPath = Preferences.cliPath
    @State private var autoRefresh = Preferences.autoRefresh
    @State private var refreshInterval = Preferences.refreshInterval
    @State private var containerCPUs = ""
    @State private var containerMemory = ""
    @State private var buildCPUs = ""
    @State private var buildMemory = ""
    @State private var buildRosetta = true
    @State private var dnsDomain = ""
    @State private var networkSubnet = ""
    @State private var networkSubnetV6 = ""
    @State private var registryDomain = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader("Settings", subtitle: "CLI, runtime defaults, and refresh behavior") {
                    Button {
                        save()
                    } label: {
                        Label("Save", systemImage: "checkmark")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!hasAppSettingsChanges || store.isBusy)
                }

                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Apple container CLI")
                            .font(.headline)
                        TextField("/usr/local/bin/container", text: $cliPath)
                        Text("Leave blank to use the bundled CLI first, then /usr/local/bin, /opt/homebrew/bin, or PATH.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Runtime Defaults")
                            .font(.headline)
                        Text("Used when Run, Create, or Build leaves a per-command limit blank.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
                            GridRow {
                                Text("Containers")
                                    .foregroundStyle(.secondary)
                                TextField("CPUs, e.g. 4", text: $containerCPUs)
                                TextField("Memory, e.g. 8G", text: $containerMemory)
                            }
                            GridRow {
                                Text("Builder")
                                    .foregroundStyle(.secondary)
                                TextField("CPUs, e.g. 4", text: $buildCPUs)
                                TextField("Memory, e.g. 8G", text: $buildMemory)
                            }
                        }
                        .font(.subheadline)

                        Toggle("Use Rosetta when building amd64 images on Apple Silicon", isOn: $buildRosetta)

                        HStack {
                            Button {
                                Task {
                                    await store.refreshSystemSettings()
                                    syncRuntimeFields()
                                }
                            } label: {
                                Label("Refresh", systemImage: "arrow.clockwise")
                            }

                            Button {
                                applyRuntimeDefaults()
                            } label: {
                                Label("Apply Runtime Defaults", systemImage: "slider.horizontal.3")
                            }
                            .buttonStyle(.borderedProminent)

                            Spacer()
                        }
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Network and Registry Defaults")
                            .font(.headline)
                        HStack {
                            TextField("DNS domain", text: $dnsDomain)
                            TextField("Registry domain", text: $registryDomain)
                        }
                        HStack {
                            TextField("IPv4 subnet", text: $networkSubnet)
                            TextField("IPv6 prefix", text: $networkSubnetV6)
                        }
                        Button {
                            applyRuntimeDefaults()
                        } label: {
                            Label("Apply Network Defaults", systemImage: "network")
                        }
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Storage")
                                .font(.headline)
                            Spacer()
                            Button {
                                Task { await store.refreshSystemSettings() }
                            } label: {
                                Image(systemName: "arrow.clockwise")
                            }
                            .help("Refresh disk usage")
                            .accessibilityLabel("Refresh disk usage")
                            .disabled(store.isBusy)
                        }
                        Text("Global disk caps are not available in the current Apple container CLI. Per-volume limits remain available.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if store.diskUsage.categories.isEmpty {
                            Text("Disk usage has not been checked.")
                                .foregroundStyle(.secondary)
                        } else {
                            HStack(alignment: .firstTextBaseline) {
                                Text(store.diskUsage.formattedTotal)
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .monospacedDigit()
                                Text("used")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                if store.diskUsage.reclaimableInBytes > 0 {
                                    Text("\(store.diskUsage.formattedReclaimable) reclaimable")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Divider()

                            ForEach(store.diskUsage.categories) { category in
                                HStack(spacing: 10) {
                                    Image(systemName: diskUsageIcon(for: category.id))
                                        .foregroundStyle(.secondary)
                                        .frame(width: 20)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(category.name)
                                            .font(.subheadline)
                                        Text("\(category.active) active of \(category.total)")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text(category.formattedSize)
                                            .font(.subheadline)
                                            .monospacedDigit()
                                        if category.reclaimableInBytes > 0 {
                                            Text("\(category.formattedReclaimable) reclaimable")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }

                        if store.diskUsageOutput != "Not checked" {
                            DisclosureGroup("Raw usage data") {
                                OutputView(text: store.diskUsageOutput)
                                    .frame(height: 110)
                                    .padding(.top, 6)
                            }
                        }
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Refresh")
                            .font(.headline)
                        Toggle("Auto refresh", isOn: $autoRefresh)
                        HStack {
                            Text("Interval")
                            Slider(value: $refreshInterval, in: 5...60, step: 5)
                            Text("\(Int(refreshInterval))s")
                                .frame(width: 44, alignment: .trailing)
                        }
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Detected Runtime")
                            .font(.headline)
                        KeyValueGrid(rows: [
                            ("CLI", store.summary.cliPath),
                            ("Version", store.summary.version),
                            ("Health", store.summary.health.title)
                        ])
                    }
                }
            }
            .pagePadding()
        }
        .onAppear {
            cliPath = Preferences.cliPath
            autoRefresh = Preferences.autoRefresh
            refreshInterval = Preferences.refreshInterval
            Task {
                await store.refreshSystemSettings()
                syncRuntimeFields()
            }
        }
    }

    private func save() {
        Preferences.cliPath = cliPath
        Preferences.autoRefresh = autoRefresh
        Preferences.refreshInterval = refreshInterval
        store.configureAutoRefresh()
        Task { await store.refreshAll() }
    }

    private var hasAppSettingsChanges: Bool {
        cliPath != Preferences.cliPath ||
            autoRefresh != Preferences.autoRefresh ||
            refreshInterval != Preferences.refreshInterval
    }

    private func syncRuntimeFields() {
        containerCPUs = propertyValue("container.cpus")
        containerMemory = propertyValue("container.memory")
        buildCPUs = propertyValue("build.cpus")
        buildMemory = propertyValue("build.memory")
        buildRosetta = propertyValue("build.rosetta").lowercased() != "false"
        dnsDomain = propertyValue("dns.domain")
        networkSubnet = propertyValue("network.subnet")
        networkSubnetV6 = propertyValue("network.subnetv6")
        registryDomain = propertyValue("registry.domain")
    }

    private func propertyValue(_ id: String) -> String {
        store.systemProperties.first { $0.id == id }?.value ?? ""
    }

    private func diskUsageIcon(for id: String) -> String {
        switch id {
        case "containers": "shippingbox"
        case "images": "square.stack.3d.up"
        case "volumes": "externaldrive"
        default: "internaldrive"
        }
    }

    private func applyRuntimeDefaults() {
        Task {
            await store.applySystemProperties([
                ("container.cpus", containerCPUs),
                ("container.memory", containerMemory),
                ("build.cpus", buildCPUs),
                ("build.memory", buildMemory),
                ("build.rosetta", buildRosetta ? "true" : "false"),
                ("dns.domain", dnsDomain),
                ("network.subnet", networkSubnet),
                ("network.subnetv6", networkSubnetV6),
                ("registry.domain", registryDomain)
            ])
            syncRuntimeFields()
        }
    }
}
