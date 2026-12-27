# NEXUS Best-of-Systems Analysis

## Cel

Wybrać najlepsze, rzeczywiście przydatne rozwiązania z projektów obsługujących urządzenia Anbernic H700, a następnie ocenić możliwość ich bezpiecznego wykorzystania w NEXUS OS dla rodziny RG40XX H.

Nie kopiujemy projektu w całości. Analizujemy konkretne funkcje, sterowniki, poprawki, konfiguracje, narzędzia i rozwiązania użytkowe.

## Projekty do analizy

Lista początkowa, rozszerzana na podstawie odkrytych zależności i aktywnych repozytoriów:

- ROCKNIX
- KNULLI
- muOS
- REG Linux
- ArkOS / powiązane porty, jeśli istnieje bezpośrednio przydatny kod dla H700
- AmberELEC, jeśli znajdziemy aktualne i relewantne rozwiązania
- TetsuOS
- nuubOS
- StockOS i StockMod
- upstream Linux oraz projekty sterowników i firmware, z których korzystają powyższe systemy

Obecność projektu na liście nie oznacza, że jest kompatybilny z RG40XX H ani że jego kod można bezpośrednio wykorzystać.

## Obszary, w których szukamy najlepszych rozwiązań

1. Uruchamianie systemu: boot chain, U-Boot, konfiguracja DRAM, wybór DTB i bezpieczna obsługa wariantów sprzętowych.
2. Obsługa ekranu: profile paneli V1/V2, inicjalizacja, jasność, uśpienie i wybudzanie.
3. Sterowanie: joysticki, D-pad, przyciski, ADC, mapowanie wejścia i kalibracja.
4. Dźwięk: kodek, wzmacniacz, głośniki, słuchawki, regulacja głośności i wyciszanie.
5. Łączność: Wi-Fi, Bluetooth, firmware, oszczędzanie energii i stabilność połączeń.
6. Zasilanie: bateria, ładowanie, wskaźnik poziomu, limity termiczne i pobór energii.
7. Wydajność: konfiguracje CPU/GPU, governor, temperatury, chłodzenie i płynność emulacji.
8. Emulatory i gry: dobór emulatorów, rdzeni, konfiguracji, skalowania obrazu, shaderów i mapowania sterowania.
9. Interfejs: szybkość, prostota, dostępność ustawień, biblioteka gier, scraping i motywy.
10. Aktualizacje i odzyskiwanie: aktualizacje systemu, kopie ustawień, logi, tryb awaryjny i bezpieczny powrót.
11. Narzędzia systemowe: menedżer plików, SSH, synchronizacja, transfery, diagnostyka i monitoring.
12. Stabilność i utrzymanie: testy regresji, raportowanie błędów, dokumentacja, modularność i łatwość aktualizacji.

## Metoda oceny każdego rozwiązania

Dla każdego znaleziska zapisujemy:

- nazwę funkcji lub komponentu;
- projekt źródłowy, repozytorium, ścieżkę i dokładny commit;
- licencję i warunki ponownego wykorzystania;
- opis działania i konkretną zaletę;
- urządzenia i rewizje, na których rozwiązanie zostało potwierdzone;
- zależności sprzętowe i programowe;
- różnice względem obecnego NEXUS;
- ryzyko konfliktów, regresji i utrzymania;
- wymagane adaptacje;
- sposób i zakres testów;
- decyzję: ADOPT, ADAPT, RESEARCH, REJECT lub BLOCKED.

Nie przyznajemy statusu „sprawdzone na RG40XX H” na podstawie samego kodu, opisu projektu ani udanej kompilacji.

## Kryteria wyboru

Oceniamy osobno:
- funkcjonalność i korzyść dla użytkownika;
- stabilność i dojrzałość rozwiązania;
- zgodność z H700 i konkretnym wariantem urządzenia;
- jakość i czytelność kodu;
- aktywność utrzymania projektu;
- licencję i możliwość legalnego wykorzystania;
- koszt integracji i późniejszego utrzymania;
- możliwość testowania i wycofania zmiany.

Wynik punktowy pomaga porównywać kandydatów, ale nie zastępuje kryteriów blokujących. Nieznana zgodność bootloadera, DRAM lub panelu nie może zostać „przykryta” wysoką oceną w innych obszarach.

## Zasady integracji

- Najpierw porównanie źródeł i zależności, potem prototyp w osobnej gałęzi.
- Nie kopiujemy całych katalogów ani patchy bez sprawdzenia pochodzenia, licencji i różnic.
- Nie dodajemy niezweryfikowanych patchy do aktywnej serii.
- Każda integracja otrzymuje test kompilacji, testy statyczne i testy funkcjonalne odpowiednie do komponentu.
- Testy sprzętowe wykonujemy dopiero na zidentyfikowanym wariancie urządzenia, z możliwością powrotu do oryginalnego systemu.
- Wspólny userspace nie oznacza automatycznie wspólnego bootloadera, firmware, DTB ani konfiguracji DRAM.

## Oczekiwane wyniki

1. Macierz funkcji i mocnych stron systemów.
2. Katalog najlepszych komponentów z linkami do źródeł i commitami.
3. Porównanie implementacji tego samego elementu w kilku projektach.
4. Lista kandydatów do NEXUS: gotowe do adaptacji, wymagające badań i odrzucone.
5. Plan integracji z testami i kryteriami akceptacji.
6. Raport luk: funkcje, których żaden z porównywanych systemów nie rozwiązuje wystarczająco dobrze.

## Statusy dowodów

- DISCOVERED — znaleziono źródło lub opis.
- REVIEWED — przeanalizowano kod i zależności.
- BUILD-TESTED — potwierdzono kompilację.
- DEVICE-TESTED — sprawdzono na wskazanym wariancie sprzętu.
- REGRESSION-TESTED — przeszło testy regresji.
- ACCEPTED — zatwierdzono do integracji w NEXUS.

Każdy status musi mieć zapisane dowody. Brak danych oznaczamy jako UNKNOWN, a nie PASS.
