#include <math.h>
// winding number of every point around a set of triangles (1 inside a closed shape, 0 outside)
void wind(const double *p,long n,const double *t,long m,double *w){
  for(long i=0;i<n;i++){ double s=0,x=p[3*i],y=p[3*i+1],z=p[3*i+2];
    for(long j=0;j<m;j++){ const double *q=t+9*j; double ax=q[0]-x,ay=q[1]-y,az=q[2]-z,bx=q[3]-x,by=q[4]-y,bz=q[5]-z,cx=q[6]-x,cy=q[7]-y,cz=q[8]-z;
      double la=sqrt(ax*ax+ay*ay+az*az),lb=sqrt(bx*bx+by*by+bz*bz),lc=sqrt(cx*cx+cy*cy+cz*cz);
      double det=ax*(by*cz-bz*cy)-ay*(bx*cz-bz*cx)+az*(bx*cy-by*cx);
      double d=la*lb*lc+(ax*bx+ay*by+az*bz)*lc+(bx*cx+by*cy+bz*cz)*la+(cx*ax+cy*ay+cz*az)*lb;
      s+=2*atan2(det,d); }
    w[i]=s/(4*M_PI); } }
