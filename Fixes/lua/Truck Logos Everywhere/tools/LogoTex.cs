using System; using System.IO; using System.Drawing; using System.Drawing.Imaging;
// Rebuilds a truck logo texture for an alpha-TESTED material (generic:ALPHA_MASKED), where every
// pixel is either drawn or not. The alpha channel becomes a signed distance field (Valve's technique
// for alpha-tested text): alpha = 0.5 exactly on the logo's outline, rising/falling linearly with
// the distance from it. The GPU's filtered alpha then crosses the cut-off along a smooth curve at
// any magnification, and every mip keeps the outline in the same place (plain mips fade thin
// letters below the cut-off, so the logo broke up and grew notches at a distance).
//   1. outline: source alpha, slightly blurred, bicubic-upscaled `scale` times, cut at 0.5
//   2. exact Euclidean distance transform (Felzenszwalb) inside and outside the outline
//   3. alpha = 0.5 + signed distance / (2 * spread), mips = box filter of that alpha
// Output: DXT5 DDS with a full mip chain.
// Far-away mips are drawn slightly bolder (alpha + BOLD per mip level) so thin strokes do not drop
// below the cut-off and break up when the logo is small or seen at a shallow angle.
public static class LogoTex {
  const double BOLD = 0.035;
  public static string Run(string inFile, string outFile, string preview, int scale, double blur, double spread) {
    if (string.IsNullOrEmpty(preview)) preview = null; // PowerShell passes $null as ""
    byte[] f = File.ReadAllBytes(inFile); int w, h; string fmt;
    int[] src = FlareCore.Decode(f, out w, out h, out fmt);
    double[] A = new double[w*h]; double[][] C = { new double[w*h], new double[w*h], new double[w*h] };
    for (int i=0;i<w*h;i++){ A[i]=src[i*4+3]/255.0; for(int c=0;c<3;c++) C[c][i]=src[i*4+c]; }
    if (blur > 0) A = Blur(A, w, h, blur);
    int W = w*scale, H = h*scale;
    bool[] inside = new bool[W*H]; int[] px = new int[W*H*4]; int on = 0;
    for (int y=0;y<H;y++) for (int x=0;x<W;x++){
      double sx=(x+0.5)/scale-0.5, sy=(y+0.5)/scale-0.5;
      inside[y*W+x] = Bicubic(A, w, h, sx, sy) >= 0.5; if (inside[y*W+x]) on++;
      int p=(y*W+x)*4;
      for (int c=0;c<3;c++) px[p+c]=(int)Math.Max(0,Math.Min(255,Math.Round(Bilinear(C[c], w, h, sx, sy))));
    }
    double[] dOut = Edt(inside, W, H, false); // distance from outside texels to the logo
    double[] dIn = Edt(inside, W, H, true);   // distance from logo texels to the background
    double[] S = new double[W*H];
    for (int i=0;i<W*H;i++){
      double d = inside[i] ? (Math.Sqrt(dIn[i]) - 0.5) : -(Math.Sqrt(dOut[i]) - 0.5);
      S[i] = Math.Max(0, Math.Min(1, 0.5 + d/(2*spread)));
      px[i*4+3] = (int)Math.Round(S[i]*255);
    }
    if (preview != null) Preview(px, W, H, preview);
    WriteDds(px, S, W, H, outFile, preview);
    return string.Format("{0}x{1} {2} -> {3}x{4} distance field, logo covers {5:P1}", w, h, fmt, W, H, (double)on/(W*H));
  }

  // squared distance to the nearest texel where inside == target
  static double[] Edt(bool[] inside, int w, int h, bool targetIsOutside){
    const double INF = 1e20; double[] g = new double[w*h];
    for (int i=0;i<w*h;i++) g[i] = (targetIsOutside ? !inside[i] : inside[i]) ? 0 : INF; // 0 on the texels we measure to
    // note: for dOut (targetIsOutside=false) target = inside texels; for dIn target = outside texels
    double[] f = new double[Math.Max(w,h)], d = new double[Math.Max(w,h)];
    for (int x=0;x<w;x++){ for(int y=0;y<h;y++) f[y]=g[y*w+x]; Dt1(f,h,d); for(int y=0;y<h;y++) g[y*w+x]=d[y]; }
    for (int y=0;y<h;y++){ for(int x=0;x<w;x++) f[x]=g[y*w+x]; Dt1(f,w,d); for(int x=0;x<w;x++) g[y*w+x]=d[x]; }
    return g;
  }
  static void Dt1(double[] f, int n, double[] d){
    int[] v = new int[n]; double[] z = new double[n+1]; int k = 0; v[0]=0; z[0]=double.NegativeInfinity; z[1]=double.PositiveInfinity;
    for (int q=1;q<n;q++){
      double s = ((f[q]+q*(double)q)-(f[v[k]]+v[k]*(double)v[k]))/(2.0*q-2.0*v[k]);
      while (s <= z[k]) { k--; s = ((f[q]+q*(double)q)-(f[v[k]]+v[k]*(double)v[k]))/(2.0*q-2.0*v[k]); }
      k++; v[k]=q; z[k]=s; z[k+1]=double.PositiveInfinity;
    }
    k = 0;
    for (int q=0;q<n;q++){ while (z[k+1] < q) k++; d[q] = (q-v[k])*(double)(q-v[k]) + f[v[k]]; }
  }

  static double[] Blur(double[] a, int w, int h, double sigma){
    int r=(int)Math.Ceiling(sigma*3); double[] k=new double[2*r+1]; double s=0;
    for(int i=-r;i<=r;i++){ k[i+r]=Math.Exp(-i*i/(2*sigma*sigma)); s+=k[i+r]; } for(int i=0;i<k.Length;i++) k[i]/=s;
    double[] t=new double[w*h], o=new double[w*h];
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ double v=0; for(int i=-r;i<=r;i++) v+=k[i+r]*a[y*w+Math.Max(0,Math.Min(w-1,x+i))]; t[y*w+x]=v; }
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ double v=0; for(int i=-r;i<=r;i++) v+=k[i+r]*t[Math.Max(0,Math.Min(h-1,y+i))*w+x]; o[y*w+x]=v; }
    return o;
  }
  static double At(double[] a,int w,int h,int x,int y){ return a[Math.Max(0,Math.Min(h-1,y))*w+Math.Max(0,Math.Min(w-1,x))]; }
  static double Bilinear(double[] a,int w,int h,double x,double y){ int x0=(int)Math.Floor(x), y0=(int)Math.Floor(y); double fx=x-x0, fy=y-y0;
    return (At(a,w,h,x0,y0)*(1-fx)+At(a,w,h,x0+1,y0)*fx)*(1-fy)+(At(a,w,h,x0,y0+1)*(1-fx)+At(a,w,h,x0+1,y0+1)*fx)*fy; }
  static double Cub(double p0,double p1,double p2,double p3,double t){ return p1+0.5*t*(p2-p0+t*(2*p0-5*p1+4*p2-p3+t*(3*(p1-p2)+p3-p0))); }
  static double Bicubic(double[] a,int w,int h,double x,double y){ int x0=(int)Math.Floor(x), y0=(int)Math.Floor(y); double fx=x-x0, fy=y-y0; double[] r=new double[4];
    for(int j=-1;j<=2;j++) r[j+1]=Cub(At(a,w,h,x0-1,y0+j),At(a,w,h,x0,y0+j),At(a,w,h,x0+1,y0+j),At(a,w,h,x0+2,y0+j),fx);
    return Cub(r[0],r[1],r[2],r[3],fy); }

  // what the alpha test shows at mip `level` (preview of the mip as the GPU would cut it)
  static void Preview(int[] px,int w,int h,string file){
    var bmp=new Bitmap(w,h,PixelFormat.Format32bppArgb);
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int p=(y*w+x)*4; bool on=px[p+3]>=128; bmp.SetPixel(x,y,on?Color.FromArgb(255,px[p],px[p+1],px[p+2]):Color.FromArgb(255,230,200,60)); }
    bmp.Save(file,ImageFormat.Png); bmp.Dispose();
  }

  static void WriteDds(int[] px, double[] A, int w, int h, string file, string preview){
    int mips=1; for(int s=Math.Max(w,h); s>1; s/=2) mips++;
    using (var bw=new BinaryWriter(File.Create(file))) {
      bw.Write(0x20534444); bw.Write(124); bw.Write(0x1|0x2|0x4|0x1000|0x20000|0x80000); bw.Write(h); bw.Write(w); bw.Write(Math.Max(1,w/4)*Math.Max(1,h/4)*16); bw.Write(0); bw.Write(mips);
      for(int i=0;i<11;i++) bw.Write(0);
      bw.Write(32); bw.Write(0x4); bw.Write(0x35545844); bw.Write(0); bw.Write(0); bw.Write(0); bw.Write(0); bw.Write(0);
      bw.Write(0x1000|0x8|0x400000); bw.Write(0); bw.Write(0); bw.Write(0); bw.Write(0);
      int cw=w, ch=h; int[] cur=px; double[] ca=A;
      for(int m=0;m<mips;m++){
        if (preview != null && (m==2 || m==4)) Preview(cur, cw, ch, preview.Replace(".png", "_mip"+m+".png"));
        for(int by=0;by<Math.Max(1,(ch+3)/4);by++) for(int bx=0;bx<Math.Max(1,(cw+3)/4);bx++) EncodeBlock(cur,cw,ch,bx,by,bw);
        int nw=Math.Max(1,cw/2), nh=Math.Max(1,ch/2); int[] nx=new int[nw*nh*4]; double[] na=new double[nw*nh];
        for(int y=0;y<nh;y++) for(int x=0;x<nw;x++){ double sa=0; int[] s=new int[3];
          for(int dy=0;dy<2;dy++) for(int dx=0;dx<2;dx++){ int sx=Math.Min(cw-1,x*2+dx), sy=Math.Min(ch-1,y*2+dy); sa+=ca[sy*cw+sx]; for(int c=0;c<3;c++) s[c]+=cur[(sy*cw+sx)*4+c]; }
          na[y*nw+x]=sa/4; for(int c=0;c<3;c++) nx[(y*nw+x)*4+c]=s[c]/4; nx[(y*nw+x)*4+3]=(int)Math.Round(Math.Min(1, na[y*nw+x] + BOLD*(m+1))*255); }
        cur=nx; ca=na; cw=nw; ch=nh;
      }
    }
  }

  static int[] C565(ushort c){ return new int[]{ ((c>>11)&31)*255/31, ((c>>5)&63)*255/63, (c&31)*255/31 }; }
  static void EncodeBlock(int[] cur,int cw,int ch,int bx,int by,BinaryWriter bw){
    int[] r=new int[16],g=new int[16],b=new int[16],a=new int[16];
    for(int i=0;i<16;i++){ int x=Math.Min(cw-1,bx*4+(i&3)), y=Math.Min(ch-1,by*4+(i>>2)); int p=(y*cw+x)*4; r[i]=cur[p]; g[i]=cur[p+1]; b[i]=cur[p+2]; a[i]=cur[p+3]; }
    int amin=255,amax=0; for(int i=0;i<16;i++){ amin=Math.Min(amin,a[i]); amax=Math.Max(amax,a[i]); }
    int[] ap=new int[8]; ap[0]=amax; ap[1]=amin; for(int k=1;k<7;k++) ap[k+1]=((7-k)*amax+k*amin)/7;
    ulong abits=0; for(int i=0;i<16;i++){ int best=0,bd=int.MaxValue; for(int k=0;k<8;k++){ int d=Math.Abs(ap[k]-a[i]); if(d<bd){bd=d;best=k;} } abits|=(ulong)best<<(3*i); }
    if(amax==amin) abits=0;
    bw.Write((byte)amax); bw.Write((byte)amin); for(int k=0;k<6;k++) bw.Write((byte)((abits>>(8*k))&0xff));
    int rmin=255,gmin=255,bmin=255,rmax=0,gmax=0,bmax=0;
    for(int i=0;i<16;i++){ rmin=Math.Min(rmin,r[i]); gmin=Math.Min(gmin,g[i]); bmin=Math.Min(bmin,b[i]); rmax=Math.Max(rmax,r[i]); gmax=Math.Max(gmax,g[i]); bmax=Math.Max(bmax,b[i]); }
    ushort c0=(ushort)(((rmax*31+127)/255)<<11|((gmax*63+127)/255)<<5|((bmax*31+127)/255));
    ushort c1=(ushort)(((rmin*31+127)/255)<<11|((gmin*63+127)/255)<<5|((bmin*31+127)/255));
    if(c0<c1){ ushort t=c0; c0=c1; c1=t; }
    int[] k0=C565(c0), k1=C565(c1);
    int[][] pal={ k0, k1, new int[]{(2*k0[0]+k1[0])/3,(2*k0[1]+k1[1])/3,(2*k0[2]+k1[2])/3}, new int[]{(k0[0]+2*k1[0])/3,(k0[1]+2*k1[1])/3,(k0[2]+2*k1[2])/3} };
    uint cbits=0;
    if(c0!=c1) for(int i=0;i<16;i++){ int best=0,bd=int.MaxValue; for(int k=0;k<4;k++){ int dr=pal[k][0]-r[i],dg=pal[k][1]-g[i],db=pal[k][2]-b[i]; int d=dr*dr+dg*dg+db*db; if(d<bd){bd=d;best=k;} } cbits|=(uint)best<<(2*i); }
    bw.Write(c0); bw.Write(c1); bw.Write(cbits);
  }
}
