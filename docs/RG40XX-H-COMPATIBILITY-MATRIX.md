# Macierz kompatybilności Anbernic RG40XX H

Data przeglądu: 2026-12-27  
Status: dokument roboczy; hipotezy sprzętowe są oddzielone od potwierdzonych danych.  
Cel: przygotowanie NEXUS OS dla wielu egzemplarzy RG40XX H, a nie tylko jednej konsoli.

## 1. Zasada identyfikacji

Nie traktujemy oznaczenia handlowego „RG40XX H” jako wystarczającej identyfikacji płyty. Kompatybilność należy opisywać niezależnymi polami:

1. rewizja PCB i oznaczenie nadrukowane na płycie;
2. typ i organizacja pamięci DRAM (np. LPDDR4/DDR3) – do potwierdzenia;
3. wariant panelu LCD i jego sekwencja inicjalizacji;
4. rewizja/wersja bootloadera i konfiguracja DRAM;
5. pozostałe różnice peryferiów (Wi-Fi/BT, audio, RTC, zasilanie, GPIO).

Nie wolno wnioskować o typie RAM z samej daty produkcji ani o wariancie panelu wyłącznie z nazwy modelu.

## 2. Dane potwierdzone i referencyjne

| Obszar | Informacja | Status |
|---|---|---|
| SoC | Allwinner H700, ARM Cortex-A53 | Potwierdzone przez specyfikację producenta |
| RAM – pojemność | 1 GB | Potwierdzone przez specyfikację producenta |
| Ekran – parametry ogólne | 4", IPS, 640×480 | Potwierdzone przez specyfikację producenta |
| Panel YLM-LBV0400001X-V1 | Istnieje upstreamowa seria patchy i binding opisujący panel RG40XX H/V | Udokumentowany wariant panelu; obecność w każdym egzemplarzu niepotwierdzona |
| Panel nowszy / V2 | Źródła ROCKNIX i nuubOS utrzymują osobne warianty konfiguracji panelu RG40XX H | Istnienie wariantu w implementacjach referencyjnych; identyfikacja konkretnej sztuki wymaga danych |
| DRAM DDR3 zamiast DDR4 | Zgłoszenia społeczności z 2026 r. opisują nowsze płyty z DDR3 i problemy bootloadera LPDDR4-only | Hipoteza o istotnej zmianie sprzętowej; wymaga niezależnego potwierdzenia |
| Oznaczenia PCB V02 / daty produkcji | Zgłoszenia użytkowników pokazują różne nadruki PCB | Nie są same w sobie dowodem zmiany RAM, panelu ani pinoutu |

## 3. Wstępna macierz wariantów

| ID profilu | Płyta | DRAM | Panel | Status NEXUS |
|---|---|---|---|---|
| RG40H-BASE | nieustalona | nieustalony | nieustalony | profil bazowy do identyfikacji |
| RG40H-PANEL-V1 | nieustalona | nieustalony | wariant V1 / YLM-LBV0400001X-V1 | referencja do walidacji |
| RG40H-PANEL-V2 | nieustalona | nieustalony | wariant określany w źródłach jako V2 | referencja do walidacji |
| RG40H-DRAM-DDR3 | nieustalona | DDR3 – zgłaszany | nieustalony | nierozpoznany; boot chain wymaga audytu |
| RG40H-DRAM-LPDDR4 | nieustalona | LPDDR4 – zgłaszany / wspierany przez część bootloaderów | nieustalony | nierozpoznany; wymaga potwierdzenia |

Powyższe wiersze nie oznaczają pięciu odrębnych modeli. Panel i DRAM mogą występować w różnych kombinacjach. Nie należy tworzyć obrazu instalacyjnego na podstawie tych nazw, dopóki kombinacje nie zostaną potwierdzone.

## 4. Źródła do dalszej weryfikacji

### Producent
- Specyfikacja RG40XX H: https://anbernic.com/products/rg40xx-h
- Oficjalne aktualizacje firmware: https://anbernic.com/en-fr/blogs/news/anbernic-firmware-update-dec-2025

### Panele i Device Tree
- Upstreamowy binding YLM-LBV0400001X-V1: https://www.mail-archive.com/dri-devel%40lists.freedesktop.org/msg516221.html
- ROCKNIX RG40XX H DTS: https://github.com/ROCKNIX/distribution/blob/next/projects/ROCKNIX/devices/H700/linux/dts/allwinner/sun50i-h700-anbernic-rg40xx-h.dts
- ROCKNIX RG40XX H V2 panel DTS: https://github.com/ROCKNIX/distribution/blob/next/projects/ROCKNIX/devices/H700/linux/dts/allwinner/sun50i-h700-anbernic-rg40xx-h-v2-panel.dts
- nuubOS device matrix: https://github.com/baf93/nuubOS/blob/main/docs/technical/devices.md
- REG Linux H700 DTB guide: https://reglinux.org/wiki/handhelds/anbernic/h700-device-trees/

### Pamięć i boot chain
- Zgłoszenie społeczności o wariantach DDR3/DDR4 (wymaga niezależnego potwierdzenia): https://www.reddit.com/r/SBCGaming/comments/1twne39/warning_about_new_board_revisions_on_rg40xx_h/
- REG Linux 26.12 – ograniczenia dla urządzeń DDR3: https://reglinux.org/wiki/handhelds/anbernic/h700-device-trees/
- nuubOS – uwagi o platformie H700 i DRAM: https://github.com/baf93/nuubOS/blob/main/docs/technical/devices.md

## 5. Dane wymagane od każdego egzemplarza

Dla każdej badanej konsoli zbieramy:

- zdjęcie całej płyty głównej, obie strony, ostre i bez zasłoniętych oznaczeń;
- zdjęcie nadruków rewizji PCB i oznaczeń układów DRAM;
- identyfikację panelu z etykiety/FPC, jeśli jest dostępna bez ryzykownego demontażu;
- oryginalny DTB/DTBO oraz pliki startowe z fabrycznej karty;
- wersję StockOS i źródło obrazu;
- kopię oryginalnego bootloadera/SPL tylko do analizy, jeśli można ją pozyskać bezpiecznie;
- logi uruchomienia i informacje o działaniu ekranu, sterowania, Wi-Fi/BT, audio, ładowania i uśpienia.

Nie otwierać urządzenia ani nie odłączać taśm, jeśli użytkownik nie ma odpowiednich narzędzi i doświadczenia. Nie wykonywać zapisów do pamięci wewnętrznej.

## 6. Zasady budowania NEXUS

- Wspólny userspace i aplikacje mogą być współdzielone.
- Konfiguracje Device Tree, bootloadera i DRAM muszą być dobierane do potwierdzonego wariantu.
- Nie zakładamy, że sam DTB rozwiąże niezgodność bootloadera lub treningu DRAM.
- W razie niepewności instalator ma przerwać instalację i poprosić o identyfikację, zamiast zgadywać.
- Obraz uniwersalny można wydać dopiero po testach na każdej zadeklarowanej kombinacji sprzętowej.
- Niewspierane kombinacje muszą być jasno wymienione w dokumentacji wydania.

## 7. Kryteria statusu

Każdy profil otrzymuje osobne statusy:

1. **Zidentyfikowany** – zebrano wiarygodne dane sprzętowe.
2. **Opisany** – istnieje profil i dokumentacja.
3. **Skompilowany** – kernel, DTB i wymagane moduły budują się poprawnie.
4. **Uruchomiony** – system uruchomił się na fizycznym egzemplarzu.
5. **Przetestowany** – zaliczył testy ekranu, wejścia, audio, sieci, zasilania, restartu i aktualizacji.

Samo skompilowanie nie oznacza wsparcia urządzenia.

## 8. Najbliższe zadania

1. Pozyskać StockOS/StockMod dla RG40XX H i wyodrębnić DTB, pliki boot oraz moduły.
2. Zestawić DTB dla paneli V1/V2 i porównać węzły GPIO, PWM, MMC, audio i regulatorów.
3. Ustalić, czy i jak można rozpoznać wariant DRAM oraz jakie wersje bootloadera go obsługują.
4. Zebrać przynajmniej dwa zestawy danych z fizycznych egzemplarzy o różnych oznaczeniach PCB.
5. Dopiero po zebraniu danych zdefiniować profile bootowalne i politykę instalatora.

---
Dokument jest macierzą audytową, a nie deklaracją, że wszystkie opisane warianty są już obsługiwane przez NEXUS OS.
