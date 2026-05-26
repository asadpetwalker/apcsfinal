class Slicer {

  ArrayList<Triangle> tris;
  float[] bounds;
  float layerHeight = 2.0;
  ArrayList<Layer> layers = new ArrayList<Layer>();
  String infillPattern = "Lines";

  Slicer(ArrayList<Triangle> triangles, float[] b) {
    tris   = triangles;
    bounds = b;
  }

  void sliceAll() {
    layers.clear();
    float minY = bounds[2], maxY = bounds[3];
    for (float y = minY + layerHeight; y <= maxY + layerHeight; y += layerHeight) {
      Layer l = sliceAtY(y);
      generateInfill(l);
      layers.add(l);
    }
  }

  void recomputeInfill() {
    for (Layer l : layers) generateInfill(l);
  }

  ArrayList<Layer> getLayers() { return layers; }

  private Layer sliceAtY(float y) {
    Layer l = new Layer(y);
    ArrayList<PVector[]> segs = new ArrayList<PVector[]>();
    for (Triangle t : tris) {
      PVector[] seg = intersectTriY(t, y);
      if (seg != null) segs.add(seg);
    }
    l.rawSegs  = segs;
    l.contours = chainSegments(segs);
    return l;
  }

  private PVector[] intersectTriY(Triangle t, float y) {
    PVector[] v = { t.v1, t.v2, t.v3 };
    ArrayList<PVector> pts = new ArrayList<PVector>();
    for (int i = 0; i < 3; i++) {
      PVector a = v[i], b = v[(i+1)%3];
      if ((a.y < y && b.y >= y) || (b.y < y && a.y >= y)) {
        float f = (y - a.y) / (b.y - a.y);
        pts.add(new PVector(a.x + f*(b.x-a.x), y, a.z + f*(b.z-a.z)));
      }
    }
    if (pts.size() == 2) return new PVector[]{ pts.get(0), pts.get(1) };
    return null;
  }

  private ArrayList<PVector[]> chainSegments(ArrayList<PVector[]> segs) {
    ArrayList<PVector[]> chains = new ArrayList<PVector[]>();
    if (segs.isEmpty()) return chains;
    float span = max(bounds[1]-bounds[0], max(bounds[3]-bounds[2], bounds[5]-bounds[4]));
    float eps  = span * 0.002;
    boolean[] used = new boolean[segs.size()];
    for (int i = 0; i < segs.size(); i++) {
      if (used[i]) continue;
      ArrayList<PVector> chain = new ArrayList<PVector>();
      chain.add(segs.get(i)[0].copy());
      chain.add(segs.get(i)[1].copy());
      used[i] = true;
      boolean grew = true;
      while (grew) {
        grew = false;
        PVector tail = chain.get(chain.size()-1);
        PVector head = chain.get(0);
        for (int j = 0; j < segs.size(); j++) {
          if (used[j]) continue;
          PVector a = segs.get(j)[0], b = segs.get(j)[1];
          if      (PVector.dist(tail, a) < eps) { chain.add(b.copy());   used[j]=true; grew=true; break; }
          else if (PVector.dist(tail, b) < eps) { chain.add(a.copy());   used[j]=true; grew=true; break; }
          else if (PVector.dist(head, a) < eps) { chain.add(0,b.copy()); used[j]=true; grew=true; break; }
          else if (PVector.dist(head, b) < eps) { chain.add(0,a.copy()); used[j]=true; grew=true; break; }
        }
      }
      if (chain.size() >= 3) chains.add(chain.toArray(new PVector[0]));
    }
    return chains;
  }

  // Ray cast upward (+Y) from (x, y, z) through the full mesh.
  // Odd number of hits = inside the solid.
  private boolean insideMesh(float x, float y, float z) {
    int hits = 0;
    for (Triangle t : tris) {
      PVector v0 = t.v1, v1 = t.v2, v2 = t.v3;
      float minTY = min(v0.y, min(v1.y, v2.y));
      if (minTY < y) continue;
      // Möller–Trumbore intersection for ray (x,y,z) dir (0,1,0)
      PVector e1 = PVector.sub(v1, v0);
      PVector e2 = PVector.sub(v2, v0);
      // h = dir x e2, dir=(0,1,0)
      float hx =  e2.z, hy = 0, hz = -e2.x; // cross((0,1,0), e2)
      // actually cross(dir, e2): dir=(0,1,0)
      // cross((0,1,0),(e2x,e2y,e2z)) = (1*e2z-0*e2y, 0*e2x-0*e2z, 0*e2y-1*e2x)
      //                               = (e2z, 0, -e2x)  ✓
      float a2 = e1.x*hx + e1.y*hy + e1.z*hz;
      if (abs(a2) < 1e-9) continue;
      float f2 = 1.0 / a2;
      float sx = x - v0.x, sy = y - v0.y, sz = z - v0.z;
      float u2 = (sx*hx + sy*hy + sz*hz) * f2;
      if (u2 < 0 || u2 > 1) continue;
      // q = s x e1
      float qx = sy*e1.z - sz*e1.y;
      float qy = sz*e1.x - sx*e1.z;
      float qz = sx*e1.y - sy*e1.x;
      float v2f = (hy*qy + hz*qz + hx*qx) * f2; // dir dot q * f  (dir.x=0,dir.y=1,dir.z=0)
      // dir dot q = qy
      float v2u = qy * f2;
      if (v2u < 0 || u2 + v2u > 1) continue;
      float tt = (e2.x*qx + e2.y*qy + e2.z*qz) * f2;
      if (tt > 1e-6) hits++;
    }
    return (hits % 2) == 1;
  }

  private void generateInfill(Layer l) {
    l.infillPaths.clear();
    if (l.rawSegs.isEmpty()) return;
    float minX    = bounds[0], maxX = bounds[1];
    float minZ    = bounds[4], maxZ = bounds[5];
    float spacing = (bounds[3]-bounds[2]) * 0.04;
    int   li      = layers.indexOf(l);
    if      (infillPattern.equals("Lines"))     scanLines(l, minX, maxX, minZ, maxZ, spacing, li);
    else if (infillPattern.equals("Grid"))      scanGrid(l, minX, maxX, minZ, maxZ, spacing);
    else if (infillPattern.equals("Triangles")) scanTriangles(l, minX, maxX, minZ, maxZ, spacing);
    else if (infillPattern.equals("Honeycomb")) scanHoneycomb(l, minX, maxX, minZ, maxZ, spacing);
  }

  // Collect raw-seg X intersections at scanline Z, then validate each
  // candidate segment midpoint with a 3D ray cast.
  private void scanlineX(Layer l, float z, float x0, float x1) {
    ArrayList<Float> xs = new ArrayList<Float>();
    for (PVector[] seg : l.rawSegs) {
      PVector a = seg[0], b = seg[1];
      if ((a.z <= z && b.z > z) || (b.z <= z && a.z > z)) {
        float t = (z - a.z) / (b.z - a.z);
        float x = a.x + t*(b.x - a.x);
        if (x >= x0 && x <= x1) xs.add(x);
      }
    }
    if (xs.size() < 2) return;
    xs.sort(null);
    for (int i = 0; i+1 < xs.size(); i++) {
      float xa = xs.get(i), xb = xs.get(i+1);
      if (xb - xa < 1e-4) continue;
      float mx = (xa + xb) * 0.5;
      if (insideMesh(mx, l.z + layerHeight * 0.1, z)) {
        l.infillPaths.add(new PVector[]{ new PVector(xa, l.z, z), new PVector(xb, l.z, z) });
        i++;
      }
    }
  }

  private void scanlineZ(Layer l, float x, float z0, float z1) {
    ArrayList<Float> zs = new ArrayList<Float>();
    for (PVector[] seg : l.rawSegs) {
      PVector a = seg[0], b = seg[1];
      if ((a.x <= x && b.x > x) || (b.x <= x && a.x > x)) {
        float t = (x - a.x) / (b.x - a.x);
        float z = a.z + t*(b.z - a.z);
        if (z >= z0 && z <= z1) zs.add(z);
      }
    }
    if (zs.size() < 2) return;
    zs.sort(null);
    for (int i = 0; i+1 < zs.size(); i++) {
      float za = zs.get(i), zb = zs.get(i+1);
      if (zb - za < 1e-4) continue;
      float mz = (za + zb) * 0.5;
      if (insideMesh(x, l.z + layerHeight * 0.1, mz)) {
        l.infillPaths.add(new PVector[]{ new PVector(x, l.z, za), new PVector(x, l.z, zb) });
        i++;
      }
    }
  }

  private void scanLines(Layer l, float x0, float x1, float z0, float z1, float sp, int li) {
    if (li % 2 == 0) {
      for (float z = z0; z <= z1; z += sp) scanlineX(l, z, x0, x1);
    } else {
      for (float x = x0; x <= x1; x += sp) scanlineZ(l, x, z0, z1);
    }
  }

  private void scanGrid(Layer l, float x0, float x1, float z0, float z1, float sp) {
    for (float z = z0; z <= z1; z += sp) scanlineX(l, z, x0, x1);
    for (float x = x0; x <= x1; x += sp) scanlineZ(l, x, z0, z1);
  }

  private void scanTriangles(Layer l, float x0, float x1, float z0, float z1, float sp) {
    float h = sp * sqrt(3) / 2;
    for (float z = z0; z <= z1; z += h)  scanlineX(l, z, x0, x1);
    for (float x = x0; x <= x1; x += sp) scanlineZ(l, x, z0, z1);
  }

  private void scanHoneycomb(Layer l, float x0, float x1, float z0, float z1, float sp) {
    float h = sp * 0.866;
    for (float z = z0; z <= z1; z += h)      scanlineX(l, z, x0, x1);
    for (float x = x0; x <= x1; x += sp*0.5) scanlineZ(l, x, z0, z1);
  }
}
