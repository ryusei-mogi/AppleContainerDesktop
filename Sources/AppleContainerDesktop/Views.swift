import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: AppStore

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: 180), spacing: 12)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader("Dashboard", subtitle: "Local Apple container runtime overview") {
                    HStack {
                        Button {
                            Task { await store.startSystem() }
                        } label: {
                            Label("Start", systemImage: "play.fill")
                        }
                        Button {
                            Task { await store.stopSystem() }
                        } label: {
                            Label("Stop", systemImage: "stop.fill")
                        }
                    }
                }

                RuntimeOverviewCard()

                if let error = store.lastError, !error.isEmpty {
                    ErrorBanner(message: error)
                }

                LazyVGrid(columns: columns, spacing: 12) {
                    MetricCard(title: "Running", value: "\(store.runningContainers)", footnote: "\(store.stoppedContainers) stopped", systemImage: "play.circle", tint: .green)
                    MetricCard(title: "Containers", value: "\(store.containers.count)", footnote: "All known containers", systemImage: "shippingbox", tint: .blue)
                    MetricCard(title: "Images", value: "\(store.images.count)", footnote: "Local OCI images", systemImage: "square.stack.3d.up", tint: .purple)
                    MetricCard(title: "Volumes", value: "\(store.volumes.count)", footnote: "Persistent volumes", systemImage: "externaldrive", tint: .teal)
                    MetricCard(title: "Networks", value: "\(store.networks.count)", footnote: "User-defined networks", systemImage: "network", tint: .indigo)
                    MetricCard(title: "CLI Commands", value: "\(ContainerCommandCatalog.all.count)", footnote: "GUI-exposed actions", systemImage: "terminal", tint: .orange)
                }

                HStack(alignment: .top, spacing: 12) {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Active Containers")
                                .font(.headline)
                            if store.containers.isEmpty {
                                Text("No containers returned by the runtime.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(store.containers.prefix(6)) { container in
                                    ContainerCompactRow(container: container)
                                    if container.id != store.containers.prefix(6).last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Recent Commands")
                                .font(.headline)
                            if store.recentCommands.isEmpty {
                                Text("No commands have been recorded yet.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(store.recentCommands.prefix(6)) { command in
                                    CommandHistoryRow(command: command)
                                    if command.id != store.recentCommands.prefix(6).last?.id {
                                        Divider()
                                    }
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

struct RuntimeOverviewCard: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        Card {
            HStack(alignment: .top, spacing: 18) {
                ZStack {
                    Circle()
                        .fill(store.summary.health.tint.opacity(0.14))
                    Image(systemName: store.summary.health == .ready ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(store.summary.health.tint)
                }
                .frame(width: 58, height: 58)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(store.summary.health.title)
                            .font(.title3)
                            .fontWeight(.semibold)
                        StatusPill(summary: store.summary)
                    }
                    Text(store.summary.statusText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(4)
                    KeyValueGrid(rows: [
                        ("CLI", store.summary.cliPath),
                        ("Version", store.summary.version),
                        ("Last update", store.summary.lastUpdated?.formatted(date: .omitted, time: .standard) ?? "-")
                    ])
                }
                Spacer()
            }
        }
    }
}

struct ContainerCompactRow: View {
    var container: ContainerRecord

    var body: some View {
        HStack {
            Circle()
                .fill(container.isRunning ? .green : .secondary)
                .frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(container.displayName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(container.image)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(container.status.isEmpty ? container.state : container.status)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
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
    @State private var execCommand = "/bin/sh -lc 'uname -a'"

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                PageHeader("Containers", subtitle: "Run, inspect, and operate container VMs") {
                    HStack {
                        Button {
                            showingRunSheet = true
                        } label: {
                            Label("Run", systemImage: "plus")
                        }
                        Button {
                            Task { await store.pruneContainers() }
                        } label: {
                            Label("Prune", systemImage: "trash")
                        }
                    }
                }

                if store.containers.isEmpty {
                    EmptyStateView(title: "No containers", message: "Start the Apple container service or run a new container.", systemImage: "shippingbox")
                } else {
                    List(selection: $store.selectedContainerID) {
                        ForEach(store.containers) { container in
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
    }
}

struct ContainerRow: View {
    var container: ContainerRecord

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(container.isRunning ? .green : .gray)
                .frame(width: 9, height: 9)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(container.displayName)
                        .font(.headline)
                    Text(container.shortID)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(container.image)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(container.status.isEmpty ? container.state : container.status)
                    .font(.caption)
                    .foregroundStyle(container.isRunning ? .green : .secondary)
                Text(container.ports.isEmpty ? "-" : container.ports)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 5)
    }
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

    var body: some View {
        InspectorShell("Container") {
            if let container = store.selectedContainer {
                KeyValueGrid(rows: [
                    ("Name", container.displayName),
                    ("ID", container.id),
                    ("Image", container.image),
                    ("State", container.state),
                    ("Status", container.status),
                    ("CPU", container.snapshot.cpu),
                    ("Memory", container.snapshot.memory),
                    ("Ports", container.ports)
                ])

                Divider()

                HStack {
                    Button {
                        Task { await store.startContainer(container, attach: startAttach, interactive: startInteractive) }
                    } label: {
                        Image(systemName: "play.fill")
                    }
                    .help("Start")
                    .disabled(container.isRunning)

                    Button {
                        Task { await store.stopContainer(container, signal: stopSignal, time: stopTime) }
                    } label: {
                        Image(systemName: "stop.fill")
                    }
                    .help("Stop")
                    .disabled(!container.isRunning)

                    Button {
                        Task { await store.killContainer(container, signal: killSignal) }
                    } label: {
                        Image(systemName: "bolt.fill")
                    }
                    .help("Kill")
                    .disabled(!container.isRunning)

                    Button(role: .destructive) {
                        Task { await store.deleteContainer(container) }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .help("Delete")
                }
                .buttonStyle(.bordered)

                DisclosureGroup("Lifecycle Options") {
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle("Start attached", isOn: $startAttach)
                        Toggle("Start interactive", isOn: $startInteractive)
                        TextField("Stop signal", text: $stopSignal)
                        TextField("Stop time", text: $stopTime)
                        TextField("Kill signal", text: $killSignal)
                    }
                    .padding(.top, 6)
                }

                HStack {
                    Button("Logs") {
                        Task { await store.fetchLogs(for: container, follow: followLogs, lines: logLines) }
                    }
                    Button("Boot Logs") {
                        Task { await store.fetchLogs(for: container, boot: true, follow: followLogs, lines: logLines) }
                    }
                    Button("Inspect") {
                        Task { await store.inspectContainer(container) }
                    }
                }

                HStack {
                    TextField("Log lines", text: $logLines)
                    Toggle("Follow", isOn: $followLogs)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Exec")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack {
                        TextField("Command", text: $execCommand)
                        Button {
                            Task { await store.execShell(container, command: execCommand, detach: execDetach) }
                        } label: {
                            Image(systemName: "terminal")
                        }
                        .help("Execute")
                    }
                    Toggle("Detach exec", isOn: $execDetach)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Export")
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
                    }
                }

                Text("Logs")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                OutputView(text: store.logsOutput)
                    .frame(height: 180)

                Text("Inspect")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                OutputView(text: store.inspectOutput)
            } else {
                EmptyStateView(title: "Select a container", message: "Choose a container to see logs, JSON, stats, and actions.", systemImage: "sidebar.right")
            }
        }
    }
}

struct RunContainerSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var options = RunOptions()
    @State private var createOnly = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Container")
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
                    TextField("Image", text: $options.image)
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
            .frame(height: 430)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button(createOnly ? "Create" : "Run") {
                    Task {
                        if createOnly {
                            await store.createContainer(options: options)
                        } else {
                            await store.runContainer(options: options)
                        }
                        dismiss()
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(22)
        .frame(width: 860)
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
            TextEditor(text: $text)
                .font(.system(.caption, design: .monospaced))
                .frame(minHeight: 58)
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(.quaternary)
                )
            Text("One per line or comma-separated. Example: \(placeholder)")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

struct ImagesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showingPullSheet = false

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                PageHeader("Images", subtitle: "Pull, inspect, tag, and clean local OCI images") {
                    HStack {
                        Button {
                            showingPullSheet = true
                        } label: {
                            Label("Pull", systemImage: "arrow.down.to.line")
                        }
                        Button {
                            Task { await store.pruneImages(all: false) }
                        } label: {
                            Label("Prune", systemImage: "trash")
                        }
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
                        Button(role: .destructive) {
                            Task { await store.deleteImage(image) }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    OutputView(text: store.inspectOutput)
                } else {
                    EmptyStateView(title: "Select an image", message: "Choose an image to inspect or delete it.", systemImage: "sidebar.right")
                }
            }
        }
        .sheet(isPresented: $showingPullSheet) {
            PullImageSheet()
                .environmentObject(store)
        }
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

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Pull Image")
                .font(.title2)
                .fontWeight(.semibold)
            TextField("Image reference", text: $reference)
            TextField("Platform, optional", text: $platform)
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Pull") {
                    Task {
                        await store.pullImage(reference: reference, platform: platform)
                        dismiss()
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(22)
        .frame(width: 430)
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
                        Button {
                            Task { await store.stopBuilder() }
                        } label: {
                            Label("Stop", systemImage: "stop.fill")
                        }
                    }
                }

                HStack(alignment: .top, spacing: 12) {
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
                                TextField("Arch", text: $options.arch)
                                TextField("OS", text: $options.os)
                            }
                            TextField("Output config", text: $options.output)
                            TextField("Progress", text: $options.progress)
                            TextField("Target stage", text: $options.target)
                            TextField("Vsock port", text: $options.vsockPort)
                            TextField("DNS domain", text: $options.dnsDomain)
                            RunOptionTextEditor(title: "Build args (--build-arg)", text: $options.buildArgs, placeholder: "VERSION=1.0")
                            RunOptionTextEditor(title: "Labels (--label)", text: $options.labels, placeholder: "org.opencontainers.image.title=app")
                            RunOptionTextEditor(title: "Secrets (--secret)", text: $options.secrets, placeholder: "id=npmrc,src=/path/.npmrc")
                            RunOptionTextEditor(title: "DNS (--dns)", text: $options.dns, placeholder: "1.1.1.1")
                            RunOptionTextEditor(title: "DNS options (--dns-option)", text: $options.dnsOptions, placeholder: "ndots:0")
                            RunOptionTextEditor(title: "DNS search (--dns-search)", text: $options.dnsSearch, placeholder: "local")
                            HStack {
                                Toggle("No cache", isOn: $options.noCache)
                                Toggle("Pull base images", isOn: $options.pullBaseImages)
                                Toggle("Quiet", isOn: $options.quiet)
                            }
                            Button {
                                Task { await store.buildImage(options: options) }
                            } label: {
                                Label("Build Image", systemImage: "hammer")
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Builder")
                                .font(.headline)
                            TextField("CPUs", text: $builderCPUs)
                            TextField("Memory", text: $builderMemory)
                            TextField("DNS domain", text: $builderDNSDomain)
                            RunOptionTextEditor(title: "DNS (--dns)", text: $builderDNS, placeholder: "1.1.1.1")
                            RunOptionTextEditor(title: "DNS options (--dns-option)", text: $builderDNSOptions, placeholder: "ndots:0")
                            RunOptionTextEditor(title: "DNS search (--dns-search)", text: $builderDNSSearch, placeholder: "local")
                            HStack {
                                Button("Refresh") {
                                    Task { await store.refreshAll() }
                                }
                                Button(role: .destructive) {
                                    Task { await store.deleteBuilder(force: true) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            OutputView(text: store.builderStatus)
                                .frame(height: 190)
                        }
                    }
                    .frame(width: 360)
                }

                Text("Build Output")
                    .font(.headline)
                OutputView(text: store.buildOutput)
                    .frame(minHeight: 300)
            }
            .pagePadding()
        }
    }
}

struct VolumesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var name = ""
    @State private var size = ""
    @State private var labels = ""
    @State private var opts = ""

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                PageHeader("Volumes", subtitle: "Create, inspect, and prune persistent volumes") {
                    HStack {
                        Button {
                            Task { await store.createVolume(name: name, size: size, labels: labels, opts: opts) }
                        } label: {
                            Label("Create", systemImage: "plus")
                        }
                        Button(role: .destructive) {
                            Task { await store.deleteVolume(nil, all: true) }
                        } label: {
                            Label("Delete All", systemImage: "trash")
                        }
                        Button {
                            Task { await store.pruneVolumes() }
                        } label: {
                            Label("Prune", systemImage: "trash")
                        }
                    }
                }
                HStack {
                    TextField("Volume name", text: $name)
                    TextField("Size, optional", text: $size)
                }
                HStack(alignment: .top) {
                    RunOptionTextEditor(title: "Labels (--label)", text: $labels, placeholder: "com.example.role=data")
                    RunOptionTextEditor(title: "Options (--opt)", text: $opts, placeholder: "key=value")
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
                        Button(role: .destructive) {
                            Task { await store.deleteVolume(volume) }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    OutputView(text: store.inspectOutput)
                } else {
                    EmptyStateView(title: "Select a volume", message: "Choose a volume to inspect or delete.", systemImage: "sidebar.right")
                }
            }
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

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                PageHeader("Networks", subtitle: "Manage macOS 26 container networks") {
                    HStack {
                        Button {
                            Task { await store.createNetwork(name: name, subnet: subnet, internalOnly: internalOnly, subnetV6: subnetV6, plugin: plugin, pluginVariant: pluginVariant, labels: labels) }
                        } label: {
                            Label("Create", systemImage: "plus")
                        }
                        Button(role: .destructive) {
                            Task { await store.deleteNetwork(nil, all: true) }
                        } label: {
                            Label("Delete All", systemImage: "trash")
                        }
                        Button {
                            Task { await store.pruneNetworks() }
                        } label: {
                            Label("Prune", systemImage: "trash")
                        }
                    }
                }
                HStack {
                    TextField("Network name", text: $name)
                    TextField("Subnet, optional", text: $subnet)
                    TextField("Subnet v6", text: $subnetV6)
                    Toggle("Internal", isOn: $internalOnly)
                }
                HStack {
                    TextField("Plugin", text: $plugin)
                    TextField("Plugin variant", text: $pluginVariant)
                }
                RunOptionTextEditor(title: "Labels (--label)", text: $labels, placeholder: "com.example.network=dev")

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
                        Button(role: .destructive) {
                            Task { await store.deleteNetwork(network) }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    OutputView(text: store.inspectOutput)
                } else {
                    EmptyStateView(title: "Select a network", message: "Choose a network to inspect or delete.", systemImage: "sidebar.right")
                }
            }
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

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                PageHeader("Registries", subtitle: "Manage registry credentials used by container") {
                    Button {
                        Task { await store.registryLogin(server: server, username: username, password: password) }
                    } label: {
                        Label("Login", systemImage: "key")
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Registry Login")
                            .font(.headline)
                        TextField("Server", text: $server)
                        TextField("Username", text: $username)
                        SecureField("Password or token", text: $password)
                    }
                }

                if store.registries.isEmpty {
                    EmptyStateView(title: "No registry logins", message: "Authenticated registries will appear here.", systemImage: "key")
                } else {
                    List {
                        ForEach(store.registries) { registry in
                            HStack {
                                Image(systemName: "key.fill")
                                    .foregroundStyle(.yellow)
                                VStack(alignment: .leading) {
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
                            }
                            .padding(.vertical, 5)
                        }
                    }
                    .listStyle(.inset)
                }
            }
            .pagePadding()

            Divider()

            InspectorShell("Registry") {
                Text("Credentials are stored by Apple's container CLI. Passwords are never persisted by this app.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                OutputView(text: store.inspectOutput)
            }
        }
    }
}

struct MachinesView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PageHeader("Machines", subtitle: "Container machines for VM-backed development workflows") {
                Button {
                    Task { await store.refreshAll() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
            }

            if store.machines.isEmpty {
                EmptyStateView(title: "No machines", message: "Create machines from the container CLI when you need persistent VM shells.", systemImage: "desktopcomputer")
            } else {
                List {
                    ForEach(store.machines) { machine in
                        HStack {
                            Image(systemName: machine.defaultMachine ? "checkmark.seal.fill" : "desktopcomputer")
                                .foregroundStyle(machine.defaultMachine ? .green : .secondary)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(machine.name)
                                    .font(.headline)
                                Text(machine.id)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(machine.state)
                                .font(.caption)
                            Button("Default") {
                                Task { await store.setDefaultMachine(machine) }
                            }
                            .disabled(machine.defaultMachine)
                            Button("Stop") {
                                Task { await store.stopMachine(machine) }
                            }
                            Button(role: .destructive) {
                                Task { await store.deleteMachine(machine) }
                            } label: {
                                Image(systemName: "trash")
                            }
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader("Diagnostics", subtitle: "Run focused CLI checks and inspect recent command output") {
                    EmptyView()
                }

                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Command Runner")
                            .font(.headline)
                        HStack {
                            TextField("container ...", text: $command)
                            Button {
                                Task { await store.runCustomCommand(command) }
                            } label: {
                                Label("Run", systemImage: "terminal")
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        OutputView(text: store.diagnosticsOutput)
                            .frame(height: 220)
                    }
                }

                HStack(alignment: .top, spacing: 12) {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("System Status")
                                .font(.headline)
                            OutputView(text: store.summary.rawStatus)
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

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PageHeader("Settings", subtitle: "CLI location and refresh behavior") {
                Button {
                    save()
                } label: {
                    Label("Save", systemImage: "checkmark")
                }
                .buttonStyle(.borderedProminent)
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

            Spacer()
        }
        .pagePadding()
        .onAppear {
            cliPath = Preferences.cliPath
            autoRefresh = Preferences.autoRefresh
            refreshInterval = Preferences.refreshInterval
        }
    }

    private func save() {
        Preferences.cliPath = cliPath
        Preferences.autoRefresh = autoRefresh
        Preferences.refreshInterval = refreshInterval
        store.configureAutoRefresh()
        Task { await store.refreshAll() }
    }
}
