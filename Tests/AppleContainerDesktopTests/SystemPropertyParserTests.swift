import XCTest
@testable import AppleContainerDesktop

final class SystemPropertyParserTests: XCTestCase {
    func testSystemPropertiesParseNullAndBooleanValues() {
        let properties = ContainerOutputParser.systemProperties(from: """
        [
          {
            "id": "container.cpus",
            "type": "String",
            "description": "Default CPUs",
            "value": null
          },
          {
            "id": "build.rosetta",
            "type": "Bool",
            "description": "Use Rosetta",
            "value": true
          }
        ]
        """)

        XCTAssertEqual(properties.first { $0.id == "container.cpus" }?.value, "")
        XCTAssertEqual(properties.first { $0.id == "build.rosetta" }?.value, "true")
    }

    func testDiskUsageParsesCategoriesAndTotals() {
        let usage = ContainerOutputParser.diskUsage(from: """
        {
          "containers": { "active": 1, "reclaimable": 0, "sizeInBytes": 400, "total": 1 },
          "images": { "active": 1, "reclaimable": 200, "sizeInBytes": 700, "total": 4 },
          "volumes": { "active": 0, "reclaimable": 50, "sizeInBytes": 100, "total": 2 }
        }
        """)

        XCTAssertEqual(usage.categories.map(\.id), ["containers", "images", "volumes"])
        XCTAssertEqual(usage.totalInBytes, 1_200)
        XCTAssertEqual(usage.reclaimableInBytes, 250)
        XCTAssertEqual(usage.categories.first { $0.id == "images" }?.total, 4)
    }

    func testContainerParserReadsNestedCLIConfiguration() {
        let id = "e9d9ed44-9831-470e-b744-51753c38e763"
        let stats = ContainerOutputParser.stats(from: """
        [{
          "id": "\(id)",
          "cpuUsageUsec": 2500000,
          "memoryUsageBytes": 1048576,
          "memoryLimitBytes": 1073741824,
          "networkRxBytes": 10,
          "networkTxBytes": 20,
          "blockReadBytes": 30,
          "blockWriteBytes": 40,
          "numProcesses": 2
        }]
        """)

        let containers = ContainerOutputParser.containers(from: """
        [{
          "configuration": {
            "id": "\(id)",
            "image": { "reference": "docker.io/library/ubuntu:latest" },
            "publishedPorts": [],
            "initProcess": {
              "executable": "sleep",
              "arguments": ["infinity"]
            }
          },
          "startedDate": 804095445.0,
          "status": "running"
        }]
        """, stats: stats)

        XCTAssertEqual(containers.first?.id, id)
        XCTAssertEqual(containers.first?.image, "docker.io/library/ubuntu:latest")
        XCTAssertEqual(containers.first?.command, "sleep infinity")
        XCTAssertEqual(containers.first?.state, "running")
        XCTAssertEqual(containers.first?.snapshot.cpu, "2.50 s")
        XCTAssertEqual(containers.first?.snapshot.pids, "2")
        XCTAssertTrue(containers.first?.snapshot.memory.contains("/") == true)
    }

    func testNetworkParserReadsNestedCLIConfiguration() {
        let networks = ContainerOutputParser.networks(from: """
        [{
          "config": {
            "id": "default",
            "pluginInfo": { "plugin": "container-network-vmnet" },
            "creationDate": 804060518.0
          },
          "id": "default",
          "status": {
            "ipv4Subnet": "192.168.64.0/24",
            "ipv4Gateway": "192.168.64.1",
            "ipv6Subnet": "fd00::/64"
          },
          "state": "running"
        }]
        """)

        XCTAssertEqual(networks.first?.name, "default")
        XCTAssertEqual(networks.first?.driver, "container-network-vmnet")
        XCTAssertEqual(networks.first?.subnet, "192.168.64.0/24, fd00::/64")
        XCTAssertEqual(networks.first?.gateway, "192.168.64.1")
    }
}
