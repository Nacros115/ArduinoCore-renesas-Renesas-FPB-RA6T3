# ArduinoCore-renesas + Renesas FPB-RA6T3

Arduino support for the **Renesas FPB-RA6T3** Fast Prototyping Board (RTK7FPA6T3S00001BE), added to the official
[ArduinoCore-renesas](https://github.com/arduino/ArduinoCore-renesas) **1.6.0** core.

The FPB-RA6T3 has Arduino UNO R3–compatible headers, but the official core only supports the RA4M1 (UNO R4, Nano R4)
and RA6M5 (Portenta C33, Opta) MCUs. This fork adds a new `FPB_RA6T3` variant, so the board can be programmed
from the Arduino IDE with the usual Arduino API: `digitalWrite`, `analogRead`, `Serial`, `Wire`, `SPI`, `EEPROM`, etc.

> **Status: experimental.** Everything builds and links with the official Arduino toolchain (gcc 7-2017q4).
> Testing on real hardware is still in progress. Issues and feedback are welcome.

---

## The board

| | |
|---|---|
| MCU | R7FA6T3BB3CFM – Arm Cortex-M33 with FPU, 200 MHz, LQFP64 |
| Memory | 256 KB code flash, 40 KB SRAM, 4 KB data flash |
| Debugger | On-board SEGGER J-Link OB (micro-USB) |
| Headers | Arduino UNO R3 compatible, 2 × Pmod, MCU breakout holes |
| User I/O | 2 green LEDs, 1 push button |

## Installation

1. In the Arduino IDE, open the **Boards Manager** and install **Arduino UNO R4 Boards**.
   It provides the `arm-none-eabi-gcc 7-2017q4` toolchain this core uses.
2. Download this repository, or the release ZIP.
3. Copy it into your sketchbook so that you get:
   ```
   Documents/Arduino/hardware/arduino-git/renesas/boards.txt
   ```
   Do **not** use *Sketch → Include Library → Add .ZIP Library*. This is a board core, not a library.
4. Restart the IDE and select
   **Tools → Board → Arduino Renesas + FPB-RA6T3 → Renesas FPB-RA6T3 (R7FA6T3BB, J-Link)**.

> **Windows note:** if you clone the original ArduinoCore-renesas repository yourself, it contains symbolic links
> and git submodules. Extracting it fails with *"Le client ne dispose pas d'un privilège nécessaire"* /
> *"A required privilege is not held by the client"*. The release ZIP of this fork has all links resolved, so it
> extracts without Developer Mode.

## Uploading

Sketches are flashed at `0x00000000`, with no bootloader, through the on-board **J-Link OB** over SWD.

1. Install the **J-Link Software and Documentation Pack** from SEGGER: <https://www.segger.com/downloads/jlink/>.
   The upload script finds `JLink.exe` in `C:\Program Files\SEGGER\JLink*`. You can also set the `JLINK_PATH`
   environment variable to the folder that contains it. On Linux and macOS, `JLinkExe` must be in the `PATH`.
2. Connect the board with the micro-USB cable.
3. Click **Upload**. If the IDE asks for a port, pick any port, or use **Sketch → Upload Using Programmer**.
   The programmer is *SEGGER J-Link (FPB-RA6T3 on-board)*.

### Tools menu: *Option-setting memory (OFS)*

| Option | Effect |
|---|---|
| **Program FSP defaults (like e2 studio)** (default) | Also writes the option-setting memory with FSP default values: watchdogs off, HOCO 20 MHz, debug ID code unlocked. These are the same values an e² studio project writes. |
| **Do not program (code flash only)** | Writes only the sketch. Use this if your J-Link rejects the option-setting area. |

## Examples

Ready-to-use sketches are in **File → Examples → FPB_RA6T3_Examples** once the board is selected
(source: [`libraries/FPB_RA6T3_Examples`](libraries/FPB_RA6T3_Examples/examples)):

| Example | What it shows |
|---|---|
| `01_Blink_LED1_LED2` | The two user LEDs |
| `02_Button_Interrupt` | User switch S1 with `attachInterrupt()` |
| `03_AnalogRead_Serial` | A0–A5 with the 12-bit ADC, printed in volts |
| `04_Fade_PWM` | PWM fade on LED1 and D6 |
| `05_DAC_Sine` | Sine wave on DAC (P014) and ramp on DAC1 (P015) |
| `06_Serial1_Pmod1` | Bridge between `Serial` (D0/D1) and `Serial1` (Pmod1) |
| `07_I2C_Scanner` | Scans the I2C bus on SDA/SCL |
| `08_SPI_Loopback` | SPI0 test with D11 wired to D12 |
| `09_EEPROM_BootCounter` | Boot counter stored in the 4 KB data flash |
| `10_Tone_Melody` | `tone()` on D9 with a passive buzzer |

## Pinout

| Arduino | MCU pin | Functions |
|---|---|---|
| D0 / D1 | P410 / P411 | `Serial` RX / TX (SCI0) |
| D2 | P105 | interrupt (IRQ0) |
| D3 ~ | P408 | PWM (GPT1 B), IRQ7 |
| D4 | P500 | digital, AN016 |
| D5 ~ | P409 | PWM (GPT1 A), IRQ6 |
| D6 ~ | P113 | PWM (GPT2 A) |
| D7 | P008 | digital, AN008, IRQ12 |
| D8 | P006 | digital, AN006, IRQ11 |
| D9 ~ | P403 | PWM (GPT3 A), IRQ14 |
| D10 ~ | P301 | SPI CS, PWM (GPT4 B), IRQ6 |
| D11 | P109 | SPI MOSI (SPI0), `Serial1` TX (SCI9) |
| D12 | P110 | SPI MISO (SPI0), `Serial1` RX (SCI9) |
| D13 | P111 | SPI SCK (SPI0) |
| A0 – A3 | P000, P001, P002, P004 | AN000, AN001, AN002, AN004 |
| A4 / A5 | P003 / P013 | AN007 / AN011 (**not** I2C on this board) |
| 20 = `SDA` / 21 = `SCL` | P101 / P100 | `Wire` (I2C) |
| 22 = `LED_BUILTIN` = `LED1` | P207 | green LED, PWM (GPT5 A) |
| 23 = `LED2` | P206 | green LED, PWM (GPT5 B) |
| 24 = `SW1` | P304 | user button S1 (IRQ9) |
| 25 = `DAC` / 26 = `DAC1` | P014 / P015 | 12-bit DAC DA0 / DA1 (Pmod2 pins 10 / 9) |
| 27 – 43 | Pmod / header pins | see [`pins_arduino.h`](variants/FPB_RA6T3/pins_arduino.h) |

Notes:
- D3 and D5 share timer GPT1, so they run at the same PWM frequency. Each pin still has its own duty cycle.
- `analogRead()` returns 12-bit values after `analogReadResolution(12)`.

## Serial ports

The micro-USB connector is wired to the J-Link debugger only. The RA6T3's own USB is not connected, so there is
no native USB serial port.

| Object | Pins | Peripheral |
|---|---|---|
| `Serial` | D0 (RX) / D1 (TX) | SCI0 |
| `Serial1` | D12 (RX) / D11 (TX), also on Pmod1 | SCI9 (shared with SPI) |

To read `Serial` on your PC, connect a **3.3 V USB-serial adapter** to D0/D1.

## I2C (`Wire`)

The RA6T3 does not have the classic RIIC peripheral. Its I2C bus is the **I3C block running in legacy I2C mode**,
driven by the FSP `r_iic_b_master` / `r_iic_b_slave` drivers. A small compatibility header maps the
`r_iic_master` API that the core uses onto these drivers:
[`variants/FPB_RA6T3/includes/ra/fsp/inc/instances/r_iic_master.h`](variants/FPB_RA6T3/includes/ra/fsp/inc/instances/r_iic_master.h).

- Master and slave modes are supported.
- 100 kHz, 400 kHz and 1 MHz (`Wire.setClock()`) are supported. The SCL timings are computed for I3CCLK = 100 MHz,
  so expect up to about ±10 % on the actual bus frequency.
- At startup, P400 and P401 are driven high to enable the board's I2C pull-up selection. This matches Renesas'
  example projects.

## Clock configuration

The board has no main crystal fitted, so the system clock comes from the internal HOCO:

| Clock | Frequency | Used by |
|---|---|---|
| HOCO → PLL (/2 × 20) → ICLK | 200 MHz | CPU |
| PCLKA | 100 MHz | SCI (UART), SPI |
| PCLKB | 50 MHz | AGT (`millis()` / `micros()`) |
| PCLKC | 50 MHz | ADC |
| PCLKD | 100 MHz | GPT (PWM, `tone()`) |
| I3CCLK | 100 MHz | I2C |

The 32.768 kHz sub-clock crystal is fitted and enabled.

## Supported features

| Feature | Status |
|---|---|
| Digital I/O, `attachInterrupt` | ✅ |
| `analogRead` (12-bit ADC) | ✅ |
| `analogWrite` PWM (GPT), DAC (2 × 12-bit) | ✅ |
| `Serial`, `Serial1`, `SoftwareSerial` | ✅ |
| `Wire` master / slave | ✅ (IIC_B) |
| `SPI` | ✅ |
| `EEPROM` (4 KB data flash) | ✅ |
| `tone()`, `millis()`, `micros()`, `pulseIn()` | ✅ |
| `WDT`, `AnalogWave` | ✅ |
| RTC | ❌ the RA6T3 has no RTC |
| `Arduino_CAN` | ❌ not ported (the RA6T3 has CAN-FD lite) |
| Native USB (CDC, HID, MSD) | ❌ not wired on the board |
| WiFi / Ethernet libraries | ❌ |

## What was changed compared with ArduinoCore-renesas 1.6.0

| File | Change |
|---|---|
| `variants/FPB_RA6T3/` | **New variant**: pin map, linker script, BSP configuration, `libfsp.a`, FSP headers |
| `boards.txt` | New `fpb_ra6t3` board and OFS menu |
| `platform.txt` | New `jlink` upload tool |
| `programmers.txt` | New `jlink_ob` programmer |
| `tools/jlink/` | `jlink_upload.bat` / `jlink_upload.sh` (J-Link Commander wrapper) |
| `svd/R7FA6T3BB.svd` | Register description for debugging |
| `libraries/FPB_RA6T3_Examples/` | **New**: 10 example sketches for the board |
| `cores/arduino/time.cpp` | `micros()` also works on MCUs whose AGT0 is a 32-bit AGTW timer |
| `libraries/Wire/Wire.cpp` | IIC_B clock settings and slave extended configuration (`#if WIRE_USES_IIC_B`) |
| `libraries/SoftwareSerial/src/SoftwareSerial.cpp` | GPT6/GPT7/IRQ15 events guarded by `#ifdef` |

All core and library changes are guarded, so the existing boards (UNO R4, Portenta C33, …) behave exactly as before.

## How the variant was built

- **FSP version:** Renesas FSP **4.4.0**, the first release with RA6T3 support. It is the closest to the FSP 4.0.0
  that the Arduino core is written against.
- **Configuration headers** (`ra_cfg/fsp_cfg/**`): rendered from the official FSP 4.4.0 pack templates
  (`Renesas.RA_mcu_ra6t3.4.4.0.pack`, `Renesas.RA.4.4.0.pack`), with the Arduino-specific values taken from the
  Portenta C33 variant.
- **`libfsp.a`:** rebuilt for Cortex-M33 / FPv5-SP with these modules: BSP, `r_ioport`, `r_icu`, `r_elc`, `r_cgc`,
  `r_gpt`, `r_agt`, `r_sci_uart`, `r_sci_spi`, `r_sci_i2c`, `r_spi`, `r_iic_b_master`, `r_iic_b_slave`, `r_adc`,
  `r_dac`, `r_dmac`, `r_dtc`, `r_doc`, `r_lpm`, `r_wdt`, `r_flash_hp`, `r_crc`.
- **Linker script:** derived from the Portenta C33 one. The memory map is that of the R7FA6T3BB3CFM:
  option-setting memory at `0x0100A100` / `0x0100A200` and OSIS ID code at `0x0100A120`.
- **Pin functions:** taken from Renesas' FPB-RA6T3 quick-start project pin configuration.

## Credits and license

This repository is released under the **MIT License** (see [`LICENSE`](LICENSE)), like the upstream core.
Some bundled libraries and the Renesas FSP files keep their own license headers.

- [ArduinoCore-renesas](https://github.com/arduino/ArduinoCore-renesas) by Arduino – MIT License.
- [Renesas Flexible Software Package (FSP)](https://github.com/renesas/fsp) – BSD-3-Clause.
- FPB-RA6T3 port by **PULPY_GEMINI_ELRS**.

This project is not affiliated with Arduino or Renesas. FPB-RA6T3, RA6T3 and e² studio are trademarks of
Renesas Electronics Corporation.
