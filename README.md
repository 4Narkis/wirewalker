# Wirewalker

[![test](https://github.com/4Narkis/wirewalker/actions/workflows/test.yml/badge.svg)](https://github.com/4Narkis/wirewalker/actions/workflows/test.yml)

**Walks the cable and tells you what is on it.** Find every device on a cable, find the ones with an unknown IP, switch your laptop's fixed IP with one keypress, check the cable and the device – and undo any change.

Made by an electrician for site work: PLCs, KNX/IP interfaces, ASi gateways, building automation, cameras, anything with an Ethernet port. A window that looks like the rest of your desktop, and the same functions as a plain numbered menu in the terminal. No cloud, no account.

**Wirewalker walks you through it.** Open it, type or click what you want to do – "find a printer", "is my cable OK?", "connect to a device" – and it checks step by step, says in plain words what it found, and what you can do next. In English and German (Deutsch). Wireshark shows you everything; Wirewalker answers your question.

![Start screen: What do you want to do? – search and tasks](docs/start.png)

![A guide: Is my cable OK? – each step checked, with the switch name and port](docs/guide-cable.png)

For people who know what they want, **All tools** on the left has every function directly:

![Wirewalker window: devices on the cable and a device check](docs/window.png)

It follows your system's light or dark style.

![Printers page: printers found in another network, with toner levels and Add](docs/window-printers.png)

<details><summary>Terminal menu (<code>wirewalker</code>)</summary>

```text
wirewalker 0.7.0
  · enx00e04c680123 (USB adapter, cable plugged in) · now: 192.168.10.199/24
 FIND
  1  Scan: who is on this network? (IP + maker + name)
  2  Listen: find devices with an UNKNOWN IP (30 s)
  p  Printers: find printers, also silent ones and in other networks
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

</details>

## Guides (start screen)

| Guide | What it does for you |
|---|---|
| **Find a device** | Picks the right connection, scans, and if nothing answers listens for devices with an unknown address. Click a device to connect. |
| **Connect to a device** | Same network? If not, gives your computer an address next to the device (undo-able). Checks it answers and opens its web page. |
| **Find a printer** | Looks everywhere: on a USB cable, already set up on this computer, your network or another one (asks first). Shows model, place, toner – Add with one click. |
| **The internet doesn't work** | Walks outwards step by step – connection, address, router, internet, names – and says where it breaks and who has to fix it (you, the router, the provider). |
| **The network is slow** | The usual causes, one by one: connection quality, lost pings, the same address twice, two DHCP servers, broadcast storm (cable loop). Looks only, changes nothing. |
| **Is my cable OK?** | Link, speed (explains 10/100 Mbit), switch name and port. |
| **Undo my last change** | Shows the last change and puts it back. |

Every guide has **Copy for IT**: the result as text, ready for an e-mail or chat. Search understands German and English words ("drucker", "kabel langsam", "SPS"). Language: menu → Deutsch / English. The window and the terminal follow the same choice; for the terminal alone: `WIREWALKER_LANG=de wirewalker`.

## What it does

| | |
|---|---|
| **Scan** | Every device in your current network with IP, MAC, maker (e.g. "Siemens AG") and name. Each scan is saved as a text file for your site documentation. |
| **Listen** | Finds devices with an **unknown or factory IP**, without being in their subnet. Each device shows up the moment it talks; stop whenever you have what you need (max. 30 s). Tip: power-cycle the device while it listens. |
| **Favourites** | Your usual site IPs with a name. `wirewalker set 2` or `wirewalker set siemens` and you're in. |
| **Device check** | Ping, then 11 common ports (web, SSH, Siemens S7, Modbus TCP, OPC UA, MQTT, EtherNet/IP …), gently. Shows the web page link. |
| **Cable check** | Link yes/no, speed, duplex (with hints like "10 Mbit/s = often a damaged cable"). Then waits for a managed switch to say its **name and port number** (LLDP/CDP). |
| **Undo** | Every IP change saves the old state first. `wirewalker undo` puts it back – step by step, as far back as you like. |
| **Printers** | Finds printers the printer dialog doesn't show – silent ones and ones in **other networks** (other floor, other office). Shows model, location, state and **toner/ink levels**, and adds a printer with one click (driverless, undo removes it). A network you type is asked about first and remembered under "Recent". |
| **Join its subnet** | Found a device in another subnet? One click gives your computer a free IP next to it (device .10 → you .199). |
| **Safe** | Refuses an IP that another device already uses. Never touches Wi-Fi, so your internet keeps working. Never sets a gateway. Never touches bridges. |

## Install

**One line** (downloads the newest version, installs it, then installs the tools and the window in one go – asks once for your password):

```text
cd /tmp && curl -fsSL https://github.com/4Narkis/wirewalker/releases/latest/download/wirewalker.tar.gz | tar xz && ./wirewalker/install.sh
```

**Or download:** [wirewalker.tar.gz](https://github.com/4Narkis/wirewalker/releases/latest/download/wirewalker.tar.gz) (all versions: [Releases](https://github.com/4Narkis/wirewalker/releases)), unpack it, run `./install.sh`.

**Or with git:**

```text
git clone https://github.com/4Narkis/wirewalker.git
cd wirewalker
./install.sh
```

Then search **Wirewalker** in your app launcher (opens the window), or type `wirewalker` in a terminal (menu). The window needs Python with GTK4 and libadwaita 1.5 or newer – the installer puts them on for you.

Remove: `./install.sh --uninstall` (your favourites, scans and undo history stay).

## Updates

When a newer version is out, the window shows **⬆ Update** at the top. One click shows what is new and installs it – no password needed, your favourites, scans and history are not touched, the window restarts by itself. In the terminal: `wirewalker update` (`wirewalker update --check` only looks).

- The window looks once when it opens. Switch that off in the menu ("Look for updates at start"); "Check for updates" in the menu always works.
- That look is the **only** time Wirewalker contacts the internet by itself. It fetches one small file from this project's GitHub releases and sends nothing about you.
- The download is only installed if its checksum matches and it is really newer. This protects against a broken or swapped download – not against somebody taking over the GitHub account.
- Installed with git (`git clone`)? Then update with `git pull`; the updater leaves git folders alone.
- Your own update source (a server or a folder on a share, no internet needed): one line at the top of `wirewalker-update`.

## What runs as root

Wirewalker asks for your password only for the jobs below. In the code every one of them goes through **one** function, `run_root` in the file `wirewalker` – check it yourself: `grep -n run_root wirewalker`. A test fails if `sudo` ever shows up anywhere else.

| Runs as root | Why | When |
|---|---|---|
| your package manager (`pacman`, `apt-get`, `dnf`, `zypper`) | install the missing programs | only `wirewalker setup`, after you said yes |
| `ip addr add` / `ip addr flush` | set or remove a temporary address on the free cable port | Fixed IP, Join, Undo – when NetworkManager doesn't manage the port |
| `arp-scan` | ask every address "who is there?" | Scan, "same address twice" |
| `tcpdump` | read what arrives on the cable (ARP, the switch's name, packets to everybody) | Listen, Cable check, "network is slow" |
| `nmap` | ask "who hands out addresses?" (one DHCP question) | "network is slow" |
| `lpadmin` | add or remove a printer | Add printer, Undo |

Everything else runs as you: the window, the printer search, the internet check, the device check, the updater. The window never starts anything as root itself – it only hands your password to `sudo` when `sudo` asks.

## Works on

Every pull request is tested automatically in clean containers: **Arch, Debian, Ubuntu, Fedora, openSUSE Tumbleweed, openSUSE Leap 16** – install all tools and the window's packages, check every one is found, run the tests. On Ubuntu the window is also opened on a virtual screen and every page is checked.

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
| `python3` | printer search | python · python3 · python3 · python3 |
| `lpadmin` | add a found printer (CUPS) | cups · cups-client · cups · cups-client |
| window | `wirewalker gui` | python-gobject gtk4 libadwaita · python3-gi gir1.2-gtk-4.0 gir1.2-adw-1 · python3-gobject gtk4 libadwaita · python3-gobject typelib-1_0-Gtk-4_0 typelib-1_0-Adw-1 |

`wirewalker tools` shows the same list with ✓/✗ for your computer. `wirewalker setup` installs the missing ones.

## Commands

| Command | Does |
|---|---|
| `wirewalker gui` | the window (`--scan` scans right away) |
| `wirewalker` | menu |
| `wirewalker scan` | who is on this network |
| `wirewalker listen` | find devices with an unknown IP |
| `wirewalker set 192.168.10.199/24` | fixed IP (no `/` → `/24`, and it tells you) |
| `wirewalker set 2` · `wirewalker set siemens` | favourite by number or name |
| `wirewalker dhcp` | back to automatic |
| `wirewalker check 192.168.0.10` | device check |
| `wirewalker cable` | cable check |
| `wirewalker printers [192.168.1.0/24]` | find printers (your networks + the one you type) |
| `wirewalker printer-add ADDRESS NAME` | add a found printer (undo removes it) |
| `wirewalker join 192.168.0.10` | free IP next to that device (.199) |
| `wirewalker undo` · `wirewalker history` | undo the last change · list of changes |
| `wirewalker fav` · `wirewalker fav add` | list · add favourites |
| `wirewalker tools` · `wirewalker setup [--gui]` | list tools · install missing ones (and the window's) |
| `wirewalker internet` · `wirewalker slow` | internet doesn't work · network is slow: step-by-step checks |
| `wirewalker update` · `wirewalker update --check` | install the newest version · only look |

For scripts: `--plain` gives tab-separated data and never asks, `--port NAME`, `--yes`. The window uses exactly this.

## How it works

- **Printers**: knocks on the printer ports 631 (IPP), 9100 and 515 of every address – unlike the printer dialog (mDNS) this also works through routers. Then asks each IPP printer about itself and uses **its own** print address. Adding uses CUPS driverless printing (`lpadmin … -m everywhere`); printers that only have port 9100 need the maker's driver.

- **NetworkManager** (most laptops): uses one profile, "Direct cable", without a gateway. Address conflict detection is on, so a taken IP is refused.
- **No NetworkManager on that port**: sets a temporary address with `ip`, gone after unplugging or a reboot.
- **Undo**: before each change the port's state is written to `~/.local/state/wirewalker/undo/`. Undo restores it and marks the file `.done` – nothing is deleted.
- Favourites: `~/.config/wirewalker/favourites`, one line per entry: `192.168.10.199/24  Site A, ASi gateway`.
- Scans: `~/.local/state/wirewalker/`.
- Scan, listen and the switch finder need `sudo` (they read the network card directly).
- **Password in the window**: sudo asks the window (`sudo -A`). The window keeps the password in memory while it is open, forgets it after 10 minutes without use or when you close it (menu: "Forget password"). It is never written to disk. No polkit agent needed.
- The window is only a face: every job runs through the same `wirewalker` script, so window and terminal always do the same.

Requirements: Linux, Bash. Everything else: `wirewalker setup` (and `wirewalker setup --gui` for the window).

## Kurz auf Deutsch

Für die Baustelle: Geräte am Kabel finden (auch mit unbekannter IP), feste IP mit einem Tastendruck setzen, Favoriten pro Anlage, Gerät und Kabel prüfen (welcher Switch-Port?), jede Änderung rückgängig machen. Mit Fenster (hell/dunkel wie dein System) oder Terminal-Menü. `./install.sh`, dann **Wirewalker** im App-Starter. Fenster und Terminal sprechen Deutsch, wenn dein System auf Deutsch steht (oder: Menü → Deutsch).

## Support

wirewalker is free. If it saved you time on site, you can [buy me a coffee](https://buymeacoffee.com/laimless4e). ☕

Bugs and ideas: open an issue.

## Licence

MIT – see [LICENSE](LICENSE).
