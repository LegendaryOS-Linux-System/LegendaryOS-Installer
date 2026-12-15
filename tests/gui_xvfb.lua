#!/usr/bin/env bash
# Test end-to-end w PRAWDZIWYM oknie pod wirtualnym X11: klika i wpisuje jak uzytkownik, robi zrzuty ekranu
# i sprawdza, ze dry-run zapisal skrypt. Wymaga: xvfb, xdotool, imagemagick (import).
# Uzycie: tests/gui_xvfb.sh [/sciezka/do/binarki]   (domyslnie ./build/LegendaryOS-Installer)
# Wspolrzedne dotycza okna 940x660 (WIN_W x WIN_H w src/main.h#) - zmien je, jesli zmienisz uklad.
set -u
BIN="${1:-./build/LegendaryOS-Installer}"
OUT="${OUT:-/tmp/legendary-shots}"; mkdir -p "$OUT"
export DISPLAY=:99
rm -f /tmp/legendaryos-install.sh
Xvfb :99 -screen 0 1280x800x24 >/dev/null 2>&1 & XP=$!
sleep 2
GUI_BACKEND=x11 LEGENDARY_DRY_RUN=1 "$BIN" >/tmp/legendary-gui.log 2>&1 & AP=$!
sleep 4
shot()  { import -window root -crop 940x660+0+0 +repage "$OUT/$1.png"; }
click() { xdotool mousemove "$1" "$2" click 1; sleep 0.8; }
NEXT_X=877; NEXT_Y=616
for i in 1 2 3 4; do click $NEXT_X $NEXT_Y; done        # witaj -> kontrola -> edycja -> srodowisko -> dysk
click 583 478                                            # dysk demo /dev/sdx
click $NEXT_X $NEXT_Y; click $NEXT_X $NEXT_Y             # jezyk i czas -> konto
click 685 128; xdotool type --delay 40 "jan"; sleep 0.4
click 685 223; xdotool type --delay 40 "Tajne-haslo-123"; sleep 0.4
click 685 270; xdotool type --delay 40 "Tajne-haslo-123"; sleep 0.4
click $NEXT_X $NEXT_Y; shot summary                      # podsumowanie
click 263 392                                            # zgoda na skasowanie dysku
click 860 616; sleep 1; shot install                     # Zainstaluj (dry-run)
kill $AP $XP 2>/dev/null
RC=0
if grep -q 'user = "jan"' /tmp/legendaryos-install.sh 2>/dev/null; then echo "PASS: klikniecia -> dry-run zapisal skrypt dla uzytkownika jan"; else echo "FAIL: brak skryptu z uzytkownikiem jan"; RC=1; fi
if grep -q 'Tajne-haslo-123' /tmp/legendaryos-install.sh 2>/dev/null; then echo "FAIL: jawne haslo w skrypcie"; RC=1; else echo "PASS: jawnego hasla nie ma w skrypcie"; fi
echo "zrzuty: $OUT"; exit $RC
