# Network Radar Suite

Network Radar Suite brings terminal-based network visibility and defensive
monitoring tools behind one `radar` command, while retaining compatibility
entry points for the individual tools.

> **Status:** pre-release (`0.1.0`). Portable installation, local tests, and a
> GitHub Actions workflow are present. The workflow has not yet been observed
> on a hosted GitHub repository, so this page does not claim that CI is green.

## Features

| Command | Purpose | Hardware or privilege notes |
| --- | --- | --- |
| `radar arp` | ARP discovery and spoof monitoring | Standard interface; some operations may need elevated privileges |
| `radar device` | IP and MAC intelligence | Standard network access |
| `radar dns` | DNS integrity scanning | Standard network access |
| `radar mgmt` | 802.11 management-frame monitoring | Monitor-mode Wi-Fi adapter and capture privileges |
| `radar miner` | Crypto-mining malware scanning | No wireless hardware required |
| `radar tcpdump` | Packet capture and threat hunting | Capture-capable interface and privileges |
| `radar wifi` | Wi-Fi access-point and client scanning | Linux-supported Wi-Fi adapter; monitor mode for passive observation |
| `radar` / `radar hub` | Graphical launcher for the whole suite | Desktop session; PyQt6 for the hub |
| `radar menu` | Interactive terminal launcher | Any terminal |
| `radar-help` | Reference card for commands, tools, and interfaces | Any terminal |
| `radar status` | Show managed/monitor interface role status | No radio changes are made |
| `radar doctor` | Run read-only host diagnostics | No network contact |

Running `radar` without a command opens the graphical hub when a desktop
session is available, and the terminal menu otherwise. `radar menu` always
opens the terminal menu; each tool also runs directly. `radar-help` prints a
reference card with detected interfaces. Use `radar help` and
`radar version` for command help and the installed version.

Zsh completion is installed to `PREFIX/share/zsh/site-functions/_radar`.
Enable it once in `~/.zshrc` before `compinit`:

```sh
fpath=("$HOME/.local/share/zsh/site-functions" $fpath)
```

## Install quickstart

Clone the repository and inspect it before installation. No remote
download-and-execute installer is provided.

```sh
git clone https://github.com/arady797979/network-radar-suite.git
cd network-radar-suite
./install.sh --user
export PATH="$HOME/.local/bin:$PATH"
radar-doctor
radar help
```

User mode installs the complete runtime under `~/.local` by default, creates
a single desktop entry for the launcher, and preserves any existing
configuration. Use `--prefix /absolute/path` for another location. On apt-based
Debian, Ubuntu, Kali, or Linux Mint, system mode
can install selected packaged dependencies:

```sh
./install.sh --system --app arp --app dns
./install.sh --system --wifi --capture
```

The hub needs PyQt6 (`python3-pyqt6`); without it `radar` falls back to the
terminal menu. Package selectors affect system dependencies only; user mode
always installs all commands. The installer does not configure NetworkManager, udev, services,
or radio modes. See [Installation](docs/INSTALL.md) for dry runs, backups,
selection options, and system-mode details.

## Platforms and hardware

Kali Linux, Debian, Ubuntu, and Linux Mint are supported. The user runtime may
work on other Linux distributions on a best-effort basis; system package
installation is limited to apt-based Debian, Ubuntu, Kali, and Linux Mint.
The graphical hub requires PyQt6 and falls back to the terminal menu when it
is unavailable.

ARP, device, DNS, and miner workflows do not require wireless hardware.
Management-frame monitoring and passive Wi-Fi capture require a compatible
Linux driver and monitor-mode adapter. A separate managed-mode adapter is
recommended to preserve connectivity. Containers and virtual machines need
explicit device access and may not expose monitor mode. See
[Hardware](docs/HARDWARE.md).

## Configuration

The default user configuration is
`${XDG_CONFIG_HOME:-$HOME/.config}/radar-suite/radar.conf`. Resolution order is:

1. the file named by `RADAR_CONFIG`;
2. the user configuration;
3. `/etc/radar-suite/radar.conf`;
4. built-in defaults.

Key settings are `MGMT_IF`, `MON_IF`, `TERMINAL`, and `RADAR_REPORT_ROOT`.
When `MGMT_IF` is unset or empty, the launcher uses the interface of the
default route; `MON_IF` then resolves to the first other wireless adapter.
Set them explicitly on hosts with several adapters or unusual routing.
Interface names are host-specific. The doctor also recognizes
`MGMT_IF_REQUIRED=true` and `MON_IF_REQUIRED=true` when missing configured
interfaces must be failures rather than warnings. Start from
[`config/radar.conf.example`](config/radar.conf.example).

## Safety

Use the suite only on systems, radios, networks, and traffic you own or have
explicit permission to assess. Capture and active discovery can expose
sensitive data, trigger controls, or disrupt connectivity. Reports and packet
captures may contain identifiers, traffic metadata, or credentials; protect
and retain them accordingly. Read [Authorized Use](AUTHORIZED_USE.md) and the
[Security Policy](SECURITY.md) before operation.

## Diagnostics

`radar-doctor` performs read-only local checks and never contacts the network.
Missing optional hardware is reported as a warning unless configured as
required.

```sh
radar-doctor
radar-doctor --json
```

For common interface, capture, DNS, report, and notification problems, see
[Troubleshooting](docs/TROUBLESHOOTING.md).

## Uninstall

Preview removal, then remove only manifest-owned installation paths:

```sh
./uninstall.sh --user --dry-run
./uninstall.sh --user --yes
```

Use `--system` or `--all` for the corresponding installation mode. The
uninstaller preserves user configuration, reports, backups, and system
packages.

## Development and tests

The hardware-free test entry point checks Bash and Zsh syntax, compiles Python
in memory without generating bytecode caches, exercises dispatch and
installation, validates doctor JSON and desktop templates, checks package
manifests, and scans repository hygiene:

```sh
tests/run.sh
```

Local prerequisites are Bash, Zsh, and Python 3. `desktop-file-validate` is
used when available. CI additionally runs ShellCheck. Developers may
optionally run a locally installed `gitleaks detect --no-git` as an extra
secret scan; CI relies on the repository hygiene test rather than an unpinned
gitleaks action.

Architecture and provenance notes are in
[Architecture](docs/ARCHITECTURE.md) and
[Imported-source baseline](tests/baseline/README.md).

## Contributing

Focused, portable changes are welcome. Read [Contributing](CONTRIBUTING.md),
run `tests/run.sh`, sanitize all diagnostics and fixtures, and describe
validation plus security and compatibility implications in the pull request.
Use the issue forms for reproducible bugs and scoped feature proposals.

## License

Released under the [MIT License](LICENSE).
