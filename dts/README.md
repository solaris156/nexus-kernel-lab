# Device Tree

Docelowe DTS/overlay dla RG40XX H będą dodawane po porównaniu z upstream i weryfikacji schematów bindingów. Każda zmiana musi przejść preprocesor C i dtc.

## RG40XX H

Wyniki analizy źródeł, wariantów panelu V1/V2, joysticka, audio, USB i Wi-Fi znajdują się w [RG40XX hardware audit](../docs/RG40XX-HARDWARE-AUDIT.md).

Na razie nie ma aktywnego DTS RG40XX H w tym katalogu. Plik ROCKNIX jest materiałem referencyjnym, nie gotowym plikiem do kompilacji z lokalnym Linux 7.3.5. W szczególności wymaga węzła `&joypad` i zgodnego sterownika ADC.
