# Renesas FPB-RA6T3 for ArduinoCore-renesas 1.6.0

Board: **FPB-RA6T3** (RTK7FPA6T3S00001BE) - R7FA6T3BB3CFM, Arm Cortex-M33 @ 200 MHz,
256 KB code flash, 40 KB SRAM, 4 KB data flash.

## Clock
No main crystal is fitted on the board: HOCO 20 MHz -> PLL (/2 x20) = 200 MHz.
ICLK 200 MHz, PCLKA 100 MHz (SCI, SPI), PCLKB 50 MHz (AGT), PCLKC 50 MHz (ADC), PCLKD 100 MHz (GPT),
I3CCLK 100 MHz (I2C).

## Pin map (Arduino number -> MCU pin)
| Arduino | MCU  | Functions |
|---|---|---|
| D0 / D1 | P410 / P411 | `Serial` (SCI0 RXD0 / TXD0) |
| D2 | P105 | IRQ0 |
| D3~ | P408 | PWM GPT1 B, IRQ7 |
| D4 | P500 | AN016 |
| D5~ | P409 | PWM GPT1 A, IRQ6 |
| D6~ | P113 | PWM GPT2 A |
| D7 | P008 | AN008, IRQ12 |
| D8 | P006 | AN006, IRQ11 |
| D9~ | P403 | PWM GPT3 A, IRQ14 |
| D10~ | P301 | SPI CS, PWM GPT4 B, IRQ6 |
| D11 | P109 | SPI MOSI (SPI0), `Serial1` TX (SCI9) |
| D12 | P110 | SPI MISO (SPI0), `Serial1` RX (SCI9) |
| D13 | P111 | SPI SCK (SPI0) |
| A0..A3 | P000, P001, P002, P004 | AN000, AN001, AN002, AN004 |
| A4, A5 | P003, P013 | AN007, AN011 (I2C is NOT on A4/A5 on this board) |
| 20 / 21 (SDA / SCL) | P101 / P100 | `Wire` (IIC0 = I3C block in I2C mode) |
| 22 = LED_BUILTIN = LED1 | P207 | green LED, PWM GPT5 A |
| 23 = LED2 | P206 | green LED, PWM GPT5 B |
| 24 = SW1 | P304 | user switch S1 (IRQ9) |
| 25 = DAC / 26 = DAC1 | P014 / P015 | 12-bit DAC DA0 / DA1 (Pmod2 pins 10 / 9) |
| 27..43 | Pmod / header pins | see pins_arduino.h |

D3/D5 share GPT1 (same PWM frequency), D11/D12 can also output GPT1 PWM.

## Serial
The micro-USB connector goes to the on-board J-Link (debugger only), there is no native USB:
`Serial` is the UART on D0/D1 - use a 3.3 V USB-serial adapter to see it on the PC.
`Serial1` is SCI9 on Pmod1 (P109 TX / P110 RX = D11/D12).

## Upload
Uses the on-board SEGGER J-Link OB through **J-Link Commander**: install the
"J-Link Software and Documentation Pack" (https://www.segger.com/downloads/jlink/).
The script looks for JLink.exe in `C:\Program Files\SEGGER\JLink*` (or set `JLINK_PATH`).
Use **Upload** (select any port if the IDE asks for one) or **Sketch > Upload Using Programmer**.

Menu *Tools > Option-setting memory (OFS)*: by default the FSP default option bytes are
programmed (like an e2 studio project: watchdogs off, HOCO 20 MHz, no ID code). Choose
"Do not program" to write only the code flash.

## Not supported
No RTC on the RA6T3 (RTC library), Arduino_CAN, USB libraries, WiFi/Ethernet libraries.

## Sources
FSP 4.4.0 (first FSP release with RA6T3 support), BSP configuration rendered from the
FSP 4.4.0 packs, libfsp.a rebuilt for R7FA6T3BB3CFM. Wire uses r_iic_b_master through a
small compatibility header (includes/ra/fsp/inc/instances/r_iic_master.h).
