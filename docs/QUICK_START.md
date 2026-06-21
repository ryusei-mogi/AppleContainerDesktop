# Quick Start

This guide shows the intended first-run flow.

## 1. Check Runtime Health

Open the app and start on the Dashboard.

Confirm:

- CLI version is visible
- runtime status is not `CLI Missing`
- command history updates after actions

If the runtime is stopped, use **Start** from the Dashboard or the Container menu.

## 2. Pull an Image

Open **Images** and use **Pull**.

Example:

```text
alpine:latest
```

Advanced image pull options are available from **Command Center** under **Images > Pull**.

## 3. Run a Container

Open **Containers** and choose **Run**.

Common fields:

- image: `alpine:latest`
- command: `/bin/sh -lc 'echo hello from container'`
- memory: `512M`
- CPUs: `1`

Use the tabs in the Run sheet for:

- resources
- environment variables
- DNS and networking
- ports and sockets
- volumes, structured mounts, and tmpfs
- runtime and capability settings

The command preview shows the exact `container run ...` command before execution.

## 4. Inspect Logs and Details

Select a container from **Containers**.

Available actions include:

- start
- stop
- kill
- delete
- logs
- boot logs
- inspect
- exec
- export

## 5. Use Command Center for Full CLI Coverage

Open **Command Center** when you need a CLI option that does not have a dedicated workflow control.

Command Center exposes every documented Apple `container` 0.12.1 leaf command and option as a GUI form.

## 6. Diagnose Problems

Open **Diagnostics** to run custom `container ...` commands and inspect output.

See [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for common issues.
