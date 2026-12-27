#!/usr/bin/env bash
# Read-only inventory of mounted StockOS/StockMod partitions.
# Usage: bash scripts/collect-stockos-inventory.sh /media/$USER/BOOT /media/$USER/ROOTFS
set -u
set -o pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="$ROOT/logs/stockos-inventory-$STAMP"
mkdir -p "$OUT/files" "$OUT/decompiled"
REPORT="$OUT/report.txt"
MANIFEST="$OUT/manifest.tsv"
if [ "$#" -lt 1 ]; then
  echo "Podaj co najmniej jeden punkt montowania partycji."
  echo "Przykład: bash scripts/collect-stockos-inventory.sh /media/\$USER/BOOT /media/\$USER/ROOTFS"
  exit 2
fi
printf 'source_path\tfile_size\tsha256\tfile_type\n' > "$MANIFEST"
{
  echo "NEXUS OS — StockOS read-only inventory"
  echo "Data: $(date -Is)"
  echo "Katalog wynikowy: $OUT"
  echo "Skrypt tylko odczytuje podane katalogi; nie modyfikuje obrazu."
  echo
} | tee "$REPORT"
for MOUNT in "$@"; do
  if [ ! -d "$MOUNT" ] || [ ! -r "$MOUNT" ]; then
    echo "[POMINIĘTO] Brak dostępu lub katalog nie istnieje: $MOUNT" | tee -a "$REPORT"
    continue
  fi
  echo "[ŹRÓDŁO] $MOUNT" | tee -a "$REPORT"
  while IFS= read -r -d '' FILE; do
    REL="${FILE#"$MOUNT"/}"
    SIZE="$(stat -c '%s' "$FILE" 2>/dev/null || echo 0)"
    HASH="$(sha256sum "$FILE" 2>/dev/null | awk '{print $1}')"
    TYPE="$(file -b "$FILE" 2>/dev/null | tr '\t\n' '  ')"
    printf '%s\t%s\t%s\t%s\n' "$FILE" "$SIZE" "$HASH" "$TYPE" >> "$MANIFEST"
    case "$FILE" in
      *.dtb|*.dtbo|*/extlinux.conf|*/uEnv.txt|*/armbianEnv.txt|*/boot.cmd|*/config-*)
        DEST="$OUT/files/$(basename "$MOUNT")"
        mkdir -p "$DEST/$(dirname "$REL")"
        cp -p "$FILE" "$DEST/$REL"
        if [[ "$FILE" == *.dtb || "$FILE" == *.dtbo ]] && command -v dtc >/dev/null 2>&1; then
          dtc -I dtb -O dts -o "$OUT/decompiled/$(basename "$FILE").dts" "$FILE" 2>/dev/null || true
        fi
        ;;
    esac
  done < <(find "$MOUNT" -type f \( \
    -iname '*.dtb' -o -iname '*.dtbo' -o \
    -iname 'extlinux.conf' -o -iname 'uEnv.txt' -o \
    -iname 'armbianEnv.txt' -o -iname 'boot.cmd' -o \
    -iname 'config-*' -o -iname '*sun50i*h700*' -o \
    -iname '*rg40*' -o -iname '*panel*' -o \
    -iname '*display*' -o -iname '*wifi*' -o -iname '*bluetooth*' \
  \) -print0 2>/dev/null)
done
TMP_MANIFEST="$OUT/manifest.sorted.tsv"
head -n 1 "$MANIFEST" > "$TMP_MANIFEST"
tail -n +2 "$MANIFEST" | sort >> "$TMP_MANIFEST"
mv "$TMP_MANIFEST" "$MANIFEST"
echo "Liczba pozycji: $(($(wc -l < "$MANIFEST") - 1))" | tee -a "$REPORT"
echo "Kopia DTB/DTBO i konfiguracji: $OUT/files" | tee -a "$REPORT"
echo "Manifest SHA256: $MANIFEST" | tee -a "$REPORT"
echo "Raport: $REPORT" | tee -a "$REPORT"
echo "Wyniki są lokalne; nic nie jest wysyłane do GitHub."
