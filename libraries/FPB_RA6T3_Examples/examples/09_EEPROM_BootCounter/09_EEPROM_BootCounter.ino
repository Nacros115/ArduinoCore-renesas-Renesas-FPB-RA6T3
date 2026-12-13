/*
  FPB-RA6T3 - EEPROM (4 KB data flash) boot counter
  Counts the resets / power cycles and keeps the value in the data flash.
*/
#include <EEPROM.h>

void setup() {
  Serial.begin(115200);
  uint32_t boots = 0;
  EEPROM.get(0, boots);
  if (boots == 0xFFFFFFFF) boots = 0;   // erased flash
  boots++;
  EEPROM.put(0, boots);
  Serial.print("Boot number: ");
  Serial.println(boots);
}

void loop() {
  digitalWrite(LED_BUILTIN, (millis() / 500) & 1);
}
