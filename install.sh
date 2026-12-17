#!/usr/bin/env bash
# install.sh – installs wirewalker for the current user (no root needed for this step).
#   ./install.sh              install or update
#   ./install.sh --uninstall  remove wirewalker (your favourites, scans and undo history stay)
set -eu
cd "$(dirname "$0")"
BIN="$HOME/.local/bin"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}/wirewalker"      # texts + guides for the window (guides.json)

if [ "${1:-}" = --uninstall ]; then
  rm -f "$BIN/wirewalker" "$BIN/wirewalker-gui" "$BIN/wirewalker-printers" "$APPS/wirewalker.desktop" "$DATA/guides.json"
  echo "wirewalker removed. Favourites (~/.config/wirewalker), scans and undo history (~/.local/state/wirewalker) were kept."
  exit 0
fi

mkdir -p "$BIN" "$APPS" "$DATA"
install -m 755 wirewalker "$BIN/wirewalker"
install -m 755 wirewalker-gui "$BIN/wirewalker-gui"
install -m 755 wirewalker-printers "$BIN/wirewalker-printers"
install -m 644 guides.json "$DATA/guides.json"

# App launcher entry opens the window. Its second action "Terminal menu" opens the text menu:
# with xdg-terminal-exec if present (e.g. Omarchy), otherwise the desktop runs it in its own terminal.
if command -v xdg-terminal-exec >/dev/null; then
  sed 's|^Exec=wirewalker$|Exec=xdg-terminal-exec wirewalker|' wirewalker.desktop >"$APPS/wirewalker.desktop"
else
  sed 's|^Exec=wirewalker$|Exec=wirewalker\nTerminal=true|' wirewalker.desktop >"$APPS/wirewalker.desktop"
fi

echo "✓ wirewalker installed: $BIN/wirewalker (+ window: wirewalker gui)"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "! $BIN is not in your PATH – add it, or run $BIN/wirewalker" ;; esac

# Everything it needs in one go: network tools + the window (Python, GTK4, libadwaita). Asks once, needs sudo.
if [ -t 0 ]; then
  echo
  "$BIN/wirewalker" setup --gui || echo "! Not everything got installed. See what is missing: wirewalker tools"
else
  echo "Next: wirewalker setup --gui   (installs the network tools and the window's packages)"
fi
echo
echo "Start: search 'Wirewalker' in your app launcher (window), or type 'wirewalker' in a terminal (menu)."
