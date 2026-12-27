#!/usr/bin/env bash
# NEXUS RG40XX H Universal Audit — read-only diagnostics.
set -Eeuo pipefail
IFS=$'\n\t'
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
KERNEL=""
REMOTE=1
REFRESH=0
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
usage() {
  echo "Usage: bash scripts/nexus-universal-audit.sh [--kernel PATH] [--no-remote] [--refresh-sources]"
}
while (($#)); do
  case "$1" in
    --kernel) KERNEL="${2:?Missing kernel path}"; shift 2 ;;
    --no-remote) REMOTE=0; shift ;;
    --refresh-sources) REFRESH=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done
if [[ -z "$KERNEL" ]]; then
  for p in "$ROOT/sources/linux-7.3.5" "$HOME/Projects/nexus-kernel-lab/sources/linux-7.3.5"; do
    if [[ -f "$p/Makefile" ]]; then KERNEL="$p"; break; fi
  done
fi
[[ -n "$KERNEL" ]] && KERNEL="$(realpath "$KERNEL")"
OUT="$ROOT/logs/universal-audit/$STAMP"
CACHE="$ROOT/.cache/universal-audit"
mkdir -p "$OUT" "$CACHE"
REPORT="$OUT/report.txt"
JSON="$OUT/summary.json"
exec > >(tee "$REPORT") 2>&1
section(){ printf '\n===== %s =====\n' "$*"; }
have(){ command -v "$1" >/dev/null 2>&1; }
section "AUDIT METADATA"
echo "UTC=$STAMP"
echo "ROOT=$ROOT"
echo "KERNEL=${KERNEL:-NOT_FOUND}"
uname -a
id
section "TOOLS"
for t in git patch make gcc clang dtc fdtget fdtoverlay python3 jq curl wget sha256sum file readelf modinfo depmod lsblk sfdisk fdisk partx losetup 7z unsquashfs binwalk; do
  if have "$t"; then printf '%-14s %s\n' "$t" "$(command -v "$t")"; else printf '%-14s MISSING\n' "$t"; fi
done
section "HOST RESOURCES"
[[ -r /etc/os-release ]] && cat /etc/os-release
[[ -r /proc/meminfo ]] && sed -n '1,8p' /proc/meminfo
df -h "$ROOT" 2>/dev/null || true
section "NEXUS REPOSITORY"
if git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git -C "$ROOT" branch --show-current
  git -C "$ROOT" rev-parse HEAD
  git -C "$ROOT" status --short
  git -C "$ROOT" diff --check || true
fi
section "KERNEL SOURCE"
if [[ -n "$KERNEL" && -f "$KERNEL/Makefile" ]]; then
  make -s -C "$KERNEL" kernelversion 2>&1 || true
  grep -E '^(VERSION|PATCHLEVEL|SUBLEVEL|EXTRAVERSION) =' "$KERNEL/Makefile" || true
  if git -C "$KERNEL" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$KERNEL" rev-parse HEAD
    git -C "$KERNEL" status --short
  else echo "Kernel source is not a git checkout"; fi
  if [[ -f "$KERNEL/.config" ]]; then
    grep -E '^(CONFIG_(DRM|DRM_SUN4I|DRM_PANEL|MIPI_DBI|MIPI_DSI|INPUT|JOYSTICK|IIO|IIO_MUX|PWM|MMC|USB|SND|WLAN|RTW88|BT|POWER_SUPPLY|REGULATOR|PINCTRL).*)=' "$KERNEL/.config" || true
  else echo "No .config found"; fi
  echo "-- RG40/H700/panel/input matches"
  grep -RniE 'rg40xx|ylm-lbv0400001x|nv3052c|singleadc-joypad' "$KERNEL/arch/arm64/boot/dts" "$KERNEL/drivers" "$KERNEL/Documentation/devicetree/bindings" 2>/dev/null | head -n 400 || true
else echo "Kernel source not found; pass --kernel PATH"; fi
section "PATCH INVENTORY"
PATCH_DIRS=()
for d in "$ROOT/patches" "$ROOT/seria-51" "$HOME/Projects/nexus-refresh-review-clean/nexus-refresh/patches" "$HOME/Projects/nexus-refresh-review-clean/nexus-refresh/seria-51"; do
  [[ -d "$d" ]] && PATCH_DIRS+=("$d")
done
for d in "${PATCH_DIRS[@]}"; do
  echo "-- $d"
  find "$d" -maxdepth 1 -type f -name '*.patch' -print | sort | while read -r p; do
    printf '%s: ' "$(basename "$p")"
    if grep -q '^diff --git ' "$p" || grep -q '^--- ' "$p"; then echo "patch headers found"; else echo "INVALID/UNKNOWN FORMAT"; fi
    if [[ -n "$KERNEL" ]] && have git; then
      if git -C "$KERNEL" apply --check "$p" >/dev/null 2>&1; then echo "  individual git-apply check: PASS"; else echo "  individual git-apply check: FAIL/NOT-APPLICABLE"; fi
    fi
  done
done
echo "Note: individual patch checks are not a sequential series test. Nothing was applied."
section "DTS, FIRMWARE, CONFIG FILES"
for d in "$ROOT/dts" "$ROOT/firmware" "$ROOT/configs"; do
  [[ -d "$d" ]] && find "$d" -maxdepth 5 -type f -printf '%p\n' | sort
done
section "LOCAL AUDIT DOCUMENTS"
for f in "$ROOT/docs/RG40XX-HARDWARE-AUDIT.md" "$ROOT/docs/RG40XX-H-COMPATIBILITY-MATRIX.md" "$ROOT/docs/MAINLINE-PORT-REVIEW.md" "$ROOT/docs/REFERENCE-SOURCE-COMPARISON.md" "$ROOT/docs/STOCKOS-ACQUISITION-AND-INVENTORY.md"; do
  [[ -f "$f" ]] && { echo "-- $f"; sed -n '1,220p' "$f"; }
done
section "REMOTE REPOSITORY REFERENCES"
REMOTE_STATUS=skipped
if [[ "$REMOTE" -eq 1 ]] && have curl && have git; then
  REMOTE_STATUS=checked
  REPOS=( "ROCKNIX/distribution" "baf93/nuubOS" "iDentitY4/TetsuOS" "knulli-cfw/knulli-linux" "REG-Linux/REG-Linux" "armbian/build" "torvalds/linux" )
  for repo in "${REPOS[@]}"; do
    safe="${repo//\//_}"
    meta="$CACHE/$safe.json"
    if [[ "$REFRESH" -eq 1 || ! -s "$meta" ]]; then
      code="$(curl -L -sS -o "$meta.tmp" -w '%{http_code}' "https://api.github.com/repos/$repo" || true)"
      if [[ "$code" == 200 ]]; then mv "$meta.tmp" "$meta"; else rm -f "$meta.tmp"; echo "$repo metadata HTTP $code"; continue; fi
    fi
    if have jq; then
      printf '%s default_branch=' "$repo"
      jq -r '.default_branch // "unknown"' "$meta"
    else echo "$repo metadata cached at $meta"; fi
    git ls-remote --heads "https://github.com/$repo.git" 2>/dev/null | head -n 3 || true
  done
  echo "-- Search API availability for RG40XX-specific terms"
  for term in rg40xx-h.dts anbernic,rg40xx-panel nv3052c rocknix-singleadc-joypad; do
    enc="$(python3 -c 'import sys,urllib.parse;print(urllib.parse.quote(sys.argv[1]))' "$term")"
    code="$(curl -L -sS -o "$CACHE/search.json" -w '%{http_code}' "https://api.github.com/search/code?q=$enc" || true)"
    echo "$term HTTP=$code (GitHub may require authentication for code search)"
  done
else echo "Remote checks skipped"; fi
section "SAFETY AND SUMMARY"
echo "Kernel=$([[ -n "$KERNEL" ]] && echo found || echo missing)"
echo "Patch directories found=${#PATCH_DIRS[@]}"
echo "Remote checks=$REMOTE_STATUS"
echo "Read-only: no patch applied; no device accessed; no disk image mounted or written."
echo "This audit cannot prove bootability, panel identity, DRAM compatibility, or hardware operation."
python3 - "$JSON" "$STAMP" "$ROOT" "$KERNEL" "$REMOTE_STATUS" "${#PATCH_DIRS[@]}" <<'PY'
import json,sys
p,stamp,root,kernel,remote,n=sys.argv[1:]
with open(p,'w',encoding='utf-8') as f:
 json.dump({'timestamp_utc':stamp,'root':root,'kernel_source':kernel or None,'remote_checks':remote,'patch_directories':int(n),'scope':'read-only; no hardware validation'},f,indent=2)
PY
echo "REPORT=$REPORT"
echo "JSON=$JSON"
