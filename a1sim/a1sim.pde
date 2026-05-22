final String OBJ_FILE = "model.obj";

OBJParser parser;
SupportGeometry supports;
Slicer slicer;
ArrayList<Triangle> tris;

float camRotX  = -0.5;
float camRotY  =  0.4;
float modelScale;
PVector modelCenter;
int pmx, pmy;

void setup() {
  size(900, 700, P3D);
  smooth(4);

  parser = new OBJParser();
  parser.parse(dataPath(OBJ_FILE));
  tris = parser.getTriangles();

  if (tris.isEmpty()) {
    println("ERROR: no triangles loaded.");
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

  supports = new SupportGeometry(tris, bounds);
  supports.generate();
  
  slicer = new Slicer(tris, bounds);
  slicer.layerHeight = span / 100.0;
  slicer.sliceAll();
}

void draw() {
  background(30);

  hint(DISABLE_DEPTH_TEST);
  fill(200); noStroke(); textSize(13);
  text("Drag: orbit   Scroll: zoom   R: cycle support direction", 14, 22);
  text("Support direction: " + supports.getOrientLabel()
     + "   Pillars: " + supports.getPillarCount() + "   Layers: " + slicer.getLayers().size(), 14, 40);
  hint(ENABLE_DEPTH_TEST);
  
  translate(width/2, height/2, 0);
  rotateX(camRotX);
  rotateY(camRotY);
  scale(modelScale);
  translate(-modelCenter.x, -modelCenter.y, -modelCenter.z);

  fill(150, 150, 150, 80);
  noStroke();
  beginShape(TRIANGLES);
  for (Triangle t : tris) {
    vertex(t.v1.x, t.v1.y, t.v1.z);
    vertex(t.v2.x, t.v2.y, t.v2.z);
    vertex(t.v3.x, t.v3.y, t.v3.z);
  }
  endShape();

  supports.draw();
  
  // Draw the sliced contours
  stroke(0, 255, 255);
  strokeWeight(1.5 / modelScale);
  noFill();
  for (Layer l : slicer.getLayers()) {
    for (PVector[] contour : l.contours) {
      beginShape();
      for (PVector p : contour) {
        vertex(p.x, p.y, p.z);
      }
      endShape(CLOSE);
    }
  }
}

void keyPressed() {
  if (key == 'r' || key == 'R') {
    supports.nextOrientation();
  }
}

void mouseDragged() {
  camRotY += (mouseX - pmx) * 0.01;
  camRotX += (mouseY - pmy) * 0.01;
  pmx = mouseX; pmy = mouseY;
}

void mousePressed() { pmx = mouseX; pmy = mouseY; }
void mouseWheel(MouseEvent e) { camRotX = constrain(camRotX + e.getCount() * 0.05, -PI, PI); }