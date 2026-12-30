#include <math.h>
// which triangle is in front at every pixel
void ids(const float*S,int nt,const int*T,int w,int h,float*zb,int*id){
  for(int i=0;i<w*h;i++){zb[i]=-1e9f;id[i]=-1;}
  for(int k=0;k<nt;k++){const float*a=S+3*T[3*k],*b=S+3*T[3*k+1],*c=S+3*T[3*k+2];float ar=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);if(ar==0)continue;
    int x0=floorf(fminf(a[0],fminf(b[0],c[0]))-.5f),x1=ceilf(fmaxf(a[0],fmaxf(b[0],c[0]))-.5f),y0=floorf(fminf(a[1],fminf(b[1],c[1]))-.5f),y1=ceilf(fmaxf(a[1],fmaxf(b[1],c[1]))-.5f);
    if(x0<0)x0=0;if(y0<0)y0=0;if(x1>=w)x1=w-1;if(y1>=h)y1=h-1;float ia=1/ar;
    for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f,u=((b[0]-px)*(c[1]-py)-(b[1]-py)*(c[0]-px))*ia,v=((c[0]-px)*(a[1]-py)-(c[1]-py)*(a[0]-px))*ia,r=1-u-v;if(u<0||v<0||r<0)continue;float z=u*a[2]+v*b[2]+r*c[2];int o=y*w+x;if(z>zb[o]){zb[o]=z;id[o]=k;}}}
}
