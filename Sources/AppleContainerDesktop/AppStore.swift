import Combine
import Foundation

@MainActor
final class AppStore: ObservableObject {
    @Published var selection: SidebarSection = .dashboard
    @Published var summary = SystemSummary()
    @Published var containers: [ContainerRecord] = []
    @Published var pendingContainers: [ContainerRecord] = []
    @Published var images: [ImageRecord] = []
    @Published var volumes: [VolumeRecord] = []
    @Published var networks: [NetworkRecord] = []
    @Published var registries: [RegistryRecord] = []
    @Published var selectedContainerID: String?
    @Published var selectedImageID: String?
    @Published var selectedVolumeName: String?
    @Published var selectedNetworkName: String?
    @Published var logsOutput = ""
    @Published var inspectOutput = ""
    @Published var execOutput = ""
    @Published var exportOutput = ""
    @Published var diagnosticsOutput = ""
    @Published var buildOutput = ""
    @Published var builderStatus = "Not checked"
    @Published var systemProperties: [SystemPropertyRecord] = []
    @Published var diskUsage = DiskUsageSummary()
    @Published var diskUsageOutput = "Not checked"
    @Published var recentCommands: [RecentCommand] = []
    @Published var isRefreshing = false
    @Published private(set) var activeActionCount = 0
    @Published var activityText = "Idle"
    @Published var lastError: String?

    private let cli = ContainerCLI()
    private var refreshTask: Task<Void, Never>?
    private var refreshRequested = false
    private var lastErrorFromRefresh = false

    var selectedContainer: ContainerRecord? {
        guard let selectedContainerID else {
            return visibleContainers.first
        }
        return visibleContainers.first { matchesContainerSelection($0, selectedContainerID) }
    }

    var selectedImage: ImageRecord? {
        images.first { $0.id == selectedImageID || $0.displayName == selectedImageID }
    }

    var runningContainers: Int {
        containers.filter(\.isRunning).count
    }

    var stoppedContainers: Int {
        max(0, containers.count - runningContainers)
    }

    var visibleContainers: [ContainerRecord] {
        pendingContainers + containers
    }

    var isBusy: Bool {
        activeActionCount > 0
    }

    var errorTitle: String {
        lastErrorFromRefresh ? "Refresh Failed" : "Action Failed"
    }

    func appear() {
        if summary.lastUpdated == nil {
            Task { await refreshAll() }
        }
        configureAutoRefresh()
    }

    func configureAutoRefresh() {
        refreshTask?.cancel()
        guard Preferences.autoRefresh else { return }

        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                let seconds = max(5, Preferences.refreshInterval)
                try? await Task.sleep(for: .seconds(seconds))
                guard !Task.isCancelled else { return }
                await self?.refreshAll()
            }
        }
    }

    func refreshAll() async {
        if isRefreshing {
            refreshRequested = true
            return
        }

        repeat {
            refreshRequested = false
            await performRefresh()
        } while refreshRequested
    }

    private func performRefresh() async {
        isRefreshing = true
        if activeActionCount == 0 {
            activityText = "Refreshing"
        }
        defer {
            isRefreshing = false
            if activeActionCount == 0 {
                activityText = "Idle"
            }
        }

        let cliPath = cli.resolvedExecutable()
        async let versionResult = cli.run(["--version"], timeout: 5)
        async let statusResult = cli.run(["system", "status", "--format", "json"], timeout: 10)
        let (version, status) = await (versionResult, statusResult)
        summary = ContainerOutputParser.systemSummary(status: status, version: version, cliPath: cliPath)

        guard cliPath != nil else {
            containers = []
            images = []
            volumes = []
            networks = []
            registries = []
            lastError = summary.statusText
            lastErrorFromRefresh = true
            return
        }

        async let statsResult = cli.run(["stats", "--format", "json", "--no-stream"], timeout: 10)
        async let containerResult = cli.run(["list", "--all", "--format", "json"], timeout: 15)
        async let imageResult = cli.run(["image", "list", "--format", "json"], timeout: 15)
        async let volumeResult = cli.run(["volume", "list", "--format", "json"], timeout: 15)
        async let networkResult = cli.run(["network", "list", "--format", "json"], timeout: 15)
        async let registryResult = cli.run(["registry", "list", "--format", "json"], timeout: 15)
        async let builderResult = cli.run(["builder", "status", "--format", "json"], timeout: 10)
        async let propertiesResult = cli.run(["system", "property", "list", "--format", "json"], timeout: 10)
        async let diskUsageResult = cli.run(["system", "df", "--format", "json"], timeout: 10)

        let stats = await statsResult
        let containerList = await containerResult
        let imageList = await imageResult
        let volumeList = await volumeResult
        let networkList = await networkResult
        let registryList = await registryResult
        let builder = await builderResult
        let properties = await propertiesResult
        let diskUsage = await diskUsageResult

        if containerList.succeeded {
            let previousSelection = selectedContainer
            let snapshots = stats.succeeded ? ContainerOutputParser.stats(from: stats.combinedOutput) : [:]
            containers = ContainerOutputParser.containers(from: containerList.combinedOutput, stats: snapshots)
            preserveSelectedContainer(previousSelection)
        }

        if imageList.succeeded {
            images = ContainerOutputParser.images(from: imageList.combinedOutput)
            preserveAssetSelections()
        }
        if volumeList.succeeded {
            volumes = ContainerOutputParser.volumes(from: volumeList.combinedOutput)
            preserveAssetSelections()
        }
        if networkList.succeeded {
            networks = ContainerOutputParser.networks(from: networkList.combinedOutput)
            preserveAssetSelections()
        }
        if registryList.succeeded {
            registries = ContainerOutputParser.registries(from: registryList.combinedOutput)
        }
        if builder.succeeded {
            builderStatus = ContainerOutputParser.prettyJSONOrRaw(builder.combinedOutput)
        }
        if properties.succeeded {
            systemProperties = ContainerOutputParser.systemProperties(from: properties.combinedOutput)
        }
        if diskUsage.succeeded {
            self.diskUsage = ContainerOutputParser.diskUsage(from: diskUsage.combinedOutput)
            diskUsageOutput = ContainerOutputParser.prettyJSONOrRaw(diskUsage.combinedOutput)
        }

        if let failure = [
            status,
            containerList,
            imageList,
            volumeList,
            networkList,
            registryList
        ].first(where: { !$0.succeeded && !$0.combinedOutput.isEmpty }) {
            lastError = failure.combinedOutput
            lastErrorFromRefresh = true
        } else if lastErrorFromRefresh {
            lastError = nil
            lastErrorFromRefresh = false
        }
    }

    private func preserveSelectedContainer(_ previousSelection: ContainerRecord?) {
        guard let selectedContainerID else {
            self.selectedContainerID = containers.first?.id
            return
        }

        if containers.contains(where: { matchesContainerSelection($0, selectedContainerID) }) {
            return
        }

        if let previousSelection,
           let replacement = containers.first(where: { container in
               container.id == previousSelection.id ||
                   container.name == previousSelection.name ||
                   (!container.id.isEmpty && previousSelection.id.hasPrefix(container.id)) ||
                   (!previousSelection.id.isEmpty && container.id.hasPrefix(previousSelection.id))
           }) {
            self.selectedContainerID = replacement.id
            return
        }

        self.selectedContainerID = nil
    }

    private func preserveAssetSelections() {
        if let selectedImageID,
           images.contains(where: { $0.id == selectedImageID || $0.displayName == selectedImageID }) {
            self.selectedImageID = selectedImageID
        } else {
            selectedImageID = images.first?.id
        }

        if let selectedVolumeName,
           volumes.contains(where: { $0.name == selectedVolumeName }) {
            self.selectedVolumeName = selectedVolumeName
        } else {
            selectedVolumeName = volumes.first?.name
        }

        if let selectedNetworkName,
           networks.contains(where: { $0.name == selectedNetworkName }) {
            self.selectedNetworkName = selectedNetworkName
        } else {
            selectedNetworkName = networks.first?.name
        }
    }

    private func matchesContainerSelection(_ container: ContainerRecord, _ selection: String) -> Bool {
        container.id == selection ||
            container.name == selection ||
            (!container.id.isEmpty && selection.hasPrefix(container.id)) ||
            (!selection.isEmpty && container.id.hasPrefix(selection))
    }

    @discardableResult
    func runAction(_ args: [String], timeout: TimeInterval = 60, stdin: String? = nil, refreshAfter: Bool = true) async -> CommandResult {
        activeActionCount += 1
        activityText = activityLabel(for: args)
        defer {
            activeActionCount = max(0, activeActionCount - 1)
            if activeActionCount == 0 && !isRefreshing {
                activityText = "Idle"
            }
        }

        let result = await cli.run(args, timeout: timeout, stdin: stdin)
        remember(result)
        let actionError = result.succeeded ? nil : result.combinedOutput
        lastError = actionError
        lastErrorFromRefresh = false
        if refreshAfter {
            await refreshAll()
        }
        if let actionError {
            lastError = actionError
            lastErrorFromRefresh = false
        }
        return result
    }

    private func activityLabel(for args: [String]) -> String {
        let command = args.first ?? ""
        let subcommand = args.dropFirst().first ?? ""
        return switch (command, subcommand) {
        case ("system", "start"): "Starting runtime"
        case ("system", "stop"): "Stopping runtime"
        case ("image", "pull"): "Pulling image"
        case ("image", "delete"): "Deleting image"
        case ("image", "prune"): "Pruning images"
        case ("volume", "create"): "Creating volume"
        case ("volume", "delete"): "Deleting volume"
        case ("network", "create"): "Creating network"
        case ("network", "delete"): "Deleting network"
        case ("registry", "login"): "Signing in"
        case ("registry", "logout"): "Signing out"
        case ("builder", "start"): "Starting builder"
        case ("builder", "stop"): "Stopping builder"
        case ("builder", "delete"): "Deleting builder"
        default:
            switch command {
            case "run": "Starting container"
            case "create": "Creating container"
            case "start": "Starting container"
            case "stop": "Stopping container"
            case "kill": "Stopping container"
            case "delete": "Deleting container"
            case "prune": "Pruning containers"
            case "logs": "Loading logs"
            case "inspect": "Loading details"
            case "exec": "Running command"
            case "export": "Exporting container"
            case "build": "Building image"
            default: "Running command"
            }
        }
    }

    func startSystem() async {
        var args = ["system", "start"]
        let roots = cli.runtimeRoots()
        if let appRoot = roots.appRoot {
            args += ["--app-root", appRoot]
        }
        if let installRoot = roots.installRoot {
            args += ["--install-root", installRoot]
        }
        if let logRoot = roots.logRoot {
            args += ["--log-root", logRoot]
        }
        args += ["--disable-kernel-install", "--timeout", "45"]
        await runAction(args, timeout: 90)
    }

    func stopSystem() async {
        await runAction(["system", "stop"], timeout: 60)
    }

    func refreshSystemSettings() async {
        async let propertiesResult = cli.run(["system", "property", "list", "--format", "json"], timeout: 10)
        async let diskUsageResult = cli.run(["system", "df", "--format", "json"], timeout: 10)
        let properties = await propertiesResult
        let diskUsage = await diskUsageResult

        systemProperties = properties.succeeded ? ContainerOutputParser.systemProperties(from: properties.combinedOutput) : []
        self.diskUsage = diskUsage.succeeded ? ContainerOutputParser.diskUsage(from: diskUsage.combinedOutput) : DiskUsageSummary()
        diskUsageOutput = diskUsage.succeeded ? ContainerOutputParser.prettyJSONOrRaw(diskUsage.combinedOutput) : diskUsage.combinedOutput
    }

    func applySystemProperty(id: String, value: String) async {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            await runAction(["system", "property", "clear", id], timeout: 30, refreshAfter: false)
        } else {
            await runAction(["system", "property", "set", id, trimmed], timeout: 30, refreshAfter: false)
        }
        await refreshSystemSettings()
    }

    func applySystemProperties(_ properties: [(id: String, value: String)]) async {
        for property in properties {
            let trimmed = property.value.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                await runAction(["system", "property", "clear", property.id], timeout: 30, refreshAfter: false)
            } else {
                await runAction(["system", "property", "set", property.id, trimmed], timeout: 30, refreshAfter: false)
            }
        }
        await refreshSystemSettings()
    }

    func startContainer(_ container: ContainerRecord, attach: Bool = false, interactive: Bool = false) async {
        var args = ["start"]
        if attach { args.append("--attach") }
        if interactive { args.append("--interactive") }
        args.append(container.id)
        await runAction(args, timeout: 90)
    }

    func stopContainer(_ container: ContainerRecord, signal: String = "", time: String = "10") async {
        var args = ["stop"]
        addValue("--signal", signal, to: &args)
        addValue("--time", time, to: &args)
        args.append(container.id)
        await runAction(args, timeout: 90)
    }

    func killContainer(_ container: ContainerRecord, signal: String = "") async {
        var args = ["kill"]
        addValue("--signal", signal, to: &args)
        args.append(container.id)
        await runAction(args, timeout: 30)
    }

    func deleteContainer(_ container: ContainerRecord, force: Bool = true) async {
        var args = ["delete"]
        if force { args.append("--force") }
        args.append(container.id)
        await runAction(args, timeout: 60)
    }

    func pruneContainers() async {
        await runAction(["prune"], timeout: 120)
    }

    func fetchLogs(for container: ContainerRecord, boot: Bool = false, follow: Bool = false, lines: String = "300") async {
        var args = ["logs"]
        if boot { args.append("--boot") }
        if follow { args.append("--follow") }
        addValue("-n", lines, to: &args)
        args.append(container.id)
        let result = await runAction(args, timeout: 30, refreshAfter: false)
        guard let selection = selectedContainerID, matchesContainerSelection(container, selection) else { return }
        logsOutput = result.combinedOutput.nilIfBlank ?? "No logs."
    }

    func inspectContainer(_ container: ContainerRecord) async {
        let result = await runAction(["inspect", container.id], timeout: 30, refreshAfter: false)
        guard let selection = selectedContainerID, matchesContainerSelection(container, selection) else { return }
        inspectOutput = ContainerOutputParser.prettyJSONOrRaw(result.combinedOutput)
    }

    func execShell(_ container: ContainerRecord, command: String, detach: Bool = false) async {
        let commandParts = ShellWords.split(command)
        guard !commandParts.isEmpty else { return }
        var args = ["exec"]
        if detach { args.append("--detach") }
        args.append(container.id)
        args += commandParts
        let result = await runAction(args, timeout: 120, refreshAfter: false)
        guard let selection = selectedContainerID, matchesContainerSelection(container, selection) else { return }
        execOutput = result.combinedOutput.nilIfBlank ?? "No output."
    }

    func exportContainer(_ container: ContainerRecord, outputPath: String) async {
        var args = ["export"]
        addValue("--output", outputPath, to: &args)
        args.append(container.id)
        let result = await runAction(args, timeout: 300, refreshAfter: false)
        guard let selection = selectedContainerID, matchesContainerSelection(container, selection) else { return }
        exportOutput = result.combinedOutput.nilIfBlank ?? "No output."
    }

    @discardableResult
    func pullImage(reference: String, platform: String = "") async -> Bool {
        guard let reference = reference.nilIfBlank else { return false }
        var args = ["image", "pull", "--progress", "plain"]
        if let platform = platform.nilIfBlank {
            args += ["--platform", platform]
        }
        args.append(reference)
        let result = await runAction(args, timeout: 900)
        buildOutput = result.combinedOutput
        return result.succeeded
    }

    func deleteImage(_ image: ImageRecord, force: Bool = false) async {
        var args = ["image", "delete"]
        if force { args.append("--force") }
        args.append(image.displayName)
        await runAction(args, timeout: 120)
    }

    func pruneImages(all: Bool) async {
        var args = ["image", "prune"]
        if all { args.append("--all") }
        await runAction(args, timeout: 180)
    }

    func inspectImage(_ image: ImageRecord) async {
        let result = await runAction(["image", "inspect", image.displayName], timeout: 30, refreshAfter: false)
        guard selectedImageID == image.id || selectedImageID == image.displayName else { return }
        inspectOutput = ContainerOutputParser.prettyJSONOrRaw(result.combinedOutput)
    }

    func buildImage(options: BuildOptions) async {
        guard let tag = options.tag.nilIfBlank else { return }
        var args = ["build", "-t", tag]
        if let dockerfile = options.dockerfilePath.nilIfBlank {
            args += ["-f", dockerfile]
        }
        addValue("--platform", options.platform, to: &args)
        addRepeated("--arch", options.arch, to: &args)
        addRepeated("--os", options.os, to: &args)
        addRepeated("--build-arg", options.buildArgs, to: &args)
        addValue("--cpus", options.cpus, to: &args)
        addValue("--memory", options.memory, to: &args)
        addRepeated("--label", options.labels, to: &args)
        addValue("--output", options.output, to: &args)
        addValue("--progress", options.progress, to: &args)
        addRepeated("--secret", options.secrets, to: &args)
        addValue("--target", options.target, to: &args)
        addValue("--vsock-port", options.vsockPort, to: &args)
        addRepeated("--dns", options.dns, to: &args)
        addValue("--dns-domain", options.dnsDomain, to: &args)
        addRepeated("--dns-option", options.dnsOptions, to: &args)
        addRepeated("--dns-search", options.dnsSearch, to: &args)
        if options.noCache {
            args.append("--no-cache")
        }
        if options.pullBaseImages {
            args.append("--pull")
        }
        if options.quiet {
            args.append("--quiet")
        }
        args.append(options.contextPath.nilIfBlank ?? ".")

        let result = await runAction(args, timeout: 1_800)
        buildOutput = result.combinedOutput
    }

    func runContainer(options: RunOptions) async {
        await runOrCreateContainer(options: options, createOnly: false, timeout: 900)
    }

    func createContainer(options: RunOptions) async {
        await runOrCreateContainer(options: options, createOnly: true, timeout: 900)
    }

    func runContainerPreview(options: RunOptions, createOnly: Bool = false) -> String {
        ContainerCommandCatalog.preview(args: containerRunArgs(options: options, createOnly: createOnly))
    }

    func containerRunArgs(options: RunOptions, createOnly: Bool) -> [String] {
        guard let image = options.image.nilIfBlank else { return [createOnly ? "create" : "run"] }
        var args = [createOnly ? "create" : "run"]
        if options.detached { args.append("--detach") }
        if options.removeWhenStopped { args.append("--rm") }
        if options.interactive { args.append("--interactive") }
        if options.tty { args.append("--tty") }
        if options.enableRosetta { args.append("--rosetta") }
        if options.initProcess { args.append("--init") }
        if options.noDNS { args.append("--no-dns") }
        if options.readOnly { args.append("--read-only") }
        if options.ssh { args.append("--ssh") }
        if options.virtualization { args.append("--virtualization") }

        addValue("--name", options.name, to: &args)
        addValue("--cpus", options.cpus, to: &args)
        addValue("--memory", options.memory, to: &args)
        addValue("--platform", options.platform, to: &args)
        addValue("--arch", options.arch, to: &args)
        addValue("--os", options.os, to: &args)
        addValue("--env-file", options.envFile, to: &args)
        addValue("--gid", options.gid, to: &args)
        addValue("--user", options.user, to: &args)
        addValue("--uid", options.uid, to: &args)
        addValue("--workdir", options.workdir, to: &args)
        addValue("--dns-domain", options.dnsDomain, to: &args)
        addValue("--cidfile", options.cidfile, to: &args)
        addValue("--entrypoint", options.entrypoint, to: &args)
        addValue("--init-image", options.initImage, to: &args)
        addValue("--kernel", options.kernel, to: &args)
        addValue("--runtime", options.runtime, to: &args)
        addValue("--scheme", options.scheme, to: &args)
        addValue("--progress", options.progress, to: &args)
        addValue("--max-concurrent-downloads", options.maxConcurrentDownloads, to: &args)

        addRepeated("--publish", options.ports, to: &args)
        addRepeated("--env", options.env, to: &args)
        addRepeated("--volume", options.volumes, to: &args)
        addRepeated("--mount", options.mounts, to: &args)
        addRepeated("--tmpfs", options.tmpfs, to: &args)
        addRepeated("--ulimit", options.ulimits, to: &args)
        addRepeated("--label", options.labels, to: &args)
        addRepeated("--network", options.networks, to: &args)
        addRepeated("--publish-socket", options.publishSockets, to: &args)
        addRepeated("--dns", options.dns, to: &args)
        addRepeated("--dns-option", options.dnsOptions, to: &args)
        addRepeated("--dns-search", options.dnsSearch, to: &args)
        addRepeated("--cap-add", options.capAdd, to: &args)
        addRepeated("--cap-drop", options.capDrop, to: &args)

        args.append(image)
        args += ShellWords.split(options.command)
        return args
    }

    private func runOrCreateContainer(options: RunOptions, createOnly: Bool, timeout: TimeInterval) async {
        let pendingID = addPendingContainer(options: options, createOnly: createOnly)
        let args = containerRunArgs(options: options, createOnly: createOnly)
        let result = await runAction(args, timeout: timeout, refreshAfter: false)
        if shouldInstallRecommendedKernel(after: result) {
            let kernelResult = await runAction(["system", "kernel", "set", "--recommended"], timeout: 300, refreshAfter: false)
            if kernelResult.succeeded {
                await runAction(args, timeout: timeout, refreshAfter: false)
            }
        }
        await refreshAll()
        removePendingContainer(id: pendingID)
    }

    private func addPendingContainer(options: RunOptions, createOnly: Bool) -> String {
        let id = "pending-\(UUID().uuidString)"
        let image = options.image.nilIfBlank ?? "container"
        let name = options.name.nilIfBlank ?? image
        let status = createOnly ? "Creating..." : "Starting..."
        pendingContainers.insert(
            ContainerRecord(
                id: id,
                name: name,
                image: image,
                command: options.command,
                state: status,
                status: status,
                ports: options.ports,
                created: "Now",
                isTransient: true
            ),
            at: 0
        )
        selection = .containers
        selectedContainerID = id
        return id
    }

    private func removePendingContainer(id: String) {
        pendingContainers.removeAll { $0.id == id }
        if selectedContainerID == id {
            selectedContainerID = containers.first?.id
        }
    }

    private func shouldInstallRecommendedKernel(after result: CommandResult) -> Bool {
        guard !result.succeeded else { return false }
        let output = result.combinedOutput.lowercased()
        return output.contains("default kernel not configured") &&
            output.contains("system kernel set")
    }

    @discardableResult
    func createVolume(name: String, size: String, labels: String = "", opts: String = "") async -> Bool {
        guard let name = name.nilIfBlank else { return false }
        var args = ["volume", "create"]
        if let size = size.nilIfBlank { args += ["-s", size] }
        addRepeated("--label", labels, to: &args)
        addRepeated("--opt", opts, to: &args)
        args.append(name)
        return await runAction(args, timeout: 60).succeeded
    }

    func deleteVolume(_ volume: VolumeRecord?, all: Bool = false) async {
        var args = ["volume", "delete"]
        if all {
            args.append("--all")
        } else if let volume {
            args.append(volume.name)
        }
        await runAction(args, timeout: 60)
    }

    func pruneVolumes() async {
        await runAction(["volume", "prune"], timeout: 120)
    }

    func inspectVolume(_ volume: VolumeRecord) async {
        let result = await runAction(["volume", "inspect", volume.name], timeout: 30, refreshAfter: false)
        guard selectedVolumeName == volume.name else { return }
        inspectOutput = ContainerOutputParser.prettyJSONOrRaw(result.combinedOutput)
    }

    @discardableResult
    func createNetwork(name: String, subnet: String, internalOnly: Bool, subnetV6: String = "", plugin: String = "", pluginVariant: String = "", labels: String = "") async -> Bool {
        guard let name = name.nilIfBlank else { return false }
        var args = ["network", "create"]
        if internalOnly { args.append("--internal") }
        if let subnet = subnet.nilIfBlank { args += ["--subnet", subnet] }
        addValue("--subnet-v6", subnetV6, to: &args)
        addValue("--plugin", plugin, to: &args)
        addValue("--plugin-variant", pluginVariant, to: &args)
        addRepeated("--label", labels, to: &args)
        args.append(name)
        return await runAction(args, timeout: 60).succeeded
    }

    func deleteNetwork(_ network: NetworkRecord?, all: Bool = false) async {
        var args = ["network", "delete"]
        if all {
            args.append("--all")
        } else if let network {
            args.append(network.name)
        }
        await runAction(args, timeout: 60)
    }

    func pruneNetworks() async {
        await runAction(["network", "prune"], timeout: 120)
    }

    func inspectNetwork(_ network: NetworkRecord) async {
        let result = await runAction(["network", "inspect", network.name], timeout: 30, refreshAfter: false)
        guard selectedNetworkName == network.name else { return }
        inspectOutput = ContainerOutputParser.prettyJSONOrRaw(result.combinedOutput)
    }

    @discardableResult
    func registryLogin(server: String, username: String, password: String) async -> Bool {
        guard let server = server.nilIfBlank else { return false }
        var args = ["registry", "login", "--password-stdin"]
        if let username = username.nilIfBlank {
            args += ["--username", username]
        }
        args.append(server)
        return await runAction(args, timeout: 120, stdin: password + "\n").succeeded
    }

    func registryLogout(_ registry: RegistryRecord) async {
        await runAction(["registry", "logout", registry.server], timeout: 60)
    }

    func startBuilder(cpus: String, memory: String, dns: String = "", dnsDomain: String = "", dnsOptions: String = "", dnsSearch: String = "") async {
        var args = ["builder", "start"]
        if let cpus = cpus.nilIfBlank { args += ["--cpus", cpus] }
        if let memory = memory.nilIfBlank { args += ["--memory", memory] }
        addRepeated("--dns", dns, to: &args)
        addValue("--dns-domain", dnsDomain, to: &args)
        addRepeated("--dns-option", dnsOptions, to: &args)
        addRepeated("--dns-search", dnsSearch, to: &args)
        await runAction(args, timeout: 180)
    }

    func stopBuilder() async {
        await runAction(["builder", "stop"], timeout: 90)
    }

    func deleteBuilder(force: Bool) async {
        var args = ["builder", "delete"]
        if force { args.append("--force") }
        await runAction(args, timeout: 90)
    }

    func runCustomCommand(_ command: String) async {
        var parts = ShellWords.split(command)
        if parts.first == "container" {
            parts.removeFirst()
        }
        guard !parts.isEmpty else { return }
        let result = await runAction(parts, timeout: 300, refreshAfter: false)
        diagnosticsOutput = result.combinedOutput
    }

    private func optionLines(_ text: String) -> [String] {
        text
            .replacingOccurrences(of: ",", with: "\n")
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func addValue(_ option: String, _ value: String, to args: inout [String]) {
        if let value = value.nilIfBlank {
            args += [option, value]
        }
    }

    private func addRepeated(_ option: String, _ value: String, to args: inout [String]) {
        for item in optionLines(value) {
            args += [option, item]
        }
    }

    private func remember(_ result: CommandResult) {
        let preview = result.combinedOutput
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .prefix(600)
        recentCommands.insert(
            RecentCommand(
                commandLine: result.commandLine,
                exitCode: result.exitCode,
                timestamp: Date(),
                duration: result.duration,
                outputPreview: String(preview)
            ),
            at: 0
        )
        if recentCommands.count > 60 {
            recentCommands.removeLast(recentCommands.count - 60)
        }
    }
}
