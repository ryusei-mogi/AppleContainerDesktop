# Security Policy

## Supported Versions

Security fixes target:

- the latest published release
- the `main` branch

Older releases are not guaranteed to receive backports.

## Reporting a Vulnerability

Please do not open public issues for vulnerabilities.

Use GitHub private vulnerability reporting if it is enabled for the repository. If it is not available, contact the repository maintainer through the profile information on GitHub.

Please include:

- affected version or commit
- macOS version and hardware
- whether the issue reproduces with Apple's `container` CLI outside this app
- steps to reproduce
- expected impact
- relevant logs or command output with secrets removed

## Runtime Boundary

Apple Container Desktop is a GUI wrapper around Apple's official `container` CLI. It does not implement the container runtime.

If a vulnerability reproduces with Apple's CLI without this app, please also report it upstream:

https://github.com/apple/container

## Secrets and Logs

The app can run commands that involve registry credentials, environment variables, mounted paths, and local logs. Do not paste secrets into public issues or screenshots.
