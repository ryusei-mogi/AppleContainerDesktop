# Security Policy

## Supported Versions

Only the latest `main` branch and the latest published release are supported for security fixes.

## Reporting a Vulnerability

Please do not open public issues for vulnerabilities.

Report security concerns privately to the maintainers using GitHub's private vulnerability reporting feature, or contact the maintainer listed in the repository profile.

Please include:

- Affected version or commit
- macOS version and hardware
- Steps to reproduce
- Expected impact
- Any relevant command output with secrets removed

## Runtime Boundary

Apple Container Desktop is a GUI wrapper around Apple's official `container` CLI. Runtime vulnerabilities in Apple's `container` project should also be reported upstream:

https://github.com/apple/container
