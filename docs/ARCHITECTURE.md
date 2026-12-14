# Architecture

Network Radar Suite is a collection of terminal-oriented monitoring engines
with one graphical launcher hub and a terminal-menu fallback. Kali Linux,
Debian, Ubuntu, and Linux Mint are supported; other Linux distributions are
best effort.

## Components

- `bin/radar`: unified dispatcher, hub entry, and terminal command menu.
- `bin/radar-doctor`: read-only host and dependency diagnostics.
- `bin/radar-help`: reference card with detected interfaces.
- `completions/_radar`: zsh completion for `radar` and `radar-help`.
- `libexec/radar-suite/radar-hub`: PyQt6 launcher window; one desktop entry
  opens it and each tool runs in the configured terminal.
- `libexec/radar-suite/*-radar`: Bash or Python engines that collect,
  normalize, analyze, and report observations.
- `libexec/radar-suite/*-radar-app`: Zsh launchers for interactive use.
- `libexec/radar-suite/wifi-role`: shared managed/monitor interface control.
- `config/radar.conf.example`: portable operator settings.
- `packaging/`: Debian package groups and application-to-group mapping.
- `install.sh` and `uninstall.sh`: manifest-based user and system lifecycle.

## Capability groups

`common` provides the shared shell, Python, networking, JSON, privilege, and
notification tools. `device` adds ARP, DNS, registry, and host-intelligence
dependencies. `wifi` controls wireless interfaces and surveys. `capture`
acquires and decodes packets.

This separation keeps non-wireless applications usable without monitor-mode
hardware or capture packages.

## Data flow

Inputs are configuration, command-line options, local operating-system state,
network responses, and optional packet captures. Engines transform those
inputs into terminal summaries and structured reports. Generated reports,
captures, logs, and databases are runtime artifacts and are excluded from
version control.

## Trust boundaries

Network data, DNS answers, service banners, packet contents, and third-party
API responses are untrusted. Reports can contain sensitive identifiers and
traffic metadata. Privileged operations are limited to raw capture, interface
mode changes, and host-wide inspection where required; parsing and reporting
should run without elevation when practical.

## Current constraints

The engines predate the portable packaging layer, so compatibility command
names and legacy report-directory names remain part of the runtime. Portable
launchers, the unified dispatcher, configuration, and manifest-based installer
now provide the supported boundary around those engines. Radio integration is
still operator-managed: installation does not configure NetworkManager, udev,
services, interface modes, or hardware access.
