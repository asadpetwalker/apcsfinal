final String OBJ_FILE = "statchoo.obj";

OBJParser parser;
ArrayList<Triangle> tris;
float modelScale;
PVector modelCenter;
float[] bounds;
float camRotX = -0.5;
float camRotY =  0.4;
int pmx, pmy;

void setup() {
  size(1100, 760, P3D);
  smooth(4);
  
  parser = new OBJParser();
  parser.parse(dataPath(OBJ_FILE));
  tris = parser.getTriangles();
  bounds = parser.getBounds();

  if (tris.isEmpty()) {
    return;
  }

  modelCenter = new PVector(
    (bounds[0] + bounds[1]) * 0.5,
    (bounds[2] + bounds[3]) * 0.5,
    (bounds[4] + bounds[5]) * 0.5
  );

  float span = max(bounds[1] - bounds[0], max(bounds[3] - bounds[2], bounds[5] - bounds[4]));
  modelScale = 280.0 / span;
}

void draw() {
  background(22);
  lights();
  
  translate(width / 2, height / 2, 0);
  rotateX(camRotX);
  rotateY(camRotY);
  scale(modelScale);
  translate(-modelCenter.x, -modelCenter.y, -modelCenter.z);

  fill(150);
  stroke(50);
  strokeWeight(1.0 / modelScale);
  
  beginShape(TRIANGLES);
  for (Triangle t : tris) {
    vertex(t.v1.x, t.v1.y, t.v1.z);
    vertex(t.v2.x, t.v2.y, t.v2.z);
    vertex(t.v3.x, t.v3.y, t.v3.z);
  }
  endShape();
}

void mousePressed() {
  pmx = mouseX;
  pmy = mouseY;
}

void mouseDragged() {
  camRotY += (mouseX - pmx) * 0.01;
  camRotX += (mouseY - pmy) * 0.01;
  pmx = mouseX;
  pmy = mouseY;
}