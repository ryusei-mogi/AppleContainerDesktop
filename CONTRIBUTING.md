# Contributing

Thanks for your interest in improving Apple Container Desktop.

This project is intentionally thin around the runtime. The app should make Apple's `container` CLI easier to use, but it should not reimplement the runtime or rely on private Apple APIs.

## Development Setup

```sh
swift test
swift run
```

To test a full app bundle with the bundled Apple `container` payload:

```sh
./Scripts/prepare-vendor-cli.sh
./Scripts/build-app.sh
open Build/AppleContainerDesktop.app
```

Before opening a pull request:

```sh
./Scripts/check-oss-ready.sh
```

## Contribution Guidelines

- Keep pull requests focused and reviewable.
- Prefer native SwiftUI controls over custom drawing for ordinary app UI.
- Keep command construction explicit and easy to inspect.
- Preserve command preview, command history, and error output for user-triggered CLI actions.
- Add or update tests when command coverage or command construction changes.
- Update public documentation for user-visible behavior changes.
- Do not commit Apple installer packages, expanded Apple runtime payloads, `.build`, or `Build`.

## CLI Coverage Policy

Apple Container Desktop targets a specific Apple `container` CLI release at packaging time.

When adding or changing command coverage:

1. Check the relevant `container ... --help` output.
2. Update `CommandSpec.swift`.
3. Update `CommandCatalogTests.swift`.
4. Keep specialized workflow screens and Command Center behavior consistent.
5. Run `./Scripts/check-oss-ready.sh`.

## Commit Style

Use clear, conventional commit messages:

```text
feat(command-center): expose image save options
fix(runtime): preserve bundled CLI install root
docs(readme): clarify release installation
```

## License

By contributing, you agree that your contributions are licensed under the Apache License 2.0.
