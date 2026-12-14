# Installation

Kali Linux, Debian, Ubuntu, and Linux Mint are supported. Other Linux
distributions can use the user runtime on a best-effort basis, but system
package installation is deliberately limited to apt-based Debian, Ubuntu,
Kali, and Linux Mint.

## User installation

```sh
./install.sh --user
```

The default prefix is `~/.local`; override it with `--prefix DIR`. The install
contains `bin/radar`, `bin/radar-doctor`, `bin/radar-help`, the complete
`lib/radar-suite` runtime, compatibility command links, one desktop entry for
the graphical launcher, and zsh completion for `radar`/`radar-help`. It does
not depend on the source checkout afterward.

The installer creates
`${XDG_CONFIG_HOME:-~/.config}/radar-suite/radar.conf` only when absent.
User configuration is never manifest-owned and uninstall never removes it,
including when the installer created it. Owned runtime paths are recorded in
`${XDG_STATE_HOME:-~/.local/state}/radar-suite/install-manifest`. A differing
file not listed there requires interactive confirmation or `--yes`; it is
never silently discarded. Before an approved replacement, the original is
copied under `${XDG_STATE_HOME:-~/.local/state}/radar-suite/backups` with its
path identity preserved. Re-running the same installation is safe.

The desktop entry is rendered during installation and uses the absolute
`PREFIX/bin/radar` path, so they also work with a custom absolute prefix.

Ensure `PREFIX/bin` is on `PATH`, then check the host without network access:

```sh
radar-doctor
radar-doctor --json
```

Configuration precedence is `RADAR_CONFIG`, the user configuration, then
`/etc/radar-suite/radar.conf`. Missing wireless hardware is a warning. Set
`MGMT_IF_REQUIRED=true` or `MON_IF_REQUIRED=true` when a configured interface
must be treated as required.

## Debian/Ubuntu packages

System mode reads `packaging/apps.conf` and the package-group manifests. It
uses `dpkg-query` to select only missing packages, then invokes `apt-get`
through the current root account or `sudo`.

```sh
./install.sh --system --app arp --app dns
./install.sh --system --wifi --capture
./install.sh --all --yes
```

With no selection option, all app groups are selected. `--minimal` selects
only common dependencies; `--app NAME` selects an application's package
groups, and `--wifi` or `--capture` adds those groups. These flags affect
system packages only: user mode always copies the complete runtime and every
command. The installer does not run `apt-get update`.

System mode creates `/etc/radar-suite/radar.conf` only if absent. It does not
configure NetworkManager or udev, enable services, change radio modes, or
switch radios. Radio system integration is not yet automated.

## Preview and removal

`--dry-run` prints planned work and performs no writes, package installs, or
package-index updates. Running `install.sh` without arguments prints help,
returns status 2, and writes nothing.

```sh
./install.sh --user --dry-run
./uninstall.sh --user --yes
./uninstall.sh --system --yes
```

The uninstaller removes only manifest-owned paths and safely prunes empty
installation directories. It never removes reports, pre-existing
configuration, or system packages.

## Running from source

`bin/radar` runs directly from the checkout. Raw sockets, monitor-mode changes,
and packet capture can require elevated privileges. Review `AUTHORIZED_USE.md`
before scanning or capturing traffic.
