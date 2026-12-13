/*
  FPB-RA6T3 - PWM fade on LED1 (GPT5 A) and on D3 / D5 / D6 / D9 / D10
  PWM pins: D3 (GPT1B) D5 (GPT1A) D6 (GPT2A) D9 (GPT3A) D10 (GPT4B), LED1/LED2 (GPT5).
*/
void setup() {
  analogWriteResolution(8);
}

void loop() {
  for (int v = 0; v <= 255; v += 5) {
    analogWrite(LED1, v);
    analogWrite(6, 255 - v);
    delay(15);
  }
  for (int v = 255; v >= 0; v -= 5) {
    analogWrite(LED1, v);
    analogWrite(6, 255 - v);
    delay(15);
  }
}
