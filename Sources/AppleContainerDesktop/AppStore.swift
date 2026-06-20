import Combine
import Foundation

@MainActor
final class AppStore: ObservableObject {
    @Published var selection: SidebarSection = .dashboard
    @Published var summary = SystemSummary()
    @Published var containers: [ContainerRecord] = []
    @Published var images: [ImageRecord] = []
    @Published var volumes: [VolumeRecord] = []
    @Published var networks: [NetworkRecord] = []
    @Published var registries: [RegistryRecord] = []
    @Published var machines: [MachineRecord] = []
    @Published var selectedContainerID: String?
    @Published var selectedImageID: String?
    @Published var selectedVolumeName: String?
    @Published var selectedNetworkName: String?
    @Published var logsOutput = ""
    @Published var inspectOutput = ""
    @Published var diagnosticsOutput = ""
    @Published var buildOutput = ""
    @Published var builderStatus = "Not checked"
    @Published var recentCommands: [RecentCommand] = []
    @Published var isRefreshing = false
    @Published var activityText = "Idle"
    @Published var lastError: String?

    private let cli = ContainerCLI()
    private var refreshTask: Task<Void, Never>?

    var selectedContainer: ContainerRecord? {
        containers.first { $0.id == selectedContainerID || $0.name == selectedContainerID }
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
        guard !isRefreshing else { return }
        isRefreshing = true
        activityText = "Refreshing"
        defer {
            isRefreshing = false
            activityText = "Idle"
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
            machines = []
            lastError = summary.statusText
            return
        }

        async let statsResult = cli.run(["stats", "--format", "json", "--no-stream"], timeout: 10)
        async let containerResult = cli.run(["list", "--all", "--format", "json"], timeout: 15)
        async let imageResult = cli.run(["image", "list", "--format", "json", "--verbose"], timeout: 15)
        async let volumeResult = cli.run(["volume", "list", "--format", "json"], timeout: 15)
        async let networkResult = cli.run(["network", "list", "--format", "json"], timeout: 15)
        async let registryResult = cli.run(["registry", "list", "--format", "json"], timeout: 15)
        async let builderResult = cli.run(["builder", "status", "--format", "json"], timeout: 10)

        let stats = await statsResult
        let containerList = await containerResult
        let imageList = await imageResult
        let volumeList = await volumeResult
        let networkList = await networkResult
        let registryList = await registryResult
        let builder = await builderResult

        containers = ContainerOutputParser.containers(from: containerList.combinedOutput, stats: ContainerOutputParser.stats(from: stats.combinedOutput))
        images = ContainerOutputParser.images(from: imageList.combinedOutput)
        volumes = ContainerOutputParser.volumes(from: volumeList.combinedOutput)
        networks = ContainerOutputParser.networks(from: networkList.combinedOutput)
        registries = ContainerOutputParser.registries(from: registryList.combinedOutput)
        machines = []
        builderStatus = builder.succeeded ? ContainerOutputParser.prettyJSONOrRaw(builder.combinedOutput) : builder.combinedOutput

        rememberIfFailed(status)
        rememberIfFailed(containerList)
        rememberIfFailed(imageList)
        rememberIfFailed(volumeList)
        rememberIfFailed(networkList)
        rememberIfFailed(registryList)
        rememberIfFailed(builder)

        lastError = [
            status,
            containerList,
            imageList,
            volumeList,
            networkList,
            registryList
        ]
        .first(where: { !$0.succeeded && !$0.combinedOutput.isEmpty })?
        .combinedOutput
    }

    @discardableResult
    func runAction(_ args: [String], timeout: TimeInterval = 60, stdin: String? = nil, refreshAfter: Bool = true) async -> CommandResult {
        activityText = cli.commandLine(for: args)
        let result = await cli.run(args, timeout: timeout, stdin: stdin)
        remember(result)
        lastError = result.succeeded ? nil : result.combinedOutput
        activityText = "Idle"
        if refreshAfter {
            await refreshAll()
        }
        return result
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
        logsOutput = result.combinedOutput.nilIfBlank ?? "No logs."
    }

    func inspectContainer(_ container: ContainerRecord) async {
        let result = await runAction(["inspect", container.id], timeout: 30, refreshAfter: false)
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
        diagnosticsOutput = result.combinedOutput
    }

    func exportContainer(_ container: ContainerRecord, outputPath: String) async {
        var args = ["export"]
        addValue("--output", outputPath, to: &args)
        args.append(container.id)
        let result = await runAction(args, timeout: 300, refreshAfter: false)
        diagnosticsOutput = result.combinedOutput
    }

    func pullImage(reference: String, platform: String = "") async {
        guard let reference = reference.nilIfBlank else { return }
        var args = ["image", "pull", "--progress", "plain"]
        if let platform = platform.nilIfBlank {
            args += ["--platform", platform]
        }
        args.append(reference)
        let result = await runAction(args, timeout: 900)
        buildOutput = result.combinedOutput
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
        await runAction(containerRunArgs(options: options, createOnly: false), timeout: 900)
    }

    func createContainer(options: RunOptions) async {
        await runAction(containerRunArgs(options: options, createOnly: true), timeout: 900)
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

    func createVolume(name: String, size: String, labels: String = "", opts: String = "") async {
        guard let name = name.nilIfBlank else { return }
        var args = ["volume", "create"]
        if let size = size.nilIfBlank { args += ["-s", size] }
        addRepeated("--label", labels, to: &args)
        addRepeated("--opt", opts, to: &args)
        args.append(name)
        await runAction(args, timeout: 60)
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
        inspectOutput = ContainerOutputParser.prettyJSONOrRaw(result.combinedOutput)
    }

    func createNetwork(name: String, subnet: String, internalOnly: Bool, subnetV6: String = "", plugin: String = "", pluginVariant: String = "", labels: String = "") async {
        guard let name = name.nilIfBlank else { return }
        var args = ["network", "create"]
        if internalOnly { args.append("--internal") }
        if let subnet = subnet.nilIfBlank { args += ["--subnet", subnet] }
        addValue("--subnet-v6", subnetV6, to: &args)
        addValue("--plugin", plugin, to: &args)
        addValue("--plugin-variant", pluginVariant, to: &args)
        addRepeated("--label", labels, to: &args)
        args.append(name)
        await runAction(args, timeout: 60)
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
        inspectOutput = ContainerOutputParser.prettyJSONOrRaw(result.combinedOutput)
    }

    func registryLogin(server: String, username: String, password: String) async {
        guard let server = server.nilIfBlank else { return }
        var args = ["registry", "login", "--password-stdin"]
        if let username = username.nilIfBlank {
            args += ["--username", username]
        }
        args.append(server)
        await runAction(args, timeout: 120, stdin: password + "\n")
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

    func stopMachine(_ machine: MachineRecord) async {
        await runAction(["machine", "stop", machine.id], timeout: 120)
    }

    func deleteMachine(_ machine: MachineRecord) async {
        await runAction(["machine", "delete", machine.id], timeout: 120)
    }

    func setDefaultMachine(_ machine: MachineRecord) async {
        await runAction(["machine", "set-default", machine.id], timeout: 60)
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

    private func rememberIfFailed(_ result: CommandResult) {
        if !result.succeeded {
            remember(result)
        }
    }
}
