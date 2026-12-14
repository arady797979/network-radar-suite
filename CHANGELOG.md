# Changelog

Notable project changes are recorded here. This project follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and uses semantic
versioning.

## [Unreleased]

## [0.3.0] - 2026-12-14

### Added

- `radar-help` reference card and zsh completion for `radar`/`radar-help`.
- Graphical launcher hub (`radar hub`) with one desktop entry for the whole
  suite; per-tool desktop entries are replaced.
- Interface auto-detection: `MGMT_IF` defaults to the default-route interface
  and `MON_IF` to the first other wireless adapter.
- Linux Mint and Ubuntu system-mode support in `install.sh`.
- PyQt6 launcher dependency (`python3-pyqt6`) and a doctor check for it.

### Changed

- `radar` with no arguments opens the hub in a graphical session and the
  terminal menu otherwise; `radar menu` always uses the terminal menu.
- Terminal-menu layout is compact and aligned.
- Desktop entry now launches the hub without a terminal window.

## [0.1.0] - 2026-12-02

### Added

- Initial pre-release foundation for the Network Radar Suite.

[Unreleased]: https://example.test/network-radar-suite/compare/v0.3.0...HEAD
[0.3.0]: https://example.test/network-radar-suite/releases/tag/v0.3.0
[0.1.0]: https://example.test/network-radar-suite/releases/tag/v0.1.0
