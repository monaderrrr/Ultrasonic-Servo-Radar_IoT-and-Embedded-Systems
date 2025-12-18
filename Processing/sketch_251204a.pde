// Ultra-minimal Fullscreen Radar — big distance readout, green theme
// Reads serial lines: "angle,distance" or "HOLD angle,distance"
// Port: COM8 @ 9600

import processing.serial.*;

Serial myPort;

float currAngle = 0;    // 0..180
int currDistance = 0;   // cm (0 means no reading)
int detectDistance = 30; // threshold (cm)
int maxDisplayDistance = 400; // mapping cap

PFont bigFont;
PFont mediumFont;

ArrayList<PVector> traces; // subtle trace dots
int traceLimit = 200;

void setup() {
  fullScreen();
  smooth(8);
  frameRate(60);

  try {
    myPort = new Serial(this, "COM8", 9600);
    myPort.bufferUntil('\n');
  } catch (Exception e) {
    println("ERROR opening COM8: " + e);
  }

  bigFont = createFont("Arial-BoldMT", 160);
  mediumFont = createFont("ArialMT", 28);
  textFont(mediumFont);

  traces = new ArrayList<PVector>();
  noCursor(); // cleaner full-screen look
}

void draw() {
  // background color interpolates: green (safe) -> yellow -> red (danger)
  float t = 1.0;
  if (currDistance > 0) t = constrain((float)currDistance / (float)maxDisplayDistance, 0, 1);
  // compute color: at t=1 -> green; t=0 -> red. We want reverse mapping so close=red.
  color safe = color(30, 180, 90);
  color warn = color(240, 200, 60);
  color danger = color(220, 60, 60);
  color bgCol;
  if (currDistance <= detectDistance && currDistance > 0) {
    // dangerous zone: pulse between red and darker red
    float pulse = 0.5 + 0.5 * sin(frameCount * 0.12);
    bgCol = lerpColor(danger, color(140,20,20), pulse);
  } else if (currDistance > 0 && currDistance < (detectDistance * 3)) {
    // near zone: yellowish
    float p2 = map(currDistance, detectDistance, detectDistance*3, 0, 1);
    bgCol = lerpColor(warn, safe, p2);
  } else {
    // safe / unknown
    bgCol = safe;
  }

  // subtle radial gradient
  pushMatrix();
  translate(width/2, height/2);
  for (int r = int(max(width, height)); r > 0; r -= 12) {
    float f = map(r, 0, max(width, height), 0, 1);
    color c = lerpColor(color(8,12,8), bgCol, 1 - f);
    noStroke();
    fill(c);
    ellipse(0, 0, r, r);
  }
  popMatrix();

  // center big distance readout
  drawCenterReadout();

  // radar needle and trace dots (very minimal)
  drawNeedleAndTraces();

  // top small angle label
  fill(220);
  textAlign(CENTER, TOP);
  textSize(18);
  text("Angle: " + int(currAngle) + "°", width/2, 18);

  // bottom hint
  textAlign(CENTER, BOTTOM);
  textSize(14);
  fill(200, 180);
  text("C : clear    |    Q : quit", width/2, height - 12);
}

void drawCenterReadout() {
  float cx = width/2;
  float cy = height/2;

  // large number
  textFont(bigFont);
  textAlign(CENTER, CENTER);
  if (currDistance > 0) {
    // distance text
    fill(255);
    textSize(constrain(map(width, 800, 2400, 140, 320), 100, 320));
    text(currDistance, cx, cy - 20);

    // unit
    textFont(mediumFont);
    fill(230);
    textSize(32);
    text("cm", cx, cy + (constrain(map(width, 800, 2400, 90, 180), 60, 180)));

    // status text
    if (currDistance <= detectDistance) {
      fill(255, 230, 230);
      textSize(constrain(map(width, 800, 2400, 42, 72), 28, 72));
      text("TOO CLOSE — MOVE AWAY", cx, cy + 220);
    } else {
      fill(220, 245, 220);
      textSize(constrain(map(width, 800, 2400, 30, 48), 20, 48));
      text("SAFE", cx, cy + 220);
    }
  } else {
    fill(230);
    textSize(constrain(map(width, 800, 2400, 80, 160), 60, 160));
    text("--", cx, cy - 20);
    textFont(mediumFont);
    fill(210);
    textSize(30);
    text("Waiting for data...", cx, cy + 80);
  }
  // reset font
  textFont(mediumFont);
}

void drawNeedleAndTraces() {
  float cx = width/2;
  float cy = height/2;
  float radius = min(width, height) * 0.42;

  // needle angle: map 0..180 to -90..+90
  float ang = radians(map(currAngle, 0, 180, -90, 90));
  stroke(220, 255);
  strokeWeight(3);
  line(cx, cy, cx + radius * cos(ang), cy - radius * sin(ang));

  // small center dot
  noStroke();
  fill(245);
  ellipse(cx, cy, 8, 8);

  // add current hit to traces (small)
  if (currDistance > 0) {
    float d = constrain(currDistance, 0, maxDisplayDistance);
    float r = map(d, 0, maxDisplayDistance, 0, radius);
    float px = cx + r * cos(ang);
    float py = cy - r * sin(ang);
    traces.add(new PVector(px, py));
    if (traces.size() > traceLimit) traces.remove(0);
  }

  // draw traces (fainter farther back)
  for (int i = 0; i < traces.size(); i++) {
    float alpha = map(i, 0, traces.size(), 12, 160);
    PVector p = traces.get(i);
    noStroke();
    fill(180, 255, 200, alpha);
    float s = map(i, 0, traces.size(), 2.0, 6.0);
    ellipse(p.x, p.y, s, s);
  }
}

// ---------------- Serial parsing ----------------
void serialEvent(Serial s) {
  String line = s.readStringUntil('\n');
  if (line == null) return;
  line = trim(line);
  if (line.length() == 0) return;

  boolean hold = false;
  String t = line;
  if (t.startsWith("HOLD")) {
    hold = true;
    t = trim(t.substring(4));
  }

  String[] parts = splitTokens(t, ", ");
  if (parts.length >= 2) {
    try {
      currAngle = constrain(float(parts[0]), 0, 180);
      currDistance = max(int(float(parts[1])), 0);
    } catch (Exception e) {
      fallbackParse(t, line);
    }
  } else {
    fallbackParse(t, line);
  }
}

void fallbackParse(String s, String orig) {
  String nums[] = match(s, "(-?\\d+\\.?\\d*)");
  if (nums != null && nums.length >= 2) {
    try {
      currAngle = constrain(float(nums[0]), 0, 180);
      currDistance = max(int(float(nums[1])), 0);
    } catch (Exception e) {
      println("Parse error: " + orig);
    }
  } else {
    println("Unrecognized serial: " + orig);
  }
}

// ---------------- Controls ----------------
void keyPressed() {
  if (key == 'c' || key == 'C') {
    traces.clear();
  }
  if (key == 'q' || key == 'Q') {
    try { if (myPort != null) myPort.stop(); } catch (Exception e) {}
    exit();
  }
}

void stop() {
  try { if (myPort != null) myPort.stop(); } catch (Exception e) {}
  super.stop();
}
