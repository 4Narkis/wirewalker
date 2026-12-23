# Changelog

Version rule: 0.ROUND.FIX – a new round of features raises the middle number, fixes the last one. 1.0 after real-site proof.

## 0.7.0 – updates with one click (23.12.2026)
- **Built-in updater.** When a newer version is out, the window shows "⬆ Update" at the top: one click shows what is new, installs it and restarts the window. No password needed; favourites, scans and history are not touched. Terminal: `wirewalker update` (`--check` only looks).
- The window looks for updates when it opens (menu: "Look for updates at start" switches that off) and when you choose "Check for updates". This is the only time Wirewalker contacts the internet by itself: one small file from the GitHub releases, nothing about you is sent.
- Safe: installs only when the checksum matches, the version is really newer and the download contains nothing outside its folder. Refuses git folders (use `git pull`) and installs it didn't make (package manager).
- **README: "What runs as root"** – the six programs that ever get root rights, and why. A test fails if `sudo` is used anywhere outside `run_root`.
- For developers: where updates come from is one line (`SOURCE`) at the top of the new file `wirewalker-update` – GitHub releases, your own https server, or a folder. The release now also publishes `wirewalker-latest.json` (built by `tools/latest-json.py`). 154 tests.
- Versions before 0.7.0 have no updater: install this one once with the install line.

## 0.6.0 – internet, slow network, printers everywhere (22.12.2026)
- **New guide "The internet doesn't work"** (`wirewalker internet`, menu `i`): connection → address from the router → router answers → internet reachable → names (DNS). Stops where it breaks and says what to do and who has to fix it. Contacts only 9.9.9.9 / 1.1.1.1 (ping) and looks up example.com – changeable at the top of `wirewalker`.
- **New guide "The network is slow"** (`wirewalker slow`, menu `s`): cable speed / Wi-Fi signal, 20 pings to the router (loss, answer time), the same address used twice, several DHCP servers, broadcast storm (cable loop). Looks and counts only. The limits (what counts as slow) are settings at the top of `wirewalker`.
- **Find a printer now looks everywhere:** printers on a **USB cable** (set up or not yet) and the printers this computer already knows are shown too – a USB printer has no address, a network search can never see it. Found on site 22.12.: "printer is on but nothing found" – it hung on USB.
- For developers: guided checks send `begin ID` / `step ID STATE data…` (`st` in the engine), the window shows the texts `ID.title` / `ID.STATE` / `ID.STATE.todo` from `guides.json` – a new check step needs no window code. 130 tests.

## 0.5.1 – German everywhere (22.12.2026)
- **The whole window is in German now**, not only the start screen and guides: Devices, Printers, Fixed IP, Cable check, History, Tools, every button, hint and message at the bottom.
- **The terminal speaks German too:** menu, every message, the tables, `wirewalker help`, the installer. History shows "192.168.10.5/24 gesetzt" instead of "set 192.168.10.5/24".
- One language rule for window and terminal: `WIREWALKER_LANG=de` (or `en`), then the language picked in the window's menu, then the system language, else English.
- For developers: in `wirewalker` every text stands twice, side by side – `good "saved" "gespeichert"`. Data stays English: the lines of `--plain` and what undo files store. The test fails if a message has no German twin or the window has a fixed text.
- App launcher entry has a German description. 109 tests.

## 0.5.0 – Wirewalker walks you through it (17.12.2026)
- **Start screen "What do you want to do?"** with search (German and English words) and task tiles. Opens first; the tools are one click away under **All tools**.
- **Guides** that check step by step and explain in plain words what was found and what to do: Find a device, Connect to a device (joins the device's network if needed), Find a printer, Is my cable OK?, Undo my last change. **Copy for IT** on every guide.
- **German and English** (menu → Deutsch / English, or the system language). Texts live in `guides.json` – also the place to add a new language or change a text.
- Tests: guides.json checked (every text in both languages, every key used exists, every guide has its code), search in both languages, language saved; window test opens start and two guides.

## 0.4.0 – find printers (17.12.2026)
- **Printers** (window page, menu `p`, `wirewalker printers [NETWORK]`): finds printers that the printer dialog doesn't show – silent ones and ones in other networks. Knocks on 631/9100/515 (works through routers, unlike ARP/mDNS), then asks each IPP printer: model, name, location, colour, state, **toner/ink levels**, its own print address (hostname replaced by the IP).
- Own networks are searched by default; a typed network asks first ("customer network? ask first") and is remembered in a **recent** list (`~/.config/wirewalker/printer-networks`, max 8).
- **Add** a printer driverless (`lpadmin … -m everywhere`), with a name you can change. `wirewalker undo` removes it again. Copy line for adding by hand.
- New helper `wirewalker-printers` (Python, standard library only). New tools: `python3`, `lpadmin` (CUPS).
- Tests: fake IPP printer (`tests/fake-printer.py`), 83 tests.

## 0.3.0 – the window (05.12.2026)
- `wirewalker gui`: GTK4 + libadwaita window (Devices, Fixed IP, Cable check, History, Tools), undo bar, password asked by the window (no polkit agent needed).
- Listen shows devices live + Stop. Installer sets up tools and window in one go. Release downloads + one-line install.
- Fixes: scan exited 1 when devices were found; set reported success when NetworkManager refused the IP.

## 0.2.0 – tools, undo, checks (03.12.2026)
- All tools in one go per distro, tools page, undo for every IP change, device check (ping + ports), cable check (link, speed, switch name/port via LLDP/CDP), random MACs labelled, names column.
- Automatic test on Arch, Debian, Ubuntu, Fedora, openSUSE Tumbleweed and Leap 16.

## 0.1.x – first versions (01.–03.12.2026)
- Scan, listen, fixed IP, favourites (renamed from "netz"). Scan/listen on any network incl. bridges.
