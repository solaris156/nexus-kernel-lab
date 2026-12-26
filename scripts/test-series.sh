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
    exit 1
fi

if [ ! -f "$SERIES" ]; then
    echo "Brak pliku patches/series."
    exit 1
fi

if ! command -v patch >/dev/null 2>&1; then
    echo "Brak programu patch."
    exit 1
fi

# Nie kopiuj całego drzewa, jeśli seria patchy jest pusta.
PATCH_COUNT=$(grep -Ev '^[[:space:]]*(#|$)' "$SERIES" | wc -l)
if [ "$PATCH_COUNT" -eq 0 ]; then
    echo "Liczba sprawdzonych patchy: 0"
    echo "WYNIK: BRAK PATCHY — źródła są przygotowane, ale nie ma jeszcze zmian do testowania."
    exit 0
fi

# Sprawdź dostęp do źródeł przed rozpoczęciem kopiowania.
UNREADABLE=$(find "$SOURCE" -type f ! -readable -print -quit)
if [ -n "$UNREADABLE" ]; then
    echo "BŁĄD: pliki źródłowe nie są czytelne dla użytkownika: $UNREADABLE"
    echo "Sprawdź właściciela i uprawnienia. Nie uruchamiaj tego skryptu przez sudo."
    exit 1
fi

mkdir -p "$KERNEL" "$LOGS" || exit 1
cp -a "$SOURCE/." "$KERNEL/" || {
    echo "BŁĄD: kopiowanie źródeł nie powiodło się."
    exit 1
}
printf 'index\tpatch\tstatus\toffset\tlog\n' > "$RESULTS"

INDEX=0
FAIL=0

while IFS= read -r LINE || [ -n "$LINE" ]; do
    NAME="${LINE%%[[:space:]]*}"
    case "$NAME" in
        ""|\#*) continue ;;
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
    if patch -F0 -g0 -p1 --no-backup-if-mismatch -d "$KERNEL" -t -N < "$PATCH_FILE" > "$LOG" 2>&1; then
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
echo "Liczba sprawdzonych patchy: $INDEX"
echo "Wynik: $RESULTS"
echo "Logi: $LOGS"

if [ "$FAIL" -ne 0 ]; then
    echo "WYNIK: FAIL — seria nie przeszła w całości."
    exit 1
elif [ "$INDEX" -eq 0 ]; then
    echo "WYNIK: BRAK PATCHY — baza źródłowa jest gotowa, ale nie testowano jeszcze zmian."
else
    echo "WYNIK: PASS — wszystkie patche nałożono bez fuzz. PASS nie potwierdza działania sprzętu."
fi
