# Privacy

Apple Container Desktop does not include telemetry, analytics, advertising SDKs, crash reporting SDKs, or remote logging.

## Data the App Handles

The app may display or process:

- container names and IDs
- image references
- local file paths
- command arguments
- environment variable names and values entered by the user
- registry server names and usernames
- CLI stdout and stderr
- container and system logs

This data stays local to the machine unless you copy it, attach it to an issue, or use commands that interact with registries or remote image sources.

## Registry Credentials

The app can pass credentials to Apple's `container registry login` command, including through `--password-stdin`.

The app does not intentionally store registry passwords or tokens. Credential persistence is handled by Apple's `container` CLI and its credential storage behavior.

## Logs

Logs and command output can contain secrets. Review logs before sharing them publicly.

## Network Access

The app itself shells out to Apple's `container` CLI. Network access depends on the CLI command you run, such as pulling or pushing images.

Packaging scripts use GitHub CLI to download Apple's official `container` release package when building an app bundle from source.
