#include <math.h>
/* nearest squared distance from n points (doubles, xyz) to the piece a-b */
double segd(const double*Q,long n,const double*a,const double*b){
 double dx=b[0]-a[0],dy=b[1]-a[1],dz=b[2]-a[2],dd=dx*dx+dy*dy+dz*dz,m=1e18; if(dd<1e-9)dd=1e-9;
 for(long i=0;i<n;i++){double x=Q[3*i]-a[0],y=Q[3*i+1]-a[1],z=Q[3*i+2]-a[2],t=(x*dx+y*dy+z*dz)/dd; t=t<0?0:t>1?1:t; x-=t*dx;y-=t*dy;z-=t*dz; double e=x*x+y*y+z*z; if(e<m)m=e;}
 return m;}
double pntd(const double*Q,long n,const double*q){double m=1e18; for(long i=0;i<n;i++){double x=Q[3*i]-q[0],y=Q[3*i+1]-q[1],z=Q[3*i+2]-q[2],e=x*x+y*y+z*z; if(e<m)m=e;} return m;}
/* the same with a sign: Q holds n rows x y z nx ny nz (n: out of the surface). Seven points of the piece; inside counts negative */
double sgnd(const double*Q,long n,const double*a,const double*b){
 double lo=1e9; for(int k=0;k<7;k++){double t=k/6.,p[3]={a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t},m=1e18; long j=-1;
  for(long i=0;i<n;i++){double x=Q[6*i]-p[0],y=Q[6*i+1]-p[1],z=Q[6*i+2]-p[2],e=x*x+y*y+z*z; if(e<m){m=e;j=i;}}
  if(j<0)return 99; const double*q=Q+6*j; double s=(p[0]-q[0])*q[3]+(p[1]-q[1])*q[4]+(p[2]-q[2])*q[5],d=sqrt(m); if(s<-.12*d)d=-d; if(d<lo)lo=d;}
 return lo;}
