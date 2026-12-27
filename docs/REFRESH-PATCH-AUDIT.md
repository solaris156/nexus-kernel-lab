# Refresh patch audit — RG40XX H

Status: preliminary source review. No patch from the refresh bundle is enabled by this document.

## Scope

This review covers the patch excerpts inspected from the refresh bundle:
- 0110 generic MIPI panel driver
- 0111 RG35XX 2024 panel compatible update
- 0153 UART5 change (the filename previously suggested RGB LEDs)
- 0140 ROCKNIX joypad conversion
- 0157 AXP20x power-key wake handling

The patch bundle mixes changes for several Anbernic H700 devices. A patch applying cleanly does not establish hardware compatibility, successful compilation, or runtime correctness on RG40XX H.

## Findings

### 0110 — generic MIPI-DPI(+SPI) panel driver

The binding declares `anbernic,rg40xx-panel` with fallback `panel-mipi-dpi-spi`. Its description identifies a 4.00-inch 640x480 24-bit IPS panel, YLM-LBV0400001X-V1, used in the RG40XX series.

The driver supports panel configuration from firmware files under `panels/<compatible>.panel`. The filename is built from the first string in the Device Tree `compatible` property. The file contains:
- a magic header and format version;
- physical dimensions and orientation;
- reset, initialization, sleep, and backlight delays;
- one or more display timings, including pixel clock and horizontal/vertical porch and sync values;
- a panel-specific command byte sequence.

The command stream supports MIPI commands with variable-length arguments and delay instructions. The driver validates the command stream before storing it and executes it during panel preparation. It also reads the MIPI display ID when the interface supports that operation, and logs the result; an unknown ID does not itself stop preparation.

This means the kernel driver alone is not sufficient. A matching `.panel` firmware file must be created, included in the OS firmware tree/image, and matched to the panel compatible. The patch excerpt does not provide a verified RG40XX H firmware profile or prove that every RG40XX H panel revision uses the same controller, wiring, timings, or initialization commands.

The binding's `panel-mipi-dpi-spi` compatible denotes a DPI pixel path with SPI command/control support, not proof that the panel pixels are transported over MIPI-DSI. The driver contains separate DSI and DBI/SPI paths. The SPI probe initializes MIPI-DBI over SPI; the DSI probe configures lanes, pixel format and mode flags from firmware, then attaches the DSI device. The exact RG40XX H wiring and host-controller path must be confirmed from its DTS and hardware.

The inspected driver also creates debugfs entries for display ID and raw command writes when debugfs is enabled. Keep this diagnostic interface limited to privileged development/debug use; do not build normal user-facing functionality around arbitrary raw panel commands.

Preliminary code-review item: the firmware loader reads `config->num_timings` to calculate the timing-array offset before it has explicitly verified that the blob contains the complete `panel_firmware_config` structure. A malformed/truncated firmware blob may therefore cause an out-of-bounds read. This must be fixed and tested before the driver is considered for adoption. The mode-reading helper also forms a timing pointer before checking its input/index; review and reorder the validation as part of hardening.

#### Comparison with Linux 7.3.5

The target kernel already contains the generic `drivers/gpu/drm/tiny/panel-mipi-dbi.c` driver. It:
- loads a firmware file named from the first Device Tree `compatible` string, with a `.bin` suffix;
- validates its magic, format version and command sequence;
- executes MIPI DBI commands and delay instructions;
- obtains the display mode from the Device Tree `panel-timing` property via `of_get_drm_panel_display_mode()`;
- uses existing MIPI-DBI SPI helpers and existing regulator, reset GPIO and backlight infrastructure.

Therefore, the target kernel already has firmware-based command sequences, but its generic MIPI-DBI firmware format does not carry the full timing, physical-size, orientation and interface configuration described by patch 0110. Its display timing is supplied separately through Device Tree. It is not a drop-in implementation of the patch's DPI+SPI driver.

The target kernel also contains `panel-newvision-nv3052c.c`. This is a controller-specific SPI/MIPI-DBI panel driver with reset, regulator, initialization-register sequences, display-on/off and backlight handling. Its inspected compatible table includes `leadtek,ltk035c5444t`, `fascontek,fs035vg158`, and `anbernic,rg35xx-plus-panel`; it does not include `anbernic,rg40xx-panel`. The RG35XX Plus profile uses a 640x480 mode, but matching resolution alone does not establish that the RG40XX H panel uses the NV3052C controller or the same register sequence.

The existing kernel also has MIPI-DSI framework APIs and several DSI panel drivers. Their presence does not establish that the RG40XX H board routes its display through DSI.

Preliminary architecture decision: do not copy the NV3052C profile to RG40XX H based on resolution or family resemblance. First identify the RG40XX H panel controller and pixel/control wiring. If the confirmed panel uses NV3052C, assess adding a separately verified panel-info profile to the existing driver. If it uses a different controller but the same DPI+SPI architecture, compare a focused extension/new panel driver against the generic 0110 implementation. Consider full 0110 only if its additional interface and profile capabilities are actually needed after API compatibility and parser hardening.

Actions before adoption:
1. Compare the complete patch against Linux 7.3.5 APIs and the existing DRM/MIPI-DBI infrastructure.
2. Identify the exact LCD panel/controller and its revision from stock device data or verified hardware inventory.
3. Confirm whether the target uses DPI+SPI or DSI and verify the corresponding host-controller and pin configuration.
4. Obtain and validate the matching initialization sequence and timings.
5. Define separate compatible/profile data when panel revisions require different sequences.
6. Create and validate the matching `.panel` firmware asset and ensure it is packaged in NEXUS OS.
7. Harden firmware parsing and validate malformed-file handling.
8. Build and validate the driver and Device Tree on hardware before marking any profile supported.

Do not enable this compatible as a universal RG40XX H panel profile yet.

### 0111 — RG35XX 2024 panel compatible

This patch changes the RG35XX 2024 panel compatible to include `panel-mipi-dpi-spi`. It changes only that device's DTS. It is not an RG40XX H DTS adaptation and should be treated as an example of how the generic driver is selected, not copied verbatim.

### 0153 — actual content is UART5, not RGB LED support

Despite the earlier filename/description used in the audit, the inspected patch header says `enable uart5`. Its changes:
- add `serial1 = &uart5` to the RG35XX 2024 aliases;
- add a `leds:` label to that DTS's existing `leds` node;
- add UART5 pinctrl pins PH2/PH3;
- add UART5-related DTS changes for other devices according to the patch stat, although the inspected diff excerpt only shows the RG35XX 2024 hunk.

The shown changes do not implement RGB LED support for RG40XX H. Do not classify or apply this patch as an RGB LED patch. Recheck the complete patch if UART5 support becomes a requirement.

### 0140 — ROCKNIX joypad conversion

The patch replaces GPIO-key style input configuration in the RG35XX 2024 DTS with a `rocknix-singleadc-joypad` node. It configures ADC input, analog multiplexing GPIOs, axis mapping/tuning, polling, and button GPIO mappings. The patch also removes a substantial section from the RG35XX H DTS according to the patch file summary.

The RG35XX 2024 pin mapping and ADC settings are not evidence of RG40XX H compatibility. Do not apply this patch wholesale. First inventory the RG40XX H GPIO assignments, ADC channel, mux wiring, key mapping, and the exact ROCKNIX driver version/dependencies. Compare the existing Linux 7.3.5 ADC joystick and mux support before deciding whether a custom DTS-only configuration or a driver is needed.

### 0157 — AXP20x power-key wake handling

The patch changes `axp20x-pek.c` to suppress the power-key press event while `pm_suspend_in_progress()` is true, while still reporting the release. Its description reports a wake-then-immediate-resuspend issue on an RG35XX H using H700 + AXP717.

This is a plausible candidate only if the RG40XX H hardware inventory confirms the same relevant PMIC/PEK path and the issue is reproducible. Before adoption:
1. Confirm the exact PMIC and PEK interrupt wiring for each hardware profile.
2. Compare the target Linux 7.3.5 `axp20x-pek.c` implementation and suspend APIs.
3. Review IRQ and suspend-context behavior and test suspend-to-RAM and s2idle separately.
4. Verify both wake press and subsequent release behavior.

Do not apply solely because the patch mentions RG35XX H.

## Current disposition

| Patch | RG40XX H disposition |
|---|---|
| 0110 | High-priority display reference; firmware profile, hardware path and parser hardening not yet verified |
| 0111 | RG35XX 2024-only DTS example |
| 0153 | Not an RGB patch; UART5 changes only |
| 0140 | Reference only; requires RG40XX H input inventory |
| 0157 | Conditional candidate; confirm PMIC and reproduce issue |

## Safety and support policy

Keep all findings at the appropriate evidence level:
- identified in source;
- adapted for the target DTS/kernel;
- compiled;
- booted on a physical device;
- functionally tested on a specific hardware revision.

Do not mark a hardware profile supported based only on patch applicability or successful compilation. Do not flash stock media or publish installable images as part of this source review.
