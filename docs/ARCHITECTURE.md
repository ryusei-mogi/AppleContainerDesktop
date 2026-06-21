# Architecture

Apple Container Desktop is a native macOS SwiftUI app that wraps Apple's official `container` CLI.

The design goal is simple: provide a polished desktop interface without taking ownership of runtime behavior that belongs to Apple's `container` project.

## Runtime Boundary

The app does not implement a container runtime.

Instead, it:

- locates a `container` executable
- builds explicit argument arrays
- runs the CLI as a subprocess
- captures stdout, stderr, exit status, and duration
- parses JSON or table output when useful
- preserves command history and command preview for user visibility

## Important Source Files

- `AppleContainerDesktopApp.swift`  
  App entry point, window setup, and top-level navigation.

- `Models.swift`  
  View models and data structures for runtime state, containers, images, volumes, networks, build options, and run options.

- `ContainerCLI.swift`  
  CLI discovery, subprocess execution, environment setup, output capture, and parsers.

- `AppStore.swift`  
  Main `ObservableObject` state container and user action methods.

- `Views.swift`  
  Specialized workflow screens such as Dashboard, Containers, Images, Build, Volumes, Networks, Registries, Diagnostics, and Settings.

- `CommandSpec.swift`  
  Spec-driven command catalog for Apple `container` 0.12.1.

- `CommandCenterView.swift`  
  Generic GUI form layer for every command in `CommandSpec.swift`.

- `CommandCatalogTests.swift`  
  Coverage tests for the command catalog and command builder.

## CLI Discovery

The app searches for `container` in this order:

1. User-configured path from Settings
2. Bundled app resource: `Contents/Resources/container-cli/bin/container`
3. Development vendor payload: `Vendor/apple-container/0.12.1/expanded/Payload`
4. `/usr/local/bin/container`, `/opt/homebrew/bin/container`, then `PATH`

When the bundled or development vendor payload is used, the app sets runtime-related environment variables such as `CONTAINER_INSTALL_ROOT`.

## Bundled Runtime Payload

Release builds embed Apple's official signed runtime payload under:

```text
AppleContainerDesktop.app/Contents/Resources/container-cli
```

The payload is downloaded and expanded by scripts at build time. It is not committed to the repository.

## Command Center

Command Center exists so the GUI can keep pace with the CLI without requiring a custom screen for every command.

Each command spec describes:

- category
- title
- base command
- positional argument guidance
- option names
- option type: flag, single value, or repeatable value
- help text

The UI renders these specs as forms and produces a command preview before execution.

## Validation

Primary validation commands:

```sh
swift test
./Scripts/check-oss-ready.sh
./Scripts/release-zip.sh
```

`check-oss-ready.sh` confirms that required public documentation and packaging scripts exist, ignored runtime payloads remain ignored, and the Swift test suite passes.
