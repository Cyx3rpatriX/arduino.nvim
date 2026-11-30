-- Sketch templates for :ArduinoNew. {{name}} is replaced with the sketch name.
return {
  {
    id = "blank",
    name = "Blank",
    desc = "empty setup() and loop()",
    code = [==[
// {{name}}

void setup() {

}

void loop() {

}
]==],
  },
  {
    id = "blink",
    name = "Blink",
    desc = "blink the built-in LED",
    code = [==[
// {{name}} - Blink the built-in LED

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
}

void loop() {
  digitalWrite(LED_BUILTIN, HIGH);
  delay(500);
  digitalWrite(LED_BUILTIN, LOW);
  delay(500);
}
]==],
  },
  {
    id = "serial",
    name = "Serial Hello",
    desc = "print a counter over serial",
    code = [==[
// {{name}} - Serial hello (open :ArduinoMonitor at 9600 baud)

int counter = 0;

void setup() {
  Serial.begin(9600);
  Serial.println("CYX://ARDUINO online");
}

void loop() {
  Serial.print("tick ");
  Serial.println(counter++);
  delay(1000);
}
]==],
  },
  {
    id = "button",
    name = "Button",
    desc = "button on pin 2 controls the LED",
    code = [==[
// {{name}} - Button on pin 2 (to GND) controls the built-in LED

const int BUTTON_PIN = 2;

void setup() {
  pinMode(BUTTON_PIN, INPUT_PULLUP);
  pinMode(LED_BUILTIN, OUTPUT);
}

void loop() {
  bool pressed = digitalRead(BUTTON_PIN) == LOW;
  digitalWrite(LED_BUILTIN, pressed ? HIGH : LOW);
}
]==],
  },
  {
    id = "analog",
    name = "Analog Read",
    desc = "read A0 and print it over serial",
    code = [==[
// {{name}} - Read a potentiometer or sensor on A0

const int SENSOR_PIN = A0;

void setup() {
  Serial.begin(9600);
}

void loop() {
  int value = analogRead(SENSOR_PIN);
  Serial.println(value);
  delay(100);
}
]==],
  },
  {
    id = "fade",
    name = "Fade",
    desc = "fade an LED on PWM pin 9",
    code = [==[
// {{name}} - Fade an LED on PWM pin 9

const int LED_PIN = 9;
int brightness = 0;
int step = 5;

void setup() {
  pinMode(LED_PIN, OUTPUT);
}

void loop() {
  analogWrite(LED_PIN, brightness);
  brightness += step;
  if (brightness <= 0 || brightness >= 255) {
    step = -step;
  }
  delay(30);
}
]==],
  },
  {
    id = "servo",
    name = "Servo Sweep",
    desc = "sweep a servo on pin 9",
    code = [==[
// {{name}} - Sweep a servo on pin 9

#include <Servo.h>

Servo servo;

void setup() {
  servo.attach(9);
}

void loop() {
  for (int pos = 0; pos <= 180; pos++) {
    servo.write(pos);
    delay(15);
  }
  for (int pos = 180; pos >= 0; pos--) {
    servo.write(pos);
    delay(15);
  }
}
]==],
  },
  {
    id = "neopixel",
    name = "NeoPixel",
    desc = "color wipe on a WS2812 strip",
    needs = "Adafruit NeoPixel",
    code = [==[
// {{name}} - NeoPixel color wipe
// Needs the "Adafruit NeoPixel" library: :ArduinoLib neopixel

#include <Adafruit_NeoPixel.h>

const int LED_PIN = 6;
const int LED_COUNT = 8;

Adafruit_NeoPixel strip(LED_COUNT, LED_PIN, NEO_GRB + NEO_KHZ800);

void colorWipe(uint32_t color, int wait) {
  for (int i = 0; i < strip.numPixels(); i++) {
    strip.setPixelColor(i, color);
    strip.show();
    delay(wait);
  }
}

void setup() {
  strip.begin();
  strip.setBrightness(40);
  strip.show();
}

void loop() {
  colorWipe(strip.Color(31, 81, 255), 60);  // neon blue
  colorWipe(strip.Color(0, 240, 255), 60);  // cyan
  colorWipe(strip.Color(255, 42, 109), 60); // neon pink
  colorWipe(strip.Color(0, 0, 0), 30);      // off
}
]==],
  },
}
