#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#include <omp.h>
typedef float f; 
static inline unsigned hs(int x,int y,int z,unsigned s){unsigned h=x*374761393u+y*668265263u+z*2147483647u+s*1274126177u;h=(h^(h>>13))*1274126177u;return h^(h>>16);}
static inline f r01(unsigned h){return (h&0xffffff)/16777216.f;}
static inline int wr(int a,int p){a%=p;return a<0?a+p:a;}
static f grad(int x,int y,int z,unsigned s,f a,f b,f c){unsigned h=hs(x,y,z,s)&15;f u=h<8?a:b,v=h<4?b:(h==12||h==14?a:c);return ((h&1)?-u:u)+((h&2)?-v:v);}
static f perlin(f x,f y,f z,int p,unsigned s){int X=floorf(x),Y=floorf(y),Z=floorf(z);x-=X;y-=Y;z-=Z;f u=x*x*x*(x*(x*6-15)+10),v=y*y*y*(y*(y*6-15)+10),w=z*z*z*(z*(z*6-15)+10);f r[8];
 for(int i=0;i<8;i++){int a=i&1,b=i>>1&1,c=i>>2;r[i]=grad(wr(X+a,p),wr(Y+b,p),wr(Z+c,p),s,x-a,y-b,z-c);}
 #define L(a,b,t) ((a)+((b)-(a))*(t))
 return L(L(L(r[0],r[1],u),L(r[2],r[3],u),v),L(L(r[4],r[5],u),L(r[6],r[7],u),v),w);}
static f worley(f x,f y,f z,int p,unsigned s){int X=floorf(x),Y=floorf(y),Z=floorf(z);f m=9;for(int k=-1;k<2;k++)for(int j=-1;j<2;j++)for(int i=-1;i<2;i++){int a=wr(X+i,p),b=wr(Y+j,p),c=wr(Z+k,p);f dx=X+i+r01(hs(a,b,c,s))-x,dy=Y+j+r01(hs(a,b,c,s+1))-y,dz=Z+k+r01(hs(a,b,c,s+2))-z;f d=dx*dx+dy*dy+dz*dz;if(d<m)m=d;}return 1-fminf(1,sqrtf(m));}
#define N 128
static f *V1,*V2;
static void vol(unsigned s){V1=malloc(N*N*N*4);V2=malloc(N*N*N*4);
 #pragma omp parallel for
 for(int z=0;z<N;z++)for(int y=0;y<N;y++)for(int x=0;x<N;x++){f a=x/(f)N,b=y/(f)N,c=z/(f)N;f pe=0,am=.5;int q=4;for(int o=0;o<4;o++){pe+=am*perlin(a*q,b*q,c*q,q,s+o);q*=2;am*=.5;}
  f w=worley(a*4,b*4,c*4,4,s+9)*.625f+worley(a*8,b*8,c*8,8,s+19)*.25f+worley(a*16,b*16,c*16,16,s+29)*.125f;
  V1[(z*N+y)*N+x]=(pe*.9f+.5f)*.45f+w*.62f; V2[(z*N+y)*N+x]=worley(a*8,b*8,c*8,8,s+39)*.6f+worley(a*18,b*18,c*18,18,s+49)*.28f+worley(a*36,b*36,c*36,36,s+59)*.12f;}}
static inline f smp(const f*V,f x,f y,f z){x-=floorf(x);y-=floorf(y);z-=floorf(z);x*=N;y*=N;z*=N;int X=x,Y=y,Z=z;x-=X;y-=Y;z-=Z;X&=N-1;Y&=N-1;Z&=N-1;int A=(X+1)&(N-1),B=(Y+1)&(N-1),C=(Z+1)&(N-1);
 #define G(a,b,c) V[((c)*N+(b))*N+(a)]
 return L(L(L(G(X,Y,Z),G(A,Y,Z),x),L(G(X,B,Z),G(A,B,Z),x),y),L(L(G(X,Y,C),G(A,Y,C),x),L(G(X,B,C),G(A,B,C),x),y),z);}
static inline f cl(f a){return a<0?0:a>1?1:a;} static inline f sst(f a,f b,f x){x=cl((x-a)/(b-a));return x*x*(3-2*x);}
