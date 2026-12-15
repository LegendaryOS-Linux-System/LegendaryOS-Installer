# LegendaryOS Installer

Graficzny instalator LegendaryOS (Fedora atomic / bootc), napisany w **H#** z użyciem **oficjalnej biblioteki `gui`
z bit.io** przez hlib (`use "hlib -> gui"`). Zależność od `lgui` została usunięta.

## Budowa i uruchomienie

```sh
bit build                       # pobiera `gui` z indeksu bit.io i buduje jego fasadę C-ABI dla H# (pierwszy raz kilka minut)
sudo ./cache/build/debug/LegendaryOS-Installer
```

Bez roota kreator działa tylko w trybie podglądu: `LEGENDARY_DRY_RUN=1` (generuje skrypt `/tmp/legendaryos-install.sh`
i niczego nie uruchamia; dodaje też dysk demo `/dev/sdx`).

`Bit.hk` ustawia `platform => linux-x86_64-gnu`, bo natywna biblioteka `gui` jest budowana dla glibc.
Potrzebne: Rust ≥ 1.86 (cargo), `clang` lub g++, `lsblk`, `openssl`, `bootc` (tylko do prawdziwej instalacji).

## Co nowego (0.2.0)

- Oficjalne `gui`: model `drzewo → App_frame1 → komunikaty → przebudowa`, poprawna własność uchwytów (`*_free`).
- Nowy układ: pasek boczny z krokami, 9 ekranów, motyw tokyo, przełącznik PL / EN.
- **Kontrola systemu**: root, bootc, UEFI/BIOS, RAM, sieć (sprawdzana w tle).
- **Dysk**: lista z rozmiarem, modelem, znacznikiem USB i punktami montowania; dysk z działającym systemem jest zablokowany; odświeżanie listy.
- **Język i czas**: locale, układ klawiatury, strefa czasowa (tylko wartości z list – nic z pola tekstowego nie trafia do skryptu).
- **Konto**: walidacja nazwy (w tym nazwy zarezerwowane), minimum 8 znaków hasła, wskaźnik siły, „pokaż hasło”, opcje: sudo, SSH, autologin.
- **Instalacja**: pasek postępu i licznik kroków `[n/5]` na podstawie logu na żywo, spinner, log w `/tmp/legendaryos-install.log`.
- `firstboot.lua` rozszerzony o `locale`, `keymap`, `timezone`, `admin`, `ssh`, `autologin`.
- Bezpieczeństwo: hasz hasła (`openssl passwd -6`) liczony z pliku utworzonego pod `umask 077`, jawne hasło czyszczone ze stanu
  i nigdy nie trafia do skryptu; hasz walidowany; ponowna pełna walidacja tuż przed instalacją.

## Testy

```sh
tests/run.sh                                  # wszystko
GUI_BACKEND=headless LEGENDARY_DRY_RUN=1 LEGENDARY_SELFTEST=1 ./cache/build/debug/LegendaryOS-Installer
```

- **samotest** (`src/selftest.h#`, 75 sprawdzeń): logika modelu, przejście całego kreatora tymi samymi komunikatami, które wysyłają widgety
  (w tym próby wstrzyknięcia), renderowanie każdego ekranu w PL i EN przez prawdziwe `gui`, zadanie w tle, treść wygenerowanego skryptu;
- `tests/script_test.sh`: uruchamia wygenerowany skrypt ze stubami `bootc/mount/...` i ładuje `firstboot.lua` w Lua;
- `tests/gui_xvfb.sh`: klika i wpisuje w prawdziwym oknie pod Xvfb.

**Uwaga:** prawdziwa instalacja na dysku (`bootc install to-disk`) nie była uruchamiana – testowane są wszystkie kroki wokół niej.

## Struktura

```
Bit.hk              manifest (zależność: gui => newest)
src/main.h#         pętla główna
src/wizard.h#       logika kreatora (update, zadania w tle, start instalacji)
src/screens.h#      ekrany
src/ui.h#           klocki interfejsu i CSS
src/state.h#        stan i walidacja końcowa
src/model.h#        dyski, walidacja, generator skryptu
src/selftest.h#     samotest
tests/              run.sh, script_test.sh, gui_xvfb.sh
```
