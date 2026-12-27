# RG40XX H – audyt źródeł sprzętowych

Data audytu: 2026-12-27  
Repozytorium docelowe: `solaris156/nexus-kernel-lab`  
Branch: `setup/lab-structure`  
Kernel bazowy: Linux 7.3.5 (lokalne źródła użytkownika)

## Cel i ograniczenia

Dokument zbiera źródła i decyzje przed przeniesieniem obsługi Anbernic RG40XX H do NEXUS OS. Samo znalezienie pliku w cudzym repozytorium nie oznacza, że kod jest zgodny z naszym kernelem ani że można go bezpiecznie uruchomić na sprzęcie.

Na tym etapie nie dodano patchy do `patches/series`, nie zmieniono konfiguracji kernela i nie przygotowano obrazu do flashowania.

## Potwierdzony punkt wyjścia

Linux 7.3.5 zawiera bazowy plik `sun50i-h700-anbernic-rg35xx-plus.dts`, który dołącza `sun50i-h700-anbernic-rg35xx-2024.dts`. Istnieją też bazowe sterowniki H616/H700 dla USB, audio, PMIC i innych bloków SoC.

W lokalnym raporcie nie znaleziono jednak gotowego DTS RG40XX H, wpisu panelu `anbernic,rg40xx-panel` ani sterownika `rocknix-singleadc-joypad`.

## Device Tree RG40XX H

Źródło referencyjne ROCKNIX:

- Repo: https://github.com/ROCKNIX/distribution
- Plik: `projects/ROCKNIX/devices/H700/linux/dts/allwinner/sun50i-h700-anbernic-rg40xx-h.dts`
- Commit źródłowy: `74962532e9c9a92e47e7fa1d27a01b6d2ec5bd3e`
- Blob SHA: `a34b784ac37f2c1d37540d114740d6cf52d53fbd`

Plik bazuje na `sun50i-h700-anbernic-rg35xx-plus.dts` i zmienia identyfikację urządzenia na:

- model: `Anbernic RG40XX H`
- compatible: `anbernic,rg40xx-h`, `allwinner,sun50i-h700`

Dodatkowo zawiera ustawienia joysticka (odwrócenie osi RX/RY, multiplekser ADC), UART5, diody RGB oraz panel `anbernic,rg40xx-panel`.

Ważne: ten plik referencyjny odwołuje się do etykiety `&joypad`. W lokalnym Linux 7.3.5 nie potwierdzono jeszcze wprowadzenia węzła o tej etykiecie. Nie kopiować go jako gotowego DTS przed dodaniem i sprawdzeniem sterownika oraz węzła bazowego.

ROCKNIX ma też wariant `sun50i-h700-anbernic-rg40xx-h-v2-panel.dts`, który zmienia kompatybilność panelu na `anbernic,rg40xx-v2-panel`. Nie wolno mieszać konfiguracji panelu V1 i V2.

W repozytorium NEXUS dodano plik `dts/rg40xx-h-rocknix-reference.dts`. Jest oznaczony jako referencyjny i nie jest dodany do listy budowanych DTB.

## Panel LCD

Panel RG40XX H/V jest identyfikowany jako YLM-LBV0400001X-V1, 4 cale, 640×480. Źródła:

- Specyfikacja i binding: https://lkml.iu.edu/2411.0/04249.html
- Patch sterownika NV3052C: https://lkml.iu.edu/2411.0/04250.html
- Dyskusja serii patchy: https://lkml.iu.edu/2411.0/04241.html

Sterownik panelu wymaga właściwej sekwencji inicjalizacji. To nie jest zamiennik dla konfiguracji panelu RG35XX Plus. W lokalnym Linux 7.3.5 znaleziono ogólny sterownik `panel-newvision-nv3052c.c`, ale nie potwierdzono w nim identyfikatora i danych panelu RG40XX. Przed integracją należy porównać pełny patch NV3052C z lokalnym plikiem i Kconfig/Makefile.

Wariant V2 wymaga odrębnej identyfikacji i właściwego firmware panelu. Błędna tabela inicjalizacji może dać czarny, różowy lub zniekształcony obraz mimo działającego podświetlenia.

Dodatkowy materiał do analizy: https://github.com/iDentitY4/TetsuOS/blob/245dc63cc195464bdb8c3293ba02299735d21a7e/board/h700/patches/linux/0021-h700-add-rg40xx-rg35xx-pro-rg34xx-and-rgcubexx.patch

Ten patch zawiera obsługę RG40XX H z głównym sterownikiem `adc-joystick` oraz rozszerzenie `panel-newvision-nv3052c.c` z danymi paneli. Autorzy wyraźnie oznaczyli nowe urządzenia jako nieprzetestowane na uruchomionym jądrze. Jest to materiał do porównania, a nie gotowa podstawa do włączenia. W szczególności jego panel V1/V2, tryby obrazu, sekwencje rejestrów i przypisania GPIO trzeba zweryfikować niezależnie.

## Joystick i przyciski

Źródło referencyjne sterownika:

- Repo: https://github.com/hackbar/rocknix-joypad
- Plik: `rocknix-singleadc-joypad.c`
- Blob SHA: `988689b488e68e92bb7c4f10723f2186eac3c761`

Dodatkowe wystąpienie patcha dla gałęzi Armbian sunxi 7.3:

- https://github.com/armbian/build/blob/2209253d8ec345da20f34f854154a8b30139cc91/patch/kernel/archive/sunxi-7.3/patches.armbian/drv-input-joystick-add-rocknix-singleadc-joypad-driver.patch

Uwaga audytowa: znaleziony kod zawiera dodatkową ścieżkę Miyoo opartą o otwieranie `/dev/ttyS1`, manipulowanie konfiguracją TTY z poziomu kernela i wątek odczytu danych szeregowych. Nie jest to potrzebne do RG40XX H. Nie dodawać tego pliku wprost do NEXUS OS. Należy odseparować i przejrzeć wyłącznie część obsługującą ADC, GPIO, mapowanie osi i rumble, a następnie sprawdzić zależności względem Linux 7.3.5.

Patch Armbian ma nagłówki indeksów plików zastępcze (`111111...` / `222222...`) i nie może być traktowany jako gotowy, zweryfikowany patch dla naszego drzewa. Najpierw przygotować czysty port i kompilować jako osobny moduł lub patch na kopii źródeł.

Istnieje też alternatywna droga wykorzystująca upstreamowy `adc-joystick` wraz z węzłem multipleksera IIO i GPIO. Opisuje ją powyższy patch TetsuOS. Warto ją porównać z ROCKNIX, ponieważ ogranicza zależność od dużego sterownika z dodatkowymi funkcjami Miyoo. Nie zakładamy jednak, że lokalne bindingi i sterowniki Linux 7.3.5 obsłużą wszystkie elementy bez poprawek.

## Wi-Fi i Bluetooth

W Linux 7.3.5 znaleziono:

- `drivers/net/wireless/realtek/rtw88/rtw8821cs.c`
- wpis `CONFIG_RTW88_8821CS` w Kconfig/Makefile.

To potwierdza obecność sterownika Wi-Fi RTL8821CS, ale nie potwierdza jeszcze, że firmware jest włączony i dostępny w obrazie NEXUS OS. Trzeba sprawdzić dokładne pliki firmware w repozytorium linux-firmware, zależności modułów rtw88 oraz osobną ścieżkę Bluetooth (UART/HCI) i jej firmware.

Referencja sprzętowa: https://github.com/xXJSONDeruloXx/MicroDeck/blob/main/docs/findings.md

## Audio

W lokalnym jądrze istnieją sterowniki Allwinner, w tym:

- `sound/soc/sunxi/sun4i-i2s.c`
- `sound/soc/sunxi/sun50i-codec-analog.c`
- `sound/soc/sunxi/sun4i-codec.c`
- `sound/soc/sunxi/sun4i-spdif.c`

DTS H616 zawiera węzły kodeka i SPDIF, a sterownik kodeka rozpoznaje `allwinner,sun50i-h616-codec`. Nadal trzeba zweryfikować routing wyjścia słuchawkowego/głośnika, GPIO wzmacniacza, regulatorów i pinctrl w konfiguracji RG40XX H. Nie zakładać, że dziedziczenie z RG35XX Plus jest kompletne.

## USB, PMIC i pozostałe peryferia

DTS H616 zawiera węzły MUSB, USB PHY, EHCI i OHCI. DTS RG35XX 2024 ma obsługę AXP717. To dobry punkt wyjścia, ale konfiguracja portów, trybu host/OTG, zasilania i ładowania musi zostać sprawdzona dla płytki RG40XX H.

NuubOS opisuje też RTC PCF8563, drugi slot SD oraz HDMI. Są to tropy do dalszej weryfikacji, a nie potwierdzone ustawienia dla naszego obrazu.

Referencja: https://github.com/baf93/nuubOS/blob/main/docs/technical/devices.md

## Decyzje na teraz

1. Nie dodawać znalezionego sterownika joysticka bez oczyszczenia ścieżki Miyoo i audytu zależności.
2. Nie dodawać jeszcze `rg40xx-h.dts` do aktywnej listy DTB. Najpierw przygotować brakujący węzeł joysticka i potwierdzić panel.
3. Nie aktywować panelu V1/V2 na podstawie samego modelu obudowy. Wariant panelu musi być ustalony dla konkretnej rewizji urządzenia.
4. Nie włączać firmware Wi-Fi/BT na ślepo. Najpierw sporządzić listę wymaganych plików i licencji.
5. Każdy port testować na świeżej kopii Linux 7.3.5 z `patch -F0`, kompilacją DTB/modułu i walidacją bindingów.
6. Test sprzętowy jest osobnym etapem. Brak testu na fizycznym urządzeniu musi być jasno oznaczony.

## Następne zadania techniczne

- Pozyskać i porównać kompletną serię patchy ROCKNIX H700 dla dokładnie używanej wersji kernela.
- Wyodrębnić minimalny sterownik ADC/GPIO bez funkcji Miyoo.
- Zweryfikować pełny panel NV3052C i jego firmware dla V1 oraz V2.
- Przygotować osobne pliki DTS dla paneli V1/V2, jeśli różnią się sekwencje inicjalizacji.
- Uzupełnić konfigurację kernel config dla DRM, input, IIO, PWM, MMC, USB, ASoC, rtw88 i Bluetooth.
- Dodać skrypt audytu, który sprawdza obecność wszystkich wymaganych kompatybilnych sterowników i firmware.
