#!/usr/bin/env bash
# tests/run.sh – checks wirewalker without touching real network settings.
#   bash tests/run.sh          all tests (the undo test needs root and makes a fake port "wwtest0", removed at the end)
# Exit code 0 = all passed.
# shellcheck disable=SC2015,SC2030,SC2031  # SC2030/2031: some tests run in a subshell on purpose (own PATH/undo folder)  # "test && ok || bad" is fine here: ok/bad never fail
set -u
cd "$(dirname "$0")/.." || exit 1
HERE=$PWD
FIX="$HERE/tests/fixtures"
export HOME XDG_CONFIG_HOME XDG_STATE_HOME WIREWALKER_LANG
HOME=$(mktemp -d); XDG_CONFIG_HOME="$HOME/.config"; XDG_STATE_HOME="$HOME/.local/state"
WIREWALKER_LANG=en          # the tests below compare English texts; the "Language" block tests German
# shellcheck source=wirewalker
source "$HERE/wirewalker"
set +e

pass=0 fail=0
ok()   { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad()  { fail=$((fail + 1)); printf '  FAIL  %s\n        got: %s\n' "$1" "$2"; }
same() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "$2 (wanted: $3)"; fi; }
has()  { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1" "$2"; fi; }

echo "IP checks"
valid_ip 192.168.10.199/24 && ok "192.168.10.199/24 is valid" || bad "valid ip" "rejected"
valid_ip 192.168.10.256/24 && bad "256 must be rejected" "accepted" || ok "192.168.10.256/24 rejected"
valid_ip 10.0.0.1/31 && bad "/31 must be rejected" "accepted" || ok "/31 rejected"
plain_ip 10.1.40.184 && ok "plain IP accepted" || bad "plain IP" "rejected"
plain_ip 10.1.40 && bad "short IP must be rejected" "accepted" || ok "short IP rejected"

echo "Maker"
same "random MAC (phone/VM)" "$(maker fa:ed:a9:18:fc:88)" "random/virtual MAC"
same "random MAC from the PC bridge" "$(maker ee:0c:c5:26:cc:e4)" "random/virtual MAC"
if [ -r "$OUI" ]; then has "Siemens from the maker list" "$(maker 00:0e:8c:aa:bb:cc)" "Siemens"
else echo "  skip  maker list not installed"; fi
same "broken MAC" "$(maker zz)" "?"

echo "Package names per distro"
same "avahi on Arch" "$(pkg_name avahi-resolve arch)" "avahi"
same "avahi on Debian" "$(pkg_name avahi-resolve debian)" "avahi-utils"
same "avahi on Fedora" "$(pkg_name avahi-resolve fedora)" "avahi-tools"
same "avahi on Bazzite (ostree)" "$(pkg_name avahi-resolve ostree)" "avahi-tools"
same "ip on Fedora" "$(pkg_name ip fedora)" "iproute"
same "ping on Debian" "$(pkg_name ping debian)" "iputils-ping"
same "10 tools in the list" "$(wc -l <<<"$TOOLS")" "10"
same "awk on openSUSE" "$(pkg_name awk suse)" "gawk"
pkg_name no-such-tool arch >/dev/null && bad "unknown tool" "had a package" || ok "unknown tool → no package"

echo "Finding programs in sbin"
if [ -x /usr/sbin/arp-scan ] && ! [ -x /usr/bin/arp-scan ]; then
  same "arp-scan found although sbin is not in PATH" "$(PATH=/usr/bin:/bin find_tool arp-scan)" "/usr/sbin/arp-scan"
else
  echo "  skip  arp-scan is not in /usr/sbin on this system"
fi
PATH=/usr/bin:/bin find_tool no-such-program-xyz >/dev/null && bad "missing program" "found" || ok "missing program reported missing"

echo "Listen parser (real ARP capture)"
out=$(parse_arp eth0 <"$FIX/arp.txt")
has "request → sender found" "$out" "192.168.0.10 00:1b:1b:11:22:33 eth0"
has "reply → sender found" "$out" "192.168.0.1 fa:ed:a9:18:fc:88 eth0"
has "probe → 'wants this IP'" "$out" "192.168.1.50 00:0e:8c:aa:bb:cc eth0 wants this IP"

echo "Switch finder (real LLDP + CDP frames)"
out=$(parse_neighbour <"$FIX/lldp.txt")
has "LLDP switch name" "$out" $'Switch\tscalance-ug'
has "LLDP port" "$out" $'Port\tX1 P2'
has "LLDP port description" "$out" $'Port description\tSiemens, SIMATIC NET, Ext. port 2'
has "LLDP switch IP" "$out" $'Switch IP\t192.168.0.2'
out=$(parse_neighbour <"$FIX/cdp.txt")
has "CDP switch name" "$out" $'Switch\tcore-sw01'
has "CDP port" "$out" $'Port\tGigabitEthernet1/0/12'
has "CDP switch IP" "$out" $'Switch IP\t10.0.0.1'
has "CDP model" "$out" $'Model\tcisco WS-C2960X'
has "CDP named as source" "$out" $'Told by\tCDP (Cisco)'
has "LLDP named as source (live capture, no -e)" "$(sed 's/.*ethertype LLDP (0x88cc), length 99: //' "$FIX/lldp.txt" | parse_neighbour)" $'Told by\tLLDP'
parse_neighbour <<<"nothing here" >/dev/null && bad "no frame → no result" "result" || ok "no frame → 'no switch' (exit 1)"

echo "Device check parser"
same "nmap output" "$(parse_nmap_ports <<<'Host: 10.0.0.5 ()	Ports: 22/closed/tcp//ssh///, 80/open/tcp//http///, 502/open/tcp//mbap///	Ignored State: closed (8)')" $'80\topen\n502\topen'
if nmapbin=$(find_tool nmap) && command -v python3 >/dev/null; then
  python3 -m http.server 8080 --bind 127.0.0.1 >/dev/null 2>&1 & srv=$!
  sleep 1
  same "real nmap finds the test web server on 8080" "$("$nmapbin" -Pn -sT -p 1,8080 -oG - 127.0.0.1 2>/dev/null | parse_nmap_ports)" $'8080\topen'
  out=$(do_check 127.0.0.1 2>&1)
  has "device check says alive" "$out" "alive"
  has "device check shows the web page" "$out" "http://127.0.0.1:8080"
  kill "$srv" 2>/dev/null
else
  echo "  skip  nmap or python3 missing"
fi

echo "Machine mode for the window (--plain)"
out=$(main --plain tools 2>/dev/null)
same "tools: 10 programs + the window" "$(wc -l <<<"$out")" "11"
has "tools: tab-separated" "$out" $'arp-scan\t'
out=$(main --plain fav add 192.168.7.199 Site Seven 2>/dev/null)
same "fav add: nothing on stdout (message goes to stderr)" "$out" ""
has "fav add: message on stderr" "$( (main --plain fav add 10.0.0.199/16 Big Site) 2>&1 >/dev/null)" "saved: 10.0.0.199/16  Big Site"
same "fav list --plain" "$(main --plain fav 2>/dev/null)" $'1\t192.168.7.199/24\tSite Seven\n2\t10.0.0.199/16\tBig Site'
(main --plain fav del 1) >/dev/null 2>&1
same "fav del 1 → one left" "$(main --plain fav 2>/dev/null)" $'1\t10.0.0.199/16\tBig Site'
[ -s "$FAVS.bak" ] && ok "fav del keeps the old list as .bak" || bad "fav .bak" "missing"
WIREWALKER_PORTS=eth9 bash "$HERE/wirewalker" --plain set 10.1.1.1/24 --port nope >/dev/null 2>"$HOME/err"
same "wrong --port → exit 1" "$?" "1"
has "wrong --port → says why" "$(cat "$HOME/err")" "nope can't be used for this"
PLAIN=1 yes "question?" && bad "--plain never asks" "said yes" || ok "--plain never asks (answers no)"

echo "Language (English + German)"
# lang_of VAR=value… – which language the engine picks with only these variables set
# shellcheck disable=SC2016  # $1 and $WW_LANG are meant for the inner bash
lang_of() { ( unset WIREWALKER_LANG LC_ALL LC_MESSAGES LANG; env "$@" XDG_CONFIG_HOME="$HOME/langtest" bash -c 'source "$1"; echo "$WW_LANG"' _ "$HERE/wirewalker" 2>/dev/null ); }
same "WIREWALKER_LANG=de → German" "$(lang_of WIREWALKER_LANG=de)" "de"
same "system language de_DE → German" "$(lang_of LANG=de_DE.UTF-8)" "de"
same "LC_ALL beats LANG" "$(lang_of LC_ALL=de_AT.UTF-8 LANG=en_US.UTF-8)" "de"
same "other system language → English" "$(lang_of LANG=fr_FR.UTF-8)" "en"
same "nothing set → English" "$(lang_of WW_X=1)" "en"
mkdir -p "$HOME/langtest/wirewalker"; printf '# comment\nlanguage=de\n' >"$HOME/langtest/wirewalker/settings"
same "language saved by the window → German" "$(lang_of LANG=en_US.UTF-8)" "de"
same "WIREWALKER_LANG beats the saved language" "$(lang_of WIREWALKER_LANG=en)" "en"
rm -rf "$HOME/langtest"
de() { WIREWALKER_LANG=de bash "$HERE/wirewalker" "$@" 2>&1; }
has "German: message" "$(de fav del x)" "wirewalker fav del <Nummer>"
has "German: error with ✗" "$(de set 1.2.3)" "✗ kein Favorit passt zu '1.2.3'"
has "German: unknown command + German help" "$(de nonsense)" "Geräte mit UNBEKANNTER IP finden"
has "German: tools table" "$(de tools)" "Gerätetest: lebt es?"
has "German: --plain tools gives German texts for the window" "$(de --plain tools)" $'ping\t'
has "German: typed network still asks first" "$(de --plain printers 10.9.9.0/24)" "nicht durchsucht: 10.9.9.0/24"
same "German: data lines stay English (switch finder)" "$(WW_LANG=de parse_neighbour <"$FIX/cdp.txt" | tail -1)" $'Told by\tCDP (Cisco)'
same "German: label only for showing" "$(WW_LANG=de neighbour_label "Told by")" "Gemeldet per"
same "German: history text (stored English, shown German)" "$(WW_LANG=de action_text "set 192.168.10.5/24")|$(WW_LANG=de action_text "add printer Office_5")|$(action_text "set 192.168.10.5/24")" "192.168.10.5/24 gesetzt|Drucker Office_5 angelegt|set 192.168.10.5/24"
same "German: yes/no question accepts j" "$( (WW_LANG=de; yes "Go?" "Los?" <<<"j" && echo yes) 2>/dev/null)" "yes"
# every message must have its German twin: good/problem/tell/yes "English" "Deutsch"
# shellcheck disable=SC2016  # the $ in the pattern are plain text
out=$(grep -nE '(^|[;{&|(] *)(good|problem|tell|yes) "[^"]*"( *(\|\||;|&&)|$)' "$HERE/wirewalker" "$HERE/install.sh" | grep -vE '" "|tell "\$hint"|tell "Duplex: \$v"|^[^:]*:[0-9]+:(good|problem|tell|yes)\(\)')
same "every message has a German text next to it" "$out" ""
same "German help lists the same commands as the English one" \
  "$(WIREWALKER_LANG=de bash "$HERE/wirewalker" help | grep -oE '^  wirewalker [a-z-]+( add)?' | awk '{print $2 $3}' | sort | paste -sd' ')" \
  "$(bash "$HERE/wirewalker" help | grep -oE '^  wirewalker [a-z-]+( add)?' | awk '{print $2 $3}' | sort | paste -sd' ')"
same "help has all 21 command lines" "$(bash "$HERE/wirewalker" help | grep -cE '^  wirewalker ')" "21"

echo "Printer finder (wirewalker-printers)"
pyt() { python3 - "$HERE" <<<"$1"; }
# load files without .py ending as modules (exec_module: load_module is gone in newer Python, Fedora 12/2026)
LOAD='import sys, importlib.util as u, importlib.machinery as m
def load(name, path):
    loader = m.SourceFileLoader(name, path); mod = u.module_from_spec(u.spec_from_loader(name, loader)); loader.exec_module(mod); return mod
P = load("wp", sys.argv[1] + "/wirewalker-printers"); F = load("fp", sys.argv[1] + "/tests/fake-printer.py")'
same "IPP answer is read (model, toner, state)" "$(pyt "$LOAD
st, a = P.ipp_parse(F.response(7))
print(st, a['printer-make-and-model'][0], a['marker-levels'], P.STATES[a['printer-state'][0]], a['color-supported'][0])")" "0 Kyocera ECOSYS P5021cdn [80, 45, -1, 5] ready True"
same "request asks for what we show" "$(pyt "$LOAD
r = P.ipp_request('ipp://1.2.3.4/ipp/print'); print(r[2:4].hex(), b'marker-levels' in r, r.endswith(b'\x03'))")" "000b True True"
same "print address: hostname → IP, ipp before ipps" "$(pyt "$LOAD
print(P.print_address({'printer-uri-supported': ['ipps://km.local:443/ipp/print', 'ipp://km.local/ipp/print']}, '192.168.1.140', (False, '/')))")" "ipp://192.168.1.140/ipp/print"
same "print address: no list → the address that answered" "$(pyt "$LOAD
print(P.print_address({}, '10.0.0.5', (True, '/ipp')))")" "ipps://10.0.0.5/ipp"
same "toner text (unknown, some left)" "$(pyt "$LOAD
print(P.toner_text({'marker-names': ['Black', 'Cyan', 'Waste'], 'marker-levels': [80, -1, -3]}))")" "Black:80;Cyan:?;Waste:some"
same "CUPS name: only allowed characters + last IP number" "$(pyt "$LOAD
print(P.queue_name('HP LaserJet M507 (v2.1)', '192.168.1.141'), P.queue_name('', '10.0.0.9'))")" "HP_LaserJet_M507_v2_1_141 printer_9"
same "network bigger than /22 is refused" "$(pyt "$LOAD
try: P.hosts_of(['10.0.0.0/16'])
except ValueError as e: print(e)")" "NET_TOO_BIG:10.0.0.0/16"
same "a /30 has 2 addresses" "$(pyt "$LOAD
print(P.hosts_of(['192.168.1.4/30']))")" "['192.168.1.5', '192.168.1.6']"
out=$( (main --plain printers 10.9.9.0/24) 2>&1 >/dev/null)
has "typed network without --yes: not searched (asks first)" "$out" "not searched: 10.9.9.0/24"
has "network bigger than /22 refused by the engine" "$( (main --plain --yes printers 10.0.0.0/16) 2>&1)" "too big"
remember_net 10.1.1.0/24; remember_net 10.2.2.0/24; remember_net 10.1.1.0/24
same "recent networks: newest first, no doubles" "$(main printers recent)" $'10.1.1.0/24\n10.2.2.0/24'
for i in 1 2 3 4 5 6 7 8 9 10; do remember_net "10.0.$i.0/24"; done
same "recent networks: at most $RECENT_MAX" "$(main printers recent | wc -l)" "$RECENT_MAX"
has "printer-add: bad name refused" "$( (main printer-add ipp://10.0.0.5/ipp/print 'bad name') 2>&1)" "letters, digits"
has "printer-add: bad address refused" "$( (main printer-add http://x/ipp Good_Name) 2>&1)" "not a printer address"
STUB=$(mktemp -d)
printf '#!/bin/sh\necho "$*" >>"%s/calls"\n' "$STUB" >"$STUB/lpadmin"; chmod 755 "$STUB/lpadmin"
( PATH="$STUB:$PATH"; UNDODIR="$STUB/undo"   # own undo folder: the IP-undo tests below count theirs
  main printer-add ipp://10.0.0.5/ipp/print Office_5 >/dev/null 2>&1; main --yes undo >/dev/null 2>&1 )
same "printer-add + undo → lpadmin add, then remove" "$(cat "$STUB/calls")" $'-p Office_5 -E -v ipp://10.0.0.5/ipp/print -m everywhere\n-x Office_5'
if [ "$(id -u)" = 0 ] && ip addr show lo 2>/dev/null | grep -q 127.0.0.1 && ! (echo >/dev/tcp/127.0.0.2/631) 2>/dev/null; then
  python3 "$HERE/tests/fake-printer.py" 127.0.0.2 127.0.0.3 & fake=$!
  sleep 1
  out=$(WIREWALKER_PORTS=lo main --plain --yes printers 127.0.0.0/29 2>/dev/null | grep -v '^printer.127.0.0.1')
  kill "$fake" 2>/dev/null
  same "fake printers: 2 found" "$(grep -c '^printer' <<<"$out")" "2"
  has "fake IPP printer: model, address with IP, toner" "$out" $'127.0.0.2\tIPP,JetDirect\tKyocera ECOSYS P5021cdn'
  has "fake IPP printer: its own address, hostname replaced" "$out" "ipp://127.0.0.2/ipp/print"
  has "fake IPP printer: toner levels" "$out" "Black:80;Cyan:45;Magenta:?;Yellow:5"
  has "JetDirect-only printer: listed, no address (needs driver)" "$out" $'printer\t127.0.0.3\tJetDirect\t'
else
  echo "  skip  fake printers need root and a free 127.0.0.2:631"
fi

echo "Guides and texts (guides.json)"
out=$(python3 - "$HERE" <<'PY'
import json, re, sys
here = sys.argv[1]
d = json.load(open(f"{here}/guides.json", encoding="utf-8"))
gui = open(f"{here}/wirewalker-gui", encoding="utf-8").read()
problems = []
for key, text in d["ui"].items():
    for lang in ("en", "de"):
        if not text.get(lang):
            problems.append(f"text {key} has no {lang}")
    if set(re.findall(r"{(\w+)}", text.get("en", ""))) != set(re.findall(r"{(\w+)}", text.get("de", ""))):
        problems.append(f"text {key}: en and de use different {{parts}}")
for key in sorted(set(re.findall(r'\bT\("([a-z0-9_.-]+)"', gui))):
    if key not in d["ui"]:
        problems.append(f"wirewalker-gui uses T('{key}') but guides.json has no such text")
for key in sorted(set(re.findall(r'\bN\("([a-z0-9_.-]+)"', gui))):       # counted texts need .one and .many
    for form in ("one", "many"):
        if f"{key}.{form}" not in d["ui"]:
            problems.append(f"wirewalker-gui uses N('{key}') but guides.json has no {key}.{form}")
used = set(re.findall(r"""["']([a-z0-9_.-]+)["']""", gui))
for key in d["ui"]:
    counted = key.endswith((".one", ".many")) and key.rsplit(".", 1)[0] in used
    if key not in used and not counted and not key.startswith(("kind.", "nb.", "internet.", "slow.")):   # built from data; internet.* and slow.* are checked above
        problems.append(f"text {key} is in guides.json but wirewalker-gui never uses it")
for line in gui.splitlines():                       # no English left in the window: texts only via T()/N()
    m = re.search(r'(?:label|title|tooltip_text|description|heading|body|placeholder_text)="([^"]*[A-Za-z]{3}[^"]*)"', line)
    if m and m.group(1) not in ("Wirewalker", "sudo lpadmin …"):
        problems.append(f"wirewalker-gui has a fixed text: {m.group(1)}")
    m = re.search(r'\.(?:toast|busy|set_text|set_title|set_label)\(f?"([^"]*[A-Za-z]{3}[^"]*)"', line)
    if m:
        problems.append(f"wirewalker-gui has a fixed text: {m.group(1)}")
for g in d["guides"]:
    for field in ("title", "sub", "keywords"):
        for lang in ("en", "de"):
            if not g.get(field, {}).get(lang):
                problems.append(f"guide {g.get('id')}: {field} has no {lang}")
    if f"def guide_{g['id']}(" not in gui:
        problems.append(f"guide {g['id']} has no guide_{g['id']} function in wirewalker-gui")
print("\n".join(problems) or "ok")
PY
)
same "guides.json: every text in en + de, every key used exists, every guide has its function" "$out" "ok"
echo "Root rights (sudo)"
# Promise in the README: everything that needs root goes through run_root / root_ready – nowhere else.
out=$(awk '/^(run_root|root_ready)\(\)/ {inside = 1} inside && /^}/ {inside = 0; next} !inside && !/^[[:space:]]*#/' "$HERE/wirewalker" \
  | grep -nE '(^|[^[:alnum:]_"-])(sudo|pkexec|su -c|doas)[[:space:]]+[-"$[:alnum:]]' | grep -vE '(good|problem|tell|msg|yes|st [a-z.]+ [a-z-]+) "' || true)
same "sudo is used only inside run_root and root_ready" "$out" ""
same "the window, the printer search and the updater never call sudo themselves" \
  "$(grep -nE '(subprocess|os\.(system|popen|exec)).*\b(sudo|pkexec|doas)\b' "$HERE/wirewalker-gui" "$HERE/wirewalker-printers" "$HERE/wirewalker-update" || true)" ""
# the README table "What runs as root" must name every program that run_root starts
# shellcheck disable=SC2016  # the $ in the patterns are plain text
out=$(grep -oE 'run_root ("\$\(find_tool [a-z-]+|"\$[a-z]+"|timeout "\$[A-Z_]+" "\$\(find_tool [a-z-]+|ip |"\$\{cmd)' "$HERE/wirewalker" \
  | sed -E 's/.*find_tool //; s/run_root "\$arp"/arp-scan/; s/run_root "\$lp"/lpadmin/; s/run_root ip /ip/; s/run_root "\$\{cmd/package manager/' | sort -u)
while IFS= read -r prog; do
  has "README 'What runs as root' names: $prog" "$(sed -n '/^## What runs as root/,/^## [^W]/p' "$HERE/README.md")" "$prog"
done <<<"$out"
same "programs started as root (if this changes, update the README table)" "$(paste -sd, <<<"$out")" "arp-scan,ip,lpadmin,nmap,package manager,tcpdump"

echo "Updater (wirewalker-update)"
UP=$(mktemp -d)                                    # a fake release 99.0.0 in a folder, and an installed Wirewalker in a fake home
mkdir -p "$UP/src" "$UP/build/wirewalker" "$UP/home"
cp "$HERE"/{wirewalker,wirewalker-gui,wirewalker-printers,wirewalker-update,guides.json,install.sh,wirewalker.desktop} "$UP/build/wirewalker/"
sed -i 's/^VERSION=".*"/VERSION="99.0.0"/' "$UP/build/wirewalker/wirewalker"
tar -C "$UP/build" -czf "$UP/src/wirewalker.tar.gz" wirewalker
printf '# Changelog\n\n## 99.0.0 – test release (01.01.2099)\n- first line\n- second line\n\n## 0.1.0 – old\n- old\n' >"$UP/changelog"
python3 "$HERE/tools/latest-json.py" 99.0.0 "$UP/src/wirewalker.tar.gz" "$UP/changelog" >"$UP/src/wirewalker-latest.json"
(python3 "$HERE/tools/latest-json.py" 98.0.0 "$UP/src/wirewalker.tar.gz" "$UP/changelog" >/dev/null 2>&1) && bad "release info refuses a changelog about another version" "accepted" || ok "release info refuses a changelog about another version"
up() { ( export HOME="$UP/home" XDG_CONFIG_HOME="$UP/home/.config" XDG_STATE_HOME="$UP/home/.local/state" XDG_DATA_HOME="$UP/home/.local/share" WIREWALKER_UPDATE_SOURCE="${SRC:-$UP/src}"; "$@" 2>&1 ); }
(cd "$HERE" && up bash install.sh </dev/null >/dev/null 2>&1)
mkdir -p "$UP/home/.config/wirewalker"; echo "10.0.0.5/24 Keep me" >"$UP/home/.config/wirewalker/favourites"
W="$UP/home/.local/bin/wirewalker"
same "update --check: sees the newer version and its notes" "$(up bash "$W" --plain update --check)" $'update\t99.0.0\t99.0.0 – test release (01.01.2099)\\n- first line\\n- second line'
has "update --check in words" "$(up bash "$W" update --check)" "Wirewalker 99.0.0 is out (you have $VERSION)"
has "update --check in German" "$(WIREWALKER_LANG=de up bash "$W" update --check)" "Wirewalker 99.0.0 ist da"
cp "$UP/src/wirewalker-latest.json" "$UP/good.json"
sed -i 's/"sha256": "..../"sha256": "0000/' "$UP/src/wirewalker-latest.json"
has "damaged download (wrong checksum) is not installed" "$(up bash "$W" update)" "checksum wrong"
same "… and the old version is still there" "$(up bash "$W" --version)" "wirewalker $VERSION"
cp "$UP/good.json" "$UP/src/wirewalker-latest.json"
mkdir -p "$UP/evil/src" "$UP/evil/b/wirewalker"; echo x >"$UP/evil/b/outside"; cp "$UP/build/wirewalker/wirewalker" "$UP/evil/b/wirewalker/"
tar -C "$UP/evil/b" -czf "$UP/evil/src/wirewalker.tar.gz" wirewalker outside
python3 "$HERE/tools/latest-json.py" 99.0.0 "$UP/evil/src/wirewalker.tar.gz" "$UP/changelog" >"$UP/evil/src/wirewalker-latest.json"
has "download with a file outside its folder is refused" "$(SRC="$UP/evil/src" up bash "$W" update)" "doesn't belong there"
has "plain http source is refused" "$(SRC="http://example.org/x" up bash "$W" update --check)" "unreadable"
has "source not reachable: says so, exit 1" "$(SRC="$UP/nowhere" up bash "$W" update --check; echo "rc=$?")" "rc=1"
mkdir -p "$UP/dev/.git"; cp "$HERE"/{wirewalker,wirewalker-update} "$UP/dev/"
has "git folder: refuses, says git pull" "$(up bash "$UP/dev/wirewalker" update)" "git pull"
mkdir -p "$UP/other"; cp "$HERE"/{wirewalker,wirewalker-update} "$UP/other/"
has "not installed by install.sh: refuses" "$(up bash "$UP/other/wirewalker" update)" "not installed by install.sh"
same "update: installs the new version" "$(up bash "$W" --plain update)" $'installed\t99.0.0'
same "… the installed program is the new one" "$(up bash "$W" --version)" "wirewalker 99.0.0"
same "… favourites untouched" "$(cat "$UP/home/.config/wirewalker/favourites")" "10.0.0.5/24 Keep me"
has "… and now it is the newest" "$(up bash "$W" update)" "newest version (99.0.0)"
rm -rf "$UP"

echo "Printers without a network (USB, already set up)"
USB=$(mktemp -d)                                  # a fake /sys/bus/usb/devices: one printer with scanner, one mouse
mkdir -p "$USB/1-2" "$USB/1-2:1.0" "$USB/1-2:1.1" "$USB/1-3" "$USB/1-3:1.0" "$USB/1-4" "$USB/1-4:1.0"
echo 07 >"$USB/1-2:1.0/bInterfaceClass"; echo 07 >"$USB/1-2:1.1/bInterfaceClass"; echo 03 >"$USB/1-3:1.0/bInterfaceClass"; echo 07 >"$USB/1-4:1.0/bInterfaceClass"
echo "Brother" >"$USB/1-2/manufacturer"; echo "QL-800" >"$USB/1-2/product"; echo "000J1Z123" >"$USB/1-2/serial"
echo "Kyocera" >"$USB/1-4/manufacturer"; echo "Kyocera ECOSYS P2040dn" >"$USB/1-4/product"
same "USB: finds printers only, each once, maker not doubled" "$(USB_SYS=$USB usb_printers)" $'Brother QL-800\t000J1Z123\nKyocera ECOSYS P2040dn\t'
printf '#!/bin/sh\necho "device for Labels: usb://Brother/QL-800?serial=000J1Z123"\necho "device for Office: ipp://10.0.0.5/ipp/print"\n' >"$STUB/lpstat"; chmod 755 "$STUB/lpstat"
out=$(PATH="$STUB:$PATH" USB_SYS=$USB PLAIN=1 local_printers)
same "USB printer set up / not set up, plus the printers the computer knows" "$out" $'usb\tBrother QL-800\tLabels\nusb\tKyocera ECOSYS P2040dn\t\nknown\tLabels\tusb://Brother/QL-800?serial=000J1Z123\nknown\tOffice\tipp://10.0.0.5/ipp/print'
out=$(PATH="$STUB:$PATH" USB_SYS=$USB local_printers 2>&1)
has "USB printer in words" "$out" 'USB printer: Brother QL-800 – connected by USB cable, set up as "Labels"'
has "USB printer not set up: says what to do" "$out" "Add it in your printer settings"
printf '#!/bin/sh\n' >"$STUB/lpstat"                # now: no USB printer, nothing set up
( PATH="$STUB:$PATH"; USB_SYS=$(mktemp -d); local_printers ) && bad "no local printer → returns 1" "returned 0" || ok "no local printer → returns 1"

echo "Guided checks (internet, slow)"
same "ping numbers" "$(printf '20 packets transmitted, 19 received, 5%% packet loss, time 3805ms\nrtt min/avg/max/mdev = 0.210/1.432/9.871/0.3 ms\n' | ping_stats)" "20 19 1.432 9.871"
same "ping numbers when nothing answers" "$(printf '3 packets transmitted, 0 received, 100%% packet loss, time 2031ms\n' | ping_stats)" "3 0 - -"
same "same address twice: two devices on one IP, and somebody on my IP" \
  "$(printf '10.0.0.1\taa:aa:aa:aa:aa:01\tX\n10.0.0.7\taa:aa:aa:aa:aa:07\tX\n10.0.0.7\tbb:bb:bb:bb:bb:07\tY (DUP: 2)\n10.0.0.7\taa:aa:aa:aa:aa:07\tX\n10.0.0.20\tcc:cc:cc:cc:cc:20\tZ\n' | parse_dups 10.0.0.20)" \
  $'10.0.0.20\tcc:cc:cc:cc:cc:20\n10.0.0.7\taa:aa:aa:aa:aa:07, bb:bb:bb:bb:bb:07'
same "no address twice" "$(printf '10.0.0.1\taa:aa:aa:aa:aa:01\tX\n' | parse_dups 10.0.0.20)" ""
same "DHCP servers from nmap, each once" "$(printf '| broadcast-dhcp-discover:\n|   Response 1 of 2:\n|     Server Identifier: 192.168.1.1\n|   Response 2 of 2:\n|     Server Identifier: 192.168.1.254\n|     Server Identifier: 192.168.1.1\n' | parse_dhcp_servers | paste -sd' ')" "192.168.1.1 192.168.1.254"
same "terminal line for a warning" "$(st slow.ping warn-late "slow" "langsam" 30 2>&1)" "! slow"
same "--plain line for the window" "$(PLAIN=1 st slow.ping warn-late "slow" "langsam" 30 40)" $'step\tslow.ping\twarn-late\t30\t40'
# every step and result the engine can send must have its text in guides.json (title + result, both languages)
out=$(python3 - "$HERE" <<'PY'
import json, re, sys
here = sys.argv[1]
ui = json.load(open(here + "/guides.json", encoding="utf-8"))["ui"]
engine = open(here + "/wirewalker", encoding="utf-8").read()
used = set(re.findall(r'\bst ((?:internet|slow)\.[a-z]+) ([a-z-]+) "', engine))
begun = set(re.findall(r'\bst_begin ((?:internet|slow)\.[a-z]+)', engine))
problems = [f"{i}.{s}" for i, s in sorted(used) if f"{i}.{s}" not in ui] + [f"{i}.title" for i in sorted({i for i, _ in used} | begun) if f"{i}.title" not in ui]
problems += [f"unused: {k}" for k in ui if k.startswith(("internet.", "slow.")) and not k.endswith((".title", ".todo", ".done")) and tuple(k.rsplit(".", 1)) not in used]
problems += [f"todo without result: {k}" for k in ui if k.startswith(("internet.", "slow.")) and k.endswith(".todo") and k[:-5] not in ui]
if len(used) < 30: problems.append(f"only {len(used)} results found – pattern broken?")
print("\n".join(problems))
PY
)
same "every result of the guided checks has a text for the window" "$out" ""
if command -v ping >/dev/null && ping -c 1 -W 1 127.0.0.1 >/dev/null 2>&1; then    # the whole walk against this computer itself
  out=$(WIREWALKER_ROUTE="127.0.0.1|lo" INTERNET_IPS=127.0.0.1 DNS_NAME=localhost PLAIN=1 do_internet 2>/dev/null | grep ^step | cut -f2,3 | paste -sd' ')
  same "internet check: every step fine" "$out" $'internet.link\tok internet.address\tok internet.router\tok internet.internet\tok internet.dns\tok'
  has "internet check in German" "$(WW_LANG=de WIREWALKER_ROUTE="127.0.0.1|lo" INTERNET_IPS=127.0.0.1 DNS_NAME=localhost do_internet 2>&1)" "Internet geht von diesem Computer aus"
  has "internet check: name not found → says names are the problem" "$(WIREWALKER_ROUTE="127.0.0.1|lo" INTERNET_IPS=127.0.0.1 DNS_NAME=no-such-name.invalid do_internet 2>&1)" "names don't work"
else
  echo "  skip  internet check against this computer (no ping)"
fi

if python3 -c 'import gi; gi.require_version("Gtk", "4.0"); gi.require_version("Adw", "1"); from gi.repository import Adw' 2>/dev/null; then
  out=$(python3 - "$HERE" <<'PY'
import importlib.machinery as m, importlib.util as u, sys
loader = m.SourceFileLoader("wg", sys.argv[1] + "/wirewalker-gui")
wg = u.module_from_spec(u.spec_from_loader("wg", loader)); loader.exec_module(wg)
def hits(q): return ",".join(g["id"] for g in wg.GUIDES["guides"] if wg.Window.guide_matches(g, q))
print(hits("drucker"), hits("printer"), hits("kabel langsam"), hits("SPS"), hits("rückgängig"), hits("xyzzy") or "none",
      hits("internet geht nicht"), hits("slow"), hits("langsam"), sep="|")
PY
)
  same "search finds guides in German and English" "$out" "printer,undo|printer,undo|cable|find,connect|undo|none|internet|cable,slow|cable,slow"
  out=$(WIREWALKER_LANG=de python3 - "$HERE" <<'PY'
import importlib.machinery as m, importlib.util as u, sys
loader = m.SourceFileLoader("wg", sys.argv[1] + "/wirewalker-gui")
wg = u.module_from_spec(u.spec_from_loader("wg", loader)); loader.exec_module(wg)
print(wg.N("dev.count", 1), wg.N("dev.count", 3), wg.neighbour_label("Told by"), wg.neighbour_label("Switch"),
      wg.short("enp3s0 hat jetzt 10.0.0.5/24. Zurück: wirewalker dhcp · Rückgängig: wirewalker undo"),
      wg.short("printer X added. Print a test page. Undo: wirewalker undo"), sep="|")
PY
)
  same "window in German: counts, switch labels, short messages" "$out" "1 Gerät im Netzwerk|3 Geräte im Netzwerk|Gemeldet per|Switch|enp3s0 hat jetzt 10.0.0.5/24|printer X added. Print a test page"
  out=$(XDG_CONFIG_HOME="$HOME/lang" python3 - "$HERE" <<'PY'
import importlib.machinery as m, importlib.util as u, os, sys
loader = m.SourceFileLoader("wg", sys.argv[1] + "/wirewalker-gui")
wg = u.module_from_spec(u.spec_from_loader("wg", loader)); loader.exec_module(wg)
wg.save_language("de")
os.environ.pop("WIREWALKER_LANG", None)
print(wg._language(), open(wg.SETTINGS).read().strip().splitlines()[-1])
PY
)
  same "language choice is saved and read back" "$out" "de language=de"
else
  echo "  skip  window packages (GTK4/libadwaita) not installed"
fi

echo "Undo (fake port wwtest0)"
if [ "$(id -u)" = 0 ] && { ip link add wwtest0 type dummy 2>/dev/null || ip link add wwtest0 type veth peer name wwtest1 2>/dev/null; }; then
  export WIREWALKER_PORTS=wwtest0 ASSUME_YES=1
  ip link set wwtest0 up; ip addr add 10.9.9.9/24 dev wwtest0
  addrs() { ip -4 -o addr show dev wwtest0 | awk '{printf "%s ", $4}'; }
  (set_ip 192.168.50.5/24) >/dev/null
  same "set_ip changed the port" "$(addrs)" "192.168.50.5/24 "
  (set_dhcp) >/dev/null
  same "dhcp removed the temporary IP" "$(addrs)" ""
  (do_undo) >/dev/null
  same "undo 1 → back to 192.168.50.5" "$(addrs)" "192.168.50.5/24 "
  (do_undo) >/dev/null
  same "undo 2 → back to the start 10.9.9.9" "$(addrs)" "10.9.9.9/24 "
  same "nothing left to undo" "$(do_undo)" "$(good "nothing to undo")"
  done_files=("$UNDODIR"/*.done)
  same "undo files kept as .done" "${#done_files[@]}" "2"
  (join_ip 192.168.60.10) >/dev/null
  same "join 192.168.60.10 → this computer .199" "$(addrs)" "192.168.60.199/24 "
  (join_ip 192.168.60.199) >/dev/null
  same "join a device that is .199 → this computer .198" "$(addrs)" "192.168.60.198/24 "
  out=$(PLAIN=1 do_history 2>/dev/null)
  same "history --plain: 4 changes" "$(wc -l <<<"$out")" "4"
  has "history --plain: newest first, can be undone" "$(head -1 <<<"$out")" $'undo\t'
  has "history --plain: newest is the second join" "$(head -1 <<<"$out")" "set 192.168.60.198/24"
  has "history in German: shown translated" "$(WW_LANG=de PLAIN=1 do_history 2>/dev/null | head -1)" "192.168.60.198/24 gesetzt"
  has "history in German: the undo file itself stays English (data)" "$(cat "$UNDODIR"/*.undo)" "action=set 192.168.60.198/24"
  out=$(bash "$HERE/wirewalker" --plain --yes set 192.168.61.5 --port wwtest0 2>&1 >/dev/null)
  same "set via command line (--plain --port --yes) → exit 0" "$?" "0"
  same "set via command line changed the port" "$(addrs)" "192.168.61.5/24 "
  out=$(bash "$HERE/wirewalker" --plain ports 2>/dev/null)
  has "ports --plain lists the port, changeable" "$out" $'wwtest0\t'
  [ "$(cut -f5 <<<"$out")" = 1 ] && ok "ports --plain: changeable = 1" || bad "ports changeable" "$out"
  # internet check against a router that isn't there (WIREWALKER_ROUTE = "router|port" instead of the real way out)
  ip addr flush dev wwtest0; ip addr add 10.9.8.7/24 dev wwtest0
  out=$(WIREWALKER_ROUTE="10.9.8.1|wwtest0" INTERNET_IPS=127.0.0.1 DNS_NAME=localhost PLAIN=1 do_internet 2>/dev/null | grep ^step | cut -f2,3 | paste -sd' ')
  same "internet check: router silent, rest fine → says exactly that" "$out" $'internet.link\tok internet.address\tok internet.router\tbad internet.internet\tok internet.dns\tok'
  (WIREWALKER_ROUTE="10.9.8.1|wwtest0" INTERNET_IPS=127.0.0.1 DNS_NAME=localhost do_internet >/dev/null 2>&1) && bad "internet check: a problem → exit 1" "exit 0" || ok "internet check: a problem → exit 1"
  has "internet check: nothing answers → points at the router" "$(WIREWALKER_ROUTE="10.9.8.1|wwtest0" INTERNET_IPS=10.9.8.2 do_internet 2>&1)" "The router itself does not answer"
  has "internet check: fixed IP without router" "$(WIREWALKER_ROUTE="|wwtest0" do_internet 2>&1)" "knows no router"
  ip addr flush dev wwtest0
  has "internet check: no address" "$(WIREWALKER_ROUTE="|wwtest0" do_internet 2>&1)" "no address"
  ip link del wwtest0
  unset WIREWALKER_PORTS ASSUME_YES
else
  echo "  skip  needs root and permission to make a fake port"
fi

echo
rm -rf "$HOME"
echo "passed: $pass  failed: $fail"
[ "$fail" = 0 ]
