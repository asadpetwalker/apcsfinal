class Slicer{

  ArrayList<Triangle> tris;
 float[] bounds;
float layerHeight= 2.0;
    ArrayList<Layer> layers = new ArrayList<Layer>();

  Slicer(ArrayList<Triangle> triangles,float[] b) {
  tris = triangles;
  bounds=b;
  }

   void sliceAll() {
  layers.clear();
    float minY=bounds[2], maxY = bounds[3];
   for(float y= minY+layerHeight; y <= maxY+layerHeight; y+=layerHeight) {
   Layer l= sliceAtY(y);
  layers.add(l);
    }
  }

ArrayList<Layer> getLayers() {return layers;}

  private Layer sliceAtY(float y){
   Layer l = new Layer(y);
  ArrayList<PVector[]> segs=new ArrayList<PVector[]>();
    for (Triangle t:tris) {
    PVector[] seg= intersectTriY(t,y);
       if(seg!= null) segs.add(seg);
    }
     l.rawSegs = segs; // g canadian segs
  l.contours= chainSegments(segs); 
    return l;
  }

   private PVector[] intersectTriY(Triangle t, float y) {
     PVector[] v= {t.v1,t.v2,t.v3 };
  ArrayList<PVector> pts = new ArrayList<PVector>();
    for(int i=0; i< 3; i++) {
       PVector a = v[i], b= v[(i+1)%3];
      if((a.y<y && b.y>= y) || (b.y<y && a.y >=y)) {
         float f = (y- a.y) / (b.y- a.y);
        pts.add(new PVector(a.x+f*(b.x-a.x), y, a.z+f*(b.z-a.z)));
      }
    }
       if(pts.size()==2) return new PVector[]{pts.get(0),pts.get(1)};
    return null;
  }

    private ArrayList<PVector[]> chainSegments(ArrayList<PVector[]> segs) {
  ArrayList<PVector[]> chains = new ArrayList<PVector[]>();
     if(segs.isEmpty())return chains;

    boolean[] used = new boolean[segs.size()];
  float eps =1e-4f;
    for(int i =0; i<segs.size(); i++){
       if(used[i]) continue;
      ArrayList<PVector> chain=new ArrayList<PVector>();
      chain.add(segs.get(i)[0].copy());
     chain.add(segs.get(i)[1].copy());
       used[i] = true;

       boolean grew= true;
      while (grew){
         grew =false;
        PVector tail = chain.get(chain.size()- 1);
          int bestIdx = -1;
        boolean rev= false;
        float minDist= eps;
         for(int j=0; j<segs.size(); j++) {
           if(used[j]) continue;
          PVector a = segs.get(j)[0];
         PVector b = segs.get(j)[1];

          float d0 =PVector.dist(tail,a);
           if(d0 < minDist){
            minDist =d0;
             bestIdx = j;
            rev=false;
          }

          float d1= PVector.dist(tail,b);
           if(d1 < minDist){
             minDist = d1;
            bestIdx = j;
             rev= true;
          }
        }

           if(bestIdx!= -1){
           PVector[] match= segs.get(bestIdx);
          chain.add(rev ? match[0].copy():match[1].copy());
            used[bestIdx] =true;
          grew= true;
        }
      }

        if(chain.size()>= 3) {
         chains.add(chain.toArray(new PVector[0]));
      }
    }
  return chains;
  }
}
