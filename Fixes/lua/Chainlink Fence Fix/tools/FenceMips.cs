using System; using System.IO;
// Fence / grate textures are alpha-TESTED with a very low cut-off (alpha_ref ~0.01-0.06). The game's
// own mips are box filtered: wire and holes average to ~0.15 everywhere, above the cut-off, so far
// away (small mips) the whole fence is drawn and looks solid.
// This keeps mip 0 (close-up look unchanged) and rebuilds every smaller mip with binary alpha
// (0 / 255). Texels are switched on in order of their filtered alpha (the wire pattern; ties in mips
// too small to hold it broken by an ordered 4x4 Bayer dither). HOW MANY are switched on is chosen so
// the area the GPU actually draws matches mip 0: the GPU filters (bilinear) between texels before the
// alpha test, and with a cut-off this low every pixel next to an "on" texel passes, so simply keeping
// mip 0's texel share still looked solid-ish. Coverage is simulated (bilinear, wrap, 4x4 samples per
// texel) at the material's cut-off; every smaller mip's target is mip 0's area x `farScale`
// (2: 0.8-1.5 x mip 0's area left the links too thin at a distance, vanilla draws 2-6x).
public static class FenceMips {
  static readonly int[] BAYER = { 0,8,2,10, 12,4,14,6, 3,11,1,9, 15,7,13,5 };

  // fraction of the surface the GPU draws: bilinear (wrap) at 4x4 sub-positions per texel, >= cut
  public static double Drawn(double[] a, int w, int h, double cut){
    int hit=0, n=0;
    int s = Math.Max(4, Math.Min(32, 64 / Math.Max(1, Math.Min(w, h)))); // finer sampling for tiny mips
    for (int y=0;y<h;y++) for (int x=0;x<w;x++) for (int sy=0;sy<s;sy++) for (int sx=0;sx<s;sx++){
      double fx=x+(sx+0.5)/s-0.5, fy=y+(sy+0.5)/s-0.5; int x0=(int)Math.Floor(fx), y0=(int)Math.Floor(fy); double tx=fx-x0, ty=fy-y0;
      int xa=((x0%w)+w)%w, xb=(xa+1)%w, ya=((y0%h)+h)%h, yb=(ya+1)%h;
      double v=(a[ya*w+xa]*(1-tx)+a[ya*w+xb]*tx)*(1-ty)+(a[yb*w+xa]*(1-tx)+a[yb*w+xb]*tx)*ty;
      if (v>=cut) hit++; n++; }
    return (double)hit/n;
  }

  // analyse=true: only report what the vanilla (box-filtered) mips draw, write nothing
  public static string Run(string inFile, string outFile, double cut, double farScale, bool analyse) {
    byte[] f = File.ReadAllBytes(inFile); int w, h; string fmt;
    int[] px = FlareCore.Decode(f, out w, out h, out fmt);
    int mips = 1; for (int s=Math.Max(w,h); s>1; s/=2) mips++;
    double[] A = new double[w*h]; double[][] C = { new double[w*h], new double[w*h], new double[w*h] };
    for (int i=0;i<w*h;i++){ A[i]=px[i*4+3]/255.0; for (int c=0;c<3;c++) C[c][i]=px[i*4+c]*A[i]; }
    double target = Drawn(A, w, h, cut);
    string log = string.Format("{0}x{1} {2} cut {3} drawn {4:P0};", w, h, fmt, cut, target);
    if (analyse) {
      double[] a=A; int cw=w, ch=h; double worst=0;
      for (int m=1;m<mips && cw>1 && ch>1;m++){ int nw=Math.Max(1,cw/2), nh=Math.Max(1,ch/2); var na=new double[nw*nh];
        for (int y=0;y<nh;y++) for (int x=0;x<nw;x++){ double s=0; for(int d=0;d<4;d++) s+=a[Math.Min(ch-1,y*2+(d>>1))*cw+Math.Min(cw-1,x*2+(d&1))]; na[y*nw+x]=s/4; }
        double dr=Drawn(na,nw,nh,cut); worst=Math.Max(worst,dr); log += string.Format(" {0}:{1:P0}", nw, dr); a=na; cw=nw; ch=nh; }
      return log + string.Format(" | vanilla far/near {0:F1}x", worst/Math.Max(1e-6,target));
    }
    using (var bw = new BinaryWriter(File.Create(outFile))) {
      if (fmt == "DXT5" && Math.Max(1, BitConverter.ToInt32(f, 28)) == mips) bw.Write(f, 0, 128 + Math.Max(1,w/4)*Math.Max(1,h/4)*16); // header + original mip 0
      else { WriteHeader(bw, w, h, mips); for (int by=0;by<Math.Max(1,(h+3)/4);by++) for (int bx=0;bx<Math.Max(1,(w+3)/4);bx++) EncodeBlock(px,w,h,bx,by,bw); log += " (re-encoded as DXT5)"; }
      int cw2=w, ch2=h;
      for (int m=1;m<mips;m++){
        int nw=Math.Max(1,cw2/2), nh=Math.Max(1,ch2/2);
        double[] nA=new double[nw*nh]; double[][] nC={ new double[nw*nh], new double[nw*nh], new double[nw*nh] };
        for (int y=0;y<nh;y++) for (int x=0;x<nw;x++){ double s=0; double[] sc=new double[3];
          for (int dy=0;dy<2;dy++) for (int dx=0;dx<2;dx++){ int sx=Math.Min(cw2-1,x*2+dx), sy=Math.Min(ch2-1,y*2+dy); int i=sy*cw2+sx; s+=A[i]; for(int c=0;c<3;c++) sc[c]+=C[c][i]; }
          nA[y*nw+x]=s/4; for(int c=0;c<3;c++) nC[c][y*nw+x]=sc[c]/4; }
        int n=nw*nh; double[] key=new double[n]; int[] idx=new int[n];
        for (int y=0;y<nh;y++) for (int x=0;x<nw;x++){ int i=y*nw+x; key[i]=-(Math.Round(nA[i]*1000)/1000.0 + (15-BAYER[(y&3)*4+(x&3)])*1e-6); idx[i]=i; }
        Array.Sort(key, idx);
        double want = Math.Max(target, Math.Min(target * farScale, 0.6)); // cap: textures already ~50% drawn up close would go solid
        // binary search the number of "on" texels whose drawn area is closest to `want`
        double[] bin=new double[n]; int lo=0, hi=n;
        while (lo<hi){ int mid=(lo+hi)/2; Array.Clear(bin,0,n); for(int r=0;r<mid;r++) bin[idx[r]]=1; if (Drawn(bin,nw,nh,cut)<want) lo=mid+1; else hi=mid; }
        int on=lo;
        if (on>0){ Array.Clear(bin,0,n); for(int r=0;r<on-1;r++) bin[idx[r]]=1; double below=Drawn(bin,nw,nh,cut); bin[idx[on-1]]=1; double at=Drawn(bin,nw,nh,cut); if (Math.Abs(below-want)<Math.Abs(at-want)) on--; }
        // Tiny mips (4x4 and smaller): too few texels to hit the target by count, and the GPU uses
        // them from only a few metres away (the tile is ~one wire diamond). Keep at least one texel and
        // lower the "on" alpha V (cut <= V <= 1) until the drawn area matches the target.
        double V = 1.0;
        if (n <= 16) {
          if (n == 1) on = want >= 0.5 ? 1 : 0; // 1x1: uniform, all or nothing
          else if (on == 0) on = 1;
          Array.Clear(bin,0,n); for(int r=0;r<on;r++) bin[idx[r]]=Math.Ceiling(V*255)/255.0;
          if (n > 1 && on > 0 && Drawn(bin,nw,nh,cut) > want) { double vlo=cut, vhi=1.0;
            for (int it=0; it<30; it++){ double vm=(vlo+vhi)/2; for(int r=0;r<on;r++) bin[idx[r]]=vm; if (Drawn(bin,nw,nh,cut) > want) vhi=vm; else vlo=vm; }
            V = vhi; }
        }
        int[] outPx=new int[n*4];
        for (int r=0;r<n;r++){ int i=idx[r]; double a=nA[i];
          for (int c=0;c<3;c++) outPx[i*4+c]=(int)Math.Max(0,Math.Min(255,Math.Round(a>1e-6 ? nC[c][i]/a : 0)));
          outPx[i*4+3]= r<on ? (int)Math.Ceiling(V*255) : 0; }
        for (int by=0;by<Math.Max(1,(nh+3)/4);by++) for (int bx=0;bx<Math.Max(1,(nw+3)/4);bx++) EncodeBlock(outPx,nw,nh,bx,by,bw);
        Array.Clear(bin,0,n); for(int r=0;r<on;r++) bin[idx[r]]=Math.Ceiling(V*255)/255.0;
        log += string.Format(" {0}:{1:P0}", nw, Drawn(bin,nw,nh,cut));
        A=nA; C=nC; cw2=nw; ch2=nh;
      }
    }
    return log;
  }

  static void WriteHeader(BinaryWriter bw, int w, int h, int mips){
    bw.Write(0x20534444); bw.Write(124); bw.Write(0x1|0x2|0x4|0x1000|0x20000|0x80000); bw.Write(h); bw.Write(w); bw.Write(Math.Max(1,w/4)*Math.Max(1,h/4)*16); bw.Write(0); bw.Write(mips);
    for(int i=0;i<11;i++) bw.Write(0);
    bw.Write(32); bw.Write(0x4); bw.Write(0x35545844); bw.Write(0); bw.Write(0); bw.Write(0); bw.Write(0); bw.Write(0);
    bw.Write(0x1000|0x8|0x400000); bw.Write(0); bw.Write(0); bw.Write(0); bw.Write(0);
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
    for(int i=0;i<16;i++){ if (a[i]==0 && amax>0) continue; rmin=Math.Min(rmin,r[i]); gmin=Math.Min(gmin,g[i]); bmin=Math.Min(bmin,b[i]); rmax=Math.Max(rmax,r[i]); gmax=Math.Max(gmax,g[i]); bmax=Math.Max(bmax,b[i]); }
    if (rmin>rmax){ rmin=rmax=gmin=gmax=bmin=bmax=0; }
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
