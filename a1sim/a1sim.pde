final String OBJ_FILE = "model.obj";

OBJParser parser;
SupportGeometry supports;
ArrayList<Triangle> tris;

float camRotX  = -0.5;
float camRotY  =  0.4;
float modelScale;
PVector modelCenter;
int pmx, pmy;

void setup() {
  size(900, 700, P3D);
  smooth(4);

  println("Loading " + OBJ_FILE + " ...");
  parser = new OBJParser();
  parser.parse(dataPath(OBJ_FILE));
  tris = parser.getTriangles();

  if (tris.isEmpty()) {
    println("ERROR: no triangles loaded — check the file path/name.");
    return;
  }

  float[] bounds = parser.getBounds();
  modelCenter = new PVector(
    (bounds[0] + bounds[1]) * 0.5,
    (bounds[2] + bounds[3]) * 0.5,
    (bounds[4] + bounds[5]) * 0.5
  );
  float span = max(bounds[1]-bounds[0], max(bounds[3]-bounds[2], bounds[5]-bounds[4]));
  modelScale = 300.0 / span;

  println("Generating supports...");
  supports = new SupportGeometry(tris, bounds);
  supports.generate();
  println("Done. " + tris.size() + " tris, " + supports.getPillarCount() + " pillars  [" + supports.getOrientLabel() + "]");
}

void draw() {
  background(30);

  hint(DISABLE_DEPTH_TEST);
  fill(200); noStroke(); textSize(13);
  text("Drag: orbit   Scroll: zoom   R: cycle support direction", 14, 22);
  text("Support direction: " + supports.getOrientLabel()
     + "   Pillars: " + supports.getPillarCount(), 14, 40);
  hint(ENABLE_DEPTH_TEST);

  translate(width/2, height/2, 0);
  rotateX(camRotX);
  rotateY(camRotY);
  scale(modelScale);
  translate(-modelCenter.x, -modelCenter.y, -modelCenter.z);

  noStroke();
  beginShape(TRIANGLES);
  for (Triangle t : tris) {
    PVector e1 = PVector.sub(t.v2, t.v1);
    PVector e2 = PVector.sub(t.v3, t.v1);
    PVector n  = e1.cross(e2); n.normalize();
    float shade = map(n.y, -1, 1, 60, 255);
    fill(shade * 0.70, shade * 0.76, shade * 0.85);
    vertex(t.v1.x, t.v1.y, t.v1.z);
    vertex(t.v2.x, t.v2.y, t.v2.z);
    vertex(t.v3.x, t.v3.y, t.v3.z);
  }
  endShape();

  supports.draw();
}

void keyPressed() {
  if (key == 'r' || key == 'R') {
    supports.nextOrientation();
    println("Support direction: " + supports.getOrientLabel()
          + "  Pillars: " + supports.getPillarCount());
  }
}

void mouseDragged() {
  camRotY += (mouseX - pmx) * 0.01;
  camRotX += (mouseY - pmy) * 0.01;
  pmx = mouseX; pmy = mouseY;
}
void mousePressed() { pmx = mouseX; pmy = mouseY; }
void mouseWheel(MouseEvent e) { camRotX = constrain(camRotX + e.getCount() * 0.05, -PI, PI); }
