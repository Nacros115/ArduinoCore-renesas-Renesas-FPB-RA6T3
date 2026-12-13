/*
  FPB-RA6T3 - User switch S1 (P304, IRQ9) with an interrupt
  Each press of S1 toggles LED2 and prints the press count on Serial (D0/D1).
  Serial is the UART on D0 (RX) / D1 (TX): use a 3.3 V USB-serial adapter to read it.
*/
volatile uint32_t presses = 0;
volatile bool changed = false;

void onButton() {
  static uint32_t last = 0;
  uint32_t now = millis();
  if (now - last > 50) {          // simple debounce
    presses++;
    changed = true;
    last = now;
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(LED2, OUTPUT);
  pinMode(SW1, INPUT);
  attachInterrupt(digitalPinToInterrupt(SW1), onButton, CHANGE);
  Serial.println("Press S1...");
}

void loop() {
  if (changed) {
    changed = false;
    digitalWrite(LED2, !digitalRead(LED2));
    Serial.print("S1 events: ");
    Serial.println(presses);
  }
}
