import XCTest
@testable import AppleContainerDesktop

final class CommandCatalogTests: XCTestCase {
    func testCatalogContainsEveryDocumentedLeafCommand() {
        let expectedIDs: Set<String> = [
            "global.version", "global.help",
            "container.create", "container.run", "container.list", "container.start", "container.stop",
            "container.kill", "container.delete", "container.exec", "container.logs", "container.inspect",
            "container.stats", "container.prune", "container.export", "build",
            "image.delete", "image.inspect", "image.list", "image.load", "image.prune", "image.pull",
            "image.push", "image.save", "image.tag",
            "registry.login", "registry.logout", "registry.list",
            "volume.create", "volume.delete", "volume.inspect", "volume.list", "volume.prune",
            "network.create", "network.delete", "network.inspect", "network.list", "network.prune",
            "builder.start", "builder.status", "builder.stop", "builder.delete",
            "system.df", "system.dns.create", "system.dns.delete", "system.dns.list",
            "system.kernel.set", "system.logs", "system.start", "system.status", "system.stop",
            "system.version", "system.property.clear", "system.property.get",
            "system.property.list", "system.property.set"
        ]
        XCTAssertEqual(Set(ContainerCommandCatalog.all.map(\.id)), expectedIDs)
    }

    func testRunCreateExposeResourceStorageAndNetworkOptions() {
        let run = ContainerCommandCatalog.spec(id: "container.run")
        let optionIDs = Set(run.options.map(\.id))
        for option in [
            "--memory", "--cpus", "--volume", "--mount", "--tmpfs", "--publish",
            "--network", "--dns", "--env", "--ulimit", "--cap-add", "--cap-drop",
            "--read-only", "--rosetta", "--virtualization", "--ssh"
        ] {
            XCTAssertTrue(optionIDs.contains(option), "Missing run option \(option)")
        }
    }

    func testVolumeAndNetworkAdvancedOptionsAreExposed() {
        let volume = Set(ContainerCommandCatalog.spec(id: "volume.create").options.map(\.id))
        XCTAssertTrue(volume.contains("--label"))
        XCTAssertTrue(volume.contains("--opt"))
        XCTAssertTrue(volume.contains("-s"))

        let network = Set(ContainerCommandCatalog.spec(id: "network.create").options.map(\.id))
        XCTAssertTrue(network.contains("--label"))
        XCTAssertTrue(network.contains("--subnet"))
        XCTAssertTrue(network.contains("--subnet-v6"))
        XCTAssertTrue(network.contains("--plugin"))
        XCTAssertTrue(network.contains("--plugin-variant"))
    }

    func testCommandBuilderHandlesFlagsValuesAndRepeatables() {
        let spec = ContainerCommandCatalog.spec(id: "container.run")
        let flags: Set<String> = ["--detach", "--read-only"]
        let values = [
            "--memory": "1G",
            "--cpus": "2",
            "--volume": "data:/data\n/host:/mnt:ro"
        ]
        let args = ContainerCommandCatalog.args(
            for: spec,
            flags: flags,
            values: values,
            positionalText: "alpine:latest /bin/sh -lc 'echo ok'"
        )
        XCTAssertEqual(args.first, "run")
        XCTAssertTrue(args.contains("--memory"))
        XCTAssertTrue(args.contains("1G"))
        XCTAssertEqual(args.filter { $0 == "--volume" }.count, 2)
        XCTAssertTrue(args.contains("--read-only"))
    }

    func testJSONFormatOmitsIncompatibleQuietAndVerboseFlags() {
        let spec = ContainerCommandCatalog.spec(id: "image.list")
        let args = ContainerCommandCatalog.args(
            for: spec,
            flags: ["--quiet", "--verbose"],
            values: ["--format": "json"],
            positionalText: ""
        )

        XCTAssertEqual(args, ["image", "list", "--format", "json"])
    }

    func testShellWordsKeepQuotedExecScriptAsSingleArgument() {
        XCTAssertEqual(ShellWords.split("/bin/sh -lc 'uname -a'"), ["/bin/sh", "-lc", "uname -a"])
    }
}
