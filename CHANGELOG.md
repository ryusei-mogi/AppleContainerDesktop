# Changelog

All notable changes to Apple Container Desktop are documented here.

## Unreleased

## 0.1.3 - 2026-07-22

- Refreshed the dashboard, navigation, resource screens, and Command Center with responsive layouts and clearer action feedback.
- Added guided container, image, volume, network, builder, and registry operations, including destructive-action confirmations.
- Added system property management and disk-usage summaries for the Apple `container` runtime.
- Added a curated catalog of 100 popular container images with macOS compatibility guidance and ready-to-run defaults.
- Improved parsing for nested container and network configuration, resource metrics, system properties, and disk usage.
- Expanded automated coverage for the command catalog, image catalog, system properties, disk usage, and nested CLI responses.
- Aligned README, installation, publishing, and release-process documentation with the current `v0.1.3` verified release.

## 0.1.2 - 2026-06-22

- Added a GUI startup smoke test that records the app's real bundled `container` CLI calls.
- Verified Dashboard refresh no longer calls unavailable machine-plugin commands.
- Verified JSON refresh commands do not combine `--format json` with incompatible `--quiet` or `--verbose` flags.
- Added the GUI smoke test to the release checklist.

## 0.1.1 - 2026-06-21

- Fixed Dashboard refresh calls that combined `--format json` with incompatible `--verbose` or `--quiet` flags.
- Removed unavailable machine-plugin UI paths that could report `Plugin 'container-machine' not found`.
- Replaced raw system status JSON on the Dashboard with a concise runtime summary.
- Stopped recording internal background refresh failures in Recent Commands.

## 0.1.0 - 2026-06-20

- Polished public documentation for the open-source repository.
- Added installation, quick start, troubleshooting, FAQ, privacy, known limitations, signing, and release process documentation.
- Added CODEOWNERS, EditorConfig, and Dependabot configuration for repository maintenance.

Initial open-source release.

- Added a native macOS SwiftUI app shell.
- Added dashboard, containers, images, volumes, networks, build, registries, diagnostics, settings, and Command Center screens.
- Added GUI access to every documented Apple `container` 0.12.1 leaf command and option through Command Center.
- Expanded Run/Create workflows for CPU, memory, environment, DNS, network, port, volume, mount, tmpfs, runtime, capability, and image-fetch settings.
- Expanded Build, Volume, Network, Builder, and container lifecycle controls for advanced CLI options.
- Added app bundle packaging that embeds Apple's official signed `container` 0.12.1 payload.
- Added app icon generation, OSS documentation, GitHub templates, CI, release packaging scripts, and command catalog tests.
