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


## Wynik lokalnego audytu użytkownika – 2026-12-27

Uruchomiono `scripts/check-rg40xx-mainline.sh` na lokalnych źródłach Linux 7.3.5. Raport:

### Joystick

Wszystkie wymagane elementy są obecne w bazowym drzewie:

- `drivers/input/joystick/adc-joystick.c`;
- `drivers/iio/multiplexer/iio-mux.c`;
- `drivers/mux/gpio.c`;
- Kconfig: `JOYSTICK_ADC`, `IIO_MUX`, `MUX_GPIO`, `MUX_CORE`;
- bindingi DT: `adc-joystick.yaml`, `io-channel-mux.yaml`, `gpio-mux.yaml`.

Wniosek: nie trzeba przenosić własnego sterownika joysticka na tym etapie. Można przygotować konfigurację DTS opartą o sterowniki mainline. Nadal trzeba sprawdzić konfigurację Kconfig/defconfig oraz skompilować DTB i zwalidować go przez dt-schema.

### Panel LCD

Bazowy sterownik `panel-newvision-nv3052c.c` i jego opcja Kconfig są obecne, ale nie zawierają jeszcze rozpoznanej implementacji RG40XX V1. Brakuje też bindingu panelu wskazanego przez skrypt.

Wniosek: konieczny jest osobny port rozszerzenia NV3052C i właściwego bindingu. Nie wolno jeszcze tworzyć aktywnego DTS panelu, dopóki nie ustalimy rewizji panelu i sekwencji inicjalizacji.

### Device Tree i PWM

- Etykieta GPADC istnieje.
- Etykieta `gpio_keys_gamepad` istnieje.
- Baza RG35XX Plus jest dostępna.
- Skrypt nie znalazł gotowej etykiety PWM3 o nazwie `pwm3_pi13_pin` ani `pwm3_pin`. W patchu referencyjnym TetsuOS jest ona definiowana jako nowy węzeł pinctrl dla PI13, więc brak takiej etykiety w bazowym drzewie nie musi oznaczać problemu. Trzeba dodać ją w DTSI/DTS portu i sprawdzić konflikt pinów.
- Skrypt potwierdził obecność ogólnych odwołań do pinów PI0/PI1/PI2, ale nie potwierdza jeszcze, że dokładne funkcje i kierunki GPIO są poprawne dla płyty RG40XX H.

### Aktualny status

| Obszar | Status |
|---|---|
| ADC joystick | Sterowniki i bindingi obecne; można przygotować DTS |
| IIO/GPIO mux | Sterowniki i bindingi obecne; można przygotować DTS |
| NV3052C | Bazowy sterownik obecny; rozszerzenie RG40XX do portowania |
| Binding panelu | Brak; do dodania i walidacji |
| PWM3/PI13 | Węzeł pinctrl do zdefiniowania i sprawdzenia |
| DTS RG40XX H | Nadal referencyjny, nieaktywny |
| Kompilacja DTB | Jeszcze niewykonana |
| Test na konsoli | Jeszcze niewykonany |

Wynik tego skryptu jest inwentaryzacją plików i symboli. Nie jest potwierdzeniem działania joysticka ani wyświetlacza na urządzeniu.
