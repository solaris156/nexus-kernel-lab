# Przegląd portu mainline dla RG40XX H

Data: 2026-12-27  
Repozytorium: `solaris156/nexus-kernel-lab`  
Branch: `setup/lab-structure`  
Baza docelowa: Linux 7.3.5

## Wniosek

Dla joysticków preferujemy najpierw sprawdzić wariant oparty na istniejących sterownikach mainline: `adc-joystick` + `io-channel-mux` + `gpio-mux`. Jest mniejszy i łatwiejszy do audytu niż przenoszenie całego `rocknix-singleadc-joypad`, który zawiera również niepotrzebną dla RG40XX H obsługę Miyoo i portu szeregowego.

Nie oznacza to jeszcze, że ta ścieżka jest gotowa w lokalnym drzewie 7.3.5. Przed przygotowaniem patcha trzeba sprawdzić pliki, Kconfig, Makefile, bindingi oraz nazwy etykiet w bazowym DTS. Służy do tego `scripts/check-rg40xx-mainline.sh`.

## Joystick – materiał referencyjny

Patch TetsuOS z commita `245dc63cc195464bdb8c3293ba02299735d21a7e` proponuje wspólny plik DTSI z czterema osiami analogowymi:

- kanały: lewy X/Y i prawy X/Y;
- źródło ADC: kanał 0 kontrolera GPADC;
- wybór wejścia ADC: dwubitowy multiplekser GPIO na PI1 i PI2;
- czas ustalenia multipleksera: 100 µs;
- odczyt osi co 60 ms;
- martwa strefa i fuzz: 32;
- przyciski kliknięcia drążków: PE8 i PE9.

Dla RG40XX H patch odwraca zakresy osi lewego Y oraz prawego X/Y względem wspólnego układu osi. Dodatkowo zmienia położenie przycisków X/Y na PA2/PA3 i opisuje silnik wibracji na PWM3/PI13.

To są wartości z patcha referencyjnego, nie potwierdzone pomiary naszej konkretnej rewizji sprzętu. Nie należy ich aktywować bez kontroli bazowego DTS i testu wejść na urządzeniu.

## Panel LCD – ustalenie wariantu

Seria patchy Hironoriego Kikuchiego opisuje panel YLM-LBV0400001X-V1 dla RG40XX H/V: 4 cale, 640×480. Panel ma własną sekwencję inicjalizacji NV3052C. Nie wolno zastępować jej sekwencją innego panelu NV3052C tylko dlatego, że sterownik jest ten sam.

Ważne rozróżnienie:

- `anbernic,rg40xx-panel` / `anbernic,ylm-lbv0400001x-v1`: identyfikator panelu V1 z upstreamowej serii patchy;
- `anbernic,rg40xx-v2-panel`: osobny identyfikator spotykany w źródłach ROCKNIX dla wariantu V2.

Nie potwierdziliśmy jeszcze, jaki panel jest fizycznie w egzemplarzu użytkownika. Nie ustawiamy więc V1 ani V2 jako aktywnego domyślnego panelu. Najpierw należy odczytać oznaczenie panelu lub zidentyfikować go z firmware/DT stockowego systemu.

## Testy przed utworzeniem patchy

1. Uruchomić `bash scripts/check-rg40xx-mainline.sh` na lokalnych źródłach 7.3.5.
2. Uzupełnić brakujące sterowniki/bindingi tylko wtedy, gdy raport wykaże ich brak.
3. Porównać lokalny `panel-newvision-nv3052c.c` z upstreamowym patchem RG40XX, sprawdzając kontekst i Kconfig/Makefile.
4. Przygotować osobny patch joysticka i osobny patch panelu.
5. Testować każdy patch na świeżej kopii źródeł z `patch -F0`, a następnie wykonać `git diff --check`, kompilację odpowiednich modułów i DTB oraz walidację DT schema.
6. Dopiero po tych krokach dodać patche do `patches/series`.

## Ograniczenia

- Nie wykonano jeszcze kompilacji kernela ani DTB dla RG40XX H.
- Nie wykonano testu na fizycznej konsoli.
- Nie dodano żadnego patcha do aktywnej serii.
- Nie zmieniono konfiguracji kernela i nie przygotowano obrazu do flashowania.
- Patch TetsuOS sam określa nowe urządzenia jako nieprzetestowane na uruchomionym jądrze.

## Źródła

- TetsuOS, patch H700: https://github.com/iDentitY4/TetsuOS/blob/245dc63cc195464bdb8c3293ba02299735d21a7e/board/h700/patches/linux/0021-h700-add-rg40xx-rg35xx-pro-rg34xx-and-rgcubexx.patch
- Upstreamowa propozycja panelu RG40XX: https://lkml.iu.edu/2411.0/04250.html
- Seria zmian paneli RG35XX/RG40XX: https://lkml.iu.edu/2411.0/04241.html
- Binding panelu: https://lore-kernel.gnuweeb.org/lkml/20241105-maybe-chamomile-7505214f737e%40spud/t/
