#!/usr/bin/env bash
# NEXUS Kernel Lab: automatyczny audyt źródeł i testy wstępne RG40XX H.
# Uruchom: bash scripts/nexus-audit.sh
set -u
set -o pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="7.3.5"
SOURCE="$ROOT/sources/linux-$VERSION"
PATCH_DIR="$ROOT/patches"
SERIES="$PATCH_DIR/series"
DTS_DIR="$ROOT/dts"
CONFIG_DIR="$ROOT/configs"
FIRMWARE_DIR="$ROOT/firmware"
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="$ROOT/logs/audit-$STAMP"
REPORT="$OUT/report.txt"
SUMMARY="$OUT/summary.tsv"
ERRORS=0
WARNINGS=0

mkdir -p "$OUT"
: > "$REPORT"
printf 'test\tresult\tdetails\n' > "$SUMMARY"

log() { printf '%s\n' "$*" | tee -a "$REPORT"; }
record() {
    printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$SUMMARY"
    case "$2" in
        FAIL) ERRORS=$((ERRORS + 1)) ;;
        WARN) WARNINGS=$((WARNINGS + 1)) ;;
    esac
}
pass() { log "[PASS] $1"; record "$2" PASS "$1"; }
warn() { log "[WARN] $1"; record "$2" WARN "$1"; }
fail() { log "[FAIL] $1"; record "$2" FAIL "$1"; }

log "NEXUS KERNEL LAB — AUDYT RG40XX H"
log "Data: $(date -Is)"
log "Repo: $ROOT"
log "Raport: $REPORT"
log ""

# 1. Narzędzia
for cmd in bash git grep find sed awk make patch sha256sum; do
    if command -v "$cmd" >/dev/null 2>&1; then
        pass "Narzędzie dostępne: $cmd" "tool_$cmd"
    else
        fail "Brak wymaganego narzędzia: $cmd" "tool_$cmd"
    fi
done

for cmd in dtc aarch64-linux-gnu-gcc clang shellcheck; do
    if command -v "$cmd" >/dev/null 2>&1; then
        pass "Opcjonalne narzędzie dostępne: $cmd" "optional_$cmd"
    else
        warn "Brak opcjonalnego narzędzia: $cmd" "optional_$cmd"
    fi
done

log ""
# 2. Repozytorium i źródła
if git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    pass "Repozytorium Git jest poprawne" "git_repo"
    log "Branch: $(git -C "$ROOT" branch --show-current)"
    log "HEAD: $(git -C "$ROOT" rev-parse --short HEAD)"
else
    fail "Katalog projektu nie jest repozytorium Git" "git_repo"
fi

if [ -f "$SOURCE/Makefile" ]; then
    V="$(sed -n 's/^VERSION = //p' "$SOURCE/Makefile" | head -n1)"
    P="$(sed -n 's/^PATCHLEVEL = //p' "$SOURCE/Makefile" | head -n1)"
    S="$(sed -n 's/^SUBLEVEL = //p' "$SOURCE/Makefile" | head -n1)"
    if [ "$V.$P.$S" = "$VERSION" ]; then
        pass "Źródła Linux $VERSION rozpoznane" "kernel_version"
    else
        fail "Oczekiwano Linux $VERSION, znaleziono $V.$P.$S" "kernel_version"
    fi
    UNREADABLE="$(find "$SOURCE" -type f ! -readable -print -quit 2>/dev/null)"
    if [ -z "$UNREADABLE" ]; then
        pass "Pliki źródłowe są czytelne dla bieżącego użytkownika" "source_permissions"
    else
        fail "Nieczytelny plik źródłowy: $UNREADABLE" "source_permissions"
    fi
else
    fail "Brak źródeł w $SOURCE; uruchom scripts/fetch-linux.sh" "kernel_source"
fi

log ""
# 3. Identyfikacja platformy H700 i Device Tree
if [ -d "$SOURCE/arch/arm64/boot/dts" ]; then
    pass "Drzewo Device Tree arm64 istnieje" "arm64_dts_tree"
    H700_DTS="$OUT/h700-dts-files.txt"
    find "$SOURCE/arch/arm64/boot/dts" -type f \( -iname '*h700*' -o -iname '*rg40*' -o -iname '*rg35*' \) -print 2>/dev/null | sort > "$H700_DTS"
    if [ -s "$H700_DTS" ]; then
        pass "Znaleziono powiązane pliki DTS/DTSI (lista w raporcie)" "h700_dts"
        cat "$H700_DTS" | tee -a "$REPORT"
    else
        warn "Nie znaleziono nazw plików zawierających H700/RG40/RG35" "h700_dts"
    fi
    grep -RniE 'allwinner,sun50i-h700|sun50i-h700' "$SOURCE/arch/arm64/boot/dts" \
        > "$OUT/h700-compatible-hits.txt" 2>/dev/null || true
    if [ -s "$OUT/h700-compatible-hits.txt" ]; then
        pass "Znaleziono deklaracje H700 w Device Tree" "h700_compatible"
        head -40 "$OUT/h700-compatible-hits.txt" | tee -a "$REPORT"
    else
        warn "Brak jawnych deklaracji H700 w nazwach/treści DTS" "h700_compatible"
    fi
else
    fail "Brak arch/arm64/boot/dts" "arm64_dts_tree"
fi

log ""
# 4. Inwentaryzacja sterowników w konkretnych podsystemach.
# Wyniki wskazują pliki do analizy, a nie potwierdzają zgodności sprzętowej.
inventory() {
    local name="$1" pattern="$2"
    shift 2
    local dest="$OUT/inventory-$name.txt"
    local paths=()
    local path
    for path in "$@"; do
        [ -d "$SOURCE/$path" ] && paths+=("$SOURCE/$path")
    done
    if [ "${#paths[@]}" -eq 0 ]; then
        warn "Brak katalogów źródłowych dla kategorii $name" "inventory_$name"
        return
    fi
    grep -RilE "$pattern" "${paths[@]}" 2>/dev/null | sort -u > "$dest" || true
    local count
    count="$(wc -l < "$dest" | tr -d ' ')"
    if [ "$count" -gt 0 ]; then
        pass "Inwentaryzacja $name: $count plików do dalszej analizy" "inventory_$name"
        head -20 "$dest" | tee -a "$REPORT"
    else
        warn "Nie znaleziono kandydatów w podsystemie $name" "inventory_$name"
    fi
    log ""
}

inventory display 'panel|mipi|dsi|dpi|backlight|sun4i.*(de|tcon)' drivers/gpu/drm/panel drivers/gpu/drm/sun4i drivers/video
inventory audio 'sun[458]|codec|i2s|audio' sound/soc/sunxi sound/soc/codecs
inventory input 'joy|gamepad|adc|gpio' drivers/input/joystick drivers/input/misc
inventory wireless '8821|rtl|brcm|bluetooth' drivers/net/wireless drivers/bluetooth
inventory power 'axp|regulator|battery|power' drivers/regulator drivers/power drivers/power/supply
inventory usb 'sunxi|dwc2|dwc3|ehci|ohci' drivers/usb
# 5. Kontrola lokalnych DTS i konfiguracji
if [ -d "$DTS_DIR" ]; then
    find "$DTS_DIR" -type f \( -name '*.dts' -o -name '*.dtsi' \) -print > "$OUT/local-dts.txt"
    if [ -s "$OUT/local-dts.txt" ]; then
        pass "Znaleziono lokalne pliki DTS/DTSI" "local_dts"
        cat "$OUT/local-dts.txt" | tee -a "$REPORT"
        if command -v dtc >/dev/null 2>&1; then
            while IFS= read -r file; do
                [ -n "$file" ] || continue
                if dtc -I dts -O dtb -o "$OUT/$(basename "$file").dtb" "$file" \
                    > "$OUT/dtc-$(basename "$file").log" 2>&1; then
                    pass "DTC: $(basename "$file")" "dtc_$(basename "$file")"
                else
                    fail "DTC nie skompilował $(basename "$file"); log: $OUT/dtc-$(basename "$file").log" "dtc_$(basename "$file")"
                fi
            done < "$OUT/local-dts.txt"
        else
            warn "Pominięto kompilację DTS — brak dtc" "dtc_local"
        fi
    else
        warn "Nie ma jeszcze lokalnych plików DTS/DTSI" "local_dts"
    fi
fi

if [ -d "$CONFIG_DIR" ]; then
    find "$CONFIG_DIR" -maxdepth 2 -type f -print | sort > "$OUT/config-files.txt"
    log "Pliki konfiguracji:"
    cat "$OUT/config-files.txt" | tee -a "$REPORT"
fi

if [ -d "$FIRMWARE_DIR" ]; then
    find "$FIRMWARE_DIR" -type f -print | sort > "$OUT/firmware-files.txt"
    log "Pliki manifestów/firmware:"
    cat "$OUT/firmware-files.txt" | tee -a "$REPORT"
fi

log ""
# 6. Kontrola serii patchy i składni skryptów
if [ -f "$SERIES" ]; then
    BAD_SERIES=0
    while IFS= read -r LINE || [ -n "$LINE" ]; do
        NAME="${LINE%%[[:space:]]*}"
        case "$NAME" in
            ""|\#*) continue ;;
        esac
        if [[ "$NAME" = /* || "$NAME" == *".."* || "$NAME" != *.patch ]]; then
            fail "Niedozwolony wpis w patches/series: $NAME" "series_entry"
            BAD_SERIES=1
        elif [ ! -f "$PATCH_DIR/$NAME" ]; then
            fail "Brak patcha wymienionego w serii: $NAME" "series_missing"
            BAD_SERIES=1
        fi
    done < "$SERIES"
    if [ "$BAD_SERIES" -eq 0 ]; then
        COUNT="$(grep -Ev '^[[:space:]]*(#|$)' "$SERIES" | wc -l | tr -d ' ')"
        pass "Plik patches/series poprawny; liczba patchy: $COUNT" "patch_series"
    fi
else
    fail "Brak patches/series" "patch_series"
fi

while IFS= read -r script; do
    [ -n "$script" ] || continue
    if bash -n "$script"; then
        pass "Składnia Bash: ${script#"$ROOT/"}" "bash_syntax_$(basename "$script")"
    else
        fail "Błąd składni Bash: $script" "bash_syntax_$(basename "$script")"
    fi
done < <(find "$ROOT/scripts" -maxdepth 1 -type f -name '*.sh' -print | sort)

log ""
# 7. Test nakładania patchy (kopiuje źródła tylko wtedy, gdy seria nie jest pusta).
if [ -f "$ROOT/scripts/test-series.sh" ]; then
    if bash "$ROOT/scripts/test-series.sh" > "$OUT/patch-test.log" 2>&1; then
        pass "Test serii patchy zakończony bez błędu; szczegóły w patch-test.log" "patch_application"
    else
        fail "Test serii patchy nie powiódł się; szczegóły w patch-test.log" "patch_application"
    fi
    cat "$OUT/patch-test.log" | tee -a "$REPORT"
fi

log ""
log "PODSUMOWANIE: FAIL=$ERRORS WARN=$WARNINGS"
log "Raport: $REPORT"
log "Tabela: $SUMMARY"

if [ "$ERRORS" -gt 0 ]; then
    log "WYNIK KOŃCOWY: FAIL — napraw błędy oznaczone [FAIL]."
    exit 1
elif [ "$WARNINGS" -gt 0 ]; then
    log "WYNIK KOŃCOWY: PASS Z OSTRZEŻENIAMI — audyt wstępny, nie test sprzętowy."
    exit 0
else
    log "WYNIK KOŃCOWY: PASS — audyt wstępny, nie test sprzętowy."
    exit 0
fi
