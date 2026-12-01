# Wirewalker

**Walks the cable and tells you what is on it.** Find every device on a cable, find the ones with an unknown IP, and switch your laptop's fixed IP with one keypress.

Made by an electrician for site work: PLCs, KNX/IP interfaces, ASi gateways, building automation, cameras, anything with an Ethernet port. One small Bash script, a plain numbered menu, no cloud, no account.

```text
wirewalker – enx00e04c680123 (USB adapter, cable plugged in) · now: 192.168.10.199/24
  1  Scan: who is on this network? (IP + maker)
  2  Listen: find devices with an UNKNOWN IP (30 s)
  3  Set IP from favourites
  4  Set IP by hand
  5  Back to automatic (DHCP)
  6  Save an IP as favourite
  q  Quit
```

## What it does

| | |
|---|---|
| **Scan** | Every device in your current network with IP, MAC and maker (e.g. "Siemens AG"). Each scan is saved as a text file for your site documentation. |
| **Listen** | Finds devices with an **unknown or factory IP**, without being in their subnet. It listens 30 s for devices talking on the cable. Tip: power-cycle the device while it listens. |
| **Favourites** | Your usual site IPs with a name. `wirewalker set 2` or `wirewalker set siemens` and you're in. |
| **Safe** | Refuses an IP that another device already uses. Never touches Wi-Fi, so your internet keeps working. Never sets a gateway. Never touches bridges. |

## Install

```text
git clone https://github.com/4Narkis/wirewalker.git
cd wirewalker
./install.sh
```

Then type `wirewalker`, or search **Wirewalker** in your app launcher. On first use it offers to install `arp-scan` and `tcpdump` (pacman, apt, dnf or zypper).

Remove: `./install.sh --uninstall` (your favourites and scans stay).

## Commands

| Command | Does |
|---|---|
| `wirewalker` | menu |
| `wirewalker scan` | who is on this network |
| `wirewalker listen` | find devices with an unknown IP |
| `wirewalker set 192.168.10.199/24` | fixed IP (no `/` → `/24`, and it tells you) |
| `wirewalker set 2` · `wirewalker set siemens` | favourite by number or name |
| `wirewalker dhcp` | back to automatic |
| `wirewalker fav` · `wirewalker fav add` | list · add favourites |

## How it works

- **NetworkManager** (most laptops): uses one profile, "Direct cable", without a gateway. Address conflict detection is on, so a taken IP is refused.
- **No NetworkManager on that port**: sets a temporary address with `ip`, gone after unplugging or a reboot.
- Scan = `arp-scan`, listen = `tcpdump` (ARP only), maker names from arp-scan's list. Both need `sudo`.
- Favourites: `~/.config/wirewalker/favourites`, one line per entry: `192.168.10.199/24  Site A, ASi gateway`.
- Scans: `~/.local/state/wirewalker/`.

Requirements: Linux, Bash, `iproute2`. Optional: NetworkManager.

## Kurz auf Deutsch

Für die Baustelle: Geräte am Kabel finden (auch mit unbekannter IP), feste IP mit einem Tastendruck setzen, Favoriten pro Anlage. `./install.sh`, dann `wirewalker`.

## Support

wirewalker is free. If it saved you time on site, you can [buy me a coffee](https://buymeacoffee.com/laimless4e). ☕

Bugs and ideas: open an issue.

## Licence

MIT – see [LICENSE](LICENSE).
