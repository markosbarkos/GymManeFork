#include <math.h>
#include <stdlib.h>
#include <string.h>
// view space: x right, y up, z toward viewer. screen: sx = cx + x*f/(D-z)*..., depth buffer keeps biggest z
typedef struct{float x,y,z,a,nx,ny;int m;}CV;
static float smooth(float a,float b,float x){x=(x-a)/(b-a);x=x<0?0:x>1?1:x;return x*x*(3-2*x);}
void zbuf(int nv,const float*s,int nt,const int*t,int w,int h,float q,float*zb){ // s = sx,sy,z
  for(int i=0;i<w*h;i++)zb[i]=-1e9f;
  for(int k=0;k<nt;k++){const float*a=s+3*t[3*k],*b=s+3*t[3*k+1],*c=s+3*t[3*k+2];
    float ax=a[0]*q,ay=a[1]*q,bx=b[0]*q,by=b[1]*q,cx=c[0]*q,cy=c[1]*q;
    float ar=(bx-ax)*(cy-ay)-(by-ay)*(cx-ax); if(fabsf(ar)<1e-7f)continue;
    int x0=floorf(fminf(ax,fminf(bx,cx))-.5f),x1=ceilf(fmaxf(ax,fmaxf(bx,cx))-.5f),y0=floorf(fminf(ay,fminf(by,cy))-.5f),y1=ceilf(fmaxf(ay,fmaxf(by,cy))-.5f);
    if(x0<0)x0=0;if(y0<0)y0=0;if(x1>=w)x1=w-1;if(y1>=h)y1=h-1; float ia=1/ar;
    for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f;
      float u=((bx-px)*(cy-py)-(by-py)*(cx-px))*ia,v=((cx-px)*(ay-py)-(cy-py)*(ax-px))*ia,r=1-u-v; if(u<0||v<0||r<0)continue;
      float z=u*a[2]+v*b[2]+r*c[2]; int o=y*w+x; if(z>zb[o])zb[o]=z;}}
}
static float samp(const float*zb,int w,int h,float x,float y){int i=(int)floorf(x),j=(int)floorf(y);if(i<0||j<0||i>=w||j>=h)return -1e9f;return zb[j*w+i];}
// P view-space verts, N view normals, S screen; E edge ids per tri (3 per tri), ne edges. out: polylines
int contours(int nv,const float*P,const float*N,const float*S,int nt,const int*T,const int*E,int ne,float D,const float*zb,int w,int h,float q,
             float g0,float g1,const float*bon,float*out,int*start,int maxp){
  float*g=malloc(nv*4);for(int i=0;i<nv;i++)g[i]=-(N[3*i]*P[3*i]+N[3*i+1]*P[3*i+1])+N[3*i+2]*(D-P[3*i+2]);
  int*ev=malloc(ne*4);memset(ev,-1,ne*4); int cap=4096,n=0;CV*c=malloc(cap*sizeof(CV));int*nb=malloc(cap*8);
  for(int k=0;k<nt;k++){const int*t=T+3*k;int s0=g[t[0]]>0,s1=g[t[1]]>0,s2=g[t[2]]>0;if(s0==s1&&s1==s2)continue;int id[2],m=0;
    for(int e=0;e<3;e++){int i=t[e],j=t[(e+1)%3];if((g[i]>0)==(g[j]>0))continue;int ed=E[3*k+e];
      if(ev[ed]<0){if(n==cap){cap*=2;c=realloc(c,cap*sizeof(CV));nb=realloc(nb,cap*8);}float u=g[i]/(g[i]-g[j]);CV v;
        v.x=S[3*i]+(S[3*j]-S[3*i])*u;v.y=S[3*i+1]+(S[3*j+1]-S[3*i+1])*u;v.z=S[3*i+2]+(S[3*j+2]-S[3*i+2])*u;
        float nx=N[3*i]+(N[3*j]-N[3*i])*u,ny=-(N[3*i+1]+(N[3*j+1]-N[3*i+1])*u),l=sqrtf(nx*nx+ny*ny)+1e-9f;v.nx=nx/l;v.ny=ny/l;v.a=bon[i]+(bon[j]-bon[i])*u;v.m=0;c[n]=v;nb[2*n]=nb[2*n+1]=-1;ev[ed]=n++;}
      if(m<2)id[m++]=ev[ed];}
    if(m==2&&id[0]!=id[1]){for(int r=0;r<2;r++){int a=id[r],b=id[1-r];if(nb[2*a]<0)nb[2*a]=b;else if(nb[2*a+1]<0)nb[2*a+1]=b;}}}
  for(int i=0;i<n;i++){float o=1.6f,zo=samp(zb,w,h,c[i].x*q+c[i].nx*o,c[i].y*q+c[i].ny*o),zo2=samp(zb,w,h,c[i].x*q+c[i].nx*(o+1),c[i].y*q+c[i].ny*(o+1));
    if(zo2<zo)zo=zo2; float gap=c[i].z-zo,bo=c[i].a; c[i].a=gap<-0.004f?0:smooth(g0,g1,gap+bo); c[i].z=gap+bo;}
  int np=0,ns=0; char*seen=calloc(n,1);
  for(int pass=0;pass<2;pass++)for(int i=0;i<n;i++){if(seen[i])continue;if(pass==0&&nb[2*i]>=0&&nb[2*i+1]>=0)continue;
    int a=i,prev=-1;start[ns]=np;int first=i;
    while(a>=0&&!seen[a]){seen[a]=1;if(np<maxp){float*o=out+4*np;o[0]=c[a].x;o[1]=c[a].y;o[2]=c[a].z;o[3]=c[a].a;np++;}int b=nb[2*a]==prev?nb[2*a+1]:nb[2*a];if(b==prev)b=-1;prev=a;a=b;}
    if(pass==1&&a==first&&np<maxp){float*o=out+4*np;o[0]=c[a].x;o[1]=c[a].y;o[2]=c[a].z;o[3]=c[a].a;np++;}
    ns++;}
  start[ns]=np; free(g);free(ev);free(c);free(nb);free(seen); return ns;
}
// feature line points: already have screen pos + view normal; compute alpha
void feat(int n,const float*S,const float*F,const float*zb,int w,int h,float q,float eps,float f0,float f1,float*a){
  for(int i=0;i<n;i++){float x=S[3*i]*q,y=S[3*i+1]*q,z=S[3*i+2];int ok=0;static const float d[5][2]={{0,0},{1,0},{-1,0},{0,1},{0,-1}};
    for(int k=0;k<5;k++){float zz=samp(zb,w,h,x+d[k][0]*.9f,y+d[k][1]*.9f);if(zz<z+eps)ok++;} a[i]=smooth(f0,f1,F[i])*smooth(1.5f,4.f,ok);}
}
