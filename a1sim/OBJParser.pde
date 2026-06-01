class Triangle {
  PVector v1, v2, v3;
  Triangle(PVector a, PVector b, PVector c) {
    v1 = a.copy(); v2 = b.copy(); v3 = c.copy();
  }
}


class Layer {
float z;
  ArrayList<PVector[]> contours= new ArrayList<PVector[]>();
   ArrayList<PVector[]> supportPaths=new ArrayList<PVector[]>();
 ArrayList<PVector[]> rawSegs = new ArrayList<PVector[]>(); // oop segs

    Layer(float z) {this.z = z;}
  }
  
  
class OBJParser {

  private ArrayList<PVector>  verts = new ArrayList<PVector>();
  private ArrayList<Triangle> tris  = new ArrayList<Triangle>();

  private float[] bounds = { 1e18, -1e18, 1e18, -1e18, 1e18, -1e18 };

  void parse(String path) {
    verts.clear();
    tris.clear();
    bounds = new float[]{ 1e18, -1e18, 1e18, -1e18, 1e18, -1e18 };

    String[] lines = loadStrings(path);
    if (lines == null) {
      println("OBJParser: could not open " + path);
      return;
    }

    for (String raw : lines) {
      String line = raw.trim();
      if (line.startsWith("v ")) {
        parseVertex(line);
      } else if (line.startsWith("f ")) {
        parseFace(line);
      }
    }

    println("OBJParser: " + verts.size() + " verts, " + tris.size() + " triangles");
  }

  ArrayList<Triangle> getTriangles() { return tris; }

  float[] getBounds() { return bounds; }

  private void parseVertex(String line) {
    String[] parts = splitTokens(line.substring(2));
    if (parts.length < 3) return;

    float x = float(parts[0]);
    float y = float(parts[1]);
    float z = float(parts[2]);

    verts.add(new PVector(x, y, z));

    if (x < bounds[0]) bounds[0] = x;
    if (x > bounds[1]) bounds[1] = x;
    if (y < bounds[2]) bounds[2] = y;
    if (y > bounds[3]) bounds[3] = y;
    if (z < bounds[4]) bounds[4] = z;
    if (z > bounds[5]) bounds[5] = z;
  }

  private void parseFace(String line) {
    String[] tokens = splitTokens(line.substring(2));
    if (tokens.length < 3) return;

    int[] idx = new int[tokens.length];
    for (int i = 0; i < tokens.length; i++) {
      String t = tokens[i];
      int slash = t.indexOf('/');
      idx[i] = int(slash < 0 ? t : t.substring(0, slash)) - 1;
    }

    for (int i = 1; i < idx.length - 1; i++) {
      int a = idx[0], b = idx[i], c = idx[i+1];
      if (validIdx(a) && validIdx(b) && validIdx(c)) {
        tris.add(new Triangle(verts.get(a), verts.get(b), verts.get(c)));
      }
    }
  }

  private boolean validIdx(int i) {
    return i >= 0 && i < verts.size();
  }
}
