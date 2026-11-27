#!/bin/sh
# Brightness of a monitor. Used by Hyprland's keys, the OSD and Settings.
#   brightness.sh get [MONITOR]          → current percentage (a number)
#   brightness.sh set VALUE [MONITOR]    → VALUE: 60%, 5%+, 5%-
# MONITOR is Hyprland's name (eDP-1, DP-9…); if omitted, the focused one.
#
# Internal panel (eDP): backlight with brightnessctl. There are several backlights
# (amdgpu_bl1 real, nvidia_0 fake depending on the GPU mode); the one of the GPU
# the eDP is connected to is used.
# External monitors: DDC/CI with ddcutil (VCP 0x10 = brightness). The i2c bus (per
# DRM connector) and the maximum value are cached so it is fast.

case "$1" in
    get) mon=$2 ;;
    set) mon=$3 ;;
    *)   echo "usage: $0 get [MONITOR] | set VALUE [MONITOR]" >&2; exit 1 ;;
esac
[ -n "$mon" ] || mon=$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')
cache="${XDG_RUNTIME_DIR:-/tmp}/brightness-$mon"

backlight() {
    for c in /sys/class/drm/card*-eDP-*; do
        [ "$(cat "$c/status" 2>/dev/null)" = connected ] || continue
        gpu=$(readlink -f "$c/device" | sed 's|/drm/card[0-9]*$||')
        for b in /sys/class/backlight/*; do
            case "$(readlink -f "$b/device")" in "$gpu"*) basename "$b"; return ;; esac
        done
    done
    ls /sys/class/backlight | head -1
}

ddc_bus() {
    [ -s "$cache.bus" ] && { cat "$cache.bus"; return; }
    bus=$(ddcutil detect --terse 2>/dev/null | awk -v m="$mon" '
        /I2C bus:/ { split($NF, a, "-"); b = a[2] }
        /DRM[_ ]connector:/ { sub(/^card[0-9]+-/, "", $NF); if ($NF == m) { print b; exit } }')
    [ -n "$bus" ] && echo "$bus" > "$cache.bus"
    echo "$bus"
}

# Percentage change: VALUE (60%, 5%+, 5%-) applied to CUR (0-100), clamped to [LOW, 100]
pct() {
    v=$(echo "$1" | tr -d '%+-')
    case "$1" in *+) n=$(( $2 + v )) ;; *-) n=$(( $2 - v )) ;; *) n=$v ;; esac
    [ "$n" -lt "$3" ] && n=$3
    [ "$n" -gt 100 ] && n=100
    echo "$n"
}

# Forced HDR (cm = "hdr") on the eDP: the panel ignores the backlight, so brightness is
# sdrbrightness. 100 % = HDR_SDR_MAX. Each step is applied live with `hyprctl eval` of the monitor's
# whole hl.monitor block; monitors.lua is written 1.5 s after the last step (saving it reloads the
# config, which would cut the key repeat).
hdr_max=${HDR_SDR_MAX:-5}
monitors="$HOME/.config/hypr/conf/monitors.lua"
hdr_sdr=$(hyprctl monitors -j | jq -r --arg m "$mon" \
    '.[] | select(.name == $m and .colorManagementPreset == "hdr") | .sdrBrightness')
if [ -n "$hdr_sdr" ]; then
    cur=$(awk -v s="$hdr_sdr" -v m="$hdr_max" 'BEGIN { printf "%d", s / m * 100 + 0.5 }')
    [ "$1" = get ] && { echo "$cur"; exit; }
    new=$(awk -v n="$(pct "$2" "$cur" 5)" -v m="$hdr_max" 'BEGIN { printf "%.2f", n * m / 100 }')
    # In-place edit of the monitor's block (also used on the extracted block for eval)
    edit="/output *= *\"$mon\"/,/^})/ s/\(sdrbrightness *= *\)[0-9.]*/\1$new/"
    sed -n "/output *= *\"$mon\"/,/^})/p" "$monitors" | grep -q 'sdrbrightness' ||
        edit="/output *= *\"$mon\"/a\\	sdrbrightness = $new,"
    block=$(awk -v m="$mon" '/hl\.monitor\(\{/ { b = ""; f = 1 } f { b = b $0 "\n" }
        f && /^\}\)/ { f = 0; if (b ~ ("output *= *\"" m "\"")) printf "%s", b }' "$monitors")
    hyprctl eval "$(printf '%s' "$block" | sed "$edit")" >/dev/null
    token="$$"; echo "$token" > "$cache.hdr"
    ( sleep 1.5; [ "$(cat "$cache.hdr" 2>/dev/null)" = "$token" ] && sed -i "$edit" "$monitors" ) \
        >/dev/null 2>&1 &
    exit
fi

# Internal panel
case "$mon" in
    eDP-*)
        d=$(backlight)
        if [ "$1" = get ]; then brightnessctl -d "$d" -m | cut -d, -f4 | tr -d '%'
        else brightnessctl -d "$d" -q -n1 set "$2"; fi
        exit ;;
esac

# External monitor
command -v ddcutil >/dev/null || { echo "ddcutil is not installed" >&2; exit 1; }
bus=$(ddc_bus)
[ -n "$bus" ] || { echo "no DDC/CI for $mon" >&2; exit 1; }
ddc="ddcutil --bus $bus --sleep-multiplier 0.1 --skip-ddc-checks"

read_vcp() {   # cur and max; the maximum is cached
    set -- $($ddc getvcp 10 --terse 2>/dev/null)
    [ -n "$4" ] || exit 1
    cur=$4; max=$5
    echo "$max" > "$cache.max"
}

if [ "$1" = get ]; then
    read_vcp; echo $(( cur * 100 / max )); exit
fi

v=$(echo "$2" | tr -d '%+-')
case "$2" in
    *+) read_vcp; n=$(( cur * 100 / max + v )) ;;
    *-) read_vcp; n=$(( cur * 100 / max - v )) ;;
    *)  n=$v; max=$(cat "$cache.max" 2>/dev/null); [ -n "$max" ] || read_vcp ;;
esac
[ "$n" -lt 0 ] && n=0
[ "$n" -gt 100 ] && n=100
$ddc --noverify setvcp 10 $(( n * max / 100 ))
