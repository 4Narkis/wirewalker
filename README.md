# Wirewalker

[![test](https://github.com/4Narkis/wirewalker/actions/workflows/test.yml/badge.svg)](https://github.com/4Narkis/wirewalker/actions/workflows/test.yml)

**Walks the cable and tells you what is on it.** Find every device on a cable, find the ones with an unknown IP, switch your laptop's fixed IP with one keypress, check the cable and the device – and undo any change.

Made by an electrician for site work: PLCs, KNX/IP interfaces, ASi gateways, building automation, cameras, anything with an Ethernet port. One small Bash script, a plain numbered menu, no cloud, no account.

```text
wirewalker 0.2.0
  · enx00e04c680123 (USB adapter, cable plugged in) · now: 192.168.10.199/24
 FIND
  1  Scan: who is on this network? (IP + maker + name)
  2  Listen: find devices with an UNKNOWN IP (30 s)
 CONNECT
  3  Set IP from favourites
  4  Set IP by hand
  5  Back to automatic (DHCP)
  6  Save an IP as favourite
 CHECK
  7  Device check: alive? open ports? web page?
  8  Cable check: link, speed, which switch port?
 MORE
  u  Undo last change
  t  Tools: what wirewalker uses, what is installed
  q  Quit
```

## What it does

| | |
|---|---|
| **Scan** | Every device in your current network with IP, MAC, maker (e.g. "Siemens AG") and name. Each scan is saved as a text file for your site documentation. |
| **Listen** | Finds devices with an **unknown or factory IP**, without being in their subnet. It listens 30 s for devices talking on the cable. Tip: power-cycle the device while it listens. |
| **Favourites** | Your usual site IPs with a name. `wirewalker set 2` or `wirewalker set siemens` and you're in. |
| **Device check** | Ping, then 11 common ports (web, SSH, Siemens S7, Modbus TCP, OPC UA, MQTT, EtherNet/IP …), gently. Shows the web page link. |
| **Cable check** | Link yes/no, speed, duplex (with hints like "10 Mbit/s = often a damaged cable"). Then waits for a managed switch to say its **name and port number** (LLDP/CDP). |
| **Undo** | Every IP change saves the old state first. `wirewalker undo` puts it back – step by step, as far back as you like. |
| **Safe** | Refuses an IP that another device already uses. Never touches Wi-Fi, so your internet keeps working. Never sets a gateway. Never touches bridges. |

## Install

```text
git clone https://github.com/4Narkis/wirewalker.git
cd wirewalker
./install.sh
```

Then type `wirewalker`, or search **Wirewalker** in your app launcher. On first start it offers to install **all** the tools it needs in one go.

Remove: `./install.sh --uninstall` (your favourites, scans and undo history stay).

## Works on

Every pull request is tested automatically in clean containers: **Arch, Debian, Ubuntu, Fedora, openSUSE Tumbleweed** – install all tools, check every tool is found, run the tests.

| System | Note |
|---|---|
| openSUSE Leap 16 | No `nmap` package → the port part of the device check doesn't work, everything else does. |
| Bazzite / Fedora Atomic (immutable) | No normal installs. wirewalker shows the `rpm-ostree install …` line (needs a reboot) instead of breaking anything. |
| Others (Alpine, Void, NixOS, Gentoo …) | `wirewalker tools` lists what to install by hand. |

## Tools it uses

| Program | For | Package (Arch · Debian/Ubuntu · Fedora · openSUSE) |
|---|---|---|
| `ip` | network settings | iproute2 · iproute2 · iproute · iproute2 |
| `ping` | device check | iputils · iputils-ping · iputils · iputils |
| `arp-scan` | scan, maker names | arp-scan (all) |
| `tcpdump` | listen, which switch port | tcpdump (all) |
| `nmap` | device check: open ports | nmap (all) |
| `ethtool` | cable check: link and speed | ethtool (all) |
| `avahi-resolve` | device names in the scan | avahi · avahi-utils · avahi-tools · avahi-utils |

`wirewalker tools` shows the same list with ✓/✗ for your computer. `wirewalker setup` installs the missing ones.

## Commands

| Command | Does |
|---|---|
| `wirewalker` | menu |
| `wirewalker scan` | who is on this network |
| `wirewalker listen` | find devices with an unknown IP |
| `wirewalker set 192.168.10.199/24` | fixed IP (no `/` → `/24`, and it tells you) |
| `wirewalker set 2` · `wirewalker set siemens` | favourite by number or name |
| `wirewalker dhcp` | back to automatic |
| `wirewalker check 192.168.0.10` | device check |
| `wirewalker cable` | cable check |
| `wirewalker undo` | undo the last change |
| `wirewalker fav` · `wirewalker fav add` | list · add favourites |
| `wirewalker tools` · `wirewalker setup` | list tools · install missing ones |

## How it works

- **NetworkManager** (most laptops): uses one profile, "Direct cable", without a gateway. Address conflict detection is on, so a taken IP is refused.
- **No NetworkManager on that port**: sets a temporary address with `ip`, gone after unplugging or a reboot.
- **Undo**: before each change the port's state is written to `~/.local/state/wirewalker/undo/`. Undo restores it and marks the file `.done` – nothing is deleted.
- Favourites: `~/.config/wirewalker/favourites`, one line per entry: `192.168.10.199/24  Site A, ASi gateway`.
- Scans: `~/.local/state/wirewalker/`.
- Scan, listen and the switch finder need `sudo` (they read the network card directly).

Requirements: Linux, Bash. Everything else: `wirewalker setup`.

## Kurz auf Deutsch

Für die Baustelle: Geräte am Kabel finden (auch mit unbekannter IP), feste IP mit einem Tastendruck setzen, Favoriten pro Anlage, Gerät und Kabel prüfen (welcher Switch-Port?), jede Änderung rückgängig machen. `./install.sh`, dann `wirewalker`.

## Support

wirewalker is free. If it saved you time on site, you can [buy me a coffee](https://buymeacoffee.com/laimless4e). ☕

Bugs and ideas: open an issue.

## Licence

MIT – see [LICENSE](LICENSE).
