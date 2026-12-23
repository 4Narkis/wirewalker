#!/usr/bin/env bash
# install.sh – installs wirewalker for the current user (no root needed for this step).
#   ./install.sh              install or update
#   ./install.sh --uninstall  remove wirewalker (your favourites, scans and undo history stay)
set -eu
cd "$(dirname "$0")"
BIN="$HOME/.local/bin"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}/wirewalker"      # texts + guides for the window (guides.json)
# Texts in English + German, same language rule as wirewalker itself: loading it (it starts nothing when loaded) gives L "English" "Deutsch".
# shellcheck source=wirewalker
source ./wirewalker || true
set -eu

if [ "${1:-}" = --uninstall ]; then
  rm -f "$BIN/wirewalker" "$BIN/wirewalker-gui" "$BIN/wirewalker-printers" "$BIN/wirewalker-update" "$APPS/wirewalker.desktop" "$DATA/guides.json"
  L "wirewalker removed. Favourites (~/.config/wirewalker), scans and undo history (~/.local/state/wirewalker) were kept." \
    "wirewalker entfernt. Favoriten (~/.config/wirewalker), Suchergebnisse und Rückgängig-Verlauf (~/.local/state/wirewalker) bleiben erhalten."
  echo
  exit 0
fi

mkdir -p "$BIN" "$APPS" "$DATA"
install -m 755 wirewalker "$BIN/wirewalker"
install -m 755 wirewalker-gui "$BIN/wirewalker-gui"
install -m 755 wirewalker-printers "$BIN/wirewalker-printers"
install -m 755 wirewalker-update "$BIN/wirewalker-update"
install -m 644 guides.json "$DATA/guides.json"

# App launcher entry opens the window. Its second action "Terminal menu" opens the text menu:
# with xdg-terminal-exec if present (e.g. Omarchy), otherwise the desktop runs it in its own terminal.
if command -v xdg-terminal-exec >/dev/null; then
  sed 's|^Exec=wirewalker$|Exec=xdg-terminal-exec wirewalker|' wirewalker.desktop >"$APPS/wirewalker.desktop"
else
  sed 's|^Exec=wirewalker$|Exec=wirewalker\nTerminal=true|' wirewalker.desktop >"$APPS/wirewalker.desktop"
fi

good "wirewalker installed: $BIN/wirewalker (+ window: wirewalker gui)" "wirewalker installiert: $BIN/wirewalker (+ Fenster: wirewalker gui)"
case ":$PATH:" in *":$BIN:"*) ;; *) msg "! $BIN is not in your PATH – add it, or run $BIN/wirewalker" "! $BIN ist nicht in deinem PATH – füg es hinzu oder starte $BIN/wirewalker" ;; esac

# Everything it needs in one go: network tools + the window (Python, GTK4, libadwaita). Asks once, needs sudo.
if [ -t 0 ]; then
  echo
  "$BIN/wirewalker" setup --gui || msg "! Not everything got installed. See what is missing: wirewalker tools" "! Nicht alles wurde installiert. Was fehlt, zeigt: wirewalker tools"
else
  msg "Next: wirewalker setup --gui   (installs the network tools and the window's packages)" "Als Nächstes: wirewalker setup --gui   (installiert die Netzwerk-Programme und die Pakete für das Fenster)"
fi
echo
msg "Start: search 'Wirewalker' in your app launcher (window), or type 'wirewalker' in a terminal (menu)." \
  "Start: such 'Wirewalker' in deinem App-Starter (Fenster) oder tipp 'wirewalker' im Terminal (Menü)."
