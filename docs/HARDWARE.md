# Hardware notes (ASUS ROG Zephyrus G14 GA403)

These dotfiles were built on an ASUS ROG Zephyrus G14 (GA403, 2024–2025 models). Almost everything
is generic Arch + Hyprland; this page collects the parts that are tied to that laptop, or to
hybrid AMD + NVIDIA laptops in general. **If you have this hardware**, read it to know why things
are set the way they are. **If you do not**, use it as a checklist of what to adjust or skip.

Reference machine: AMD Radeon 880M/890M iGPU (drives the built-in panel) + NVIDIA RTX 50-series
dGPU (drives the external outputs), a 2880×1800 120 Hz panel, Realtek ALC285 audio with two Cirrus
CS35L56 amplifiers, and an IR camera. Look up your own with `lspci -k`, `hyprctl monitors all`,
`aplay -l` and `v4l2-ctl --list-devices`.

## What to adjust on other hardware

| What | Where | On other machines |
|---|---|---|
| Monitor names, modes, scales | `home/.config/hypr/conf/monitors.lua` (not in git) | Created per machine by `./install.sh links` (your previous config, the running session or a fallback rule). On the reference laptop: `eDP-1` (2880×1800 @ 120, scale 1.8) and `DP-9` (2560×1440 @ 180 on the NVIDIA GPU). Adjust it in Settings → Displays |
| "Laptop screen" toggle in the menu | `~/.local/bin/menu` (`laptop-screen`) | Toggles `eDP-1`; change the name if your panel is different |
| ASUS tools | `packages.txt` (`asusctl`, `rog-control-center`), `conf/autostart-local.lua` (yours) | Remove both lines on non-ASUS machines; on the reference laptop `rog-control-center` is autostarted from its own `autostart-local.lua`. Settings → Battery's charge limit uses `asusctl` |
| G14 audio patch | `system/etc/modprobe.d/g14-audio.conf`, `system/usr/lib/firmware/g14-audio.fw` | The patch only matches this codec's IDs, so it is inert elsewhere, but you can delete both files |
| Howdy camera | `system/etc/howdy/config.ini` (`device_path`) | A `/dev/v4l/by-path/…` path of this laptop's IR camera: set yours (`ls /dev/v4l/by-path/`) |
| Limine background | `system/boot/EFI/BOOT/limine-nothing.png` | Drawn for 2880×1800; stretched at other resolutions |
| Personal input rules | `conf/input.lua`, `system/etc/libinput/local-overrides.quirks` | A Logitech M705 rule (flat acceleration, slower scroll, no hi-res wheel) and CS2/Minecraft scroll rules; harmless without those devices/apps |
| Autostarted apps | `conf/autostart-local.lua` (not in git) | The repo only starts the desktop itself; your apps (on the reference laptop: `steam`, `rog-control-center`, `discord`) go in this list, imported from your previous config by `./install.sh links` |
| GPU drivers | not in `packages.txt` | Install your GPU's drivers yourself (e.g. `nvidia-open-dkms` + `linux-headers` + `nvidia-utils`; DKMS is needed for the runtime D3 patch below) |

## Hybrid graphics (AMD iGPU + NVIDIA dGPU)

- The built-in panel (`eDP-1`) is on the AMD GPU; the external ports are on the NVIDIA GPU, which
  is why the external monitor shows up with a high connector number (`DP-9`).
- **Plymouth is disabled** (`plymouth.enable=0` on every Limine entry, no mkinitcpio hook,
  `plymouth-start.service` masked by the `boot` module). With Plymouth running, the monitor on the
  NVIDIA GPU had no picture after boot and Hyprland's log repeated
  `drm: Cannot commit when a page-flip is awaiting`: `nvidia-drm` loads after the root is mounted,
  Plymouth takes that output too and leaves it in a state Hyprland does not recover from. On a
  single-GPU machine you could re-enable it (see [SYSTEM.md](SYSTEM.md#quiet-boot)); the `nothing`
  Plymouth theme is kept in `system/usr/share/plymouth/themes/nothing/`.
- **No X11 display manager.** SDDM (X11) picked the NVIDIA GPU as primary and drew the login on a
  GPU with no visible outputs, leaving the panel black. The setup uses greetd autologin + the
  shell's lock screen instead, so no display manager ever touches X11.
- **dGPU power-off (runtime D3).** `system/etc/modprobe.d/nvidia-pm.conf`
  (`NVreg_DynamicPowerManagement=0x02`) and `system/etc/udev/rules.d/80-nvidia-pm.rules`
  (`power/control=auto`) let the NVIDIA GPU suspend when nothing uses it. Without them it stays
  powered all the time, even in `power-saver` (that profile does not touch the dGPU). Check with
  `cat /sys/bus/pci/devices/<nvidia>/power/runtime_status` (`suspended`) and
  `/proc/driver/nvidia/gpus/*/power` (`Runtime D3 status: Enabled`). Any process using it wakes
  it (`nvidia-smi`, a browser decoding video on it, a monitor on its ports). Hyprland is not
  limited to the iGPU (`AQ_DRM_DEVICES`), because the external ports are on the NVIDIA GPU.
- **Runtime D3 on kernel 7.3 (driver patch).** With kernel 7.3 the driver reports
  `Runtime D3 status: Not supported` and the dGPU never suspends, even with the options above.
  Since 615 the driver probes in an `nv-probe` kthread, and on 7.3 kthreads have an empty root, so
  its `filp_open()` of `/sys/bus/pci/devices/<id>/config` fails and it decides runtime PM is
  unavailable. The fix is CachyOS's patch (linux-cachyos PR #1096): open the file under
  `scoped_with_init_fs()`. It needs the DKMS driver (`nvidia-open-dkms` + `linux-headers`, not the
  prebuilt `nvidia-open`). `system/etc/dkms/nvidia.conf` adds
  `system/etc/dkms/nvidia/patches/0001-nv-pci-sysfs-config-kernel-7.3.patch` to every build, but
  only while `patch --dry-run` says it applies: a driver that already has the fix (or changed that
  code) builds unpatched instead of failing. When NVIDIA ships the fix, delete both files. Check a
  build with `dkms status` and `sudo sh -c 'grep -i "applying patch" /var/lib/dkms/nvidia/*/*/x86_64/log/make.log'`.
- **Waking the dGPU.** The bar's system monitor and battery tooltips read the NVIDIA GPU's runtime
  power state from sysfs (which does not wake it) and only call `nvidia-smi` when it is already
  active.
- **walker renderer.** `GSK_RENDERER=ngl` works on both GPUs; `cairo` left rendering artifacts.
- **Firefox video decoding on the iGPU.** With `libva-nvidia-driver` installed, Firefox's RDD
  process decoded video on the NVIDIA GPU and kept it awake (~10 W in `nvidia-smi`, P4).
  `conf/env.lua` sets `MOZ_DRM_DEVICE` to the first non-NVIDIA render node (read from
  `/sys/class/drm/renderD*/device/vendor`, only when there is also an NVIDIA one), and
  `conf/autostart.lua` passes it to the user services so Firefox started from walker gets it too.
  Check with `lsof /dev/nvidia*` while a video plays: no `RDD Process`.
- **btop without NVIDIA.** btop polls NVML every `update_ms`, and every poll wakes the dGPU, so it
  never suspended while btop was open. `home/.config/btop/btop.conf` sets
  `shown_gpus = "amd intel"`: btop still shows the iGPU and does not touch the NVIDIA one. btop
  rewrites the whole file on exit (`save_config_on_exit`), so it is the full default config.
- **WebKitGTK apps on the iGPU.** Modrinth App (Tauri) lagged: its package wrapper sets
  `WEBKIT_DISABLE_DMABUF_RENDERER=1` whenever an NVIDIA GPU exists, and glvnd picks NVIDIA's EGL
  first, so it rendered on the dGPU through a slow fallback. `~/.local/bin/modrinth-app` (first in
  `PATH`, so the `.desktop` file runs it) forces Mesa's EGL (`__EGL_VENDOR_LIBRARY_FILENAMES`) and
  keeps the DMA-BUF renderer when there is an AMD/Intel GPU; otherwise it runs the package's
  wrapper. Other Tauri/WebKitGTK apps with the same symptom can use the same two variables.

## External monitor without picture

If the external monitor stays black after boot:

0. **Bar visible but no wallpaper?** `hyprctl layers`: a `qs-wallpaper` with `a: 0` is a stuck
   fade-in (see the `wallpaper-no-anim` rule in `conf/rules.lua`). Restarting the shell fixes it:
   `pkill -x qs; hyprctl dispatch 'hl.dsp.exec_cmd("qs")'`.

1. **Does the kernel see it?** `cat /sys/class/drm/card*-DP-*/status`. `disconnected` means
   something physical: cable, input, or the monitor's deep sleep.
2. **Does Hyprland use it?** `hyprctl monitors`.
3. **Is Plymouth running?** `cat /proc/cmdline` (must have `plymouth.enable=0`),
   `systemctl is-enabled plymouth-start.service` (`masked`), and look for `page-flip` in
   `$XDG_RUNTIME_DIR/hypr/*/hyprland.log`.
4. **Connected but black:** cycle its signal so the link renegotiates (the monitor disconnects for a
   few seconds and comes back):
   ```
   hyprctl dispatch 'hl.dsp.dpms({ action = "disable", monitor = "DP-9" })'
   hyprctl dispatch 'hl.dsp.dpms({ action = "enable", monitor = "DP-9" })'
   ```
   If it happens often, add that cycle to `conf/autostart.lua`. 10-bit colour at 180 Hz uses a lot
   of DisplayPort bandwidth: try 8-bit or a lower refresh rate.

## Brightness

- There are two backlights: `amdgpu_bl1` (real) and `nvidia_0` (fake, depending on the GPU mode);
  `brightnessctl` alone picks the wrong one. `scripts/brightness.sh` uses the backlight of the GPU
  the eDP panel is connected to, and adapts if the GPU mode changes.
- External monitors use DDC/CI (see [SYSTEM.md](SYSTEM.md#external-monitor-brightness-ddcci)).
- The panel is an OLED (Samsung ATNA40HQ14). At 100 % (`amdgpu_bl1` = max, about 496 nits) it is
  at its SDR full-screen limit (500 nits in the EDID); white-heavy screens look dimmer because of
  OLED auto brightness limiting. The 1100 nits peak is HDR only, and HDR does not work here: the
  EDID advertises no PQ EOTF, and forcing `cm = "hdr"` with `supports_hdr = 1` looks washed out
  (the panel shows the PQ signal as SDR), whatever `sdr_min/max_luminance` or `sdr_eotf` say.
- **Forced HDR** (`cm = "hdr"` + `supports_hdr = 1`, tuned with high `sdrbrightness` and
  `sdrsaturation`) is the only way to get a brighter image; it is a per-machine choice in
  `monitors.lua`. In that mode the panel ignores `amdgpu_bl1`, so `scripts/brightness.sh` changes
  `sdrbrightness` in `monitors.lua` instead (100 % = `HDR_SDR_MAX`, default 5; minimum 5 %).
- After leaving forced HDR the panel firmware can stay in that mode (ignores the backlight,
  oversaturated, crushed dark greys). Neither a modeset nor logging out fixes it; a full power off
  (`systemctl poweroff`, not a reboot) does.
- `cm = "dp3"` (Display P3: P3 gamut, sRGB transfer) is the preset for the internal panel;
  `dcip3` is the cinema one (gamma 2.6). The two were not compared with the panel in a good state.

## Audio (speakers and headset microphone)

- **Symptoms without the fix:** the speakers sound muffled (as if low-pass filtered), the volume keys
  change nothing, and a wired headset's microphone does not appear.
- **Cause:** kernels before the upstream fix (added in August 2026, "Fix speakers on ASUS ROG
  Zephyrus G14 GA403UM") lack this model's quirk (ALC285, SSID `1043:1044`). Without it the second
  speaker pair (pin 0x17) goes to a DAC with no volume control and the jack's mic pins (0x19,
  0x1b) stay unconfigured.
- **Fix:** a driver patch applies the GA403U quirk (`ALC285_FIXUP_ASUS_GA403U_HEADSET_MIC`):
  - `/usr/lib/firmware/g14-audio.fw`: for codec `0x10ec0285 0x10431044`, model `1043:1b13`.
  - `/etc/modprobe.d/g14-audio.conf`: `options snd-hda-intel patch=g14-audio.fw,…`.
  - Both need `sudo mkinitcpio -P` and a reboot (the `system` + `boot` modules do it).
  - Check: `journalctl -k -b | grep -E 'Mic=0x19|Mic=0x1b'`; with a headset plugged in,
    `pactl list sources` shows the "Microphone" port.
  - **Once your kernel includes the quirk, delete both files.**
- Do not use WirePlumber's `api.alsa.soft-mixer` as a workaround: with the hardware mixer pinned,
  headphones stay silent.
- A monitor's headphone jack is output only (DisplayPort has no input channel); the headset mic
  only works on the laptop's jack.
- **Microphone volume shared by the card's input ports.** WirePlumber stores the volume per route
  (port) in `~/.local/state/wireplumber/default-routes`: the internal mic and the jack mic are two
  routes of the same source, and a route never adjusted starts at
  `device.routes.default-source-volume` (100%). So plugging something into the jack (or booting
  with it plugged) jumped the input to 100%. `home/.local/share/wireplumber/scripts/custom/shared-input-volume.lua`
  (loaded by `home/.config/wireplumber/wireplumber.conf.d/50-shared-input-volume.conf`) keeps one
  input volume per card in `~/.local/state/wireplumber/shared-input-volume` and puts it on
  whichever input route WirePlumber selects. Not hardware-specific: it applies to every card.
  - It only stores a volume after WirePlumber restored the route (route seen with `save=false`,
    then `save=true` after a change by hand): on startup the driver reports the route at its init
    volume (100%) with `save=true` before the restore.
  - WirePlumber looks for Lua scripts in `$XDG_DATA_HOME/wireplumber/scripts`, **not** in
    `~/.config/wireplumber/scripts`: a `required` component it cannot find stops WirePlumber
    (no audio at all). Check after a change: `journalctl --user -u wireplumber -b`.
  - An app can still set the mic to 100% itself, and that value is stored like a change by hand
    (WirePlumber cannot tell who changed it). **Discord** does it: its automatic gain control
    (WebRTC analog AGC) moves the system mic volume every time it opens the mic (login, device
    change). It is part of the input profile: "Voice Isolation" (default) includes it; "Studio",
    or "Custom" without automatic gain control, leaves the volume alone. ("Automatically
    determine input sensitivity" is the voice-activity threshold and does not touch it.)
- `/var/lib/alsa/asound.state` stores the mixer state (`sudo alsactl store`); `alsa-restore.service`
  restores it on boot. The installer only copies it if it does not exist.

## IR camera (Howdy)

- The G14's IR camera ("ASUS IR camera") gives 360×360 greyscale at 15 fps, with **the IR emitter
  turning on by itself** on alternate frames, so `linux-enable-ir-emitter` is not needed. Howdy
  skips the dark frames with `dark_threshold = 95` (with a dark background, lit frames are 80–87 %
  dark pixels and unlit ones 100 %; the stock 60 fails with "All frames were too dark").
- `device_path` uses the stable `/dev/v4l/by-path/…` name because `/dev/videoN` numbers can change.
- Everything else about Howdy is generic: [SYSTEM.md](SYSTEM.md#face-recognition-howdy).

## Display scaling

- The panel runs at a fractional scale (1.8; 2 also works). Valid scales for 2880×1800 are
  multiples of 1/120 that give an integer logical size (1.8 → 1600×1000; 1.75 does not fit);
  Settings → Displays only offers valid ones.
- XWayland apps (Steam) look right on both monitors with `force_zero_scaling = false`, slightly soft
  on the panel ([HYPRLAND.md](HYPRLAND.md#x11-app-scaling)).
- The Win11-Fluent cursor (optional, from `private/`) needs a 64 px hand cursor for scale 2; see
  [SYSTEM.md](SYSTEM.md#cursor).

## Mouse wheel in games

- The Logitech M705's wheel is high-resolution: `hid-logitech-hidpp` sends `REL_WHEEL_HI_RES` in
  1/8-detent steps. Games counted every fraction as a full step: one detent switched several
  weapons in CS2, and the small bump when putting the mouse down moved the Minecraft hotbar.
- `system/etc/libinput/local-overrides.quirks` disables `REL_WHEEL_HI_RES`/`REL_HWHEEL_HI_RES` for
  that mouse, so libinput only uses `REL_WHEEL` (one event per detent; the kernel only sends it once
  a full detent has turned). Cost: no smooth sub-detent scrolling on the desktop. For another
  mouse, change `MatchName` (names in `/proc/bus/input/devices`). libinput reads quirks when a
  device is added: reconnect the mouse (or the receiver) after installing it.
- `conf/input.lua` sets `scroll_mouse = 1.0` for CS2 and Minecraft (class `Minecraft.*`, e.g.
  `Minecraft* 26.2`): with the M705's `scroll_factor = 0.6` a detent was 0.6 of a step, so XWayland
  sent a wheel click only every other detent and Minecraft skipped or missed slots.
- `conf/input.lua` also sets `scroll_touchpad = 0.3` for terminals (`Alacritty`, `TUI.*`,
  `menu-terminal`): they scroll whole lines, so the general touchpad factor (0.1, Settings → Keyboard
  and mouse) felt too slow there. Like `scroll_mouse`, it replaces the factor instead of multiplying it. Alacritty's own `scrolling.multiplier` (3, the
  default) made no noticeable difference. The shell's Settings window (title `Settings`) gets the same 0.3.
- Window rule patterns are matched against the **whole** string (RE2 full match): `^Minecraft`
  never matched the title `Minecraft* 26.2 - Un jugador`. Use `Minecraft.*`.

## Caps Lock with several keyboards

- Hyprland keeps one xkb state **per keyboard** and only syncs the LEDs. Caps Lock turned on from
  one keyboard stayed on, hidden, in the others: the built-in keyboard
  (`ite-tech.-inc.-ite-device(8910)`, which also sends the Fn hotkeys) had `capsLock: true` with its
  LED off while the external keyboard was in use, and caps came back on any key from the laptop.
  Hyprland has no option for this (`share_states` only exists for virtual keyboards).
- `caps-lock-sync.service` runs `system/usr/local/bin/caps-lock-sync` as root: when Caps Lock is
  pressed on one keyboard it presses it on every other device with a Caps Lock key (written to
  `/dev/input/eventN`), so all states stay equal. Caps Lock works as before on every keyboard.
  Its own presses come back as events and are ignored for 0.5 s. New keyboards are picked up
  every 2 s.
- Check: `hyprctl -j devices | jq '.keyboards[] | {name, capsLock}'` shows the same value on all.
- Discarded: `kb_options = "caps:none"` on the built-in keyboard (it lost Caps Lock).

## Secure Boot

`sbctl enroll-keys -m` keeps Microsoft's keys: needed for Windows and for the NVIDIA GPU's option
ROMs. Details: [SYSTEM.md](SYSTEM.md#secure-boot-sbctl).
