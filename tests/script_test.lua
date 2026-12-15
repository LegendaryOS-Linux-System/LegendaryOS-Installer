#!/usr/bin/env bash
# Uruchamia WYGENEROWANY skrypt instalacji z podstawionymi (pustymi) bootc/mount/umount/blkid/udevadm/sync,
# po czym sprawdza firstboot.lua prawdziwym interpreterem Lua. Nic nie dotyka prawdziwych dyskow.
# Uzycie: tests/script_test.sh [/tmp/legendaryos-install.sh]   (najpierw uruchom samotest, zeby skrypt powstal)
set -euo pipefail
SCRIPT="${1:-/tmp/legendaryos-install.sh}"
[ -f "$SCRIPT" ] || { echo "brak $SCRIPT - uruchom najpierw samotest"; exit 2; }

W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
mkdir -p "$W/bin" "$W/mnt"
for c in bootc udevadm mount umount sync; do printf '#!/bin/sh\necho "[stub] %s $*" >&2\n' "$c" > "$W/bin/$c"; chmod +x "$W/bin/$c"; done
printf '#!/bin/sh\necho /dev/null\n' > "$W/bin/blkid"; chmod +x "$W/bin/blkid"

# przekierowanie /mnt do katalogu tymczasowego i dysku na /dev/null (blokowy test pomijamy: `test -b`)
sed -e "s#/mnt/legendary-target#$W/mnt#g" -e 's#^test -b .*#true#' "$SCRIPT" > "$W/run.sh"

echo "== uruchamiam skrypt ze stubami =="
PATH="$W/bin:$PATH" bash "$W/run.sh"

F="$(find "$W/mnt" -name firstboot.lua | head -1)"
[ -n "$F" ] || { echo "FAIL: nie powstal firstboot.lua"; exit 1; }
echo "PASS: powstal firstboot.lua"
[ "$(stat -c %a "$F")" = "600" ] && echo "PASS: uprawnienia 600" || { echo "FAIL: uprawnienia"; exit 1; }

LUA="$(command -v lua5.4 || command -v lua || command -v luajit || true)"
if [ -n "$LUA" ]; then
  "$LUA" -e "local t = dofile('$F'); assert(type(t.user)=='string' and t.user~=''); assert(t.password_hash:sub(1,3)=='\$6\$'); assert(type(t.admin)=='boolean'); print('PASS: firstboot.lua laduje sie w Lua: user='..t.user..' tz='..t.timezone)"
else
  echo "SKIP: brak interpretera Lua"
fi
echo "SCRIPT TEST OK"
