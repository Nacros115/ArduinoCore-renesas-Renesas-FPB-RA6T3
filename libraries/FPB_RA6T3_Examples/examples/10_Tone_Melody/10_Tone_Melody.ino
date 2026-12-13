/*
  FPB-RA6T3 - tone() on D9
  Connect a passive buzzer between D9 and GND. Press S1 to play the melody again.
*/
const int notes[]     = { 262, 294, 330, 349, 392, 440, 494, 523 };
const int durations[] = { 200, 200, 200, 200, 200, 200, 200, 400 };

void play() {
  for (uint8_t i = 0; i < 8; i++) {
    tone(9, notes[i], durations[i]);
    delay(durations[i] * 1.3);
  }
  noTone(9);
}

void setup() {
  pinMode(SW1, INPUT);
  play();
}

void loop() {
  static int last = HIGH;
  int now = digitalRead(SW1);
  if (now != last) { play(); delay(200); }
  last = digitalRead(SW1);
}
