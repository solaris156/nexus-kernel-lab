# Porównanie źródeł referencyjnych RG40XX H

Data przeglądu: 2026-12-27  
Zakres: Anbernic RG40XX H (H700), port NEXUS OS oparty na Linux 7.3.5.  
Status: analiza źródeł; żaden z opisanych poniżej patchy nie został automatycznie włączony do `patches/series`.

## Cel i zasady

Dokument porównuje trzy główne źródła implementacji: ROCKNIX, TetsuOS i nuubOS. Dodatkowo uwzględnia repozytorium sterownika ROCKNIX Joypad.

Nie kopiujemy całych konfiguracji bezpośrednio. Każdy fragment musi zostać sprawdzony pod kątem wersji jądra, zależności, zgodności z lokalnym Linux 7.3.5 oraz rewizji sprzętowej RG40XX H. Szczególnie ważne jest rozdzielenie panelu V1 i V2.

## 1. Źródła

| Projekt | Repozytorium | Najważniejsza rola |
|---|---|---|
| ROCKNIX | https://github.com/ROCKNIX/distribution | DTS urządzenia i poprawki H700 |
| TetsuOS | https://github.com/iDentitY4/TetsuOS | port sterowników i konfiguracja mainline |
| nuubOS | https://github.com/baf93/nuubOS | presety paneli, poprawki H700, U-Boot i dokumentacja |
| ROCKNIX Joypad | https://github.com/hackbar/rocknix-joypad | alternatywny sterownik joysticka |

W trakcie przeglądu drzew repozytoriów:
- ROCKNIX: branch `next`, drzewo `74962532e9c9a92e47e7fa1d27a01b6d2ec5bd3e`.
- TetsuOS: branch `main`, drzewo `245dc63cc195464bdb8c3293ba02299735d21a7e`.
- nuubOS: branch `main`, drzewo `7be237d327576ab97c873c89740e2e602ea515cb`.
- ROCKNIX Joypad: branch `master`, drzewo `d02ed13aae08113f6f9e0e9d699cb29bb3450fa2`.

To identyfikatory przeglądanych drzew, a nie deklaracja, że są to wersje zgodne z naszym kernelem.

## 2. Device Tree RG40XX H – ROCKNIX

Plik:
`projects/ROCKNIX/devices/H700/linux/dts/allwinner/sun50i-h700-anbernic-rg40xx-h.dts`

Źródło:
https://github.com/ROCKNIX/distribution/blob/next/projects/ROCKNIX/devices/H700/linux/dts/allwinner/sun50i-h700-anbernic-rg40xx-h.dts

DTS dziedziczy po `sun50i-h700-anbernic-rg35xx-plus.dts` i ustawia:
- model `Anbernic RG40XX H`;
- compatible `anbernic,rg40xx-h`, `allwinner,sun50i-h700`;
- odwrócenie osi prawego drążka;
- czterokanałowy multiplekser joysticka;
- PWM3 oraz pin PI13 dla wibracji;
- UART5;
- diodę RGB na PI7;
- panel `anbernic,rg40xx-panel`.

Ważne: ROCKNIX ma też oddzielny plik `sun50i-h700-anbernic-rg40xx-h-v2-panel.dts`. Nie należy mieszać go z konfiguracją V1.

Plik V1:
https://github.com/ROCKNIX/distribution/blob/next/projects/ROCKNIX/devices/H700/linux/dts/allwinner/sun50i-h700-anbernic-rg40xx-h.dts

Plik V2:
https://github.com/ROCKNIX/distribution/blob/next/projects/ROCKNIX/devices/H700/linux/dts/allwinner/sun50i-h700-anbernic-rg40xx-h-v2-panel.dts

## 3. Joystick – preferowana ścieżka mainline

Lokalny audyt Linux 7.3.5 potwierdził obecność:
- `drivers/input/joystick/adc-joystick.c`;
- `drivers/iio/multiplexer/iio-mux.c`;
- `drivers/mux/gpio.c`;
- Kconfig: `JOYSTICK_ADC`, `IIO_MUX`, `MUX_GPIO`, `MUX_CORE`;
- bindingów `adc-joystick.yaml`, `io-channel-mux.yaml`, `gpio-mux.yaml`.

TetsuOS w patchu:
`board/h700/patches/linux/0021-h700-add-rg40xx-rg35xx-pro-rg34xx-and-rgcubexx.patch`

Źródło:
https://github.com/iDentitY4/TetsuOS/blob/main/board/h700/patches/linux/0021-h700-add-rg40xx-rg35xx-pro-rg34xx-and-rgcubexx.patch

proponuje wspólny plik sticks DTSI:
- GPADC channel 0;
- IIO mux i GPIO mux;
- cztery osie analogowe;
- przełączanie multipleksera na PI1/PI2;
- osobny pin PI0 dla funkcji wskazanej w pinctrl;
- przyciski drążków PE8 i PE9;
- poll interval 60 ms;
- abs-flat i abs-fuzz 32.

W konfiguracji RG40XX H TetsuOS odwraca osie lewego Y oraz prawego X/Y i zamienia przypisania X/Y na PA2/PA3.

Istotne zastrzeżenie: sam patch TetsuOS zawiera adnotację, że urządzenia objęte jego zmianami nie uruchomiły jeszcze tego kernela. Jest to materiał referencyjny, a nie potwierdzony test sprzętowy.

Wniosek: dla NEXUS preferujemy sterowniki mainline ADC joystick + IIO mux + GPIO mux. Nie przenosimy własnego sterownika ROCKNIX, dopóki testy nie wykażą brakującej funkcji.

## 4. Panel LCD – rozdzielenie V1 i V2

nuubOS zawiera dwa presety paneli:

V1:
https://github.com/baf93/nuubOS/blob/main/board/nuubos/platform/h700/panel-firmware/presets/anbernic,rg40xx-panel.json

V2:
https://github.com/baf93/nuubOS/blob/main/board/nuubos/platform/h700/panel-firmware/presets/anbernic,rg40xx-v2-panel.json

Oba presety opisują 640x480, ale różnią się sekwencją inicjalizacji, opóźnieniami i flagami magistrali.

| Parametr | V1 | V2 |
|---|---:|---:|
| Rozdzielczość | 640 × 480 | 640 × 480 |
| Reset delay | 1 ms | 5 ms |
| Init delay | 10 ms | 20 ms |
| Sleep delay | 120 ms | 120 ms |
| Backlight delay | 120 ms | 120 ms |
| Bus flags | 10 | 70 |
| Timings | 27 MHz i 54 MHz | 27 MHz |

Ważne: wartości zostały odczytane z presetów JSON. Nie stanowią samodzielnego potwierdzenia, który panel znajduje się w konkretnym egzemplarzu konsoli.

TetsuOS rozszerza sterownik NV3052C o sekwencje inicjalizacji i warianty paneli. ROCKNIX ma osobne pliki DTS dla panelu V1 i V2. Lokalny audyt Linux 7.3.5 wykazał, że bazowy `panel-newvision-nv3052c.c` istnieje, ale nie zawiera jeszcze rozpoznanej implementacji RG40XX.

Plan:
1. uzyskać DTB/DTBO lub firmware StockMod z urządzenia użytkownika;
2. ustalić rewizję panelu;
3. porównać sekwencję z presetem nuubOS i kodem TetsuOS;
4. przygotować minimalny port NV3052C i binding;
5. sprawdzić `dt_binding_check`, `dtbs_check` oraz kompilację;
6. dopiero potem rozważyć dodanie panelu do aktywnego DTS.

Nie aktywować domyślnie V1 ani V2 bez identyfikacji sprzętu.

## 5. Pozostałe obszary H700

nuubOS zawiera istotne poprawki w:
`patches/linux/h700/`

Przegląd nazw plików wskazuje między innymi:
- obsługę wyświetlania H700 i sterownika panelu;
- audio H616/H700 i routing głośnika;
- Bluetooth HCI dla RTL8821CS;
- poprawki Wi-Fi rtw88;
- konfigurację PWM H616;
- mapowanie rodziny H700;
- obsługę joysticka ADC i korektę osi;
- poprawki USB;
- zarządzanie energią AXP717;
- obsługę drugiego slotu kart;
- poprawki suspend/resume.

Nie oznacza to, że wszystkie te patche są potrzebne w NEXUS. Każdy wymaga sprawdzenia zależności, zakresu zmian i zgodności z Linux 7.3.5.

Dokumentacja urządzeń nuubOS:
https://github.com/baf93/nuubOS/blob/main/docs/technical/devices.md

Opis nuubOS wymienia RG40XX H i RG40XX H V2 jako urządzenia z ekranem 640x480 i dwoma drążkami, ale oznacza je jako `Untested`. Nie traktujemy więc konfiguracji nuubOS jako potwierdzenia działania tych wariantów.

Dokumentacja nuubOS podaje też, że punkt taktowania CPU 1.512 GHz powodował korupcję pamięci pod obciążeniem i został usunięty z ich konfiguracji. Nie kopiować wyższych OPP bez testów stabilności.

## 6. Decyzje dla NEXUS Kernel Lab

| Obszar | Kierunek | Warunek przed włączeniem |
|---|---|---|
| DTS RG40XX H | Oprzeć na ROCKNIX, porównać z TetsuOS | audyt bazowego DTS i rewizji sprzętu |
| Joystick | Sterowniki mainline ADC/IIO/GPIO mux | DT schema, kompilacja DTB, test wejścia |
| Panel V1/V2 | Dane nuubOS + implementacja TetsuOS/ROCKNIX | identyfikacja panelu, walidacja sekwencji |
| PWM/wibracje | Referencja ROCKNIX/TetsuOS | kontrola pinów, Kconfig i test |
| Audio | Poprawki ROCKNIX/nuubOS | weryfikacja kodeka, GPIO wzmacniacza i routingu |
| Wi-Fi/BT | rtw88 RTL8821CS + poprawki nuubOS | firmware, SDIO, UART/HCI i test |
| USB/HDMI/RTC/SD2 | selektywne poprawki H700 | analiza zależności i test sprzętowy |
| U-Boot/DRAM | osobny etap | identyfikacja pamięci i oryginalnego boot chain |

## 7. Zasady bezpieczeństwa portu

- Nie dodawać niezweryfikowanych patchy do `patches/series`.
- Nie zakładać, że patch z gałęzi innego projektu pasuje do Linux 7.3.5.
- Nie kopiować binarnych modułów ani firmware bez ustalenia pochodzenia, licencji i zgodności.
- Nie zmieniać U-Boot, SPL, parametrów DRAM ani OPP bez osobnego planu testów.
- Zachować oryginalny obraz StockOS/StockMod.
- Testować na osobnej karcie i mieć możliwość powrotu do oryginalnego systemu.
- Każdy etap oznaczać jako: rozpoznany, przygotowany, skompilowany, uruchomiony lub przetestowany na sprzęcie. Nie utożsamiać tych statusów.

## 8. Następne kroki

1. Pozyskać oryginalny DTB/DTBO i konfigurację boot z StockMod.
2. Ustalić rewizję panelu RG40XX H.
3. Porównać dokładne pliki sterowników i bindingów w lokalnym Linux 7.3.5 z wersjami referencyjnymi.
4. Przygotować osobny, minimalny patch joysticka i testować go niezależnie od panelu.
5. Przygotować osobny patch panelu dopiero po identyfikacji V1/V2.
6. Zbudować DTB i wymagane moduły; uruchomić walidację schematów.
7. Dopiero po pomyślnych testach zdecydować o kolejności patchy.

Ten dokument jest analizą referencyjną. Nie włącza żadnego kodu do jądra i nie stanowi potwierdzenia działania NEXUS OS na RG40XX H.
