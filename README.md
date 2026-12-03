# LegendaryOS-Installer

Instalator **LegendaryOS** — atomowej Fedory (43) z własnym systemem atomowości:
**FastTree** (snapshot → obraz **composefs**/EROFS + **dm-verity**), warstwy pakietów przez **lpm**
i init **zenitd**. Dwie edycje, jedna wspólna logika:

| Edycja | Katalog | Interfejs |
|---|---|---|
| Standard | `standard/` | GUI — Silver + TypeScript/Solid.js (typy: [`@hackeros/silver-types`](https://www.npmjs.com/package/@hackeros/silver-types)) |
| Server | `server-edition/` | TTY — `tui` |

Rdzeń (`main/`) nie ma żadnego UI: model, wykrywanie sprzętu, sieć, profile, **plan instalacji**
i wykonawca w tle (`main/runtime/runner.sh`).

## Co robi instalator (model atomowy)

```
ISO live LegendaryOS
└─ LiveOS/squashfs.img  ──(mount ro)──►  obraz bazowy: system/ state/ tools/ manifest.toml
                                              │  lpm --root /mnt bootstrap
                                              ▼
dysk docelowy
├─ ESP (UEFI, 512 MiB)      /boot/efi   shim + GRUB z pakietów Fedory (Secure Boot działa)
├─ /boot (zawsze osobna)    1 GiB       jądro, initramfs, /boot/grub2/grub.cfg
└─ root (ext4/btrfs/xfs, opcjonalnie LUKS2)
   ├─ state/                mutowalny: etc (=/etc), var, fasttree/ (store, manifesty, obrazy), swapfile
   ├─ system/               pusty punkt montowania — initramfs montuje tu composefs (tylko do odczytu)
   ├─ packages/ tools/ home/
   └─ usr→system, etc→state/etc … (dowiązania zgodności)
```

Kolejność planu (`main/src/plan.h#`):

1. **Partycje** — tryby: wymaż dysk / obok innych systemów (dual-boot, os-prober) / ręcznie; zawsze osobna `/boot`.
2. **Montowanie** `/mnt`, `/mnt/boot`, `/mnt/boot/efi`.
3. **Obraz bazowy** — montowanie `squashfs.img` z ISO, kontrola miejsca, **`lpm bootstrap`**
   (układ katalogów, snapshot FastTree, rekord wdrożenia, composefs + dm-verity, zasiew `/state` i `/tools`),
   bind `/system` na czas instalacji, `fstab` w `/state/etc/fstab`, plik wymiany w `/state/swapfile`.
4. **Konfiguracja** w `/state/etc` (host, locale, klawiatura, strefa, sieć z sesji live, serwer lustrzany
   dla lpm w `/state/etc/lpm/repos.hk`), usunięcie użytkownika i autologowania live.
5. **Rozruch** — jądro do `/boot`, **initramfs z modułem dracut `legendary-root`**
   (montuje `/state/fasttree/deployments/<tag>.erofs` i wiąże go ro w `/system`), GRUB
   (`rd.legendary=1 init=/sbin/init`, wpis rescue, os-prober przy dual-boot), crypttab przy LUKS.
6. **Konta** — `useradd -R`, hasła haszowane `sha512` (przez plik sekretów 0600, nigdy w planie/logu), sudo (wheel).
7. **Warstwy profilu** (`lpm install`, wymaga sieci, błąd nie przerywa) i opcjonalne `lpm tools update`.
8. **Sprzątanie** — `sync`, odmontowanie, zamknięcie LUKS.

Profil to lista pakietów Fedory dokładanych jako **warstwa** niezmiennego obrazu (każdą można cofnąć: `lpm rollback`).
Własne profile: `/etc/legendaryos-installer/profiles.conf` (`id|etykieta|opis|pakiet1 pakiet2 …`),
własne serwery: `/etc/legendaryos-installer/mirrors.conf` (`id|etykieta|baza URL drzewa Fedory`).

## Układ repozytorium

```
Bit.hk, build.hl            workspace Bit (main, standard, server-edition)
main/
  runtime/runner.sh         wykonawca planu (POSIX sh) — źródło prawdy, osadzane w binarce
  runtime/test/run.sh       testy runnera z atrapami poleceń (bez roota i dysków)
  src/                      model, plan, profiles, network, validate, system_scan, config_io, installer_run, …
  src/runner_embed.h#       WYGENEROWANE z runner.sh (tools/embed.h# runner)
standard/
  src/main.h#               komendy mostu Silver (cienka warstwa JSON ↔ rdzeń)
  src/frontend_embed.h#     WYGENEROWANE (tools/embed.h# frontend)
  frontend/                 TypeScript + Solid.js (esbuild), test dymny w jsdom
server-edition/src/         interfejs TTY (tui)
tools/embed.h#              generator: frontend|runner|all [ROOT] [--check]
```

## Protokół wykonawcy

`installer_run::start` zapisuje do `/run/legendaryos-installer/`: `plan.tsv` (`flagi⇥etykieta⇥polecenie`; flagi:
`c` miękki błąd, `s` sekret, `a` także przy wznawianiu), `secrets` (0600), `runner.sh` — i uruchamia
`setsid sh runner.sh <resume>`. Interfejs odpytuje `status`, `results.tsv`, `error.txt`;
`checkpoint` + `checkpoint.sha` pozwalają wznowić **dokładnie ten sam plan** po błędzie. Log:
`/var/log/legendaryos-installer.log`.

## Budowanie i testy

```sh
sh main/runtime/test/run.sh                         # testy runnera
cd standard/frontend && npm install && npm run typecheck && npm test
h# run tools/embed.h# all .                         # po zmianie runner.sh / frontendu
h# run tools/embed.h# all . --check                 # czy pliki generowane są aktualne
bit build --release                                 # binarki: standard i server-edition
```

Typy `window.silver` pochodzą z pakietu npm `@hackeros/silver-types` (devDependency + `"types"` w `tsconfig.json`) —
nie ma już lokalnej kopii `silver.d.ts`.

## Wymagania systemu live (ISO)

Pakiety dodane do `package-list/legendary.list` w repozytorium LegendaryOS: `grub2-efi-x64`, `shim-x64`,
`grub2-pc-modules`, `grub2-tools`, `parted`, `gdisk`, `dosfstools`, `e2fsprogs`, `xfsprogs`, `btrfs-progs`,
`efibootmgr`, `os-prober`, `openssl`; moduł dracut `90legendary-root` (`files/usr/lib/dracut/modules.d/`)
oraz komenda `lpm bootstrap` (repozytorium lpm).

## Znane ograniczenia

- Ścieżka rozruchu (initramfs → composefs → zenitd) została sprawdzona statycznie i na atrapach — **przetestuj na maszynie wirtualnej** przed użyciem na prawdziwym dysku.
- Pierwsze wdrożenie przechowuje obraz dwukrotnie (chunki FastTree + obraz EROFS); instalator wymaga ok. 2,5× rozmiaru obrazu + 1 GiB wolnego miejsca.
- Tylko x86_64.

Licencja: GPL-3.0.
