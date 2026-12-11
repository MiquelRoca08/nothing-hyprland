# Changelog

History of the setup: what changed, what broke and what was tried. The guides in this folder
describe how things work **now**; this file keeps the past, grouped by area, for when a problem
comes back or a decision needs its background. Dates are from September 2026.

## Repository

- **29 Sep — Everything renamed to English.** Files, commands and data that had Spanish names now
  use English ones:
  - Installer: `instalar/` → `installer/`, modules `10-packages`, `20-aur`, `30-services`,
    `40-links`, `50-appearance`, `60-system`, `70-boot`, `80-login`; `paquetes*.txt` →
    `packages*.txt`, `enlaces.txt` → `links.txt`; `privado/` → `private/` (the `links` module
    renames the old folder if it finds it).
  - `~/.local/bin`: `bloquear` → `lock-screen`, `captura` → `screenshot`, `grabar` → `record`,
    `compartir-pantalla` → `share-picker`, `menu-atajos` → `menu-keybinds`, `menu-atras` →
    `menu-back`, `paquetes` → `packages`; subcommands too (`screenshot screen|region|window|text`,
    `record --audio --mic --stop`, `webapp create|remove|open`, `tui create|remove`,
    `packages remove|remove-flatpak`, `menu run|--entries|--all-entries|--from-main`). Web app and
    TUI launchers made by older versions (`webapp abrir`, `X-Creado-Por`) still work.
  - Shell scripts: `update.sh`, `storage.sh`, `apps.sh`, `brightness.sh`, `fonts.sh`,
    `printers.sh`, `mouse.py`, `theme.sh` (`apply|list|save|remove|catalog`); `quickshell/temas/`
    → `themes/`; generated files `theme.css` / `conf/theme.lua`; data in
    `~/.local/share/quickshell/theme/current.json` and `tasks.json`. `scripts/migrate.sh` moves the
    old data on the next shell start.
  - Elephant menus `system.lua`, `systemsearch.lua`, `wallpapers.lua`; `nvim/plugin/clipboard.lua`;
    `/etc/pam.d/quickshell-lock-face`; `scripts/boot-logo.py`; the Hyprland submap `capture`;
    template placeholders `@USER@` and `@ROOT_PARTUUID@`; the agent skill `system`.
  - `scripts/snapshots-setup.sh`: `phase1|phase2|phase3|cleanup` (the old names still work as
    aliases), confirmation word `DELETE`, the temporary entry «Rescue (old root)», top level mounted
    at `/mnt/btrfs-top`, backup `limine.conf.before-snapshots`.
  - OCR no longer installs Spanish data by default: English plus any installed
    `tesseract-data-<lang>`.
  - Removed: `scripts/migrar-privado.sh` (one-off migration, done) and the `~/Documents/SYSTEM.md`
    link. The `links` and `system` modules remove the stale links and `/etc` files left behind.
- **30 Sep — Idle lock was broken by the rename.** `Config.qml` still wrote `lock_cmd = bloquear`
  into `hypridle.conf`, and the power menu and Settings' «Lock» still ran `bloquear`: after the
  rename that command no longer existed, so idle and suspend did not lock (the screen turned off
  and on waking the session was open, no password) and those buttons did nothing. Now
  `lock-screen`. After a rename, `grep -rw <old name>` the repo.
- **28–29 Sep — Language support.** Shell, menus, scripts and installer moved to English source
  texts with a Spanish dictionary (`i18n/es.js`, `i18n/i18n.sh`). Menu settings saved with the old
  Spanish entry names are renamed once by `Config.migrateMenu()`.
- **Private data out of git.** Machine data became templates filled in by the installer; the
  user's own non-redistributable files moved to `private/` (git-ignored).
- **12 Oct — Haiku helper subagent.** `home/.claude/agents/haiku-helper.md` (linked to
  `~/.claude/agents/`) runs quick, mechanical jobs (finding files, grep, reading logs, renames,
  one-line edits, running a command) on Haiku, which uses less of the plan's limit than Opus. Its
  description says "Use proactively" so Claude delegates by itself. The routing note that makes
  delegation more reliable stays out of the repo, in each machine's `~/.claude/CLAUDE.md`, so
  installing these dotfiles does not replace anyone's global instructions.

## Shell (Quickshell)

- **Origin.** The desktop started from illogical-impulse (end-4's dots), which was later removed
  completely in favour of an own shell: its ~1000 installed files, its cloned repo and config, the
  15 `illogical-impulse-*` metapackages and ~100 orphans. About 50 packages it had re-marked as its
  dependencies (Hyprland, NetworkManager, PipeWire, the portals…) were protected first so they
  were not removed. The official `quickshell` 0.3.1 and `adw-gtk-theme` replaced it.
- **26 Sep — Own lock screen** replaced hyprlock (kept as a fallback), with Howdy face unlock.
  Tested with `qs ipc call lock test` (face unlock in ~1.3 s).
- **27 Sep — Settings redesign:** sidebar with categories, shared components; new pages for
  Keybinds, Storage, Printers, Themes (with the base16 catalog), Wallhaven search, Fonts,
  Hyprland, Apps and DNS in Wi-Fi.
- **Brightness fix.** `brightnessctl` picked the fake `nvidia_0` backlight instead of
  `amdgpu_bl1`, so keys and slider did nothing; brightness also only reached the internal panel.
  `scripts/brightness.sh` now picks the backlight of the GPU the panel is on and uses DDC/CI for
  external monitors. The Settings slider used to spawn many `ddcutil` processes at once and slowed
  the whole system; it now sends one at a time.
- **7 Oct — Invisible text selection in Firefox.** adw-gtk3 paints selections as
  `alpha(@accent_bg_color, 0.25)`; with the white accent, white at 25 % on white pages. `theme.sh`
  now adds `selection { background-color: sel; color: selText; }` to GTK's `theme.css`.
- **17 Oct — Bluetooth headset connecting and dropping at once.** A Nothing Ear with multipoint
  connected and disconnected immediately. `bluetoothctl info` showed `Trusted: yes` but
  `Paired: no`: `SettingsBluetooth` set `trusted` before `pair()`, so a failed pairing left a
  device BlueZ accepts but cannot authenticate. Now it trusts and connects only after `paired`,
  untrusts on failure, and marks keyless devices to pair again (see QUICKSHELL.md → Settings).
- **Input options** moved from `conf/input.lua` into Settings (`settings.json` →
  `conf/shell-settings.lua`).

## Hyprland

- **Ableton windows opening off-screen (2026-12-06).** Wine asks for remembered absolute positions
  that fall in the empty zone above eDP-1. Added the `ableton-center` rule in `conf/rules.lua`
  (float + center). See [HYPRLAND.md](HYPRLAND.md#ableton-wine-windows-off-screen).
- **Wallpaper missing on the external monitor (2026-11-20).** The `qs-wallpaper` layer on `DP-9`
  existed but stayed at alpha 0 (`hyprctl layers` → `a: 0`) while the bar and corners showed: its
  fade-in got stuck during the hotplug modeset (`page-flip on DP-9 cancelled by modeset`). Fix: layer
  rule `wallpaper-no-anim` (`no_anim`) in `conf/rules.lua`.
- **Modular config.** The monolithic `hyprland.lua` was split into `conf/*.lua` modules.
- **`input.lua` fix.** The CS2 scroll rule used `o.window(...)`, an Omarchy helper that does not
  exist here, and stopped the rest of the file from loading. Now `hl.window_rule(...)`. A duplicate
  3-finger gesture was removed.
- **XWayland scaling.** With `force_zero_scaling = true` (illogical-impulse's default) X11 apps
  were tiny on the scale-2 panel. Tried and dropped: `STEAM_FORCE_DESKTOPUI_SCALING` (ignored by
  the current client), `-forcedesktopscaling` (integers only), per-monitor scaling at launch or an
  automatic restart when moving monitors (worked, but the simple option won).
- `SUPER+SHIFT+S` changed from "move to special workspace" to region capture.
- **Per-machine monitors and own autostart apps.** `conf/monitors.lua` left git (it had the
  reference laptop's `eDP-1`/`DP-9`): the `links` module creates it on each machine from the previous
  Hyprland config (`monitor=`, `monitorv2`, `hl.monitor`), the running session or a fallback rule,
  and `hyprland.lua` falls back to "preferred, auto, auto" without it. The previous config's
  `exec-once`/`exec` commands go to `conf/autostart-local.lua` (not in git), run by `autostart.lua`;
  what this desktop already provides is written commented out. Both by `installer/hypr-import.py`.
- **Emergency mode after `git pull`.** Hyprland's reload on save ran while git was rewriting
  `hyprland.lua` («cannot open …/hyprland.lua», no keybinds) and did not reload again. The repo's
  `.githooks/post-merge` (and `post-rewrite`) now run `hyprctl reload` when a pull changes
  `home/.config/hypr`; the `links` module enables them (`core.hooksPath`).
- **The interface language is the system locale.** Settings → System → Language no longer has its
  own setting (`language` in `settings.json`, with "Automatic"): it sets `LANG` in
  `/etc/locale.conf` (`scripts/locale.sh`, with `localectl`), and the shell and the scripts read it
  from that file, so they change at once. The Settings window title is now «Settings» (was
  «Ajustes», matched by `conf/rules.lua`).
- **Safe autologin and `./install.sh uninstall`.** greetd's autologin now goes through
  `/usr/local/bin/autologin-session`, which only starts Hyprland if the dotfiles' config that locks
  the session is in place: deleting the repo folder used to leave an autologin with nothing to lock
  it. New `uninstall` module (only by name): user services, links (restoring the `.bak` copies),
  autologin, `~/.bashrc` prompt line, generated theme files, gsettings, and optionally SDDM and the
  shell's data.
- **Menu entries hidden when their program is missing:** Record, Text (OCR), Flatpak and Firmware
  (`REQUIRES` in `menu`); the keybinds that still reach them notify instead of failing silently.
- **Bluetooth and Printers hidden when not installed.** Settings pages can say which package they
  need (`needs` in `Config.settingsTree`: `bluez`, `cups`); `Config` checks them with `pacman -Qq`
  and the sidebar, search and `qs ipc call settings open` use the filtered tree.
- **Bar aligned with Settings and the menu.** Clickable modules get a hover background
  (`BarHover.qml`, like `IconButton`); the active workspace, the power menu's hover and the share
  picker's selection and main button are red (`Theme.sel`) instead of white (`Theme.accent`, which
  is now only the OSD level); the bar's panels use the cards' radius (14) instead of Hyprland's
  rounding; same spacing (14) in every zone.
- **Optional features in the installer.** New first module, `features`: `features.txt` groups
  what the desktop does not need (Bluetooth, printers + Avahi, Howdy, ASUS tools, DDC/CI, Flatpak,
  WebApps, Spotify, OCR, recording, fwupd) with its packages, services and `system/` files. They
  are picked in fzf like the menu's Install / Remove (a numbered list if fzf is not installed yet). The
  ones you leave out go to `excluded-features.txt` (not in git): `packages`/`aur` skip their
  packages, `services` their services (and the i2c group for DDC/CI), `system` their files; if
  installed, their services are disabled and their packages removed with `pacman -Rns`, keeping
  any that a package outside the feature still requires. Howdy's PAM lines use `-auth`, so
  removing it does not break `sudo` or the lock screen.
- **Flatpak in `arch-update`.** The bar and Settings counted Flatpak updates, but `arch-update`
  (what the menu and Settings → Updates run) only did pacman and the AUR, so they were never
  applied and the count stayed. New step 7: `flatpak update` of the system installation (as root:
  `packages flatpak` installs with sudo, and the desktop has no polkit agent) and of the user's
  (as the user), then unused runtimes; `--no-flatpak` skips it. The Home count was also cached for
  10 minutes: `UpdateService` now checks again whenever a Settings or menu terminal finishes.
- **walker and hyprlock translated.** walker's "No results", "Restart walker" and "Search…" come
  from `config.toml.template` through `walker-config` (run by `walker.service` on start; the
  generated `config.toml` is not in git); the fallback hyprlock gets a translated copy of its
  config ("PASSWORD") and the system `LANG` from `lock-screen`.
- **`steam`, `rog-control-center` and `discord` left `conf/autostart.lua`** (they were the reference
  laptop's own apps): the repo only starts the desktop; personal apps go in `conf/autostart-local.lua`.

## Launcher and menu (walker)

- **24–25 Sep — Built in seven phases** after Omarchy 3.8.4: 0 `arch-update`; 1 walker and elephant
  config; 2 theme; 3 startup, services, `PATH` and pacman hook; 4 menu, screenshots, recording and
  wallpapers; 5 helpers; 6 keybinds; 7 verification. Later: search in the main menu, Backspace in
  submenus, fzf package installer with Flatpak, web apps and TUIs, "About", `SUPER+Escape`.
- **First failure:** walker showed "No Results" because only the `elephant-bin` core was installed,
  without providers.
- **27 Sep — Renderer.** walker used `GSK_RENDERER=cairo` (like Omarchy, to avoid NVIDIA issues),
  which left stray white dots from the previous frame when results changed. Now `ngl`.
- **28 Sep — Theme follows Settings.** Before: radius 18, hint text in Doto capitals and the
  selected entry inverted in white. Rows are fixed at 44 px (the subtitle used `font-size: 0`,
  which Pango can treat as the default size) and the main menu gets 6 px of slack (at scale 1.8
  rows could end up taller and clip the last section).
- **27 Sep — Menu editable from Settings** (hidden entries, order, custom entries).
- **30 Sep — Slow main menu.** Opening it and every keystroke waited ~150 ms: `menus/system*.lua`
  had `Cache = false`, so elephant ran `menu --entries` on each query, and that took ~135 ms (two
  `$(…)` subshells per entry for the translations, three `jq`). Now the translations read `I18N`
  directly and one `jq` reads the three lists (~30 ms), and the menus (also `wallpapers.lua`, ~18 ms)
  are cached with `RefreshOnChange` on folders (<1 ms per query). A cache in a Lua variable did not
  work (elephant does not keep the globals) and file watches were lost after an atomic save.
- **30 Sep — `elephant-archlinuxpkgs-bin` removed.** No set or prefix used it, and on every start it
  rewrote `~/.cache/elephant/archlinuxpkgs.json` (~90 MB): elephant peaked at ~740 MB (~180 MB
  without it). Startup time did not change (~1.2 s).

## Login and lock

- **SDDM black screen → greetd.** On boot the laptop panel stayed black with SDDM: it uses X11,
  and X11 picked the NVIDIA GPU (no visible outputs at boot) as primary while the panel is on the
  AMD one. An `OutputClass` with `PrimaryGPU "yes"` for the AMD GPU made it worse
  (`modeset(G0): Failed to create pixmap`, the greeter stopped accepting the password) and was
  reverted from a tty. Replaced by greetd autologin plus an immediate lock (hyprlock at first, the
  shell's lock screen since 26 Sep).

## Boot

- **28 Sep — Plymouth tried and disabled.**
  - The boot hung on the logo ("A start job is running for Hold until boot process finishes up"):
    a drop-in made greetd `Conflicts=plymouth-quit.service` while `greetd.service` is
    `After=plymouth-quit-wait.service`, so they waited for each other.
  - The logo was twice as big (HiDPI ×2); `DeviceScale=1` was not enough, it needed
    `plymouth.force-scale=1`.
  - The external monitor on the NVIDIA GPU had no picture: Hyprland's log repeated
    `drm: Cannot commit when a page-flip is awaiting`. Neither a DPMS cycle nor dropping
    `--retain-splash` helped; `plymouth.enable=0` did. `nvidia-drm` loads after the root is mounted,
    Plymouth picks the output up and leaves it in a state Hyprland does not recover from.
  - It came back later through a typo on the kernel line (`plymouth.enable)0`). Since then
    `plymouth-start.service` is also masked. The installer removes the test drop-ins
    (`greetd.service.d/plymouth.conf`, `plymouth-quit.service.d/retener.conf`).
- **29 Sep — Limine menu without branding.** Until then it showed the logo and the laptop's model
  name at the bottom and "archlinux" at the top; now only the dot grid and box. The `boot` module
  empties `interface_branding` in an existing `/boot/limine.conf`.
- **UKI splash** replaced the Arch logo (`splash-arch.bmp`) with the dot-matrix logo.

## External monitor without picture

It happened several times with different causes:

1. **23 Sep — Not detected by the kernel** (`card0-DP-9` `disconnected`, `nvidia ... Cannot find
   any crtc or sizes`): physical (cable, input or the monitor's deep sleep).
2. **24 Sep — Detected, no picture**, no errors in Hyprland's log. A DPMS off/on cycle made the
   link renegotiate (see [HARDWARE.md](HARDWARE.md)).
3. **28 Sep — Plymouth** (see Boot).

## Snapshots and updates

- **btrfs migration.** The root used to be the whole volume without subvolumes;
  `scripts/snapshots-setup.sh` moved it to `@`/`@home` in phases. The first run of phase 1 was
  interrupted (`rm --one-file-system` does not delete nested subvolumes); running it again redid
  the half-made subvolumes.
- **24 Sep — Incident in the cleanup phase.** Its first version listed the old root's nested
  subvolumes with `btrfs subvolume list -o "$TOP/<dir>"`, which for a plain directory lists the
  children of the top level, so it deleted `@home` while mounted (`findmnt /home` showed
  `[/@home//deleted]`, new writes became 0-byte files). Recovered by creating a new `@home` and
  copying the still-mounted home into it; a few caches written in between were lost. The script now
  lists every subvolume once, keeps only those under the old root by path, shows them before asking
  and aborts on `@`, `@home`, anything inside them or anything mounted. The temporary rescue boot
  entry (which could no longer boot a half-deleted old root) was removed by hand afterwards.
- **Snapshots piled up.** An earlier `arch-update` created snapshots without `-c number` and
  without `cleanup`, so they accumulated (with their Limine entries). Fixed; remove leftovers with
  `sudo snapper -c root delete <n>`.
- **27 Sep — Limine left unsigned** (`BOOTX64.EFI`, `BOOTIA32.EFI`) after the first real
  `arch-update`, with no package updated: something rewrote it without going through
  `zz-sbctl.hook` (suspect: limine-snapper-sync or limine-entry-tool while creating the snapshot,
  unconfirmed). `arch-update` and `snapshot.sh` now run `sbctl sign-all` when they see unsigned
  files.
- **27 Sep — `arch-update` questions became buttons**, and `--menu` mode (waits for a Close button,
  exits with 200).

## Hardware and system (see [HARDWARE.md](HARDWARE.md))

- **11 Dec — Caps Lock turning on by itself, LED off.** Hyprland keeps caps per keyboard; the
  built-in ITE keyboard had caps on (`capsLock: true`, `input27::capslock` at 0) while the
  external one was in use, so it showed up after any key or Fn hotkey from the laptop. Added
  `caps-lock-sync` (`system/usr/local/bin/`, `caps-lock-sync.service`, enabled by the `services`
  module), which mirrors Caps Lock presses to every keyboard.
- **11 Dec — Microphone volume back to 100%.** WirePlumber keeps one volume per port: the jack mic
  route (never adjusted, so `default-source-volume` = 100%) took over from the internal mic when
  something was plugged in. Added the WirePlumber script `shared-input-volume.lua` and its
  `wireplumber.conf.d` drop-in (one input volume per card), linked in `links.txt`. Verified: it
  loads and puts the stored volume on the route WirePlumber restores. The reset on login was
  **Discord**'s automatic gain control, which sets the system mic to 100% when it opens it:
  verified with only Discord running (100% after `systemctl --user restart wireplumber`) and
  gone with the "Studio" input profile. Documented in [HARDWARE.md](HARDWARE.md).

- **29 Nov — btop kept the dGPU awake.** Its NVML polling woke the GPU every 2 s. Added
  `home/.config/btop/btop.conf` (`shown_gpus = "amd intel"`) and linked it in `links.txt`.
  Verified: btop open, dGPU `suspended`; with Firefox playing video too, ~13 W instead of ~18 W.
- **29 Nov — Firefox kept the dGPU awake.** With runtime D3 working the dGPU still woke up while
  watching video: Firefox's RDD process decoded on NVIDIA (`libva-nvidia-driver`), ~10 W of an
  ~18 W total. `conf/env.lua` now sets `MOZ_DRM_DEVICE` to the iGPU's render node;
  `conf/autostart.lua` imports it into the user services.
- **29 Nov — dGPU still on: driver bug with kernel 7.3.** After the fix below the driver still said
  `Runtime D3 status: Not supported`: 620.73.04 opens the PCI `config` file from a kthread, which
  has an empty root on 7.3. Added `system/etc/dkms/nvidia.conf` and
  `system/etc/dkms/nvidia/patches/0001-nv-pci-sysfs-config-kernel-7.3.patch` (CachyOS's
  `scoped_with_init_fs()` fix, rebased on 620.73.04), applied only while it still applies. Needs
  `nvidia-open-dkms` + `linux-headers` instead of `nvidia-open`. Verified: `Enabled (fine-grained)`
  and `suspended` with no external monitor. Hyprland holding `/dev/nvidia0` does not block it; an
  app with a CUDA context does (here `tesela`, which probes NVENC on start).
- **30 Nov — Spotify dim and grey on the eDP.** With forced HDR (`cm = "hdr"`) Spotify missed the
  SDR boost other windows get; most likely the color space Chromium declares is not one Hyprland
  boosts (not checked). Added `--disable-features=WaylandWpColorManagerV1` to
  `home/.config/spotify-launcher.conf`.
- **29 Nov — NVIDIA dGPU always on.** It never suspended, even in `power-saver`:
  `power/control` was `on` and the driver had runtime D3 disabled by default. Added
  `system/etc/modprobe.d/nvidia-pm.conf` (`NVreg_DynamicPowerManagement=0x02`) and
  `system/etc/udev/rules.d/80-nvidia-pm.rules` (`power/control=auto`). Not related to HDR (eDP-1
  is on the AMD GPU).
- **27 Nov — Internal OLED brightness / HDR (experiment, discarded).** The screen felt dim at
  100 %; it was already at its SDR maximum. Forcing HDR on eDP-1 (`supports_hdr = 1`, `cm = "hdr"`,
  `sdr_max_luminance = 500`, low `sdr_min_luminance`, `sdr_eotf = "gamma22"`) looked grey and
  washed out in every combination: the panel's EDID has no PQ EOTF. Reverted, but the panel stayed
  stuck (ignored the backlight, oversaturated, crushed dark greys) until a full power off; see
  HARDWARE.md. During that state eDP-1 was switched from `cm = "dcip3"` to `"dp3"` (kept).
- **27 Nov — Brightness keys with forced HDR on the eDP.** With `cm = "hdr"` the panel ignores
  the backlight, so the keys did nothing. `scripts/brightness.sh` now scales `sdrbrightness` in
  `monitors.lua` when the monitor's preset is `hdr`.
- **27 Nov — Settings → Displays dropped color management.** Apply rewrote `hl.monitor` without
  `cm` and the `sdr*` values. **28 Nov:** the first fix (rebuilding them from `hyprctl monitors`)
  still dropped `supports_hdr`, which Hyprland does not report: forced HDR fell back to `srgb` and
  the brightness keys stopped working. `MonitorForm.block(old)` now keeps every key it does not
  manage from the monitor's existing block, as written.

- **G14 audio.** The speakers sounded muffled and volume keys did nothing; a wired headset's mic did
  not show up. A first fix, WirePlumber's `api.alsa.soft-mixer` with the hardware mixer fixed at
  100 %, broke headphones (the "Headphone" control stayed at 0) and was removed in favour of the
  kernel quirk applied through a driver patch.
- **26 Sep — Face unlock in `sudo`** (Howdy); `dark_threshold` raised to 95 because enrolment
  failed with "All frames were too dark". `howdy` 2.6.1 and `howdy-beta-git` were dropped for
  `howdy-git`.
- **26 Sep — Default browser.** After installing chromium (for web apps) it started opening links
  and PDFs: with no saved preference xdg takes the first entry of `mimeinfo.cache`, which is
  alphabetical. Firefox is now set explicitly.
- **28 Sep — Nautilus "ServiceUnknown"** when opening a drive's properties externally: the button
  calls Disks over D-Bus; `gnome-disk-utility` added to `packages.txt`.
- **Cursor:** Bibata-Modern-Ice → XCursor-Pro-Dark → Win11-Fluent-Dark (26 Sep, from `private/`).
  Its hand cursor had no 64 px size, so at scale 2 it looked 25 % smaller than the arrow; a 64 px
  one was made by downscaling the 96 px one (27 Sep). Cursor size went from 24 to 32.
- **27 Sep — UI font** NotoSans Nerd Font → JetBrainsMono Nerd Font; Alacritty palette with red
  accents and muted colours; new bash prompt.
- **11 Oct — Modrinth App laggy.** The package's wrapper disables WebKit's DMA-BUF renderer on any
  NVIDIA machine and the UI rendered on the dGPU. New `home/.local/bin/modrinth-app` runs it on
  the Mesa iGPU with the DMA-BUF renderer (see HARDWARE.md, "Hybrid graphics").
- **11 Oct — Mouse wheel in games.** The M705's hi-res wheel made CS2 switch several weapons per
  detent and small bumps moved the Minecraft hotbar. New libinput quirk
  `system/etc/libinput/local-overrides.quirks` (no `REL_WHEEL_HI_RES` on the M705); CS2's
  `scroll_mouse` 0.6 → 1.0 and a new Minecraft rule in `conf/input.lua`.
- **12 Oct — Minecraft still missed wheel detents.** The kernel reported every detent, but XWayland
  received 0.6-step scrolls: the rule's `title = "^Minecraft"` never matched, because Hyprland
  matches rule patterns against the whole string. Now `class = "Minecraft.*"` in `conf/input.lua`.
- **8 Nov — Cable plugged in but traffic on Wi-Fi.** The USB Ethernet adapter was linked and got an
  IP by DHCP, but the lease arrived with no gateway (`IP4.GATEWAY: --`), so no default route was
  installed for the cable and everything went out over Wi-Fi. `nmcli connection up` on the Ethernet
  fixed the lease (Ethernet metric 100 then beat Wi-Fi's 600). New dispatcher script
  `system/etc/NetworkManager/dispatcher.d/90-ethernet-force-reconnect` does this automatically, once
  per plug-in, whenever an Ethernet interface comes up without a default route (see SYSTEM.md,
  "Networking").

## Open items

Things not yet verified on real hardware:

- Wallpaper on the external monitor after a hotplug with the `wallpaper-no-anim` rule (if it
  still fails, check `hyprctl layers` for `a: 0` and restart the shell).
- Mouse wheel in CS2 and Minecraft with the M705 quirk (one weapon/slot per detent, no hotbar
  change on bumps).

- Face unlock after opening the lid (should search without pressing anything), the "face not
  recognized" message with the camera covered, and retry after an idle lock.
- Connecting to new networks from Settings (open and 802.1X/eduroam) and pairing Bluetooth devices
  with real clicks.
- A real resolution/position change in Settings → Displays confirmed with "Keep".
- Every Settings page, the menu and the wallpaper picker in both languages after the move to
  `I18n.tr`; hidden menu entries and section order surviving the rename.
- The menu theme on the machine: no clipped sections, no CSS warnings in
  `journalctl --user -u walker -b`.
- Creating and opening a web app.
- The external monitor keeps its picture across reboots with `plymouth-start.service` masked.
- A full real update with the current `arch-update`.
- Microphone volume: switching between the internal and the jack mic keeps the volume
  (`shared-input-volume.lua`).
