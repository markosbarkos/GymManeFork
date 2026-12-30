#include <math.h>
/* flat z-buffer: p = n x 3 (x,y in pixels, z toward the viewer), c = n x 3 colours 0..1, t = m x 3 ; img h x w x 3 floats, z h x w */
void tri(const float*p,const float*c,const int*t,int m,int w,int h,float*img,float*z){
  for(int i=0;i<m;i++){const float*a=p+3*t[3*i],*b=p+3*t[3*i+1],*d=p+3*t[3*i+2];
    float ar=(b[0]-a[0])*(d[1]-a[1])-(b[1]-a[1])*(d[0]-a[0]); if(fabsf(ar)<1e-9f) continue;
    int x0=floorf(fminf(a[0],fminf(b[0],d[0]))),x1=ceilf(fmaxf(a[0],fmaxf(b[0],d[0]))),y0=floorf(fminf(a[1],fminf(b[1],d[1]))),y1=ceilf(fmaxf(a[1],fmaxf(b[1],d[1])));
    if(x0<0)x0=0; if(y0<0)y0=0; if(x1>=w)x1=w-1; if(y1>=h)y1=h-1;
    for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f;
      float u=((b[0]-px)*(d[1]-py)-(b[1]-py)*(d[0]-px))/ar,v=((d[0]-px)*(a[1]-py)-(d[1]-py)*(a[0]-px))/ar,r=1-u-v; if(u<0||v<0||r<0) continue;
      float q=u*a[2]+v*b[2]+r*d[2]; int o=y*w+x; if(q<=z[o]) continue; z[o]=q; const float*ca=c+3*t[3*i],*cb=c+3*t[3*i+1],*cd=c+3*t[3*i+2]; for(int k=0;k<3;k++) img[3*o+k]=u*ca[k]+v*cb[k]+r*cd[k];}}
}
