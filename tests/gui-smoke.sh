#!/usr/bin/env bash
# tests/gui-smoke.sh – opens the window on a virtual screen, visits every page, takes screenshots.
#   bash tests/gui-smoke.sh [OUTPUT-DIR]     needs: xvfb-run (or Xvfb), ImageMagick (import), GTK4 + libadwaita
# Fails if the window does not start, crashes, or prints a Python error. Changes no network settings.
set -u
cd "$(dirname "$0")/.." || exit 1
OUT=${1:-/tmp/wirewalker-gui-smoke}
mkdir -p "$OUT"
export HOME=$OUT/home WIREWALKER_ENGINE=$PWD/wirewalker GDK_BACKEND=x11 GTK_A11Y=none NO_AT_BRIDGE=1
mkdir -p "$HOME/.config/wirewalker"
printf '192.168.10.199/24  Site A\n10.1.40.199/24  Site B\n' >"$HOME/.config/wirewalker/favourites"

fail=0
for page in start guide-printer guide-undo printers ip cable history tools; do
  log="$OUT/$page.log"
  # shellcheck disable=SC2016  # $1 $2 $3 belong to the inner bash
  if ! xvfb-run -a -s "-screen 0 1100x720x24" bash -c '
    python3 ./wirewalker-gui "--$1" >"$2" 2>&1 & pid=$!
    sleep 5
    if ! kill -0 "$pid" 2>/dev/null; then echo "WINDOW DIED" >>"$2"; exit 1; fi
    import -window root "$3"
    kill "$pid"' _ "$page" "$log" "$OUT/$page.png" || grep -q -E 'Traceback|WINDOW DIED' "$log"; then
    echo "  FAIL  page $page"; sed 's/^/        /' "$log"; fail=1
  else
    echo "  ok    page $page (screenshot: $OUT/$page.png)"
  fi
done
exit "$fail"
