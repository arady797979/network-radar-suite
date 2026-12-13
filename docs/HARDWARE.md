# Hardware

## Baseline

The device, DNS, and process-monitoring tools use standard Linux networking
and do not require a wireless adapter. Packet capture benefits from adequate
storage and memory; capture volume depends on traffic rate and duration.

## Wireless adapters

Wi-Fi monitoring requires a Linux-supported adapter and driver that expose
monitor mode. Features such as channel switching and frame injection are
driver- and chipset-dependent; injection is not required for passive
observation.

A two-adapter setup is recommended:

- `MGMT_IF`: managed mode for ordinary connectivity and active scans.
- `MON_IF`: monitor mode for wireless observation and capture.

When these are left unset, the launchers auto-detect them: the default-route
interface becomes `MGMT_IF`, and the first other wireless adapter becomes
`MON_IF`. Set both explicitly when the host has multiple adapters and the
automatic choice is wrong.

Using one adapter for both roles can interrupt connectivity. USB adapters may
also be limited by port power, bus bandwidth, radio interference, or virtual
machine USB passthrough.

## Verify before use

```sh
ip link
iw dev
rfkill list
iw list
```

In `iw list`, inspect the supported interface modes for `monitor`. Confirm the
adapter identity after reboots or reconnects; interface names are not
guaranteed to remain constant.

## Virtual machines and containers

Wireless monitor mode normally requires direct access to a compatible USB or
PCI device. Containers need explicit network-device access and capabilities.
Availability depends on the host, hypervisor, driver, and security policy.
