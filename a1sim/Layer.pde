class Layer {
  float z;
  ArrayList<PVector[]> contours    = new ArrayList<PVector[]>();
  ArrayList<PVector[]> infillPaths = new ArrayList<PVector[]>();
  ArrayList<PVector[]> supportPaths = new ArrayList<PVector[]>();
  ArrayList<PVector[]> rawSegs     = new ArrayList<PVector[]>();

  Layer(float z) { this.z = z; }
}
