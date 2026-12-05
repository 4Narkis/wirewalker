#!/usr/bin/env bash
# tests/run.sh – checks wirewalker without touching real network settings.
#   bash tests/run.sh          all tests (the undo test needs root and makes a fake port "wwtest0", removed at the end)
# Exit code 0 = all passed.
# shellcheck disable=SC2015  # "test && ok || bad" is fine here: ok/bad never fail
set -u
cd "$(dirname "$0")/.." || exit 1
HERE=$PWD
FIX="$HERE/tests/fixtures"
export HOME XDG_CONFIG_HOME XDG_STATE_HOME
HOME=$(mktemp -d); XDG_CONFIG_HOME="$HOME/.config"; XDG_STATE_HOME="$HOME/.local/state"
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
same "8 tools in the list" "$(wc -l <<<"$TOOLS")" "8"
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
has "probe → 'wants this IP'" "$out" "192.168.1.50 00:0e:8c:aa:bb:cc eth0 (checking if free"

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
same "tools: 8 programs + the window" "$(wc -l <<<"$out")" "9"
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
  out=$(bash "$HERE/wirewalker" --plain --yes set 192.168.61.5 --port wwtest0 2>&1 >/dev/null)
  same "set via command line (--plain --port --yes) → exit 0" "$?" "0"
  same "set via command line changed the port" "$(addrs)" "192.168.61.5/24 "
  out=$(bash "$HERE/wirewalker" --plain ports 2>/dev/null)
  has "ports --plain lists the port, changeable" "$out" $'wwtest0\t'
  [ "$(cut -f5 <<<"$out")" = 1 ] && ok "ports --plain: changeable = 1" || bad "ports changeable" "$out"
  ip link del wwtest0
  unset WIREWALKER_PORTS ASSUME_YES
else
  echo "  skip  needs root and permission to make a fake port"
fi

echo
rm -rf "$HOME"
echo "passed: $pass  failed: $fail"
[ "$fail" = 0 ]
