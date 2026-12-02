# Troubleshooting

Kali Linux and Debian are supported. On other Linux distributions, package
names, paths, privilege handling, and wireless behavior are best effort.

## A command is missing

Find the application in `packaging/apps.conf`, then install its `common` group
and feature groups from `packaging/packages-*.txt`. Verify with
`command -v COMMAND`. Use distribution packages rather than unreviewed
download-and-execute commands.

## An interface is not found

Run `ip link` and `iw dev`, then update `MGMT_IF` and `MON_IF` in the local
configuration. USB reconnects and driver reloads can change interface names.

## Monitor mode fails

Check `rfkill list`, unblock the radio if authorized, and confirm `monitor`
appears in `iw list`. Stop services that own the monitor adapter only when
doing so is acceptable for the host. A driver may advertise monitor mode yet
still have capture or channel-switching limitations.

## Capture is empty or permission is denied

Confirm the selected interface is up, carries the expected traffic, and is in
the intended mode. Raw sockets and capture commonly require root or configured
capture capabilities. Do not make interpreters or the complete suite setuid.

## DNS checks time out

Local firewalls, captive portals, VPNs, and network policy may block direct
DNS or HTTPS requests. A timeout does not by itself prove tampering. Compare
results through an authorized known-good network and preserve the original
diagnostic context.

## Reports cannot be written

If `RADAR_REPORT_ROOT` is set, ensure it exists on a filesystem with sufficient
free space and is writable by the runtime user. Reports and captures may
contain sensitive data; use restrictive permissions and avoid world-readable
shared directories.

## Desktop notifications do not appear

Notifications require `notify-send` from `libnotify-bin` and an active desktop
session. The monitoring result remains valid when notifications are
unavailable; inspect terminal output and report files.
