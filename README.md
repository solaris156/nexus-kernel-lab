# NEXUS Kernel Lab

Laboratorium do odtwarzalnego przygotowania i testowania zmian jądra Linux dla Anbernic RG40XX H (Allwinner H700).

## Zasady

- Źródłem bazowym jest oficjalne wydanie Linux 7.3.5 z kernel.org.
- Każda zmiana trafia do osobnego, opisanego patcha.
- Kolejność patchy jest jawna w pliku `series`.
- Test nakładania używa `patch -F0`; wynik z fuzz jest niedopuszczalny.
- Testy wykonujemy na świeżej kopii źródeł, nigdy na drzewie produkcyjnym.
- Nie uznajemy kompilacji za dowód działania sprzętu.

## Struktura

- `patches/` – patche pogrupowane tematycznie.
- `configs/` – konfiguracje jądra i notatki Kconfig.
- `dts/` – Device Tree dla RG40XX H.
- `firmware/` – manifesty i instrukcje pozyskania firmware; nie przechowujemy tu niezweryfikowanych binariów.
- `scripts/` – pobieranie źródeł i testowanie serii.
- `logs/` – lokalne wyniki testów (logi robocze nie muszą być commitowane).

## Szybki start

1. Pobierz źródła, sprawdź wersję i zapisz SHA256: `bash scripts/fetch-linux.sh`.
2. Przygotuj serię patchy w `patches/series`.
3. Testuj na czystym drzewie: `bash scripts/test-series.sh`.

Szczegóły znajdują się w `docs/WORKFLOW.md`. Macierz rewizji i kompatybilności RG40XX H: `docs/RG40XX-H-COMPATIBILITY-MATRIX.md`.
Procedura pozyskania i bezpiecznej inwentaryzacji StockOS/StockMod: `docs/STOCKOS-ACQUISITION-AND-INVENTORY.md`. Skrypt lokalny: `scripts/collect-stockos-inventory.sh`.
 Macierz rewizji i kompatybilności RG40XX H: `docs/RG40XX-H-COMPATIBILITY-MATRIX.md`.
