import Darwin
import Foundation

private final class PipeCollector: @unchecked Sendable {
    private let handle: FileHandle
    private let lock = NSLock()
    private var data = Data()

    init(pipe: Pipe) {
        handle = pipe.fileHandleForReading
        handle.readabilityHandler = { [weak self] fileHandle in
            let chunk = fileHandle.availableData
            guard !chunk.isEmpty else { return }
            self?.append(chunk)
        }
    }

    func finish() -> String {
        handle.readabilityHandler = nil
        let remaining = handle.readDataToEndOfFile()
        if !remaining.isEmpty {
            append(remaining)
        }

        lock.lock()
        let collected = data
        lock.unlock()

        return String(data: collected, encoding: .utf8) ?? ""
    }

    private func append(_ chunk: Data) {
        lock.lock()
        data.append(chunk)
        lock.unlock()
    }
}

enum Preferences {
    static let cliPathKey = "containerCLIPath"
    static let refreshIntervalKey = "refreshInterval"
    static let autoRefreshKey = "autoRefresh"

    static var cliPath: String {
        get { UserDefaults.standard.string(forKey: cliPathKey) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: cliPathKey) }
    }

    static var refreshInterval: Double {
        get {
            let value = UserDefaults.standard.double(forKey: refreshIntervalKey)
            return value <= 0 ? 10 : value
        }
        set { UserDefaults.standard.set(newValue, forKey: refreshIntervalKey) }
    }

    static var autoRefresh: Bool {
        get {
            if UserDefaults.standard.object(forKey: autoRefreshKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: autoRefreshKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: autoRefreshKey) }
    }
}

struct ContainerCLI: Sendable {
    struct RuntimeRoots: Sendable, Equatable {
        var installRoot: String?
        var appRoot: String?
        var logRoot: String?
    }

    func resolvedExecutable() -> String? {
        let custom = Preferences.cliPath.trimmingCharacters(in: .whitespacesAndNewlines)
        let candidates = explicitCandidates(custom: custom)

        let fileManager = FileManager.default
        for candidate in candidates where fileManager.isExecutableFile(atPath: candidate) {
            return candidate
        }

        let path = ProcessInfo.processInfo.environment["PATH"] ?? ""
        let expandedPath = "\(path):/usr/local/bin:/opt/homebrew/bin"
        for directory in expandedPath.split(separator: ":") {
            let candidate = "\(directory)/container"
            if fileManager.isExecutableFile(atPath: candidate) {
                return candidate
            }
        }

        return nil
    }

    func runtimeRoots() -> RuntimeRoots {
        let executable = resolvedExecutable()
        let installRoot = installRoot(for: executable)
        guard installRoot != nil else {
            return RuntimeRoots(installRoot: nil, appRoot: nil, logRoot: nil)
        }

        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("AppleContainerDesktop", isDirectory: true)
        let logs = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Logs/AppleContainerDesktop", isDirectory: true)

        let appRoot = appSupport?.appendingPathComponent("container", isDirectory: true).path
        let logRoot = logs?.appendingPathComponent("container", isDirectory: true).path
        return RuntimeRoots(installRoot: installRoot, appRoot: appRoot, logRoot: logRoot)
    }

    func commandLine(for args: [String]) -> String {
        let executable = resolvedExecutable() ?? "container"
        return ([executable] + args).map(Self.shellQuote).joined(separator: " ")
    }

    func run(_ args: [String], timeout: TimeInterval = 30, stdin: String? = nil) async -> CommandResult {
        let executable = resolvedExecutable()
        let commandLine = ([executable ?? "container"] + args).map(Self.shellQuote).joined(separator: " ")

        guard let executable else {
            return CommandResult(
                commandLine: commandLine,
                exitCode: 127,
                output: "",
                errorOutput: "Apple container CLI was not found. Install it or set the CLI path in Settings.",
                duration: 0,
                timedOut: false
            )
        }

        return await Self.runProcess(
            executable: executable,
            args: args,
            commandLine: commandLine,
            timeout: timeout,
            stdin: stdin,
            roots: runtimeRoots()
        )
    }

    private static func runProcess(
        executable: String,
        args: [String],
        commandLine: String,
        timeout: TimeInterval,
        stdin: String?,
        roots: RuntimeRoots
    ) async -> CommandResult {
        await Task.detached(priority: .userInitiated) {
            let start = Date()
            let process = Process()
            let outPipe = Pipe()
            let errPipe = Pipe()
            let inputPipe = Pipe()
            let stdout = PipeCollector(pipe: outPipe)
            let stderr = PipeCollector(pipe: errPipe)

            process.executableURL = URL(fileURLWithPath: executable)
            process.arguments = args
            process.standardOutput = outPipe
            process.standardError = errPipe
            if stdin != nil {
                process.standardInput = inputPipe
            }

            var environment = ProcessInfo.processInfo.environment
            environment["PATH"] = "\(environment["PATH"] ?? ""):/usr/local/bin:/opt/homebrew/bin"
            if let installRoot = roots.installRoot {
                environment["CONTAINER_INSTALL_ROOT"] = installRoot
            }
            if let appRoot = roots.appRoot {
                environment["CONTAINER_APP_ROOT"] = appRoot
                try? FileManager.default.createDirectory(atPath: appRoot, withIntermediateDirectories: true)
            }
            if let logRoot = roots.logRoot {
                environment["CONTAINER_LOG_ROOT"] = logRoot
                try? FileManager.default.createDirectory(atPath: logRoot, withIntermediateDirectories: true)
            }
            process.environment = environment

            do {
                try process.run()
            } catch {
                return CommandResult(
                    commandLine: commandLine,
                    exitCode: 126,
                    output: "",
                    errorOutput: error.localizedDescription,
                    duration: Date().timeIntervalSince(start),
                    timedOut: false
                )
            }

            if let stdin, let data = stdin.data(using: .utf8) {
                inputPipe.fileHandleForWriting.write(data)
                try? inputPipe.fileHandleForWriting.close()
            }

            var timedOut = false
            while process.isRunning {
                if Date().timeIntervalSince(start) > timeout {
                    timedOut = true
                    process.terminate()
                    usleep(250_000)
                    if process.isRunning {
                        kill(process.processIdentifier, SIGKILL)
                    }
                    break
                }
                usleep(50_000)
            }

            process.waitUntilExit()
            let output = stdout.finish()
            let errorOutput = stderr.finish()

            return CommandResult(
                commandLine: commandLine,
                exitCode: timedOut ? 124 : process.terminationStatus,
                output: output,
                errorOutput: errorOutput,
                duration: Date().timeIntervalSince(start),
                timedOut: timedOut
            )
        }.value
    }

    static func shellQuote(_ value: String) -> String {
        if value.range(of: #"^[A-Za-z0-9_./:=@%+,-]+$"#, options: .regularExpression) != nil {
            return value
        }
        return "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private func explicitCandidates(custom: String) -> [String] {
        var candidates: [String] = []
        if !custom.isEmpty {
            candidates.append(custom)
        }
        candidates.append(contentsOf: bundledCandidates())
        candidates.append(contentsOf: [
            "/usr/local/bin/container",
            "/opt/homebrew/bin/container",
            "/usr/bin/container"
        ])
        return candidates
    }

    private func bundledCandidates() -> [String] {
        var candidates: [String] = []
        if let resourceURL = Bundle.main.resourceURL {
            candidates.append(resourceURL.appendingPathComponent("container-cli/bin/container").path)
        }

        let currentDirectory = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
        candidates.append(
            currentDirectory
                .appendingPathComponent("Vendor/apple-container/0.12.1/expanded/Payload/bin/container")
                .path
        )
        return candidates
    }

    private func installRoot(for executable: String?) -> String? {
        guard let executable else { return nil }
        let url = URL(fileURLWithPath: executable)

        if url.path.contains("/Contents/Resources/container-cli/bin/container") {
            return url
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .path
        }

        if url.path.contains("/Vendor/apple-container/0.12.1/expanded/Payload/bin/container") {
            return url
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .path
        }

        return nil
    }
}

enum ShellWords {
    static func split(_ input: String) -> [String] {
        var result: [String] = []
        var current = ""
        var quote: Character?
        var escaping = false

        for character in input {
            if escaping {
                current.append(character)
                escaping = false
                continue
            }

            if character == "\\" {
                escaping = true
                continue
            }

            if let activeQuote = quote {
                if character == activeQuote {
                    quote = nil
                } else {
                    current.append(character)
                }
                continue
            }

            if character == "\"" || character == "'" {
                quote = character
            } else if character.isWhitespace {
                if !current.isEmpty {
                    result.append(current)
                    current = ""
                }
            } else {
                current.append(character)
            }
        }

        if !current.isEmpty {
            result.append(current)
        }

        return result
    }
}

enum ContainerOutputParser {
    static func systemSummary(status: CommandResult, version: CommandResult, cliPath: String?) -> SystemSummary {
        guard let cliPath else {
            return SystemSummary(
                health: .missingCLI,
                cliPath: "",
                version: "Not installed",
                statusText: "Apple container CLI was not found.",
                rawStatus: status.combinedOutput,
                lastUpdated: Date()
            )
        }

        let versionText = version.combinedOutput
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .nilIfBlank ?? "Unknown"
        let rawStatusText = status.combinedOutput
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .nilIfBlank ?? "No status output."
        let statusText = statusSummaryText(from: rawStatusText)

        let lower = rawStatusText.lowercased()
        let health: RuntimeHealth
        if status.succeeded && (lower.contains("running") || lower.contains("healthy") || lower.contains("started")) {
            health = .ready
        } else if lower.contains("not running") || lower.contains("stopped") || lower.contains("failed to connect") {
            health = .stopped
        } else if status.succeeded {
            health = .warning
        } else {
            health = .stopped
        }

        return SystemSummary(
            health: health,
            cliPath: cliPath,
            version: versionText,
            statusText: statusText,
            rawStatus: status.combinedOutput,
            lastUpdated: Date()
        )
    }

    static func containers(from text: String, stats: [String: ResourceSnapshot] = [:]) -> [ContainerRecord] {
        records(from: text).map { dictionary in
            let configuration = nestedDictionary(dictionary, ["configuration", "Configuration"])
            let imageConfiguration = nestedDictionary(configuration, ["image", "Image"])
            let process = nestedDictionary(configuration, ["initProcess", "process", "Process"])
            let id = string(dictionary, ["id", "ID", "containerID", "containerId"])
                .nilIfBlank ?? string(configuration, ["id", "ID"])
            let name = string(dictionary, ["name", "names", "Names"])
                .nilIfBlank ?? string(configuration, ["name", "Name"])
            let image = string(dictionary, ["image", "Image", "imageName"])
                .nilIfBlank ?? string(imageConfiguration, ["reference", "Reference"])
            let executable = string(process, ["executable", "Executable"])
            let arguments = (process["arguments"] as? [Any] ?? []).map(stringify)
            let parsedCommand = ([executable] + arguments).filter { !$0.isEmpty }.joined(separator: " ")
            let status = string(dictionary, ["status", "Status"])
            let state = string(dictionary, ["state", "State"]).nilIfBlank ?? status
            let created = string(dictionary, ["created", "Created", "createdAt", "CreatedAt"])
                .nilIfBlank ?? formattedReferenceDate(dictionary["startedDate"])
            let record = ContainerRecord(
                id: id.isEmpty ? UUID().uuidString : id,
                name: name,
                image: image,
                command: string(dictionary, ["command", "Command", "args"]).nilIfBlank ?? parsedCommand,
                state: state,
                status: status,
                ports: string(dictionary, ["ports", "Ports", "publishedPorts"]).nilIfBlank
                    ?? string(configuration, ["publishedPorts"]),
                created: created
            )
            return record.withSnapshot(stats[id] ?? stats[name] ?? ResourceSnapshot())
        }
    }

    static func images(from text: String) -> [ImageRecord] {
        records(from: text).map { dictionary in
            let descriptor = nestedDictionary(dictionary, ["descriptor", "Descriptor"])
            let reference = string(dictionary, ["reference", "Reference", "name", "Name"])
            let repository = string(dictionary, ["repository", "Repository", "repo"])
            let tag = string(dictionary, ["tag", "Tag"])
            let digest = string(dictionary, ["digest", "Digest"]).nilIfBlank
                ?? string(descriptor, ["digest", "Digest"])
            let id = string(dictionary, ["id", "ID", "imageID"]).nilIfBlank ?? digest
            let size = string(dictionary, ["size", "Size", "fullSize"]).nilIfBlank
                ?? formattedBytes(descriptor["size"])
            return ImageRecord(
                id: id.isEmpty ? reference : id,
                reference: reference,
                repository: repository,
                tag: tag,
                digest: digest,
                size: size,
                created: string(dictionary, ["created", "Created", "createdAt"])
            )
        }
    }

    static func volumes(from text: String) -> [VolumeRecord] {
        records(from: text).map { dictionary in
            let name = string(dictionary, ["name", "Name"])
            return VolumeRecord(
                name: name.isEmpty ? UUID().uuidString : name,
                driver: string(dictionary, ["driver", "Driver"]),
                size: string(dictionary, ["size", "Size"]),
                mountPoint: string(dictionary, ["mountpoint", "Mountpoint", "mountPoint"]),
                created: string(dictionary, ["created", "Created", "createdAt"])
            )
        }
    }

    static func networks(from text: String) -> [NetworkRecord] {
        records(from: text).map { dictionary in
            let configuration = nestedDictionary(dictionary, ["config", "configuration", "Config"])
            let plugin = nestedDictionary(configuration, ["pluginInfo", "PluginInfo"])
            let status = nestedDictionary(dictionary, ["status", "Status"])
            let name = string(dictionary, ["name", "Name", "id", "ID"]).nilIfBlank
                ?? string(configuration, ["id", "name"])
            let ipv4Subnet = string(status, ["ipv4Subnet", "subnet", "Subnet"])
            let ipv6Subnet = string(status, ["ipv6Subnet"])
            return NetworkRecord(
                name: name.isEmpty ? UUID().uuidString : name,
                driver: string(dictionary, ["driver", "Driver"]).nilIfBlank
                    ?? string(plugin, ["plugin", "Plugin"]),
                subnet: [ipv4Subnet, ipv6Subnet].filter { !$0.isEmpty }.joined(separator: ", "),
                gateway: string(dictionary, ["gateway", "Gateway"]).nilIfBlank
                    ?? string(status, ["ipv4Gateway", "gateway", "Gateway"]),
                created: string(dictionary, ["created", "Created", "createdAt"]).nilIfBlank
                    ?? formattedReferenceDate(configuration["creationDate"])
            )
        }
    }

    static func registries(from text: String) -> [RegistryRecord] {
        records(from: text).map { dictionary in
            let server = string(dictionary, ["server", "Server", "registry", "Registry", "host", "Host"])
            return RegistryRecord(
                server: server.isEmpty ? UUID().uuidString : server,
                username: string(dictionary, ["username", "Username", "user", "User"]),
                scheme: string(dictionary, ["scheme", "Scheme"])
            )
        }
    }

    static func stats(from text: String) -> [String: ResourceSnapshot] {
        var snapshots: [String: ResourceSnapshot] = [:]
        for dictionary in records(from: text) {
            let id = string(dictionary, ["id", "ID", "container", "Container", "name", "Name"])
            guard !id.isEmpty else { continue }
            let memoryUsage = int64(dictionary, ["memoryUsageBytes"])
            let memoryLimit = int64(dictionary, ["memoryLimitBytes"])
            let memory = memoryUsage.map { usage in
                let formattedUsage = ByteCountFormatter.string(fromByteCount: usage, countStyle: .memory)
                guard let memoryLimit, memoryLimit > 0 else { return formattedUsage }
                return "\(formattedUsage) / \(ByteCountFormatter.string(fromByteCount: memoryLimit, countStyle: .memory))"
            } ?? string(dictionary, ["memory", "Memory", "memUsage", "MemUsage"])
            let cpu = double(dictionary, ["cpuUsageUsec"]).map {
                String(format: "%.2f s", $0 / 1_000_000)
            } ?? string(dictionary, ["cpu", "CPU", "cpuPercent", "CPUPerc"])
            let network = formattedIO(
                read: int64(dictionary, ["networkRxBytes"]),
                write: int64(dictionary, ["networkTxBytes"])
            )
            let block = formattedIO(
                read: int64(dictionary, ["blockReadBytes"]),
                write: int64(dictionary, ["blockWriteBytes"])
            )
            snapshots[id] = ResourceSnapshot(
                cpu: cpu.nilIfBlank ?? "-",
                memory: memory.nilIfBlank ?? "-",
                networkIO: network.nilIfBlank
                    ?? string(dictionary, ["network", "Network", "netIO", "NetIO"]),
                blockIO: block.nilIfBlank
                    ?? string(dictionary, ["block", "Block", "blockIO", "BlockIO"]),
                pids: string(dictionary, ["numProcesses", "pids", "PIDs", "pidCount"])
            )
        }
        return snapshots
    }

    static func systemProperties(from text: String) -> [SystemPropertyRecord] {
        records(from: text).compactMap { dictionary in
            let id = string(dictionary, ["id", "ID"])
            guard !id.isEmpty else { return nil }

            return SystemPropertyRecord(
                id: id,
                type: string(dictionary, ["type", "Type"]),
                description: string(dictionary, ["description", "Description"]),
                value: string(dictionary, ["value", "Value"])
            )
        }
    }

    static func diskUsage(from text: String) -> DiskUsageSummary {
        guard let data = jsonSubstring(in: text)?.data(using: .utf8),
              let dictionary = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return DiskUsageSummary()
        }

        let definitions = [
            (id: "containers", name: "Containers"),
            (id: "images", name: "Images"),
            (id: "volumes", name: "Volumes")
        ]

        let categories = definitions.compactMap { definition -> DiskUsageCategory? in
            guard let values = dictionary[definition.id] as? [String: Any] else { return nil }
            return DiskUsageCategory(
                id: definition.id,
                name: definition.name,
                total: (values["total"] as? NSNumber)?.intValue ?? 0,
                active: (values["active"] as? NSNumber)?.intValue ?? 0,
                sizeInBytes: (values["sizeInBytes"] as? NSNumber)?.int64Value ?? 0,
                reclaimableInBytes: (values["reclaimable"] as? NSNumber)?.int64Value ?? 0
            )
        }

        return DiskUsageSummary(categories: categories)
    }

    static func prettyJSONOrRaw(_ text: String) -> String {
        guard let data = jsonSubstring(in: text)?.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data),
              JSONSerialization.isValidJSONObject(object),
              let pretty = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]),
              let result = String(data: pretty, encoding: .utf8)
        else {
            return text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return result
    }

    private static func statusSummaryText(from text: String) -> String {
        guard let data = jsonSubstring(in: text)?.data(using: .utf8),
              let dictionary = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return conciseRawStatus(text)
        }

        var sentences: [String] = []
        if let status = string(dictionary, ["status", "Status"]).nilIfBlank {
            sentences.append("Service \(status).")
        } else {
            sentences.append("System status returned by Apple container.")
        }

        if let apiVersion = string(dictionary, ["apiServerVersion", "apiServerBuild", "apiServerAppName"]).nilIfBlank {
            sentences.append("API server: \(apiVersion).")
        }

        if let appRoot = string(dictionary, ["appRoot"]).nilIfBlank {
            sentences.append("App root: \(displayPath(appRoot)).")
        }

        return sentences.joined(separator: " ")
    }

    private static func conciseRawStatus(_ text: String) -> String {
        let lines = text
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let joined = lines.prefix(4).joined(separator: "\n")
        guard joined.count > 500 else { return joined.nilIfBlank ?? "No status output." }
        return String(joined.prefix(497)) + "..."
    }

    private static func displayPath(_ path: String) -> String {
        var result = path
        let home = NSHomeDirectory()
        if result.hasPrefix(home) {
            result = "~" + result.dropFirst(home.count)
        }
        guard result.count > 110 else { return result }
        return String(result.prefix(54)) + "..." + String(result.suffix(48))
    }

    private static func records(from text: String) -> [[String: Any]] {
        guard let json = jsonSubstring(in: text),
              let data = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data)
        else {
            return tableRecords(from: text)
        }

        if let array = object as? [[String: Any]] {
            return array
        }

        if let dictionary = object as? [String: Any] {
            for key in ["containers", "images", "volumes", "networks", "registries", "items", "data"] {
                if let array = dictionary[key] as? [[String: Any]] {
                    return array
                }
            }
            return [dictionary]
        }

        return []
    }

    private static func tableRecords(from text: String) -> [[String: Any]] {
        let lines = text
            .split(whereSeparator: \.isNewline)
            .map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }

        guard lines.count > 1 else { return [] }
        let headers = columns(in: lines[0]).map { $0.lowercased() }
        guard headers.count > 1 else { return [] }

        return lines.dropFirst().map { line in
            let values = columns(in: line)
            var dictionary: [String: Any] = [:]
            for (index, header) in headers.enumerated() where index < values.count {
                dictionary[header] = values[index]
            }
            return dictionary
        }
    }

    private static func columns(in line: String) -> [String] {
        line
            .components(separatedBy: .whitespaces)
            .filter { !$0.isEmpty }
    }

    private static func nestedDictionary(_ dictionary: [String: Any], _ keys: [String]) -> [String: Any] {
        for key in keys {
            if let value = dictionary[key] as? [String: Any] {
                return value
            }
            if let actualKey = dictionary.keys.first(where: { $0.caseInsensitiveCompare(key) == .orderedSame }),
               let value = dictionary[actualKey] as? [String: Any] {
                return value
            }
        }
        return [:]
    }

    private static func int64(_ dictionary: [String: Any], _ keys: [String]) -> Int64? {
        for key in keys {
            let value = dictionary[key] ?? dictionary.first { $0.key.caseInsensitiveCompare(key) == .orderedSame }?.value
            if let number = value as? NSNumber {
                return number.int64Value
            }
            if let string = value as? String, let number = Int64(string) {
                return number
            }
        }
        return nil
    }

    private static func double(_ dictionary: [String: Any], _ keys: [String]) -> Double? {
        for key in keys {
            let value = dictionary[key] ?? dictionary.first { $0.key.caseInsensitiveCompare(key) == .orderedSame }?.value
            if let number = value as? NSNumber {
                return number.doubleValue
            }
            if let string = value as? String, let number = Double(string) {
                return number
            }
        }
        return nil
    }

    private static func formattedBytes(_ value: Any?) -> String {
        guard let number = value as? NSNumber else { return "" }
        return ByteCountFormatter.string(fromByteCount: number.int64Value, countStyle: .file)
    }

    private static func formattedReferenceDate(_ value: Any?) -> String {
        guard let number = value as? NSNumber else { return "" }
        return Date(timeIntervalSinceReferenceDate: number.doubleValue)
            .formatted(date: .abbreviated, time: .shortened)
    }

    private static func formattedIO(read: Int64?, write: Int64?) -> String {
        guard read != nil || write != nil else { return "" }
        let readText = ByteCountFormatter.string(fromByteCount: read ?? 0, countStyle: .memory)
        let writeText = ByteCountFormatter.string(fromByteCount: write ?? 0, countStyle: .memory)
        return "RX \(readText) / TX \(writeText)"
    }

    private static func string(_ dictionary: [String: Any], _ keys: [String]) -> String {
        for key in keys {
            if let value = dictionary[key] {
                return stringify(value)
            }
            if let actualKey = dictionary.keys.first(where: { $0.caseInsensitiveCompare(key) == .orderedSame }),
               let value = dictionary[actualKey] {
                return stringify(value)
            }
        }
        return ""
    }

    private static func stringify(_ value: Any) -> String {
        switch value {
        case let string as String:
            return string
        case let bool as Bool:
            return bool ? "true" : "false"
        case let number as NSNumber:
            return number.stringValue
        case _ as NSNull:
            return ""
        case let array as [Any]:
            return array.map(stringify).joined(separator: ", ")
        case let dictionary as [String: Any]:
            return dictionary.map { "\($0.key)=\(stringify($0.value))" }.sorted().joined(separator: ", ")
        default:
            return "\(value)"
        }
    }

    private static func jsonSubstring(in text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.firstIndex(where: { $0 == "{" || $0 == "[" }) else { return nil }
        let opening = trimmed[first]
        let closing: Character = opening == "{" ? "}" : "]"
        guard let last = trimmed.lastIndex(of: closing), first <= last else { return nil }
        return String(trimmed[first...last])
    }
}

private extension ContainerRecord {
    func withSnapshot(_ snapshot: ResourceSnapshot) -> ContainerRecord {
        var copy = self
        copy.snapshot = snapshot
        return copy
    }
}
