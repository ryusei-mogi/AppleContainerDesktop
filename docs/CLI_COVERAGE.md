# CLI Coverage

Apple Container Desktop targets Apple's `container` CLI as the source of truth.

The app has two layers of GUI coverage:

1. Specialized workflow screens for common tasks such as running containers, managing images, configuring volumes and networks, and controlling the builder.
2. Command Center, a spec-driven form interface for every documented Apple `container` 0.12.1 leaf command and option.

## Covered Commands

Command Center covers:

- Global:
  - `container --version`
  - `container --help`
- Containers:
  - `create`
  - `run`
  - `list`
  - `start`
  - `stop`
  - `kill`
  - `delete`
  - `exec`
  - `logs`
  - `inspect`
  - `stats`
  - `prune`
  - `export`
- Build:
  - `build`
- Images:
  - `image delete`
  - `image inspect`
  - `image list`
  - `image load`
  - `image prune`
  - `image pull`
  - `image push`
  - `image save`
  - `image tag`
- Registries:
  - `registry login`
  - `registry logout`
  - `registry list`
- Volumes:
  - `volume create`
  - `volume delete`
  - `volume inspect`
  - `volume list`
  - `volume prune`
- Networks:
  - `network create`
  - `network delete`
  - `network inspect`
  - `network list`
  - `network prune`
- Builder:
  - `builder start`
  - `builder status`
  - `builder stop`
  - `builder delete`
- System:
  - `system df`
  - `system dns create`
  - `system dns delete`
  - `system dns list`
  - `system kernel set`
  - `system logs`
  - `system start`
  - `system status`
  - `system stop`
  - `system version`
  - `system property clear`
  - `system property get`
  - `system property list`
  - `system property set`

## How Coverage Is Tested

`Tests/AppleContainerDesktopTests/CommandCatalogTests.swift` verifies that the command catalog includes the expected leaf command set for Apple `container` 0.12.1.

It also checks that high-impact options are present for:

- CPU and memory limits
- volumes, structured mounts, tmpfs, and read-only filesystems
- networks, DNS, ports, and published sockets
- volume labels/options
- network labels, IPv6 subnet, plugin, and plugin variant options

Run:

```sh
swift test
```

or:

```sh
./Scripts/check-oss-ready.sh
```

## Updating for a New Apple `container` Release

When Apple publishes a new `container` release:

1. Update the target version in packaging scripts and documentation.
2. Compare `container --help` and each relevant `container ... --help` output.
3. Update `CommandSpec.swift`.
4. Update `CommandCatalogTests.swift`.
5. Run `./Scripts/check-oss-ready.sh`.
6. Build a release zip with `./Scripts/release-zip.sh`.

The repository intentionally does not commit Apple's installer packages or expanded runtime payloads.
