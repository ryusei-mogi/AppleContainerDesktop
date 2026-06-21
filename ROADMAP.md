# Roadmap

Apple Container Desktop is early-stage software. The near-term focus is making the app safer, clearer, and easier to distribute.

## Near Term

- Developer ID signing and notarized release artifacts
- First-run onboarding for Apple's `container` runtime requirements
- Safer confirmation flows for destructive commands
- Better progress streaming for long-running pull, push, save, load, and build operations
- Persisted table sorting, filtering, and column preferences
- More structured editors for mounts, ports, DNS, labels, and capabilities
- Screenshots and short demo clips for the public README
- Homebrew cask or tap once signing and notarization are in place

## Later

- Menu bar runtime status
- Resource charts for containers and builder workloads
- Compose-style project files for repeatable local environments
- Runtime update checks for Apple's `container` release stream
- Localization for Japanese and English UI text

## Non-Goals

- Reimplementing Apple's container runtime
- Depending on private Apple APIs
- Committing Apple installer packages or expanded runtime payloads to this repository
