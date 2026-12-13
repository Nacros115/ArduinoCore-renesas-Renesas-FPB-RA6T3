/*
  FPB-RA6T3 - Blink the two user LEDs
  LED1 (P207) = LED_BUILTIN, LED2 (P206). Both are green and active high.
*/
void setup() {
  pinMode(LED1, OUTPUT);
  pinMode(LED2, OUTPUT);
}

void loop() {
  digitalWrite(LED1, HIGH);
  digitalWrite(LED2, LOW);
  delay(250);
  digitalWrite(LED1, LOW);
  digitalWrite(LED2, HIGH);
  delay(250);
}
