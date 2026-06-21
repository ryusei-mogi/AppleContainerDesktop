import Foundation

enum CommandOptionKind: String, Hashable {
    case flag
    case value
    case repeatableValue
}

struct CommandOptionSpec: Identifiable, Hashable {
    var id: String
    var names: [String]
    var kind: CommandOptionKind
    var valueName: String
    var help: String

    var primaryName: String { names.first ?? id }
    var displayName: String { names.joined(separator: ", ") }
}

struct ContainerCommandSpec: Identifiable, Hashable {
    var id: String
    var category: String
    var title: String
    var base: [String]
    var summary: String
    var positionalHelp: String
    var options: [CommandOptionSpec]

    var usage: String {
        let positional = positionalHelp.isEmpty ? "" : " \(positionalHelp)"
        return (["container"] + base).joined(separator: " ") + " [options]" + positional
    }
}

enum ContainerCommandCatalog {
    static let all: [ContainerCommandSpec] = [
        command("global.version", "Global", "Version", ["--version"], "Show the bundled container CLI version.", "", []),
        command("global.help", "Global", "Help", ["--help"], "Show top-level container CLI help.", "", []),

        command("container.create", "Containers", "Create", ["create"], "Create a container without starting it.", "<image> [arguments ...]", runCreateOptions(includeDetach: true)),
        command("container.run", "Containers", "Run", ["run"], "Create and run a container.", "<image> [arguments ...]", runCreateOptions(includeDetach: true)),
        command("container.list", "Containers", "List", ["list"], "List containers.", "", [
            flag("--all", "-a", "Show all containers."),
            value("--format", nil, "json|table|yaml", "Output format."),
            flag("--quiet", "-q", "Only output container IDs.")
        ]),
        command("container.start", "Containers", "Start", ["start"], "Start a container.", "<container-id>", [
            flag("--attach", "-a", "Attach to the container."),
            flag("--interactive", "-i", "Keep stdin open.")
        ]),
        command("container.stop", "Containers", "Stop", ["stop"], "Stop one or more containers.", "[container-ids ...]", [
            flag("--all", "-a", "Stop all containers."),
            value("--signal", "-s", "signal", "Signal to send."),
            value("--time", "-t", "seconds", "Grace period before kill.")
        ]),
        command("container.kill", "Containers", "Kill", ["kill"], "Kill one or more containers.", "[container-ids ...]", [
            flag("--all", "-a", "Kill all containers."),
            value("--signal", "-s", "signal", "Signal to send.")
        ]),
        command("container.delete", "Containers", "Delete", ["delete"], "Delete one or more containers.", "[container-ids ...]", [
            flag("--all", "-a", "Delete all containers."),
            flag("--force", "-f", "Force deletion.")
        ]),
        command("container.exec", "Containers", "Exec", ["exec"], "Run a command in a running container.", "<container-id> <arguments ...>", [
            flag("--detach", "-d", "Run detached.")
        ]),
        command("container.logs", "Containers", "Logs", ["logs"], "Fetch container logs.", "<container-id>", [
            flag("--boot", nil, "Fetch boot logs."),
            flag("--follow", "-f", "Follow log output."),
            value("-n", nil, "n", "Number of log lines.")
        ]),
        command("container.inspect", "Containers", "Inspect", ["inspect"], "Display container JSON.", "<container-ids ...>", []),
        command("container.stats", "Containers", "Stats", ["stats"], "Display resource usage.", "[containers ...]", [
            value("--format", nil, "json|table|yaml", "Output format."),
            flag("--no-stream", nil, "Disable streaming.")
        ]),
        command("container.prune", "Containers", "Prune", ["prune"], "Remove stopped containers.", "", []),
        command("container.export", "Containers", "Export", ["export"], "Export a container filesystem.", "<id>", [
            value("--output", "-o", "path", "Output tar path.")
        ]),

        command("build", "Build", "Build Image", ["build"], "Build an image from a Dockerfile or Containerfile.", "[context-dir]", [
            repeatable("--arch", "-a", "value", "Add an architecture type."),
            repeatable("--build-arg", nil, "key=val", "Build-time variable."),
            value("--cpus", "-c", "cpus", "Builder CPUs."),
            value("--file", "-f", "path", "Dockerfile path."),
            repeatable("--label", "-l", "key=val", "Image label."),
            value("--memory", "-m", "memory", "Builder memory."),
            flag("--no-cache", nil, "Do not use cache."),
            value("--output", "-o", "type=oci|tar|local[,dest=...]", "Output configuration."),
            repeatable("--os", nil, "value", "Add an OS type."),
            repeatable("--platform", nil, "os/arch[/variant]", "Target platform."),
            value("--progress", nil, "auto|plain|tty", "Progress display type."),
            flag("--quiet", "-q", "Suppress build output."),
            repeatable("--secret", nil, "id=key[,env=ENV|src=path]", "Build-time secret."),
            repeatable("--tag", "-t", "name", "Image tag."),
            value("--target", nil, "stage", "Target build stage."),
            value("--vsock-port", nil, "port", "Builder shim vsock port."),
            repeatable("--dns", nil, "ip", "DNS nameserver."),
            value("--dns-domain", nil, "domain", "Default DNS domain."),
            repeatable("--dns-option", nil, "option", "DNS option."),
            repeatable("--dns-search", nil, "domain", "DNS search domain."),
            flag("--pull", nil, "Pull latest base image.")
        ]),

        command("image.delete", "Images", "Delete", ["image", "delete"], "Delete images.", "[images ...]", [
            flag("--all", "-a", "Delete all images."),
            flag("--force", "-f", "Force deletion.")
        ]),
        command("image.inspect", "Images", "Inspect", ["image", "inspect"], "Inspect images.", "<images ...>", []),
        command("image.list", "Images", "List", ["image", "list"], "List images.", "", [
            value("--format", nil, "json|table|yaml", "Output format."),
            flag("--quiet", "-q", "Only output image IDs."),
            flag("--verbose", "-v", "Verbose output.")
        ]),
        command("image.load", "Images", "Load", ["image", "load"], "Load an image archive.", "", [
            value("--input", "-i", "path", "Input archive path."),
            flag("--force", "-f", "Overwrite existing image.")
        ]),
        command("image.prune", "Images", "Prune", ["image", "prune"], "Remove unused images.", "", [
            flag("--all", "-a", "Remove all unused images.")
        ]),
        command("image.pull", "Images", "Pull", ["image", "pull"], "Pull an image.", "<reference>", [
            value("--scheme", nil, "http|https", "Registry scheme."),
            value("--progress", nil, "auto|none|ansi|plain|color", "Progress type."),
            value("--max-concurrent-downloads", nil, "count", "Maximum concurrent downloads."),
            value("--arch", "-a", "arch", "Target architecture."),
            value("--os", nil, "os", "Target OS."),
            value("--platform", nil, "os/arch[/variant]", "Target platform.")
        ]),
        command("image.push", "Images", "Push", ["image", "push"], "Push an image.", "<reference>", [
            value("--scheme", nil, "http|https", "Registry scheme."),
            value("--progress", nil, "auto|none|ansi|plain|color", "Progress type."),
            value("--arch", "-a", "arch", "Target architecture."),
            value("--os", nil, "os", "Target OS."),
            value("--platform", nil, "os/arch[/variant]", "Target platform.")
        ]),
        command("image.save", "Images", "Save", ["image", "save"], "Save images to an archive.", "<references ...>", [
            value("--arch", "-a", "arch", "Target architecture."),
            value("--os", nil, "os", "Target OS."),
            value("--output", "-o", "path", "Output archive path."),
            value("--platform", nil, "os/arch[/variant]", "Target platform.")
        ]),
        command("image.tag", "Images", "Tag", ["image", "tag"], "Tag an image.", "<source> <target>", []),

        command("registry.login", "Registries", "Login", ["registry", "login"], "Log in to a registry.", "<server>", [
            value("--scheme", nil, "http|https", "Registry scheme."),
            flag("--password-stdin", nil, "Read password from stdin."),
            value("--username", "-u", "username", "Registry username.")
        ]),
        command("registry.logout", "Registries", "Logout", ["registry", "logout"], "Log out from a registry.", "<registry>", []),
        command("registry.list", "Registries", "List", ["registry", "list"], "List registry logins.", "", [
            value("--format", nil, "json|table|yaml", "Output format."),
            flag("--quiet", "-q", "Only output registry names.")
        ]),

        command("volume.create", "Volumes", "Create", ["volume", "create"], "Create a volume.", "<name>", [
            repeatable("--label", nil, "label", "Volume label."),
            repeatable("--opt", nil, "opt", "Volume option."),
            value("-s", nil, "size", "Volume size.")
        ]),
        command("volume.delete", "Volumes", "Delete", ["volume", "delete"], "Delete volumes.", "[names ...]", [
            flag("--all", "-a", "Delete all volumes.")
        ]),
        command("volume.inspect", "Volumes", "Inspect", ["volume", "inspect"], "Inspect volumes.", "<names ...>", []),
        command("volume.list", "Volumes", "List", ["volume", "list"], "List volumes.", "", [
            value("--format", nil, "json|table|yaml", "Output format."),
            flag("--quiet", "-q", "Only output volume names.")
        ]),
        command("volume.prune", "Volumes", "Prune", ["volume", "prune"], "Remove unused volumes.", "", []),

        command("network.create", "Networks", "Create", ["network", "create"], "Create a network.", "<name>", [
            repeatable("--label", nil, "label", "Network label."),
            flag("--internal", nil, "Restrict to internal traffic."),
            value("--subnet", nil, "subnet", "IPv4 prefix."),
            value("--subnet-v6", nil, "subnet-v6", "IPv6 prefix."),
            value("--plugin", nil, "plugin", "Network plugin."),
            value("--plugin-variant", nil, "variant", "Plugin variant.")
        ]),
        command("network.delete", "Networks", "Delete", ["network", "delete"], "Delete networks.", "[network-names ...]", [
            flag("--all", "-a", "Delete all networks.")
        ]),
        command("network.inspect", "Networks", "Inspect", ["network", "inspect"], "Inspect networks.", "<networks ...>", []),
        command("network.list", "Networks", "List", ["network", "list"], "List networks.", "", [
            value("--format", nil, "json|table|yaml", "Output format."),
            flag("--quiet", "-q", "Only output network names.")
        ]),
        command("network.prune", "Networks", "Prune", ["network", "prune"], "Remove unused networks.", "", []),

        command("builder.start", "Builder", "Start", ["builder", "start"], "Start the image builder.", "", [
            value("--cpus", "-c", "cpus", "Builder CPUs."),
            value("--memory", "-m", "memory", "Builder memory."),
            repeatable("--dns", nil, "ip", "DNS nameserver."),
            value("--dns-domain", nil, "domain", "Default DNS domain."),
            repeatable("--dns-option", nil, "option", "DNS option."),
            repeatable("--dns-search", nil, "domain", "DNS search domain.")
        ]),
        command("builder.status", "Builder", "Status", ["builder", "status"], "Show builder status.", "", [
            value("--format", nil, "json|table|yaml", "Output format."),
            flag("--quiet", "-q", "Quiet output.")
        ]),
        command("builder.stop", "Builder", "Stop", ["builder", "stop"], "Stop the image builder.", "", []),
        command("builder.delete", "Builder", "Delete", ["builder", "delete"], "Delete the image builder.", "", [
            flag("--force", "-f", "Force deletion.")
        ]),

        command("system.df", "System", "Disk Usage", ["system", "df"], "Show disk usage.", "", [
            value("--format", nil, "json|table|yaml", "Output format.")
        ]),
        command("system.dns.create", "System", "DNS Create", ["system", "dns", "create"], "Create a local DNS entry.", "<domain-name>", [
            value("--localhost", nil, "ip", "IP address redirected to localhost.")
        ]),
        command("system.dns.delete", "System", "DNS Delete", ["system", "dns", "delete"], "Delete a local DNS entry.", "<domain-name>", []),
        command("system.dns.list", "System", "DNS List", ["system", "dns", "list"], "List local DNS entries.", "", [
            value("--format", nil, "json|table|yaml", "Output format."),
            flag("--quiet", "-q", "Only output domains.")
        ]),
        command("system.kernel.set", "System", "Kernel Set", ["system", "kernel", "set"], "Set a kernel.", "", [
            value("--arch", nil, "amd64|arm64", "Kernel architecture."),
            value("--binary", nil, "path", "Kernel binary path or archive member."),
            flag("--force", nil, "Overwrite existing kernel."),
            flag("--recommended", nil, "Download the recommended kernel."),
            value("--tar", nil, "path-or-url", "Kernel tar archive.")
        ]),
        command("system.logs", "System", "Logs", ["system", "logs"], "Show system logs.", "", [
            flag("--follow", "-f", "Follow logs."),
            value("--last", nil, "duration", "Show recent logs.")
        ]),
        command("system.start", "System", "Start", ["system", "start"], "Start container services.", "", [
            value("--app-root", "-a", "path", "Application data root."),
            value("--install-root", nil, "path", "Executables and plugins root."),
            value("--log-root", nil, "path", "Log root."),
            flag("--enable-kernel-install", nil, "Allow kernel install prompts."),
            flag("--disable-kernel-install", nil, "Disable kernel install prompts."),
            value("--timeout", nil, "seconds", "API readiness timeout.")
        ]),
        command("system.status", "System", "Status", ["system", "status"], "Show system status.", "", [
            value("--prefix", "-p", "prefix", "Service prefix."),
            value("--format", nil, "json|table|yaml", "Output format.")
        ]),
        command("system.stop", "System", "Stop", ["system", "stop"], "Stop container services.", "", [
            value("--prefix", "-p", "prefix", "Service prefix.")
        ]),
        command("system.version", "System", "Version", ["system", "version"], "Show system version.", "", [
            value("--format", nil, "json|table|yaml", "Output format.")
        ]),
        command("system.property.clear", "System", "Property Clear", ["system", "property", "clear"], "Clear a property value.", "<id>", []),
        command("system.property.get", "System", "Property Get", ["system", "property", "get"], "Get a property value.", "<id>", []),
        command("system.property.list", "System", "Property List", ["system", "property", "list"], "List system properties.", "", [
            value("--format", nil, "json|table|yaml", "Output format."),
            flag("--quiet", "-q", "Only output property IDs.")
        ]),
        command("system.property.set", "System", "Property Set", ["system", "property", "set"], "Set a property value.", "<id> <value>", [])
    ]

    static var categories: [String] {
        Array(Set(all.map(\.category))).sorted()
    }

    static func spec(id: String) -> ContainerCommandSpec {
        all.first { $0.id == id } ?? all[0]
    }

    static func args(for spec: ContainerCommandSpec, flags: Set<String>, values: [String: String], positionalText: String) -> [String] {
        var args = spec.base
        let jsonFormatSelected = values["--format"]?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased() == "json"
        for option in spec.options {
            switch option.kind {
            case .flag:
                if flags.contains(option.id) && !(jsonFormatSelected && option.conflictsWithJSONFormat) {
                    args.append(option.primaryName)
                }
            case .value:
                if let value = values[option.id]?.nilIfBlank {
                    args += [option.primaryName, value]
                }
            case .repeatableValue:
                for value in splitMultivalue(values[option.id] ?? "") {
                    args += [option.primaryName, value]
                }
            }
        }
        args += ShellWords.split(positionalText)
        return args
    }

    static func preview(args: [String]) -> String {
        (["container"] + args).map(ContainerCLI.shellQuote).joined(separator: " ")
    }

    static func splitMultivalue(_ text: String) -> [String] {
        text
            .replacingOccurrences(of: ",", with: "\n")
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private static func command(_ id: String, _ category: String, _ title: String, _ base: [String], _ summary: String, _ positionalHelp: String, _ options: [CommandOptionSpec]) -> ContainerCommandSpec {
        ContainerCommandSpec(id: id, category: category, title: title, base: base, summary: summary, positionalHelp: positionalHelp, options: debugged(options))
    }

    private static func flag(_ long: String, _ short: String? = nil, _ help: String) -> CommandOptionSpec {
        option(long, short, .flag, "", help)
    }

    private static func value(_ long: String, _ short: String? = nil, _ valueName: String, _ help: String) -> CommandOptionSpec {
        option(long, short, .value, valueName, help)
    }

    private static func repeatable(_ long: String, _ short: String? = nil, _ valueName: String, _ help: String) -> CommandOptionSpec {
        option(long, short, .repeatableValue, valueName, help)
    }

    private static func option(_ long: String, _ short: String?, _ kind: CommandOptionKind, _ valueName: String, _ help: String) -> CommandOptionSpec {
        var names = [long]
        if let short {
            names.append(short)
        }
        return CommandOptionSpec(id: long, names: names, kind: kind, valueName: valueName, help: help)
    }

    private static func debugged(_ options: [CommandOptionSpec]) -> [CommandOptionSpec] {
        options + [
            flag("--debug", nil, "Enable debug output."),
            flag("--version", nil, "Show version for this command."),
            flag("--help", "-h", "Show help for this command.")
        ]
    }

    private static func runCreateOptions(includeDetach: Bool) -> [CommandOptionSpec] {
        var options: [CommandOptionSpec] = [
            repeatable("--env", "-e", "key=value", "Set environment variables."),
            value("--env-file", nil, "path", "Read environment variables from a file."),
            value("--gid", nil, "gid", "Set group ID."),
            flag("--interactive", "-i", "Keep stdin open."),
            flag("--tty", "-t", "Open a TTY."),
            value("--user", "-u", "user[:gid]", "Set user."),
            value("--uid", nil, "uid", "Set user ID."),
            value("--workdir", "-w", "dir", "Working directory."),
            repeatable("--ulimit", nil, "type=soft[:hard]", "Set resource limits."),
            value("--cpus", "-c", "cpus", "Number of CPUs."),
            value("--memory", "-m", "memory", "Memory limit."),
            value("--arch", "-a", "arch", "Image architecture."),
            repeatable("--cap-add", nil, "cap", "Add Linux capability."),
            repeatable("--cap-drop", nil, "cap", "Drop Linux capability."),
            value("--cidfile", nil, "path", "Write container ID to file."),
            repeatable("--dns", nil, "ip", "DNS nameserver."),
            value("--dns-domain", nil, "domain", "Default DNS domain."),
            repeatable("--dns-option", nil, "option", "DNS option."),
            repeatable("--dns-search", nil, "domain", "DNS search domain."),
            value("--entrypoint", nil, "cmd", "Override entrypoint."),
            flag("--init", nil, "Run init process."),
            value("--init-image", nil, "image", "Custom init image."),
            value("--kernel", "-k", "path", "Custom kernel path."),
            repeatable("--label", "-l", "key=value", "Container label."),
            repeatable("--mount", nil, "type=...,src=...,dst=...", "Structured mount."),
            value("--name", nil, "name", "Container name."),
            repeatable("--network", nil, "network", "Attach to network."),
            flag("--no-dns", nil, "Do not configure DNS."),
            value("--os", nil, "os", "Image OS."),
            repeatable("--publish", "-p", "host:container", "Publish a port."),
            value("--platform", nil, "os/arch[/variant]", "Image platform."),
            repeatable("--publish-socket", nil, "spec", "Publish a socket."),
            flag("--read-only", nil, "Read-only root filesystem."),
            flag("--remove", "--rm", "Remove after stop."),
            flag("--rosetta", nil, "Enable Rosetta."),
            value("--runtime", nil, "runtime", "Runtime handler."),
            flag("--ssh", nil, "Forward SSH agent."),
            repeatable("--tmpfs", nil, "path", "Add tmpfs mount."),
            flag("--virtualization", nil, "Expose virtualization capabilities."),
            repeatable("--volume", "-v", "source:target[:options]", "Bind mount or named volume."),
            value("--scheme", nil, "http|https", "Registry scheme."),
            value("--progress", nil, "auto|none|ansi|plain|color", "Progress type."),
            value("--max-concurrent-downloads", nil, "count", "Maximum concurrent downloads.")
        ]
        if includeDetach {
            options.insert(flag("--detach", "-d", "Run detached."), at: 13)
        }
        return options
    }
}

private extension CommandOptionSpec {
    var conflictsWithJSONFormat: Bool {
        id == "--quiet" || id == "--verbose"
    }
}
