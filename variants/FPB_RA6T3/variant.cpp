/*
 * variant.cpp - Renesas FPB-RA6T3
 */
#include "Arduino.h"
#include "pinmux.inc"

extern "C" const PinMuxCfg_t g_pin_cfg[] = {
  { BSP_IO_PORT_04_PIN_10,    P410  }, /* (0) D0  RX  (SCI0 RXD0) */
  { BSP_IO_PORT_04_PIN_11,    P411  }, /* (1) D1  TX  (SCI0 TXD0) */
  { BSP_IO_PORT_01_PIN_05,    P105  }, /* (2) D2 */
  { BSP_IO_PORT_04_PIN_08,    P408  }, /* (3) D3~ (GTIOC1B) */
  { BSP_IO_PORT_05_PIN_00,    P500  }, /* (4) D4  (AN016) */
  { BSP_IO_PORT_04_PIN_09,    P409  }, /* (5) D5~ (GTIOC1A) */
  { BSP_IO_PORT_01_PIN_13,    P113  }, /* (6) D6~ (GTIOC2A) */
  { BSP_IO_PORT_00_PIN_08,    P008  }, /* (7) D7  (AN008) */
  { BSP_IO_PORT_00_PIN_06,    P006  }, /* (8) D8  (AN006) */
  { BSP_IO_PORT_04_PIN_03,    P403  }, /* (9) D9~ (GTIOC3A) */
  { BSP_IO_PORT_03_PIN_01,    P301  }, /* (10) D10~ SS (GTIOC4B) */
  { BSP_IO_PORT_01_PIN_09,    P109  }, /* (11) D11 MOSI (SPI0 MOSIA / TXD9) */
  { BSP_IO_PORT_01_PIN_10,    P110  }, /* (12) D12 MISO (SPI0 MISOA / RXD9) */
  { BSP_IO_PORT_01_PIN_11,    P111  }, /* (13) D13 SCK  (SPI0 RSPCKA / SCK9) */
  { BSP_IO_PORT_00_PIN_00,    P000  }, /* (14) A0  (AN000) */
  { BSP_IO_PORT_00_PIN_01,    P001  }, /* (15) A1  (AN001) */
  { BSP_IO_PORT_00_PIN_02,    P002  }, /* (16) A2  (AN002) */
  { BSP_IO_PORT_00_PIN_04,    P004  }, /* (17) A3  (AN004) */
  { BSP_IO_PORT_00_PIN_03,    P003  }, /* (18) A4  (AN007) */
  { BSP_IO_PORT_00_PIN_13,    P013  }, /* (19) A5  (AN011) */
  { BSP_IO_PORT_01_PIN_01,    P101  }, /* (20) SDA (I3C/IIC0 SDA) */
  { BSP_IO_PORT_01_PIN_00,    P100  }, /* (21) SCL (I3C/IIC0 SCL) */
  { BSP_IO_PORT_02_PIN_07,    P207  }, /* (22) LED1 green (LED_BUILTIN) */
  { BSP_IO_PORT_02_PIN_06,    P206  }, /* (23) LED2 green */
  { BSP_IO_PORT_03_PIN_04,    P304  }, /* (24) S1 user switch */
  { BSP_IO_PORT_00_PIN_14,    P014  }, /* (25) DA0 / AN012 (Pmod2 pin 10) */
  { BSP_IO_PORT_00_PIN_15,    P015  }, /* (26) DA1 / AN013 (Pmod2 pin 9) */
  { BSP_IO_PORT_04_PIN_02,    P402  }, /* (27) Pmod1 pin 7 (IRQ4) */
  { BSP_IO_PORT_00_PIN_05,    P005  }, /* (28) Pmod1 pin 8 (AN005) */
  { BSP_IO_PORT_01_PIN_07,    P107  }, /* (29) Pmod1 pin 9 */
  { BSP_IO_PORT_01_PIN_06,    P106  }, /* (30) Pmod1 pin 10 */
  { BSP_IO_PORT_01_PIN_03,    P103  }, /* (31) Pmod2 pin 1 (CTS_RTS0) */
  { BSP_IO_PORT_01_PIN_02,    P102  }, /* (32) Pmod2 pin 4 (SCK0) */
  { BSP_IO_PORT_02_PIN_05,    P205  }, /* (33) Pmod2 pin 7 (IRQ1) */
  { BSP_IO_PORT_04_PIN_07,    P407  }, /* (34) Pmod2 pin 8 */
  { BSP_IO_PORT_02_PIN_08,    P208  }, /* (35) Arduino RESET line (J2-3) */
  { BSP_IO_PORT_04_PIN_00,    P400  }, /* (36) I2C/I3C pull-up select (SCL) */
  { BSP_IO_PORT_04_PIN_01,    P401  }, /* (37) I2C/I3C pull-up select (SDA) */
  { BSP_IO_PORT_03_PIN_02,    P302  }, /* (38) Pmod2 CTS0 (alt) */
  { BSP_IO_PORT_03_PIN_03,    P303  }, /* (39) Pmod1 CTS9 (alt) */
  { BSP_IO_PORT_01_PIN_12,    P112  }, /* (40) J3 header */
  { BSP_IO_PORT_01_PIN_04,    P104  }, /* (41) J4 header */
  { BSP_IO_PORT_02_PIN_12,    P212  }, /* (42) J3 header (EXTAL, RXD0 alt) */
  { BSP_IO_PORT_02_PIN_13,    P213  }, /* (43) J3 header (XTAL, TXD0 alt) */
};

extern "C" {
    unsigned int PINCOUNT_fn() {
        return (sizeof(g_pin_cfg) / sizeof(g_pin_cfg[0]));
    }
}

int32_t getPinIndex(bsp_io_port_pin_t p) {
  int max_index = PINS_COUNT;
  int rv = -1;
  for(int i = 0; i < max_index; i++) {
    if(g_pin_cfg[i].pin == p) {
      rv = i;
      break;
    }
  }
  return rv;
}

void initVariant() {
  /* User LEDs off */
  pinMode(PIN_LED1, OUTPUT);
  digitalWrite(PIN_LED1, LOW);
  pinMode(PIN_LED2, OUTPUT);
  digitalWrite(PIN_LED2, LOW);

  /* P400 / P401 select the pull-ups of the Arduino SDA/SCL (I3C) bus.
     Driven high like in the Renesas FPB-RA6T3 example projects (I2C pull-ups active). */
  pinMode(PIN_I2C_SEL_SCL, OUTPUT);
  digitalWrite(PIN_I2C_SEL_SCL, HIGH);
  pinMode(PIN_I2C_SEL_SDA, OUTPUT);
  digitalWrite(PIN_I2C_SEL_SDA, HIGH);

  /* User switch S1 */
  pinMode(PIN_SW1, INPUT);
}
