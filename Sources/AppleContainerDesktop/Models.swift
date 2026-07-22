import Foundation
import SwiftUI

enum SidebarSection: String, CaseIterable, Identifiable {
    case dashboard
    case containers
    case images
    case volumes
    case networks
    case builds
    case registries
    case commandCenter
    case diagnostics
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: "Dashboard"
        case .containers: "Containers"
        case .images: "Images"
        case .volumes: "Volumes"
        case .networks: "Networks"
        case .builds: "Build"
        case .registries: "Registries"
        case .commandCenter: "Command Center"
        case .diagnostics: "Diagnostics"
        case .settings: "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .dashboard: "gauge.with.dots.needle.67percent"
        case .containers: "shippingbox"
        case .images: "square.stack.3d.up"
        case .volumes: "externaldrive"
        case .networks: "network"
        case .builds: "hammer"
        case .registries: "key"
        case .commandCenter: "terminal"
        case .diagnostics: "stethoscope"
        case .settings: "gearshape"
        }
    }
}

enum RuntimeHealth: String {
    case ready
    case stopped
    case missingCLI
    case warning

    var title: String {
        switch self {
        case .ready: "Ready"
        case .stopped: "Stopped"
        case .missingCLI: "CLI Missing"
        case .warning: "Needs Attention"
        }
    }

    var tint: Color {
        switch self {
        case .ready: .green
        case .stopped: .orange
        case .missingCLI: .red
        case .warning: .yellow
        }
    }
}

struct CommandResult: Sendable, Equatable {
    let commandLine: String
    let exitCode: Int32
    let output: String
    let errorOutput: String
    let duration: TimeInterval
    let timedOut: Bool

    var succeeded: Bool { exitCode == 0 && !timedOut }
    var combinedOutput: String {
        [output, errorOutput]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }
}

struct RecentCommand: Identifiable, Equatable {
    let id = UUID()
    let commandLine: String
    let exitCode: Int32
    let timestamp: Date
    let duration: TimeInterval
    let outputPreview: String
}

struct SystemSummary: Equatable {
    var health: RuntimeHealth = .missingCLI
    var cliPath: String = ""
    var version: String = "Unknown"
    var statusText: String = "container CLI was not found."
    var rawStatus: String = ""
    var lastUpdated: Date?
}

struct SystemPropertyRecord: Identifiable, Hashable {
    var id: String
    var type: String
    var description: String
    var value: String
}

struct DiskUsageCategory: Identifiable, Equatable {
    var id: String
    var name: String
    var total: Int
    var active: Int
    var sizeInBytes: Int64
    var reclaimableInBytes: Int64

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: sizeInBytes, countStyle: .file)
    }

    var formattedReclaimable: String {
        ByteCountFormatter.string(fromByteCount: reclaimableInBytes, countStyle: .file)
    }
}

struct DiskUsageSummary: Equatable {
    var categories: [DiskUsageCategory] = []

    var totalInBytes: Int64 {
        categories.reduce(0) { $0 + $1.sizeInBytes }
    }

    var reclaimableInBytes: Int64 {
        categories.reduce(0) { $0 + $1.reclaimableInBytes }
    }

    var formattedTotal: String {
        ByteCountFormatter.string(fromByteCount: totalInBytes, countStyle: .file)
    }

    var formattedReclaimable: String {
        ByteCountFormatter.string(fromByteCount: reclaimableInBytes, countStyle: .file)
    }
}

struct ResourceSnapshot: Equatable, Hashable {
    var cpu: String = "-"
    var memory: String = "-"
    var networkIO: String = "-"
    var blockIO: String = "-"
    var pids: String = "-"
}

struct ContainerRecord: Identifiable, Hashable {
    var id: String
    var name: String
    var image: String
    var command: String
    var state: String
    var status: String
    var ports: String
    var created: String
    var snapshot: ResourceSnapshot = ResourceSnapshot()
    var isTransient: Bool = false

    var displayName: String { name.isEmpty ? shortID : name }
    var shortID: String { String(id.prefix(12)) }
    var isRunning: Bool {
        let joined = "\(state) \(status)".lowercased()
        return joined.contains("running") || joined.contains("up")
    }
}

struct ImageRecord: Identifiable, Hashable {
    var id: String
    var reference: String
    var repository: String
    var tag: String
    var digest: String
    var size: String
    var created: String

    var displayName: String {
        if !reference.isEmpty { return reference }
        if !repository.isEmpty && !tag.isEmpty { return "\(repository):\(tag)" }
        if !repository.isEmpty { return repository }
        return id.isEmpty ? "untagged" : String(id.prefix(18))
    }
}

struct VolumeRecord: Identifiable, Hashable {
    var id: String { name }
    var name: String
    var driver: String
    var size: String
    var mountPoint: String
    var created: String
}

struct NetworkRecord: Identifiable, Hashable {
    var id: String { name }
    var name: String
    var driver: String
    var subnet: String
    var gateway: String
    var created: String
}

struct RegistryRecord: Identifiable, Hashable {
    var id: String { server }
    var server: String
    var username: String
    var scheme: String
}

struct BuildOptions: Equatable {
    var contextPath: String = FileManager.default.currentDirectoryPath
    var dockerfilePath: String = ""
    var tag: String = "local/app:latest"
    var platform: String = ""
    var arch: String = ""
    var os: String = ""
    var buildArgs: String = ""
    var cpus: String = ""
    var memory: String = ""
    var labels: String = ""
    var output: String = ""
    var progress: String = "plain"
    var secrets: String = ""
    var target: String = ""
    var vsockPort: String = ""
    var dns: String = ""
    var dnsDomain: String = ""
    var dnsOptions: String = ""
    var dnsSearch: String = ""
    var noCache: Bool = false
    var pullBaseImages: Bool = false
    var quiet: Bool = false
}

struct RunOptions: Equatable {
    var image: String = "nginx:latest"
    var name: String = ""
    var command: String = ""
    var ports: String = "8080:80"
    var env: String = ""
    var envFile: String = ""
    var volumes: String = ""
    var mounts: String = ""
    var tmpfs: String = ""
    var cpus: String = ""
    var memory: String = ""
    var platform: String = ""
    var arch: String = ""
    var os: String = ""
    var user: String = ""
    var uid: String = ""
    var gid: String = ""
    var workdir: String = ""
    var ulimits: String = ""
    var labels: String = ""
    var networks: String = ""
    var publishSockets: String = ""
    var dns: String = ""
    var dnsDomain: String = ""
    var dnsOptions: String = ""
    var dnsSearch: String = ""
    var capAdd: String = ""
    var capDrop: String = ""
    var cidfile: String = ""
    var entrypoint: String = ""
    var initImage: String = ""
    var kernel: String = ""
    var runtime: String = ""
    var scheme: String = ""
    var progress: String = "plain"
    var maxConcurrentDownloads: String = ""
    var detached: Bool = true
    var removeWhenStopped: Bool = false
    var interactive: Bool = false
    var tty: Bool = false
    var enableRosetta: Bool = false
    var initProcess: Bool = false
    var noDNS: Bool = false
    var readOnly: Bool = false
    var ssh: Bool = false
    var virtualization: Bool = false
}

extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
