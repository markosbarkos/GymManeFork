#include <math.h>
#include <stdlib.h>
#include <string.h>
// xy in pixels, z = distance from viewer (bigger = farther). ids -1 = empty
void raster(int nv,const float*p,int nt,const int*t,int w,int h,float*zb,int*ib){
  for(int i=0;i<w*h;i++){zb[i]=1e9f;ib[i]=-1;}
  for(int k=0;k<nt;k++){
    const float*a=p+3*t[3*k],*b=p+3*t[3*k+1],*c=p+3*t[3*k+2];
    float ar=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]); if(fabsf(ar)<1e-9f) continue;
    int x0=(int)floorf(fminf(a[0],fminf(b[0],c[0]))),x1=(int)ceilf(fmaxf(a[0],fmaxf(b[0],c[0])));
    int y0=(int)floorf(fminf(a[1],fminf(b[1],c[1]))),y1=(int)ceilf(fmaxf(a[1],fmaxf(b[1],c[1])));
    if(x0<0)x0=0; if(y0<0)y0=0; if(x1>=w)x1=w-1; if(y1>=h)y1=h-1;
    float ia=1/ar;
    for(int y=y0;y<=y1;y++) for(int x=x0;x<=x1;x++){
      float px=x+.5f,py=y+.5f;
      float u=((b[0]-px)*(c[1]-py)-(b[1]-py)*(c[0]-px))*ia, v=((c[0]-px)*(a[1]-py)-(c[1]-py)*(a[0]-px))*ia, q=1-u-v;
      if(u<-1e-4f||v<-1e-4f||q<-1e-4f) continue;
      float z=u*a[2]+v*b[2]+q*c[2]; int o=y*w+x; if(z<zb[o]){zb[o]=z;ib[o]=k;}
    }
  }
}
// shade: per pixel interpolated value from vertex attribute
void shade(int nv,const float*p,int nt,const int*t,const float*attr,int na,int w,int h,const int*ib,float*out){
  for(int o=0;o<w*h;o++){ int k=ib[o]; if(k<0) continue; const float*a=p+3*t[3*k],*b=p+3*t[3*k+1],*c=p+3*t[3*k+2];
    float ar=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]),ia=1/ar,px=o%w+.5f,py=o/w+.5f;
    float u=((b[0]-px)*(c[1]-py)-(b[1]-py)*(c[0]-px))*ia, v=((c[0]-px)*(a[1]-py)-(c[1]-py)*(a[0]-px))*ia, q=1-u-v;
    for(int j=0;j<na;j++) out[o*na+j]=u*attr[t[3*k]*na+j]+v*attr[t[3*k+1]*na+j]+q*attr[t[3*k+2]*na+j]; }
}
