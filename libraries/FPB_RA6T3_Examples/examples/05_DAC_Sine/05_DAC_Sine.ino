/*
  FPB-RA6T3 - 12-bit DAC
  DAC  = DA0 on P014 (Pmod2 pin 10)
  DAC1 = DA1 on P015 (Pmod2 pin 9)
  Outputs a slow sine wave on DAC and a ramp on DAC1 (0..3.3 V).
*/
void setup() {
  analogWriteResolution(12);   // 0..4095
}

void loop() {
  for (int i = 0; i < 360; i += 2) {
    float s = sinf(i * PI / 180.0f);
    analogWrite(DAC, (int)(2047.5f + 2047.0f * s));
    analogWrite(DAC1, (i * 4095) / 360);
    delayMicroseconds(500);
  }
}
