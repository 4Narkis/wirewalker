#!/usr/bin/env bash
# tests/gui-smoke.sh – opens the window on a virtual screen, visits every page in English and German, takes screenshots.
#   bash tests/gui-smoke.sh [OUTPUT-DIR]     needs: xvfb-run (or Xvfb), ImageMagick (import), GTK4 + libadwaita
# Fails if the window does not start, crashes, or prints a Python error. Changes no network settings.
set -u
cd "$(dirname "$0")/.." || exit 1
OUT=${1:-/tmp/wirewalker-gui-smoke}
mkdir -p "$OUT"
export HOME=$OUT/home WIREWALKER_ENGINE=$PWD/wirewalker GDK_BACKEND=x11 GTK_A11Y=none NO_AT_BRIDGE=1
# the window looks for updates when it opens → give it a folder with a fake newer version (no internet in the test);
# the start page must then show the "⬆ Update 99.0.0" button
mkdir -p "$OUT/updates"
printf '{"version": "99.0.0", "sha256": "%064d", "notes": "99.0.0 – test release"}\n' 0 >"$OUT/updates/wirewalker-latest.json"
export WIREWALKER_UPDATE_SOURCE=$OUT/updates
mkdir -p "$HOME/.config/wirewalker"
printf '192.168.10.199/24  Site A\n10.1.40.199/24  Site B\n' >"$HOME/.config/wirewalker/favourites"

fail=0
for lang in en de; do
export WIREWALKER_LANG=$lang
for page in start guide-printer guide-undo guide-internet guide-slow printers ip cable history tools; do
  name=$page; [ "$lang" = en ] || name="$page-$lang"
  log="$OUT/$name.log"
  # shellcheck disable=SC2016  # $1 $2 $3 belong to the inner bash
  if ! xvfb-run -a -s "-screen 0 1100x720x24" bash -c '
    python3 ./wirewalker-gui "--$1" >"$2" 2>&1 & pid=$!
    sleep 5
    if ! kill -0 "$pid" 2>/dev/null; then echo "WINDOW DIED" >>"$2"; exit 1; fi
    import -window root "$3"
    kill "$pid"' _ "$page" "$log" "$OUT/$name.png" || grep -q -E 'Traceback|WINDOW DIED' "$log"; then
    echo "  FAIL  page $page ($lang)"; sed 's/^/        /' "$log"; fail=1
  else
    echo "  ok    page $page ($lang) (screenshot: $OUT/$name.png)"
  fi
done
done
exit "$fail"
