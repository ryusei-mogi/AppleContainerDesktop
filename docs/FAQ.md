# FAQ

## Is this an official Apple app?

No. Apple Container Desktop is an independent open-source app that wraps Apple's open-source `container` CLI.

## Does the app reimplement the container runtime?

No. Runtime behavior belongs to Apple's `container` project. This app builds command arguments, runs the official CLI, and presents output in a native macOS interface.

## Does the app include Apple's `container` CLI?

Release app bundles embed Apple's official signed `container` payload. The source repository does not commit Apple's installer package or expanded payload.

## Can I use a different `container` binary?

Yes. Set a custom CLI path in Settings.

## Why are public artifacts not notarized yet?

Developer ID signing and notarization require maintainer-side Apple developer credentials. Current public artifacts are unsigned while the project is still early.

## Does Command Center cover every CLI option?

Command Center covers every documented Apple `container` 0.12.1 leaf command and option represented in the command catalog. Coverage is tested in `CommandCatalogTests.swift`.

## Why are some commands available only through Command Center?

Specialized screens are built for common workflows. Command Center provides complete access for advanced or less frequent CLI commands without requiring a custom screen for each one.

## Where is local app data stored?

The app uses:

```text
~/Library/Application Support/AppleContainerDesktop
~/Library/Logs/AppleContainerDesktop
```

macOS user defaults store app preferences.

## Does the app collect telemetry?

No. See [PRIVACY.md](PRIVACY.md).
