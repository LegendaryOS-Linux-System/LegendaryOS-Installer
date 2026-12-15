#!/usr/bin/env bash
# Pelny zestaw testow: budowa (bit build) -> samotest kreatora w trybie headless -> test wygenerowanego skryptu.
# Opcjonalnie (jest xvfb + xdotool + imagemagick): test w prawdziwym oknie.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== 1/4 budowa =="
bit build
BIN="$(find cache/build -maxdepth 2 -type f -name LegendaryOS-Installer | head -1)"
[ -x "$BIN" ] || { echo "nie znaleziono binarki"; exit 1; }

echo "== 2/4 samotest (headless, dry-run) =="
GUI_BACKEND=headless LEGENDARY_DRY_RUN=1 LEGENDARY_SELFTEST=1 "$BIN"

echo "== 3/4 test wygenerowanego skryptu (ze stubami) =="
tests/script_test.sh

echo "== 4/4 test GUI w Xvfb (opcjonalny) =="
if command -v Xvfb >/dev/null && command -v xdotool >/dev/null && command -v import >/dev/null; then
  tests/gui_xvfb.sh "$BIN"
else
  echo "SKIP: brak xvfb/xdotool/imagemagick"
fi
echo "WSZYSTKO OK"
