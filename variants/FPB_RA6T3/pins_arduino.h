/*
 * pins_arduino.h - Renesas FPB-RA6T3 (R7FA6T3BB3CFM, Cortex-M33 @ 200 MHz)
 * Arduino UNO R3 compatible headers J1/J2/J5/J6, two Pmod ports, 2 user LEDs, 1 user switch.
 * Board port by PULPY_GEMINI_ELRS for ArduinoCore-renesas.
 */
#pragma once

#define PIN(X,Y) (X * 16 + Y)

// Pin count
// ----
#ifdef __cplusplus
extern "C" unsigned int PINCOUNT_fn();
#endif
#define PINS_COUNT           (PINCOUNT_fn())
#define NUM_DIGITAL_PINS     (22u)
#define NUM_ANALOG_INPUTS    (6u)
#define NUM_ANALOG_OUTPUTS   (2u)

#define PIN_A0   (14u)
#define PIN_A1   (15u)
#define PIN_A2   (16u)
#define PIN_A3   (17u)
#define PIN_A4   (18u)
#define PIN_A5   (19u)

#undef A0
#undef A1
#undef A2
#undef A3
#undef A4
#undef A5
static const uint8_t A0 = PIN_A0;
static const uint8_t A1 = PIN_A1;
static const uint8_t A2 = PIN_A2;
static const uint8_t A3 = PIN_A3;
static const uint8_t A4 = PIN_A4;
static const uint8_t A5 = PIN_A5;

/* 12-bit DAC: DA0 = P014 (Pmod2 pin 10), DA1 = P015 (Pmod2 pin 9) */
#define DAC8_HOWMANY  (0)
#define DAC12_HOWMANY (2)
#define DAC           (25u)
#define DAC1          (26u)
#define IS_DAC(x)     (x == DAC || x == DAC1)
#define DAC_ADDRESS_12_CH0          R_DAC_BASE
#define DAC_ADDRESS_12_CH1          (R_DAC_BASE+2)

// Digital pins
// -----------
#define PIN_D0   (0u)
#define PIN_D1   (1u)
#define PIN_D2   (2u)
#define PIN_D3   (3u)
#define PIN_D4   (4u)
#define PIN_D5   (5u)
#define PIN_D6   (6u)
#define PIN_D7   (7u)
#define PIN_D8   (8u)
#define PIN_D9   (9u)
#define PIN_D10  (10u)
#define PIN_D11  (11u)
#define PIN_D12  (12u)
#define PIN_D13  (13u)
#define PIN_D14  (14u)
#define PIN_D15  (15u)
#define PIN_D16  (16u)
#define PIN_D17  (17u)
#define PIN_D18  (18u)
#define PIN_D19  (19u)
#define PIN_D20  (20u)
#define PIN_D21  (21u)

#undef D0
#undef D1
#undef D2
#undef D3
#undef D4
#undef D5
#undef D6
#undef D7
#undef D8
#undef D9
#undef D10
#undef D11
#undef D12
#undef D13
#undef D14
#undef D15
static const uint8_t D0 = PIN_D0;
static const uint8_t D1 = PIN_D1;
static const uint8_t D2 = PIN_D2;
static const uint8_t D3 = PIN_D3;
static const uint8_t D4 = PIN_D4;
static const uint8_t D5 = PIN_D5;
static const uint8_t D6 = PIN_D6;
static const uint8_t D7 = PIN_D7;
static const uint8_t D8 = PIN_D8;
static const uint8_t D9 = PIN_D9;
static const uint8_t D10 = PIN_D10;
static const uint8_t D11 = PIN_D11;
static const uint8_t D12 = PIN_D12;
static const uint8_t D13 = PIN_D13;
static const uint8_t D14 = PIN_D14;
static const uint8_t D15 = PIN_D15;

/* Extra pins of the FPB-RA6T3 (Arduino pin numbers) */
#define PIN_LED1        (22u)   /* P207, green, active high */
#define PIN_LED2        (23u)   /* P206, green, active high */
#define PIN_SW1         (24u)   /* P304, user switch S1 (IRQ9) */
#define PIN_P014        (25u)   /* DA0 / AN012 - Pmod2 pin 10 */
#define PIN_P015        (26u)   /* DA1 / AN013 - Pmod2 pin 9 */
#define PIN_P402        (27u)   /* Pmod1 pin 7 */
#define PIN_P005        (28u)   /* Pmod1 pin 8 */
#define PIN_P107        (29u)   /* Pmod1 pin 9 */
#define PIN_P106        (30u)   /* Pmod1 pin 10 */
#define PIN_P103        (31u)   /* Pmod2 pin 1 */
#define PIN_P102        (32u)   /* Pmod2 pin 4 */
#define PIN_P205        (33u)   /* Pmod2 pin 7 */
#define PIN_P407        (34u)   /* Pmod2 pin 8 */
#define PIN_P208        (35u)   /* Arduino RESET line (J2-3) */
#define PIN_I2C_SEL_SCL (36u)   /* P400 - I2C/I3C pull-up selection */
#define PIN_I2C_SEL_SDA (37u)   /* P401 - I2C/I3C pull-up selection */
#define PIN_P302        (38u)
#define PIN_P303        (39u)
#define PIN_P112        (40u)
#define PIN_P104        (41u)
#define PIN_P212        (42u)
#define PIN_P213        (43u)

static const uint8_t LED1 = PIN_LED1;
static const uint8_t LED2 = PIN_LED2;
static const uint8_t SW1  = PIN_SW1;
#define USER_BTN        PIN_SW1

#define digitalPinHasPWM(p) (IS_PIN_PWM(getPinCfgs(p, PIN_CFG_REQ_PWM)[0]))
// LEDs
// ----
#define PIN_LED     PIN_LED1
#define LED_BUILTIN PIN_LED

/****** RTC CORE DEFINES *******/
/* The RA6T3 has no RTC peripheral */
#define RTC_HOWMANY     0

/****** UART CORE DEFINES ******/
/* No native USB on this board (the micro-USB goes to the on-board J-Link):
 *   Serial  = SCI0 on D0 (RX, P410) / D1 (TX, P411)
 *   Serial1 = SCI9 on Pmod1 TXD9 (P109 = D11) / RXD9 (P110 = D12) - shared with SPI */
#define SERIAL_HOWMANY      2
#define UART1_TX_PIN        1
#define UART1_RX_PIN        0
#define UART2_TX_PIN        11
#define UART2_RX_PIN        12

/****** WIRE CORE DEFINES ******/
/* I2C on the Arduino SDA/SCL pins (J1-9 / J1-10): P101 / P100, IIC0 (I3C block, legacy I2C mode) */
#define WIRE_HOWMANY            1
#define WIRE_INTERFACES_COUNT   WIRE_HOWMANY
#define WIRE_SDA_PIN            20
#define WIRE_SCL_PIN            21

static const uint8_t SDA = WIRE_SDA_PIN;
static const uint8_t SCL = WIRE_SCL_PIN;

/****** SPI CORE DEFINES ******/
/* SPI0 (RSPI) on D11 (MOSI, P109), D12 (MISO, P110), D13 (SCK, P111), CS on D10 (P301) */
#define SPI_HOWMANY       1

#define PIN_SPI_MOSI  (11)
#define PIN_SPI_MISO  (12)
#define PIN_SPI_SCK   (13)
#define PIN_SPI_CS    (10)
#define FORCE_SPI_MODE  (MODE_SPI)

static const uint8_t MOSI = PIN_SPI_MOSI;
static const uint8_t MISO = PIN_SPI_MISO;
static const uint8_t SCK  = PIN_SPI_SCK;
static const uint8_t CS   = PIN_SPI_CS;
static const uint8_t SS   = PIN_SPI_CS;

/****** GTP CORE DEFINES *******/
/* GPT0..GPT5 */
#define GTP32_HOWMANY     0
#define GTP16_HOWMANY     6
#define GPT_HOWMANY       6

/****** AGT CORE DEFINES *******/
#define AGT_HOWMANY       2

/****** CAN CORE DEFINES ******/
#define CAN_HOWMANY       0
#define CANFD_HOWMANY     0

#define EXT_INTERRUPTS_HOWMANY 15

/****** USB ******/
#define USB_VID           (0x045B)
#define USB_PID           (0x0000)
#define USB_NAME          "FPB-RA6T3"

/* EEPROM DEFINES (4 KB data flash) */
#define ARDUINO_FLASH_TYPE  HP_FLASH
#define FLASH_BASE_ADDRESS  0x08000000
#define FLASH_TOTAL_SIZE    0x1000
#define FLASH_BLOCK_SIZE    0x40
