final String OBJ_FILE = "statchoo.obj";

OBJParser parser;
SupportGeometry supports;
Slicer slicer;

ArrayList<Triangle> tris;
ArrayList<Layer> layers = new ArrayList<Layer>();

int currentLayer = 0;

float camRotX = -0.5;
float camRotY = 0.4;
float modelScale;
PVector modelCenter;
float[] bounds;
int pmx, pmy;
String[] infillOptions = {"Lines", "Grid", "Triangles", "Honeycomb"};
int infillIndex = 0;

int SLIDER_X, SLIDER_TOP, SLIDER_H;
int DROPDOWN_X, DROPDOWN_Y, DROPDOWN_W, DROPDOWN_H;
boolean dropdownOpen = false;
boolean draggingSlider = false;

void setup() {
  size(1100, 760, P3D);
  smooth(4);
  
  SLIDER_X = width - 36;
  SLIDER_TOP = 80;
  SLIDER_H = height - 160;
  
  DROPDOWN_X = width - 170;
  DROPDOWN_Y = 20;
  DROPDOWN_W = 150;
  DROPDOWN_H = 28;
  
  parser = new OBJParser();
  parser.parse(dataPath(OBJ_FILE));
  tris = parser.getTriangles();
  bounds = parser.getBounds();

  if (tris.isEmpty()) { 
    println("ERROR: no triangles loaded.");
    return; 
  }

  modelCenter = new PVector(
    (bounds[0]+bounds[1])*0.5,
    (bounds[2]+bounds[3])*0.5,
    (bounds[4]+bounds[5])*0.5
  );
  
  float span = max(bounds[1]-bounds[0], max(bounds[3]-bounds[2], bounds[5]-bounds[4]));
  modelScale = 280.0 / span;

  supports = new SupportGeometry(tris, bounds);
  supports.generate();
  
  slicer = new Slicer(tris, bounds);
  slicer.layerHeight   = span / 200.0;
  slicer.infillPattern = infillOptions[infillIndex];
  slicer.sliceAll();
  layers = slicer.getLayers();
  
  println("Loaded. " + tris.size() + " tris  " + layers.size() + " layers");
}

void draw() {
  background(22);

  drawHUD();
  
  lights();
  hint(ENABLE_DEPTH_TEST);
  
  translate((width - 50) / 2, height / 2, 0);
  rotateX(camRotX);
  rotateY(camRotY);
  scale(modelScale);
  translate(-modelCenter.x, -modelCenter.y, -modelCenter.z);

  drawBaseplate();
  drawLayers();
  supports.draw();
}

void drawBaseplate() {
  float minX = bounds[0], maxX = bounds[1];
  float minY = bounds[2];
  float minZ = bounds[4], maxZ = bounds[5];
  float pad  = (maxX - minX) * 0.25;
  
  float x0 = minX - pad, x1 = maxX + pad;
  float z0 = minZ - pad, z1 = maxZ + pad;
  float y = minY;

  fill(45, 45, 50);
  stroke(70, 70, 80); 
  strokeWeight(1.0 / modelScale);
  
  beginShape(QUADS);
    vertex(x0, y, z0); vertex(x1, y, z0);
    vertex(x1, y, z1); vertex(x0, y, z1);
  endShape();
  
  float gridStep = (maxX - minX) * 0.1;
  stroke(65, 65, 75); 
  strokeWeight(0.5 / modelScale);
  
  for (float x = x0; x <= x1; x += gridStep) line(x, y, z0, x, y, z1);
  for (float z = z0; z <= z1; z += gridStep) line(x0, y, z, x1, y, z);
  
  strokeWeight(1);
}

void drawLayers() {
  for (int i = 0; i <= currentLayer; i++) {
    if (i >= layers.size()) break;
    Layer l = layers.get(i);

    fill(200, 200, 200);
    stroke(50);
    strokeWeight(1.0 / modelScale);
    
    for (PVector[] contour : l.contours) {
      beginShape();
      for (PVector p : contour) {
        vertex(p.x, p.y, p.z);
      }
      endShape(CLOSE);
    }

    stroke(220, 100, 50);
    strokeWeight(1.5 / modelScale);
    noFill();
    
    for (PVector[] path : l.infillPaths) {
      if (path.length >= 2) {
        line(path[0].x, path[0].y, path[0].z, path[1].x, path[1].y, path[1].z);
      }
    }
  }
  strokeWeight(1);
}

void drawHUD() {
  hint(DISABLE_DEPTH_TEST);
  noStroke();
  fill(150); textSize(12);
  
  text("Drag: orbit           Scroll: zoom   X/Y/Z: rotate model", 14, 22);
  text("Layer: " + (currentLayer+1) + " / " + layers.size(), 14, 40);
     
  drawSlider();
  drawDropdown();
  hint(ENABLE_DEPTH_TEST);
}

void drawSlider() {
  float frac = layers.size() > 1 ? (float)currentLayer / (layers.size()-1) : 0;
  int ky = (int)(SLIDER_TOP + (1.0 - frac) * SLIDER_H);

  fill(55); noStroke();
  rect(SLIDER_X - 4, SLIDER_TOP, 8, SLIDER_H, 4);
  
  fill(50, 100, 200);
  rect(SLIDER_X - 4, ky, 8, SLIDER_TOP + SLIDER_H - ky, 4);

  stroke(90, 90, 100);
  strokeWeight(1);
  
  int tickEvery = max(1, layers.size() / 60);
  for (int i = 0; i < layers.size(); i += tickEvery) {
    float f = (float)i / (layers.size()-1);
    int ty = (int)(SLIDER_TOP + (1.0 - f) * SLIDER_H);
    line(SLIDER_X - 8, ty, SLIDER_X + 4, ty);
  }

  noStroke(); fill(80, 160, 255);
  ellipse(SLIDER_X, ky, 18, 18);

  fill(200); textSize(11); textAlign(RIGHT);
  text("" + (currentLayer+1), SLIDER_X - 14, ky + 4);
  textAlign(LEFT);
}

void drawDropdown() {
  fill(50); noStroke();
  rect(DROPDOWN_X, DROPDOWN_Y, DROPDOWN_W, DROPDOWN_H, 4);
  
  fill(200); textSize(12); textAlign(LEFT);
  text("Infill: " + infillOptions[infillIndex], DROPDOWN_X+8, DROPDOWN_Y+18);
  
  if (dropdownOpen) {
    for (int i = 0; i < infillOptions.length; i++) {
      fill(i == infillIndex ? 75 : 38);
      noStroke();
      rect(DROPDOWN_X, DROPDOWN_Y + DROPDOWN_H + i*DROPDOWN_H, DROPDOWN_W, DROPDOWN_H, 2);
      
      fill(i == infillIndex ? 255 : 190); textSize(12);
      text(infillOptions[i], DROPDOWN_X+8, DROPDOWN_Y + DROPDOWN_H + i*DROPDOWN_H + 18);
    }
  }
  textAlign(LEFT);
}

void mousePressed() {
  if (overSlider()) { 
    draggingSlider = true; 
    scrubSlider(mouseY); 
    return;
  }
  if (overDropdownButton()) { 
    dropdownOpen = !dropdownOpen; 
    return; 
  }
  if (dropdownOpen && overDropdownItems()) {
    int i = (mouseY - (DROPDOWN_Y + DROPDOWN_H)) / DROPDOWN_H;
    if (i >= 0 && i < infillOptions.length) {
      infillIndex          = i;
      slicer.infillPattern = infillOptions[infillIndex];
      slicer.recomputeInfill();
      layers = slicer.getLayers();
    }
    dropdownOpen = false;
    return;
  }
  dropdownOpen = false;
  pmx = mouseX; pmy = mouseY;
}

void mouseDragged() {
  if (draggingSlider) { 
    scrubSlider(mouseY); 
    return;
  }
  if (mouseX > SLIDER_X - 20) return;
  
  camRotY += (mouseX - pmx) * 0.01;
  camRotX += (mouseY - pmy) * 0.01;
  pmx = mouseX; pmy = mouseY;
}

void mouseReleased() { 
  draggingSlider = false;
}

void scrubSlider(int my) {
  float frac = 1.0 - constrain((float)(my - SLIDER_TOP) / SLIDER_H, 0, 1);
  currentLayer = (int)(frac * (layers.size()-1));
}

boolean overSlider() {
  return mouseX >= SLIDER_X - 14 && mouseX <= SLIDER_X + 14
      && mouseY >= SLIDER_TOP && mouseY <= SLIDER_TOP + SLIDER_H;
}

boolean overDropdownButton() {
  return mouseX >= DROPDOWN_X && mouseX <= DROPDOWN_X + DROPDOWN_W
      && mouseY >= DROPDOWN_Y && mouseY <= DROPDOWN_Y + DROPDOWN_H;
}

boolean overDropdownItems() {
  return mouseX >= DROPDOWN_X && mouseX <= DROPDOWN_X + DROPDOWN_W
      && mouseY >= DROPDOWN_Y + DROPDOWN_H
      && mouseY <= DROPDOWN_Y + DROPDOWN_H * (infillOptions.length + 1);
}

void keyPressed() {
  if (key == 'x' || key == 'X') rotateMesh(0);
  if (key == 'y' || key == 'Y') rotateMesh(1);
  if (key == 'z' || key == 'Z') rotateMesh(2);
  if (keyCode == UP   && currentLayer < layers.size()-1) currentLayer++;
  if (keyCode == DOWN && currentLayer > 0) currentLayer--;
}

void rotateMesh(int axis) {
  for (Triangle t : tris) {
    apply90Rot(t.v1, axis);
    apply90Rot(t.v2, axis);
    apply90Rot(t.v3, axis);
  }
  
  bounds[0] = 1e18; bounds[1] = -1e18;
  bounds[2] = 1e18; bounds[3] = -1e18;
  bounds[4] = 1e18; bounds[5] = -1e18;
  
  for (Triangle t : tris) {
    updateBounds(t.v1);
    updateBounds(t.v2);
    updateBounds(t.v3);
  }
  
  modelCenter.x = (bounds[0] + bounds[1]) * 0.5;
  modelCenter.y = (bounds[2] + bounds[3]) * 0.5;
  modelCenter.z = (bounds[4] + bounds[5]) * 0.5;
  
  supports.orientIndex = 0; 
  supports.generate();
  
  slicer.sliceAll();
  layers = slicer.getLayers();
  
  currentLayer = min(currentLayer, layers.size() - 1);
}

void apply90Rot(PVector v, int axis) {
  float tmp;
  if (axis == 0) {
    tmp = v.y; v.y = -v.z; v.z = tmp;
  } else if (axis == 1) {
    tmp = v.x; v.x = -v.z; v.z = tmp;
  } else if (axis == 2) {
    tmp = v.x; v.x = -v.y; v.y = tmp;
  }
}

void updateBounds(PVector v) {
  if (v.x < bounds[0]) bounds[0] = v.x;
  if (v.x > bounds[1]) bounds[1] = v.x;
  if (v.y < bounds[2]) bounds[2] = v.y;
  if (v.y > bounds[3]) bounds[3] = v.y;
  if (v.z < bounds[4]) bounds[4] = v.z;
  if (v.z > bounds[5]) bounds[5] = v.z;
}

void mouseWheel(MouseEvent e) {
  modelScale = max(10, modelScale - e.getCount() * 5);
}
