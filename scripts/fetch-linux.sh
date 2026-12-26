#!/usr/bin/env bash
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="7.3.5"
BASE_URL="https://cdn.kernel.org/pub/linux/kernel/v7.x"
ARCHIVE="linux-${VERSION}.tar.xz"
SOURCE_DIR="$ROOT/sources/linux-${VERSION}"
mkdir -p "$ROOT/sources"

if ! command -v curl >/dev/null 2>&1 || ! command -v sha256sum >/dev/null 2>&1 || ! command -v tar >/dev/null 2>&1; then
    echo "Brak wymaganego narzędzia: curl, sha256sum lub tar."
else
    if [ ! -s "$ROOT/sources/$ARCHIVE" ]; then
        echo "Pobieram oficjalne źródła Linux ${VERSION}..."
        curl -fL --retry 3 "$BASE_URL/$ARCHIVE" -o "$ROOT/sources/$ARCHIVE"
    fi

    if [ -s "$ROOT/sources/$ARCHIVE" ]; then
        (cd "$ROOT/sources" && sha256sum "$ARCHIVE" > SHA256SUMS.local)
        echo "SHA256:"
        cat "$ROOT/sources/SHA256SUMS.local"

        mkdir -p "$SOURCE_DIR"
        tar -xf "$ROOT/sources/$ARCHIVE" -C "$SOURCE_DIR" --strip-components=1

        if [ -f "$SOURCE_DIR/Makefile" ]; then
            V="$(sed -n 's/^VERSION = //p' "$SOURCE_DIR/Makefile")"
            P="$(sed -n 's/^PATCHLEVEL = //p' "$SOURCE_DIR/Makefile")"
            S="$(sed -n 's/^SUBLEVEL = //p' "$SOURCE_DIR/Makefile")"
            if [ "$V.$P.$S" = "$VERSION" ]; then
                echo "OK: przygotowano Linux $VERSION w $SOURCE_DIR"
            else
                echo "BŁĄD: archiwum zawiera Linux $V.$P.$S, oczekiwano $VERSION."
            fi
        else
            echo "BŁĄD: brak Makefile w rozpakowanych źródłach."
        fi
    else
        echo "BŁĄD: nie udało się pobrać archiwum."
    fi
fi
