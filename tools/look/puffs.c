// Sixteen powder smoke puffs, each marched through and lit from six sides. Writes two raw RGBA pictures.
#include "noise.h"
#define S 256
static f den(f x,f y,f z,int k){ f ox=k*.37f,oy=k*.61f,oz=k*.23f; f r=sqrtf(x*x+y*y*1.15f+z*z); f n=smp(V1,x*.30f+ox,y*.30f+oy,z*.30f+oz), e=smp(V2,x*.42f+oy,y*.42f+oz,z*.42f+ox);
 f d=(1.02f-r)*1.5f+(n-.56f)*2.3f-(1-e)*.55f; return cl(d*1.5f)*sst(1.,.80f,r); }
int main(){ vol(7); unsigned char*A=malloc(1024*1024*4),*B=malloc(1024*1024*4);
 const f D[6][3]={{1,0,0},{0,1,0},{0,0,-1},{-1,0,0},{0,-1,0},{0,0,1}}; // right, up, from behind, left, down, from the viewer
 #pragma omp parallel for schedule(dynamic,8)
 for(int q=0;q<1024*1024;q++){int px=q%1024,py=q/1024,k=(py/S)*4+px/S;f x=((px%S)+.5f)/S*2-1,y=1-((py%S)+.5f)/S*2;f T=1,c[6]={0};const int M=48;f st=2.f/M;
  for(int i=0;i<M&&T>.01f;i++){f z=1-(i+.5f)*st;f d=den(x,y,z,k);if(d<=.003f)continue;f a=1-expf(-d*st*5.0f);
   for(int j=0;j<6;j++){f s=0;for(int m=1;m<=7;m++){f t=m*.11f;s+=den(x+D[j][0]*t,y+D[j][1]*t,z+D[j][2]*t,k);}f l=.72f*expf(-s*.11f*4.2f)+.28f*expf(-s*.11f*1.0f);c[j]+=T*a*l;}T*=1-a;}
  f al=1-T;for(int j=0;j<3;j++){A[q*4+j]=255*cl(powf(al>.004f?c[j]/al:0,.8f));B[q*4+j]=255*cl(powf(al>.004f?c[j+3]/al:0,.8f));}A[q*4+3]=B[q*4+3]=255*cl(al);}
 fwrite(A,1,1024*1024*4,fopen("/tmp/bk/puff_a.raw","wb"));fwrite(B,1,1024*1024*4,fopen("/tmp/bk/puff_b.raw","wb"));return 0;}
