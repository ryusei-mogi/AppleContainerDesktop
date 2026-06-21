# Known Limitations

Apple Container Desktop is an early open-source release.

Current limitations:

- Release artifacts are not Developer ID signed or notarized.
- Long-running command output is collected after command completion rather than streamed live in every workflow.
- Specialized screens cover common workflows, while less frequent commands are exposed through Command Center.
- Structured editors for mounts, ports, DNS, labels, and capabilities are still basic text inputs.
- The app targets Apple `container` 0.12.1 coverage. New Apple CLI releases may require catalog updates.
- Runtime behavior, compatibility, and supported host configurations are governed by Apple's `container` project.

Planned improvements are tracked in [ROADMAP.md](../ROADMAP.md).
