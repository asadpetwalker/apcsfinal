class Slicer {

  ArrayList<Triangle> tris;
  float[] bounds;
  float layerHeight = 2.0;
  ArrayList<Layer> layers = new ArrayList<Layer>();

  Slicer(ArrayList<Triangle> triangles, float[] b) {
    tris   = triangles;
    bounds = b;
  }

  void sliceAll() {
    layers.clear();
    float minY = bounds[2], maxY = bounds[3];
    for (float y = minY + layerHeight; y <= maxY + layerHeight; y += layerHeight) {
      Layer l = sliceAtY(y);
      layers.add(l);
    }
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
}