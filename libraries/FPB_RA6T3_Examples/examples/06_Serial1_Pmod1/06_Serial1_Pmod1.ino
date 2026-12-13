/*
  FPB-RA6T3 - Serial bridge between Serial (D0/D1, SCI0) and Serial1 (Pmod1 UART, SCI9)
  Serial1: TX = P109 (D11, Pmod1 pin 2), RX = P110 (D12, Pmod1 pin 3).
  Note: Serial1 shares D11/D12 with SPI, don't use both at the same time.
*/
void setup() {
  Serial.begin(115200);
  Serial1.begin(115200);
  Serial.println("Serial <-> Serial1 bridge");
}

void loop() {
  while (Serial.available())  Serial1.write(Serial.read());
  while (Serial1.available()) Serial.write(Serial1.read());
}
