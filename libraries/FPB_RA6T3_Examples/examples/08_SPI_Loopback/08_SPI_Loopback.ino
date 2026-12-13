/*
  FPB-RA6T3 - SPI0 loopback test
  MOSI = D11 (P109), MISO = D12 (P110), SCK = D13 (P111), CS = D10 (P301).
  Put a wire between D11 and D12: every byte sent must be read back.
*/
#include <SPI.h>

void setup() {
  Serial.begin(115200);
  pinMode(SS, OUTPUT);
  digitalWrite(SS, HIGH);
  SPI.begin();
}

void loop() {
  uint8_t errors = 0;
  SPI.beginTransaction(SPISettings(1000000, MSBFIRST, SPI_MODE0));
  digitalWrite(SS, LOW);
  for (uint16_t i = 0; i < 256; i++) {
    uint8_t rx = SPI.transfer((uint8_t)i);
    if (rx != (uint8_t)i) errors++;
  }
  digitalWrite(SS, HIGH);
  SPI.endTransaction();
  Serial.print("SPI loopback: ");
  Serial.println(errors == 0 ? "OK" : "ERRORS (is D11 wired to D12?)");
  delay(1000);
}
