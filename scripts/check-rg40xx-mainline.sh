#!/usr/bin/env bash
# Read-only prerequisite audit for the mainline ADC joystick + NV3052C path.
# Run: bash scripts/check-rg40xx-mainline.sh
set -u
set -o pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/sources/linux-7.3.5"
OUT="$ROOT/logs/rg40xx-mainline-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"
REPORT="$OUT/report.txt"
FAIL=0
WARN=0

log() { printf '%s\n' "$*" | tee -a "$REPORT"; }
check_file() {
    local rel="$1" label="$2"
    if [ -f "$SRC/$rel" ]; then
        log "[FOUND] $label: $rel"
    else
        log "[MISSING] $label: $rel"
        WARN=$((WARN + 1))
    fi
}
check_pattern() {
    local file="$1" pattern="$2" label="$3"
    if [ -f "$SRC/$file" ] && grep -qE "$pattern" "$SRC/$file"; then
        log "[FOUND] $label"
    else
        log "[MISSING] $label (searched $file)"
        WARN=$((WARN + 1))
    fi
}
check_tree_pattern() {
    local dir="$1" pattern="$2" label="$3"
    if [ -d "$SRC/$dir" ] && grep -RqsE "$pattern" "$SRC/$dir"; then
        log "[FOUND] $label"
    else
        log "[MISSING] $label (searched $dir)"
        WARN=$((WARN + 1))
    fi
}

log "NEXUS RG40XX H — MAINLINE PORT PREREQUISITE AUDIT"
log "Date: $(date -Is)"
log "Source: $SRC"
log "Report: $REPORT"
log ""

if [ ! -f "$SRC/Makefile" ]; then
    log "[FAIL] Linux source tree not found."
    log "Run scripts/fetch-linux.sh first."
    exit 2
fi
V="$(sed -n 's/^VERSION = //p' "$SRC/Makefile" | head -n1)"
P="$(sed -n 's/^PATCHLEVEL = //p' "$SRC/Makefile" | head -n1)"
S="$(sed -n 's/^SUBLEVEL = //p' "$SRC/Makefile" | head -n1)"
log "Kernel version detected: $V.$P.$S"
if [ "$V.$P.$S" != "7.3.5" ]; then
    log "[FAIL] Expected Linux 7.3.5."
    exit 2
fi

log ""
log "== ADC joystick / IIO / GPIO mux =="
check_file "drivers/input/joystick/adc-joystick.c" "ADC joystick driver"
check_file "drivers/iio/multiplexer/iio-mux.c" "IIO mux driver"
check_file "drivers/mux/gpio.c" "GPIO mux driver"
check_pattern "drivers/input/joystick/Kconfig" 'config JOYSTICK_ADC' "Kconfig JOYSTICK_ADC"
check_pattern "drivers/iio/multiplexer/Kconfig" 'config IIO_MUX' "Kconfig IIO_MUX"
check_pattern "drivers/mux/Kconfig" 'config MUX_GPIO' "Kconfig MUX_GPIO"
check_pattern "drivers/mux/Kconfig" 'config MUX_CORE' "Kconfig MUX_CORE"
check_file "Documentation/devicetree/bindings/input/adc-joystick.yaml" "ADC joystick DT binding"
check_file "Documentation/devicetree/bindings/iio/multiplexer/io-channel-mux.yaml" "IIO mux DT binding"
check_file "Documentation/devicetree/bindings/mux/gpio-mux.yaml" "GPIO mux DT binding"

log ""
log "== NV3052C RG40XX panel =="
check_file "drivers/gpu/drm/panel/panel-newvision-nv3052c.c" "NV3052C panel driver"
check_pattern "drivers/gpu/drm/panel/panel-newvision-nv3052c.c" 'ylm_lbv0400001x_v1_panel_regs|anbernic,rg40xx-panel|anbernic,ylm-lbv0400001x-v1' "RG40XX V1 panel implementation/compatible"
check_tree_pattern "drivers/gpu/drm/panel" 'config DRM_PANEL_NEWVISION_NV3052C' "NV3052C Kconfig option"
check_file "Documentation/devicetree/bindings/display/panel/anbernic,ylm-lbv0400001x-v1.yaml" "RG40XX panel DT binding"

log ""
log "== H700 base DTS prerequisites =="
check_tree_pattern "arch/arm64/boot/dts/allwinner" 'gpadc:' "H700 GPADC label"
check_tree_pattern "arch/arm64/boot/dts/allwinner" 'gpio_keys_gamepad:' "Anbernic gamepad keys label"
check_tree_pattern "arch/arm64/boot/dts/allwinner" 'pwm3_pi13_pin|pwm3_pin' "PWM3 pinctrl label candidate"
check_tree_pattern "arch/arm64/boot/dts/allwinner" 'PI1|PI2|PI0' "H700 joystick mux pin references"
check_tree_pattern "arch/arm64/boot/dts/allwinner" 'sun50i-h700-anbernic-rg35xx-plus.dts' "RG35XX Plus base DTS"

log ""
log "== Result =="
log "Warnings/missing prerequisites: $WARN"
log "No kernel files were modified by this script."
if [ "$WARN" -eq 0 ]; then
    log "RESULT: prerequisite inventory complete; this is NOT a build or hardware test."
else
    log "RESULT: incomplete inventory; inspect each MISSING item before preparing patches."
fi
log "Report: $REPORT"
