# Pozyskanie i inwentaryzacja StockOS / StockOS Modification

Cel: zebrać pliki referencyjne do opracowania NEXUS OS dla wielu egzemplarzy Anbernic RG40XX H. Obraz służy wyłącznie do odczytu i analizy. Nie należy go flashować na konsolę w ramach tej procedury.

## 1. Źródła obrazów

### Oficjalny StockOS

Strona producenta:
https://anbernic.com/en-ca/pages/system-update

W sekcji RG40XXH strona wskazuje obraz:
RG 40XXH-V1.1.0-EN16GB-260521

Folder Google Drive:
https://drive.google.com/drive/folders/1co3gG3o58wwcB86N2uvFC5vUON5PVQg5?usp=sharing

Wariant 64 GB jest wymieniony na stronie, ale producent prosi o kontakt z obsługą klienta w celu uzyskania linku. Strona producenta może się zmieniać; przed pobraniem sprawdź nazwę i datę obrazu.

### StockOS Modification (StockMod)

Projekt i wydania:
https://github.com/cbepx-me/Anbernic-H700-RG-xx-StockOS-Modification

Folder pobierania obrazów dla RG40XX H:
https://drive.google.com/drive/folders/1ilDbBQP8XB4IVQfhnxde8Diu0fQdDPI9

Instrukcja wydania opisuje obrazy jako dwa dzielone woluminy 7z. Pobierz oba pliki .001 i .002 do tego samego katalogu. Wydobądź obraz przez 7-Zip, wskazując pierwszy wolumin. Nie uruchamiaj skryptów flashowania.

## 2. Przygotowanie obrazu

Zainstaluj narzędzia, jeśli ich brakuje:

    sudo apt update
    sudo apt install p7zip-full gdisk util-linux file device-tree-compiler

Dla obrazu StockMod rozpakuj komplet woluminów 7z. Dla oficjalnego StockOS rozpakuj archiwum zgodnie z formatem pobranego pliku. Wynikiem powinien być plik .img.

Zapisz sumę kontrolną obrazu:

    sha256sum /ścieżka/do/obrazu.img

Zachowaj nazwę obrazu i sumę SHA256 w notatkach. Nie zakładaj, że obrazy StockOS i StockMod są identyczne.

## 3. Podłączenie obrazu tylko do odczytu

Najpierw obejrzyj tablicę partycji:

    fdisk -l /ścieżka/do/obrazu.img

Podłącz obraz przez loop w trybie read-only:

    udisksctl loop-setup --read-only --file /ścieżka/do/obrazu.img

Polecenie zwróci urządzenie, np. /dev/loop0. Sprawdź partycje:

    lsblk -f /dev/loop0

Zamontuj partycje odczytowo przez udisksctl, podstawiając rzeczywiste nazwy:

    udisksctl mount -b /dev/loop0p1
    udisksctl mount -b /dev/loop0p2

Jeżeli system nie zachowa trybu read-only przy montowaniu, przerwij. Nie używaj dd, flash_dd_with_gpt.sh, Rufusa ani balenaEtcher w tej procedurze.

## 4. Inwentaryzacja

W repozytorium NEXUS, po aktualizacji brancha:

    git pull --ff-only origin setup/lab-structure
    bash scripts/collect-stockos-inventory.sh /media/$USER/NAZWA_BOOT /media/$USER/NAZWA_ROOTFS

Podaj faktyczne punkty montowania widoczne w menedżerze plików lub w lsblk. Skrypt:
- tylko odczytuje podane katalogi;
- tworzy lokalny raport z listą plików, rozmiarami, typami i SHA256;
- kopiuje znalezione DTB/DTBO i wybrane pliki konfiguracji startowej do logs/;
- jeśli jest dostępny dtc, próbuje zdekompilować DTB/DTBO do tekstowego DTS;
- nie kopiuje kernela, bootloadera ani firmware binarnego;
- nie wysyła niczego do GitHub.

Wyniki znajdują się w katalogu logs/stockos-inventory-<data>/. Katalog logs/ jest lokalny i ignorowany przez Git.

## 5. Co przekazać do dalszej analizy

W pierwszej kolejności:
1. report.txt;
2. manifest.tsv;
3. wszystkie znalezione pliki .dtb i .dtbo;
4. zdekompilowane pliki .dts, jeśli powstały;
5. pliki konfiguracji startowej, np. extlinux.conf, uEnv.txt, armbianEnv.txt.

Najlepiej spakować katalog wynikowy do ZIP i dołączyć go w rozmowie. Nie publikuj obrazu StockOS ani pełnego firmware w repozytorium NEXUS. Pliki źródłowe i binaria producenta mogą podlegać ograniczeniom licencyjnym.

## 6. Co porównamy

- model i compatible w DTB;
- panel LCD i sekwencje inicjalizacji;
- GPIO, pinctrl, PWM i podświetlenie;
- ADC, joysticki i przyciski;
- MMC/SD, USB, audio, Wi-Fi i Bluetooth;
- regulatory, PMIC, baterię i ładowanie;
- parametry startowe kernela i zgodność boot chain.

DTB opisuje sprzęt, ale nie musi ujawniać typu DRAM ani pełnej konfiguracji treningu pamięci. Bootloader/SPL i DRAM analizujemy osobno. Nie wyciągamy wniosków o wszystkich rewizjach na podstawie jednego obrazu.
