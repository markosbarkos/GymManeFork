// how deep points are inside a surface: three signed rays vote, then the nearest point of the surface
#include <math.h>
#include <float.h>
#include <stdlib.h>
#include <string.h>
typedef double D;
static inline D dot(const D*a,const D*b){return a[0]*b[0]+a[1]*b[1]+a[2]*b[2];}
static inline void sub(const D*a,const D*b,D*o){o[0]=a[0]-b[0];o[1]=a[1]-b[1];o[2]=a[2]-b[2];}
static inline void cross(const D*a,const D*b,D*o){o[0]=a[1]*b[2]-a[2]*b[1];o[1]=a[2]*b[0]-a[0]*b[2];o[2]=a[0]*b[1]-a[1]*b[0];}
static D near_(const D*p,const D*a,const D*ab,const D*ac,D*q){
  D ap[3];sub(p,a,ap);D d1=dot(ab,ap),d2=dot(ac,ap);
  if(d1<=0&&d2<=0){memcpy(q,a,24);goto e;}
  {D b[3]={a[0]+ab[0],a[1]+ab[1],a[2]+ab[2]},c[3]={a[0]+ac[0],a[1]+ac[1],a[2]+ac[2]},bp[3],cp[3];sub(p,b,bp);D d3=dot(ab,bp),d4=dot(ac,bp);
  if(d3>=0&&d4<=d3){memcpy(q,b,24);goto e;}
  D vc=d1*d4-d3*d2;if(vc<=0&&d1>=0&&d3<=0){D v=d1/(d1-d3);for(int k=0;k<3;k++)q[k]=a[k]+v*ab[k];goto e;}
  sub(p,c,cp);D d5=dot(ab,cp),d6=dot(ac,cp);if(d6>=0&&d5<=d6){memcpy(q,c,24);goto e;}
  D vb=d5*d2-d1*d6;if(vb<=0&&d2>=0&&d6<=0){D w=d2/(d2-d6);for(int k=0;k<3;k++)q[k]=a[k]+w*ac[k];goto e;}
  D va=d3*d6-d5*d4;if(va<=0&&(d4-d3)>=0&&(d5-d6)>=0){D w=(d4-d3)/((d4-d3)+(d5-d6));for(int k=0;k<3;k++)q[k]=b[k]+w*(c[k]-b[k]);goto e;}
  D dn=1./(va+vb+vc),v=vb*dn,w=vc*dn;for(int k=0;k<3;k++)q[k]=a[k]+ab[k]*v+ac[k]*w;}
  e:{D d[3];sub(p,q,d);return dot(d,d);}
}
#define NR 5
static const D RAY[NR][3]={{.3713906763541037,.7427813527082074,.5570860145311556},{-.612371,.237173,-.754211},{.193137,-.813719,.548313},{-.731913,-.411371,.543117},{.823117,-.217391,-.524713}};
#define G 96
typedef struct{D a[3],b[3],o[2],s[2];int*st,*it;}Grid;
static void grid(Grid*g,const D*ray,const D*V,int nv,const int*T,int m){
  D t[3]={fabs(ray[0])<.6?1:0,fabs(ray[0])<.6?0:1,0};cross(ray,t,g->a);D l=1/sqrt(dot(g->a,g->a));for(int k=0;k<3;k++)g->a[k]*=l;cross(ray,g->a,g->b);l=1/sqrt(dot(g->b,g->b));for(int k=0;k<3;k++)g->b[k]*=l;
  D*Q=malloc(16*(size_t)nv);D lo[2]={1e9,1e9},hi[2]={-1e9,-1e9};
  for(int i=0;i<3*m;i++){int v=T[i];Q[2*v]=dot(V+3*v,g->a);Q[2*v+1]=dot(V+3*v,g->b);for(int k=0;k<2;k++){if(Q[2*v+k]<lo[k])lo[k]=Q[2*v+k];if(Q[2*v+k]>hi[k])hi[k]=Q[2*v+k];}}
  for(int k=0;k<2;k++){lo[k]-=1e-6;hi[k]+=1e-6;g->o[k]=lo[k];g->s[k]=G/(hi[k]-lo[k]);}
  g->st=calloc(G*G+1,sizeof(int));int*bx=malloc(sizeof(int)*4*m);
  for(int i=0;i<m;i++){int*b=bx+4*i;for(int k=0;k<2;k++){D x=Q[2*T[3*i]+k],y=Q[2*T[3*i+1]+k],z=Q[2*T[3*i+2]+k],mn=fmin(x,fmin(y,z)),mx=fmax(x,fmax(y,z));int u=(int)((mn-g->o[k]-1e-9)*g->s[k]),w=(int)((mx-g->o[k]+1e-9)*g->s[k]);b[2*k]=u<0?0:u;b[2*k+1]=w>G-1?G-1:w;}
    for(int y=b[2];y<=b[3];y++)for(int x=b[0];x<=b[1];x++)g->st[y*G+x+1]++;}
  for(int i=0;i<G*G;i++)g->st[i+1]+=g->st[i];g->it=malloc(sizeof(int)*(g->st[G*G]+1));int*c=malloc(sizeof(int)*G*G);memcpy(c,g->st,sizeof(int)*G*G);
  for(int i=0;i<m;i++){int*b=bx+4*i;for(int y=b[2];y<=b[3];y++)for(int x=b[0];x<=b[1];x++)g->it[c[y*G+x]++]=i;}
  free(c);free(bx);free(Q);}
// how often the surface goes round a point (1 inside, 0 outside, also when the surface has small holes)
static D wind(const D*p,const D*S,int m){D w=0;for(int i=0;i<m;i++){const D*s=S+13*i;D a[3],b[3],c[3],x[3];sub(s,p,a);for(int k=0;k<3;k++){b[k]=a[k]+s[3+k];c[k]=a[k]+s[6+k];}D la=sqrt(dot(a,a)),lb=sqrt(dot(b,b)),lc=sqrt(dot(c,c));cross(b,c,x);w+=atan2(dot(a,x),la*lb*lc+dot(a,b)*lc+dot(b,c)*la+dot(c,a)*lb);}return w/(2*M_PI);}
// P n points; V vertices; T m triangles. out: depth (0 outside), vector to the surface, nearest triangle. skip: 1 = do not look at this point
void sink(const D*P,int n,const D*V,int nv,const int*T,int m,const unsigned char*skip,D*dep,D*vec,int*tri){
  D*S=malloc(sizeof(D)*m*13);Grid gr[NR];int have[NR]={0};
  for(int i=0;i<m;i++){const D*a=V+3*T[3*i],*b=V+3*T[3*i+1],*c=V+3*T[3*i+2];D*s=S+13*i;memcpy(s,a,24);sub(b,a,s+3);sub(c,a,s+6);
    D g[3];for(int k=0;k<3;k++)g[k]=(a[k]+b[k]+c[k])/3;memcpy(s+9,g,24);D x[3],r=0,t;sub(a,g,x);t=dot(x,x);if(t>r)r=t;sub(b,g,x);t=dot(x,x);if(t>r)r=t;sub(c,g,x);t=dot(x,x);if(t>r)r=t;s[12]=sqrt(r);}
  for(int j=0;j<n;j++){dep[j]=0;vec[3*j]=vec[3*j+1]=vec[3*j+2]=0;tri[j]=-1;if(skip&&skip[j])continue;const D*p=P+3*j;int vote=0,nr=0;
    for(int r=0;r<NR;r++){if(r==3&&(vote==0||vote==3))break;if(!have[r]){grid(gr+r,RAY[r],V,nv,T,m);have[r]=1;}Grid*g=gr+r;nr=r+1;D qa=(dot(p,g->a)-g->o[0])*g->s[0],qb=(dot(p,g->b)-g->o[1])*g->s[1];if(qa<0||qb<0||qa>=G||qb>=G)continue;int c=(int)qb*G+(int)qa,w=0;
      for(int e=g->st[c];e<g->st[c+1];e++){const D*s=S+13*g->it[e];D h[3];cross(RAY[r],s+6,h);D a=dot(s+3,h);if(fabs(a)<1e-13)continue;D k[3];sub(p,s,k);D u=dot(k,h)/a;if(u<0||u>1)continue;D q[3];cross(k,s+3,q);D v=dot(RAY[r],q)/a;if(v<0||u+v>1)continue;if(dot(s+6,q)/a>1e-9)w+=a>0?-1:1;}
      if(w>0)vote++;}
    if(!vote)continue;if(nr>3&&wind(p,S,m)<.5)continue;
    D best=DBL_MAX,bs=1e9,q[3],bq[3]={0,0,0};int bi=0;
    for(int i=0;i<m;i++){const D*s=S+13*i;D x[3];sub(p,s+9,x);D l=bs+s[12];if(dot(x,x)>l*l)continue;D d=near_(p,s,s+3,s+6,q);if(d<best){best=d;bs=sqrt(d);memcpy(bq,q,24);bi=i;}}
    {D n_[3],o_[3];cross(S+13*bi+3,S+13*bi+6,n_);sub(bq,p,o_);if(dot(n_,o_)<-.35*sqrt(dot(n_,n_)*dot(o_,o_)))continue;}
    if(nr<=3&&bs>.025&&wind(p,S,m)<.5)continue;
    dep[j]=bs;tri[j]=bi;for(int k=0;k<3;k++)vec[3*j+k]=bq[k]-p[k];}
  for(int r=0;r<NR;r++)if(have[r]){free(gr[r].st);free(gr[r].it);}
  free(S);
}

// distance to the nearest point of the surface, for every point (no sign), and the nearest triangle
void gap(const D*P,int n,const D*V,const int*T,int m,D lim,D*dist,int*tri){
  D*S=malloc(sizeof(D)*m*13);
  for(int i=0;i<m;i++){const D*a=V+3*T[3*i],*b=V+3*T[3*i+1],*c=V+3*T[3*i+2];D*s=S+13*i;memcpy(s,a,24);sub(b,a,s+3);sub(c,a,s+6);D g[3];for(int k=0;k<3;k++)g[k]=(a[k]+b[k]+c[k])/3;memcpy(s+9,g,24);D x[3],r=0,t;sub(a,g,x);t=dot(x,x);if(t>r)r=t;sub(b,g,x);t=dot(x,x);if(t>r)r=t;sub(c,g,x);t=dot(x,x);if(t>r)r=t;s[12]=sqrt(r);}
  for(int j=0;j<n;j++){const D*p=P+3*j;D bs=lim,q[3];int bi=-1;for(int i=0;i<m;i++){const D*s=S+13*i;D x[3];sub(p,s+9,x);D l=bs+s[12];if(dot(x,x)>l*l)continue;D d=near_(p,s,s+3,s+6,q);if(d<bs*bs){bs=sqrt(d);bi=i;}}dist[j]=bs;tri[j]=bi;}
  free(S);
}
