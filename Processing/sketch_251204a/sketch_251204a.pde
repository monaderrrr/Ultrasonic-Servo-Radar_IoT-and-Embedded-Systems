import processing.serial.*;
import java.awt.event.KeyEvent;
import java.io.IOException;

Serial myPort;

String angle = "";
String distance = "";
String data = "";
String noObject;

float pixsDistance;
int iAngle = 0, iDistance = 0;
int index1 = 0;

boolean objectDetected = false; // فلاغ لو في حاجة قدامه

void setup() {
  size(1200, 700);
  smooth();

  // غيّر COM8 لو البورد على منفذ تاني
  myPort = new Serial(this, "COM8", 9600);
  myPort.bufferUntil('.');
}

void draw() {
  // خلفية مع موشن خفيف
  noStroke();
  fill(0, 4);
  rect(0, 0, width, height-height*0.065);

  fill(98, 245, 31);

  // نحدد هل في Object ولا لأ (نفس المسافة في الأردوينو: 20 سم)
  objectDetected = (iDistance > 0 && iDistance < 20);

  drawRadar();
  drawLine();
  drawObject();
  drawText();

  // لو في جسم قدامه -> نعرض STOP كبير
  if (objectDetected) {
    drawStopWarning();
  }
}

void serialEvent(Serial myPort) {
  data = myPort.readStringUntil('.');
  if (data == null) return;

  data = data.trim();
  if (data.length() < 3) return;

  if (data.charAt(data.length()-1) == '.') {
    data = data.substring(0, data.length()-1);
  }

  index1 = data.indexOf(',');
  if (index1 <= 0) return;

  angle    = data.substring(0, index1);
  distance = data.substring(index1+1);

  try {
    iAngle    = int(angle);
    iDistance = int(distance);
  } catch (Exception e) {
    // تجاهل القراءة الغلط
  }
}

void drawRadar() {
  pushMatrix();
  translate(width/2, height-height*0.074);
  noFill();
  strokeWeight(2);
  stroke(98, 245, 31);

  arc(0, 0, (width-width*0.0625), (width-width*0.0625), PI, TWO_PI);
  arc(0, 0, (width-width*0.27),   (width-width*0.27),   PI, TWO_PI);
  arc(0, 0, (width-width*0.479),  (width-width*0.479),  PI, TWO_PI);
  arc(0, 0, (width-width*0.687),  (width-width*0.687),  PI, TWO_PI);

  line(-width/2, 0, width/2, 0);
  line(0, 0, (-width/2)*cos(radians(30)),  (-width/2)*sin(radians(30)));
  line(0, 0, (-width/2)*cos(radians(60)),  (-width/2)*sin(radians(60)));
  line(0, 0, (-width/2)*cos(radians(90)),  (-width/2)*sin(radians(90)));
  line(0, 0, (-width/2)*cos(radians(120)), (-width/2)*sin(radians(120)));
  line(0, 0, (-width/2)*cos(radians(150)), (-width/2)*sin(radians(150)));

  popMatrix();
}

void drawObject() {
  pushMatrix();
  translate(width/2, height-height*0.074);
  strokeWeight(9);
  stroke(255, 10, 10);

  pixsDistance = iDistance * ((height-height*0.1666) * 0.025);

  if (iDistance > 0 && iDistance < 40) {
    line(
      pixsDistance * cos(radians(iAngle)),
      -pixsDistance * sin(radians(iAngle)),
      (width-width*0.505) * cos(radians(iAngle)),
      -(width-width*0.505) * sin(radians(iAngle))
    );
  }

  popMatrix();
}

void drawLine() {
  pushMatrix();
  translate(width/2, height-height*0.074);
  strokeWeight(9);
  stroke(30, 250, 60);

  line(
    0, 0,
    (height-height*0.12) * cos(radians(iAngle)),
    -(height-height*0.12) * sin(radians(iAngle))
  );

  popMatrix();
}

void drawText() {
  pushMatrix();

  if (iDistance > 40 || iDistance <= 0) {
    noObject = "Out of Range";
  } else {
    noObject = "In Range";
  }

  fill(0, 0, 0);
  noStroke();
  rect(0, height-height*0.0648, width, height);

  fill(98, 245, 31);
  textSize(25);

  text("10cm",  width-width*0.3854, height-height*0.0833);
  text("20cm",  width-width*0.281,  height-height*0.0833);
  text("30cm",  width-width*0.177,  height-height*0.0833);
  text("40cm",  width-width*0.0729, height-height*0.0833);

  textSize(40);
  text("Radar",                  width-width*0.875, height-height*0.0277);
  text("Angle: " + iAngle + "°", width-width*0.55,  height-height*0.0277);
  text("Distance: " + iDistance + " cm",
                                width-width*0.30,  height-height*0.0277);
  text(noObject,                width-width*0.90,  height-height*0.12);

  popMatrix();
}

// ترسم STOP واضحة في النص لما يكون في جسم
void drawStopWarning() {
  pushMatrix();
  fill(255, 0, 0, 150); // خلفية حمرا شفافة شوية
  noStroke();
  rect(0, 0, width, height-height*0.065);

  fill(255, 255, 255);
  textAlign(CENTER, CENTER);
  textSize(120);
  text("STOP", width/2, height/2 - 40);

  textSize(40);
  text("OBJECT DETECTED", width/2, height/2 + 30);

  popMatrix();
}
