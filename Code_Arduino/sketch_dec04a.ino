#include <Servo.h>

const int trigPin = 8;
const int echoPin = 9;
const int servoPin = 10;
const int buzzerPin = 7;

Servo myServo;

int distance;
const int detectDistance = 40;

void setup() {
  pinMode(trigPin, OUTPUT);
  pinMode(echoPin, INPUT);
  pinMode(buzzerPin, OUTPUT);

  Serial.begin(9600);
  myServo.attach(servoPin);
}

void loop() {

  for (int angle = 0; angle <= 180; angle++) {
    scan(angle);
  }

  for (int angle = 180; angle >= 0; angle--) {
    scan(angle);
  }
}

void scan(int angle) {
  myServo.write(angle);
  delay(30);


  distance = getDistance();

  Serial.print(angle);
  Serial.print(",");
  Serial.println(distance);

  if (distance > 0 && distance <= detectDistance) {
    int freq = map(distance, 1, detectDistance, 2000, 400);
    tone(buzzerPin, freq);
  } else {
    noTone(buzzerPin);
  }

  delay(10);

}

int getDistance() {
  digitalWrite(trigPin, LOW);
  delayMicroseconds(2);

  digitalWrite(trigPin, HIGH);
  delayMicroseconds(10);
  digitalWrite(trigPin, LOW);

  long duration = pulseIn(echoPin, HIGH, 30000);

  if (duration == 0) return 0;

  return duration * 0.034 / 2;
}
