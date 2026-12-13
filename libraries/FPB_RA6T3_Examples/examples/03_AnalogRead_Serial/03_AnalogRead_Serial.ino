/*
  FPB-RA6T3 - Read A0..A5 with the 12-bit ADC and print them on Serial (D0/D1)
  A0=P000 A1=P001 A2=P002 A3=P004 A4=P003 A5=P013. Full scale = 3.3 V (AVCC0).
*/
const uint8_t inputs[] = { A0, A1, A2, A3, A4, A5 };

void setup() {
  Serial.begin(115200);
  analogReadResolution(12);   // 0..4095
}

void loop() {
  for (uint8_t i = 0; i < sizeof(inputs); i++) {
    int raw = analogRead(inputs[i]);
    float volts = raw * 3.3f / 4095.0f;
    Serial.print("A"); Serial.print(i); Serial.print("=");
    Serial.print(volts, 3); Serial.print(" V  ");
  }
  Serial.println();
  delay(500);
}
