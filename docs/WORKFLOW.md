# Workflow

## Baza źródłowa

Używamy oficjalnego archiwum `linux-7.3.5.tar.xz` z kernel.org. Skrypt zapisuje SHA256 pobranego archiwum w `sources/SHA256SUMS.local`. Ten zapis pozwala odtworzyć lokalny test; sam w sobie nie zastępuje weryfikacji podpisu GPG wydania.

## Przygotowanie patchy

Każdy patch powinien:
- mieć opis celu, autora/źródło i licencję w nagłówku lub pliku towarzyszącym;
- dotyczyć jednego logicznego zagadnienia;
- być generowany względem dokładnie tej samej bazy Linux 7.3.5;
- być dodany do `patches/series` w wymaganej kolejności.

Nie kopiujemy automatycznie całej starej serii 51 patchy. Każdy element przechodzi przegląd i test.

## Test

`bash scripts/test-series.sh` tworzy świeże drzewo w `build/test-<data>/`, nakłada serię w kolejności z pliku `patches/series` i używa `patch -F0`. Test zatrzymuje się na pierwszym błędzie. Logi i tabela TSV zostają w katalogu testu.

Wynik PASS oznacza wyłącznie poprawne nałożenie patcha bez fuzz. Osobno sprawdzamy offsety, kompilację, DTB, Kconfig, zależności firmware i działanie na urządzeniu.

## Zasady Git

Pracujemy na branchach tematycznych. Nie commitujemy wygenerowanych źródeł kernela, plików build ani binariów firmware bez sprawdzenia licencji.
