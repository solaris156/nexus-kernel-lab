#!/usr/bin/env bash
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="7.3.5"
SOURCE="$ROOT/sources/linux-$VERSION"
PATCH_DIR="$ROOT/patches"
SERIES="$PATCH_DIR/series"
TEST_ROOT="$ROOT/build/test-$(date +%Y%m%d-%H%M%S)"
KERNEL="$TEST_ROOT/linux"
LOGS="$TEST_ROOT/logs"
RESULTS="$TEST_ROOT/results.tsv"

if [ ! -f "$SOURCE/Makefile" ]; then
    echo "Brak źródeł Linux $VERSION. Najpierw uruchom: bash scripts/fetch-linux.sh"
elif [ ! -f "$SERIES" ]; then
    echo "Brak pliku patches/series."
elif ! command -v patch >/dev/null 2>&1; then
    echo "Brak programu patch."
else
    mkdir -p "$KERNEL" "$LOGS"
    cp -a "$SOURCE/." "$KERNEL/"
    printf 'index\tpatch\tstatus\toffset\tlog\n' > "$RESULTS"

    INDEX=0
    FAIL=0

    while IFS= read -r LINE || [ -n "$LINE" ]; do
        NAME="${LINE%%[[:space:]]*}"
        case "$NAME" in
            ""|#*) continue ;;
        esac

        INDEX=$((INDEX + 1))
        PATCH_FILE="$PATCH_DIR/$NAME"
        LOG="$LOGS/$NAME.log"

        if [ ! -f "$PATCH_FILE" ]; then
            echo "FAIL: brak pliku $PATCH_FILE"
            printf '%s\t%s\tFAIL_MISSING\t-\t%s\n' "$INDEX" "$NAME" "$LOG" >> "$RESULTS"
            FAIL=1
            break
        fi

        echo "[$INDEX] $NAME"
        patch -F0 -g0 -p1 --no-backup-if-mismatch -d "$KERNEL" -t -N < "$PATCH_FILE" > "$LOG" 2>&1
        RC=$?

        if [ "$RC" -eq 0 ]; then
            if grep -qi 'offset' "$LOG"; then
                STATUS="PASS_OFFSET"
                OFFSET="yes"
                echo "PASS, ale wykryto offset. Wymaga przeglądu."
            else
                STATUS="PASS"
                OFFSET="no"
                echo "PASS bez fuzz i bez offsetu."
            fi
        else
            STATUS="FAIL"
            OFFSET="-"
            FAIL=1
            echo "FAIL. Szczegóły: $LOG"
            tail -40 "$LOG"
        fi

        printf '%s\t%s\t%s\t%s\t%s\n' "$INDEX" "$NAME" "$STATUS" "$OFFSET" "$LOG" >> "$RESULTS"

        if [ "$FAIL" -ne 0 ]; then
            break
        fi
    done < "$SERIES"

    echo
    echo "Wynik: $RESULTS"
    echo "Logi: $LOGS"
    if [ "$FAIL" -eq 0 ]; then
        echo "Seria zakończona. PASS oznacza tylko poprawne nałożenie."
    else
        echo "Seria nie przeszła w całości."
    fi
fi
