#!/usr/bin/env bash
# install.sh – installs wirewalker for the current user (no root needed for this step).
#   ./install.sh              install or update
#   ./install.sh --uninstall  remove wirewalker (your favourites and scan results stay)
set -eu
cd "$(dirname "$0")"
BIN="$HOME/.local/bin"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"

if [ "${1:-}" = --uninstall ]; then
  rm -f "$BIN/wirewalker" "$APPS/wirewalker.desktop"
  echo "wirewalker removed. Favourites (~/.config/wirewalker), scans and undo history (~/.local/state/wirewalker) were kept."
  exit 0
fi

mkdir -p "$BIN" "$APPS"
install -m 755 wirewalker "$BIN/wirewalker"

# Menu entry: open in a terminal. xdg-terminal-exec if present (e.g. Omarchy), otherwise the desktop's own terminal.
if command -v xdg-terminal-exec >/dev/null; then
  sed -e 's|^Exec=.*|Exec=xdg-terminal-exec wirewalker|' -e 's|^Terminal=.*|Terminal=false|' wirewalker.desktop >"$APPS/wirewalker.desktop"
else
  cp wirewalker.desktop "$APPS/wirewalker.desktop"
fi

echo "✓ wirewalker installed: $BIN/wirewalker"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "! $BIN is not in your PATH – add it, or run $BIN/wirewalker" ;; esac
echo "Start: type 'wirewalker' in a terminal, or search 'Wirewalker' in your app launcher."
echo "On first start it offers to install all the tools it needs in one go (list: wirewalker tools)."
