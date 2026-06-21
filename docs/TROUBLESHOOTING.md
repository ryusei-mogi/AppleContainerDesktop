# Troubleshooting

## CLI Missing

The app could not find a usable `container` executable.

Check:

- You are running the `.app` bundle built by `Scripts/build-app.sh`, or
- You prepared the development payload with `./Scripts/prepare-vendor-cli.sh`, or
- You installed Apple's `container` CLI separately, or
- You configured a custom CLI path in Settings.

The app searches:

1. custom path from Settings
2. bundled app resource
3. development vendor payload
4. `/usr/local/bin/container`
5. `/opt/homebrew/bin/container`
6. `PATH`

## Runtime Will Not Start

Confirm your environment meets Apple's runtime requirements:

- Apple Silicon
- macOS 26 or newer
- Apple's runtime support is available on the machine

Try:

```sh
container system status
container system logs --last 5m
```

From the app, use **Diagnostics** or **Command Center > System**.

## A Command Works in Terminal but Not in the App

Check the command preview in the app.

Common causes:

- shell quoting differences
- custom CLI path differences
- environment variables only available in your interactive shell
- relative paths that differ from the app process working directory

Prefer absolute paths for files, directories, tar archives, mount sources, and env files.

## Image Pull or Build Is Slow

Long-running pull, push, save, load, and build operations currently collect output after the subprocess completes. Streaming progress is planned.

For now:

- use `--progress plain` where available
- allow long timeouts for large images
- check command history and diagnostics output after completion

## Registry Login Fails

Use `registry login --password-stdin` through the Registries screen or Command Center.

Do not paste tokens into public issue reports.

## Volume or Mount Fails

Check:

- host paths are absolute
- paths exist when using bind mounts
- permissions allow the runtime to access the path
- the mount syntax matches Apple's `container run --help`

Examples:

```text
--volume data:/data
--volume /Users/me/project:/workspace:ro
--mount type=bind,src=/Users/me/project,dst=/workspace
--tmpfs /run:size=64m
```

## Reporting Issues

Include:

- app version
- macOS version
- hardware
- `container --version`
- the app's command preview
- whether the command reproduces in Terminal
- logs with secrets removed
