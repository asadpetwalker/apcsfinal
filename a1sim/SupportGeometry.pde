class SupportGeometry {

  // ── tuneable constants ────────────────────────────────────
  static final int   GRID_RES      = 60;
  static final float LAYER_HEIGHT  = 0.05;
  static final float OVERHANG_PAD  = 1;
  static final float PILLAR_RADIUS = 0.4;
  static final float Z_GAP_FRAC    = 0.98;

  final String[] ORIENT_LABELS = {
    "-Y  (bottom)", "+Y  (top)",
    "-X  (left)",   "+X  (right)",
    "-Z  (front)",  "+Z  (back)"
  };

  final int[][] ORIENT = {
    {1,  1},
    {1, -1},
    {0,  1},
    {0, -1},
    {2,  1},
    {2, -1}
  };

  int orientIndex = 0;

  private ArrayList<Triangle> tris;
  private float[] bounds;

  private ArrayList<float[]> pillars = new ArrayList<float[]>();

  private float minX, maxX, minY, maxY, minZ, maxZ;

  SupportGeometry(ArrayList<Triangle> triangles, float[] modelBounds) {
    tris   = triangles;
    bounds = modelBounds;
    minX = bounds[0]; maxX = bounds[1];
    minY = bounds[2]; maxY = bounds[3];
    minZ = bounds[4]; maxZ = bounds[5];
  }

  void nextOrientation() {
    orientIndex = (orientIndex + 1) % 6;
    generate();
  }

  String getOrientLabel() { return ORIENT_LABELS[orientIndex]; }

  void generate() {
    pillars.clear();

    int   axis = ORIENT[orientIndex][0];
    int   dir  = ORIENT[orientIndex][1];

    float sliceMin = axisMin(axis);
    float sliceMax = axisMax(axis);
    float sliceSpan = sliceMax - sliceMin;

    int ca = (axis == 0) ? 1 : 0;
    int cb = (axis == 2) ? 1 : 2;

    float caMin = axisMin(ca), caMax = axisMax(ca), caSpan = caMax - caMin;
    float cbMin = axisMin(cb), cbMax = axisMax(cb), cbSpan = cbMax - cbMin;
    float cellA = caSpan / GRID_RES;
    float cellB = cbSpan / GRID_RES;

    int numLayers = max(2, (int)(1.0 / LAYER_HEIGHT));

    boolean[][] prevGrid   = new boolean[GRID_RES][GRID_RES];
    float[][]   overhangAt = new float[GRID_RES][GRID_RES];
    for (float[] row : overhangAt) java.util.Arrays.fill(row, Float.NaN);

    for (int li = 0; li <= numLayers; li++) {
      float t;
      if (dir == 1) {
        t = (float) li / numLayers;
      } else {
        t = 1.0 - (float) li / numLayers;
      }

      float sLo = sliceMin + t * sliceSpan;
      float sHi = sliceMin + (t + LAYER_HEIGHT) * sliceSpan;

      boolean[][] grid = rasteriseLayer(axis, ca, cb,
                                        caMin, caSpan, cbMin, cbSpan,
                                        sLo, sHi);

      for (int ga = 0; ga < GRID_RES; ga++) {
        for (int gb = 0; gb < GRID_RES; gb++) {
          if (grid[ga][gb] && !prevGrid[ga][gb]) {
            int pad = (int) OVERHANG_PAD;
            for (int da = -pad; da <= pad; da++) {
              for (int db = -pad; db <= pad; db++) {
                int na = ga + da, nb = gb + db;
                if (na >= 0 && na < GRID_RES && nb >= 0 && nb < GRID_RES) {
                  if (Float.isNaN(overhangAt[na][nb])) {
                    overhangAt[na][nb] = sLo;
                  }
                }
              }
            }
          }
        }
      }
      prevGrid = grid;
    }

    float floorCoord = (dir == 1) ? sliceMin : sliceMax;

    for (int ga = 0; ga < GRID_RES; ga++) {
      for (int gb = 0; gb < GRID_RES; gb++) {
        if (!Float.isNaN(overhangAt[ga][gb])) {
          float wca = caMin + (ga + 0.5) * cellA;
          float wcb = cbMin + (gb + 0.5) * cellB;

          float overhang = overhangAt[ga][gb];
          float topCoord, botCoord;
          if (dir == 1) {
            botCoord = floorCoord;
            topCoord = overhang * Z_GAP_FRAC + floorCoord * (1 - Z_GAP_FRAC);
          } else {
            topCoord = floorCoord;
            botCoord = overhang * Z_GAP_FRAC + floorCoord * (1 - Z_GAP_FRAC);
          }

          if (abs(topCoord - botCoord) < 0.001) continue;

          pillars.add(new float[]{ wca, wcb, botCoord, topCoord,
                                   cellA * PILLAR_RADIUS,
                                   cellB * PILLAR_RADIUS,
                                   axis, ca, cb });
        }
      }
    }
  }

  int getPillarCount() { return pillars.size(); }

  void draw() {
    if (pillars.isEmpty()) return;

    stroke(0, 220, 255, 160);
    fill(0, 180, 220, 80);
    strokeWeight(0.5 / modelScale);

    for (float[] p : pillars) {
      float wca  = p[0], wcb  = p[1];
      float bot  = p[2], top  = p[3];
      float halfA = p[4], halfB = p[5];
      int   axis = (int)p[6], ca = (int)p[7], cb = (int)p[8];

      float h = abs(top - bot);
      if (h <= 0) continue;

      float mid = (bot + top) * 0.5;
      float cx = worldCoord(0, axis, ca, cb, mid, wca, wcb);
      float cy = worldCoord(1, axis, ca, cb, mid, wca, wcb);
      float cz = worldCoord(2, axis, ca, cb, mid, wca, wcb);

      float bx = (axis == 0) ? h       : (ca == 0 ? halfA*2 : (cb == 0 ? halfB*2 : 1));
      float by = (axis == 1) ? h       : (ca == 1 ? halfA*2 : (cb == 1 ? halfB*2 : 1));
      float bz = (axis == 2) ? h       : (ca == 2 ? halfA*2 : (cb == 2 ? halfB*2 : 1));

      float[] boxSize = new float[3];
      boxSize[axis] = h;
      boxSize[ca]   = halfA * 2;
      boxSize[cb]   = halfB * 2;

      pushMatrix();
        translate(cx, cy, cz);
        box(boxSize[0], boxSize[1], boxSize[2]);
      popMatrix();
    }
    strokeWeight(1);
  }

  private float axisMin(int axis) {
    if (axis == 0) return minX;
    if (axis == 1) return minY;
    return minZ;
  }
  private float axisMax(int axis) {
    if (axis == 0) return maxX;
    if (axis == 1) return maxY;
    return maxZ;
  }

  private float worldCoord(int worldAxis, int sliceAxis, int crossA, int crossB,
                            float sliceVal, float caVal, float cbVal) {
    if (worldAxis == sliceAxis) return sliceVal;
    if (worldAxis == crossA)    return caVal;
    return cbVal;
  }

  private boolean[][] rasteriseLayer(int sliceAxis, int ca, int cb,
                                     float caMin, float caSpan,
                                     float cbMin, float cbSpan,
                                     float sLo,   float sHi) {
    boolean[][] grid = new boolean[GRID_RES][GRID_RES];
    float cellA = caSpan / GRID_RES;
    float cellB = cbSpan / GRID_RES;

    for (Triangle t : tris) {
      float s1 = getAxis(t.v1, sliceAxis);
      float s2 = getAxis(t.v2, sliceAxis);
      float s3 = getAxis(t.v3, sliceAxis);
      if (max(s1, max(s2, s3)) < sLo || min(s1, min(s2, s3)) > sHi) continue;

      PVector a2 = new PVector(getAxis(t.v1, ca), getAxis(t.v1, cb));
      PVector b2 = new PVector(getAxis(t.v2, ca), getAxis(t.v2, cb));
      PVector c2 = new PVector(getAxis(t.v3, ca), getAxis(t.v3, cb));
      rasteriseTri(grid, a2, b2, c2, caMin, cellA, cbMin, cellB);
    }
    return grid;
  }

  private float getAxis(PVector v, int axis) {
    if (axis == 0) return v.x;
    if (axis == 1) return v.y;
    return v.z;
  }

  private void rasteriseTri(boolean[][] grid,
                             PVector a, PVector b, PVector c,
                             float caMin, float cellA,
                             float cbMin, float cellB) {
    int x0 = max(0, (int)((min(a.x, min(b.x, c.x)) - caMin) / cellA));
    int x1 = min(GRID_RES-1, (int)((max(a.x, max(b.x, c.x)) - caMin) / cellA));
    int z0 = max(0, (int)((min(a.y, min(b.y, c.y)) - cbMin) / cellB));
    int z1 = min(GRID_RES-1, (int)((max(a.y, max(b.y, c.y)) - cbMin) / cellB));

    for (int gx = x0; gx <= x1; gx++) {
      for (int gz = z0; gz <= z1; gz++) {
        float cx = caMin + (gx + 0.5) * cellA;
        float cz = cbMin + (gz + 0.5) * cellB;
        if (pointInTri2D(cx, cz, a, b, c)) grid[gx][gz] = true;
      }
    }
  }

  private boolean pointInTri2D(float px, float py,
                                PVector a, PVector b, PVector c) {
    float d1 = sign2D(px, py, a, b);
    float d2 = sign2D(px, py, b, c);
    float d3 = sign2D(px, py, c, a);
    boolean hasNeg = (d1 < 0) || (d2 < 0) || (d3 < 0);
    boolean hasPos = (d1 > 0) || (d2 > 0) || (d3 > 0);
    return !(hasNeg && hasPos);
  }

  private float sign2D(float px, float py, PVector a, PVector b) {
    return (px - b.x) * (a.y - b.y) - (a.x - b.x) * (py - b.y);
  }
}
