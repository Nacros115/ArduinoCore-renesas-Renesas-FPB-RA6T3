/*
  FPB-RA6T3 - I2C scanner
  I2C bus = Arduino SDA (P101, J1-9) / SCL (P100, J1-10). Not on A4/A5 on this board!
  The bus is the I3C block in I2C mode (IIC0). Pull-ups are fitted on the board.
*/
#include <Wire.h>

void setup() {
  Serial.begin(115200);
  Wire.begin();
  Wire.setClock(100000);
}

void loop() {
  uint8_t found = 0;
  Serial.println("Scanning...");
  for (uint8_t addr = 1; addr < 127; addr++) {
    Wire.beginTransmission(addr);
    if (Wire.endTransmission() == 0) {
      Serial.print("  device at 0x");
      if (addr < 16) Serial.print('0');
      Serial.println(addr, HEX);
      found++;
    }
  }
  Serial.print(found);
  Serial.println(" device(s) found\n");
  delay(3000);
}
