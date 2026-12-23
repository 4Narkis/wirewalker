# AGENTS.md – rules for anyone (person or AI) changing Wirewalker

Read this first, then `README.md`. This file wins over general habits.

## What is where
| File | Job |
|---|---|
| `wirewalker` | **The engine** (Bash). Every job lives here. `--plain` = tab-separated data on stdout, messages on stderr, never asks. Its texts stand in it, English + German side by side. |
| `wirewalker-gui` | The window (Python, GTK4 + libadwaita ≥ 1.5). Only a face: runs `wirewalker --plain …`. Never does network work itself. |
| `guides.json` | Every text of the window's start screen and guides, English + German, and the guide tiles (id, icon, keywords). Installed to `~/.local/share/wirewalker/`. A new guide = a tile here + a `guide_<id>(run)` function in `wirewalker-gui`. |
| `wirewalker-printers` | Printer search (Python, standard library only). Called by the engine (`wirewalker printers`). |
| `wirewalker-update` | The updater (Python, standard library only). Called by the engine (`wirewalker update`). **Where updates come from: `SOURCE` at its top.** |
| `tools/latest-json.py` | Developer tool: writes `wirewalker-latest.json` for a release (the updater reads it). Used by the release workflow. |
| `install.sh` | Copies the four programs to `~/.local/bin` + app launcher entry, then `wirewalker setup --gui`. |
| `tests/run.sh` | All tests, one command (`sudo bash tests/run.sh`). `tests/gui-smoke.sh` opens every window page on a virtual screen. `tests/fake-printer.py` pretends to be printers. |
| `.github/workflows/test.yml` | Runs on every pull request: shellcheck, pyflakes, tests, window test, 6 distros in clean containers. |
| `.github/workflows/release.yml` | A tag `vX.Y.Z` (must match `VERSION` in `wirewalker`) builds the downloads on the Releases page. |
| `CHANGELOG.md` | One entry per version. |

## Rules
- **Every change can be undone.** IP changes and added printers write an undo file first (`~/.local/state/wirewalker/undo/`). Nothing is deleted: undone files become `.done`.
- **Never touch** Wi-Fi, bridges, cables inside a bridge, or the default route. Internet must keep working.
- **Ask before scanning a network the user typed** (could be a customer network). Own networks are fine.
- **No customer data in the repo** (favourites, scans, site names).
- Texts: short, plain words (the author has dyslexia). Messages start with ✓ or ✗ and say what to do next.
- **Every text in English and German** (the test checks both):
  - Window: only via `T("key")` – or `N("key", count)` for "1 device / 3 devices" (`key.one`, `key.many`) – with the key in `guides.json`. No fixed text in `wirewalker-gui`.
  - Engine and installer: both texts side by side – `good "saved" "gespeichert"`, same for `problem`, `tell`, `msg`, `yes`; inside `printf` or `read -p` use `$(L "English" "Deutsch")`. A new command also goes into the German help (`show_help`).
  - **Data stays English:** the data lines of `--plain` (the window reads them, e.g. `Half`, `Told by`, `wants this IP`) and what undo files store (`action=set …`). They are translated only when shown (`action_text`, `neighbour_label`).
  - German in a padded table column: no ä ö ü ß (bash pads by bytes, the column would shift).
- **Guided checks** (internet, slow): the engine reports each result with `st guide.step STATE "English" "Deutsch" data…` (`STATE` = ok / bad / warn / info, optionally with a variant: `warn-late`) and `st_begin guide.step` before slow steps. The window shows `guide.step.title`, `guide.step.STATE` and – if there is something to do – `guide.step.STATE.todo` from `guides.json` (`{a} {b} {c}` = the data). A new step needs no window code; the test checks that every result has its texts. Limits ("from when is it slow") are settings at the top of `wirewalker`, never numbers in the code.
- These checks only look and count. They contact nothing outside except the servers named in the settings (`INTERNET_IPS`, `DNS_NAME`).
- Language rule, the same in window and engine: `WIREWALKER_LANG` → language saved by the window (`~/.config/wirewalker/settings`) → system language → English.
- A guide never assumes: if there is a choice (which connection, which network), it asks. Every step ends with ✓ / ✗ / ! / i, and a ✗ always comes with "What you can do".
- Standard library only in Python. **No downloads at runtime – one exception: the updater.** It contacts only `SOURCE` (https or a folder), only when the window opens (can be switched off) or when the user asks, and sends nothing. Nothing else may contact the internet by itself.
- **Root only through `run_root` / `root_ready`** in `wirewalker` (the test checks it). A new program started as root also goes into the README table "What runs as root" (the test compares the list).
- A new file that must be installed goes into `install.sh` (install + uninstall), the `cp` line of `release.yml` and the updater test.
- New program needed → add it to `TOOLS` in `wirewalker` with the package name per distro; the distro test checks it.
- One feature per pull request. Version bump in `wirewalker` (`VERSION=`) + `CHANGELOG.md`.

## Decision log
| Date | Decision | Why |
|---|---|---|
| 03.12.2026 | `main` only via pull request with 7 green checks (GitHub ruleset "protect main") | Nothing untested reaches users |
| 03.12.2026 | No lldpd / mtr; tcpdump reads LLDP/CDP | No background service to start and undo |
| 03.12.2026 | No automatic 60 s IP revert | Only the free cable port changes – you can't lock yourself out; a timer would bite while working |
| 05.12.2026 | Window = GTK4 + libadwaita, system look only, no custom colours/effects | "Modern, but not AI-looking" |
| 05.12.2026 | Window asks for the sudo password itself (`sudo -A`), keeps it in memory ≤ 10 min | Omarchy runs no polkit agent → pkexec doesn't work |
| 05.12.2026 | No AI attribution lines in commits or pull requests | Author's wish |
| 17.12.2026 | Printer search via port knocking (631/9100/515) + IPP questions, not mDNS only | Office: printer in 192.168.1.0/24, laptop in 192.168.2.0/24 → invisible to the printer dialog |
| 17.12.2026 | Add button in the window + copy line; only typed networks are remembered (recent) | Author's answers 17.12. |
| 17.12.2026 | Wirewalker = a guide: start screen "What do you want to do?" + search + step-by-step guides, tools under "All tools" | "Walks you through it" – usable by any office person, not only experts; Wireshark stays for deep analysis |
| 17.12.2026 | German + English first, more languages later; start screen opens first | Author's answers 17.12. |
| 22.12.2026 | Engine texts stand next to each other in the script (`good "English" "Deutsch"`), not in a separate file | The engine must work alone (one file, before anything is installed); both texts in one place can't drift apart. A third language will need a text file – decide then |
| 22.12.2026 | "It should search anything and everything, that's why it's Wirewalker" – the printer search also shows USB printers and the ones already set up | Author, after a search on site found nothing: the printer hung on a USB cable |
| 22.12.2026 | USB printers are found and explained, but not added by Wirewalker | They usually need the maker's driver – picking drivers is the printer settings' job |
| 23.12.2026 | Updater like ASi Studio: looks at start and on request, one click installs; source in one line | Author's wish. Most users will never run the install line again |
| 23.12.2026 | README table "What runs as root" + a test that keeps it true | Anyone can check in a minute what gets root rights – the answer to "can I trust a tool that asks for sudo?" |
| 22.12.2026 | `--plain` data and undo files stay English, translated only when shown | The window and old undo files must keep working whatever language is set |
