// Curved brush strokes that follow the forms. Each has bristles, so its edge and its paint are uneven.
#include <stdlib.h>
#include <string.h>
#include <math.h>
typedef unsigned char u8;
static unsigned s; static float rf(void){ s^=s<<13; s^=s>>17; s^=s<<5; return (s&0xffffff)/16777216.f; }
void paint(u8*cv,u8*rel,const u8*ref,const float*th,const u8*need,int W,int H,float R,int step,int thr,int len,int seed,int fine){
  s=seed*7919+1; int nx=W/step+1, ny=H/step+1, n=nx*ny; int*o=malloc(n*4); for(int i=0;i<n;i++)o[i]=i;
  for(int i=n-1;i>0;i--){int j=(int)(rf()*(i+1)); int t=o[i];o[i]=o[j];o[j]=t;}
  for(int q=0;q<n;q++){
    int x0=(o[q]%nx)*step+(int)((rf()-.5f)*step), y0=(o[q]/nx)*step+(int)((rf()-.5f)*step);
    if(x0<0||y0<0||x0>=W||y0>=H)continue; int p=y0*W+x0;
    int e=abs(cv[p*3]-ref[p*3])+abs(cv[p*3+1]-ref[p*3+1])+abs(cv[p*3+2]-ref[p*3+2]);
    if(thr>=0){ if(e<thr*3)continue; if(fine&&need[p]<9)continue; }
    float c[3],j=(rf()-.5f)*(fine?9:17),w=(rf()-.5f)*(fine?5:10); c[0]=ref[p*3]+j+w; c[1]=ref[p*3+1]+j; c[2]=ref[p*3+2]+j-w;
    float br[64]; for(int k=0;k<64;k++)br[k]=rf(); float x=x0,y=y0,dx=0,dy=0; float sd=R*.5f; int m=len*2; float r0=R*(.75f+.5f*rf());
    float px[64],py[64]; int cnt=0;
    for(int k=0;k<m&&k<64;k++){ int ix=x,iy=y; if(ix<0||iy<0||ix>=W||iy>=H)break; int t=iy*W+ix;
      if(k>3){int a=abs(ref[t*3]-(int)c[0])+abs(ref[t*3+1]-(int)c[1])+abs(ref[t*3+2]-(int)c[2]); if(a>(fine?42:66))break;}
      px[cnt]=x;py[cnt++]=y; float ux=cosf(th[t]),uy=sinf(th[t]); if(ux*dx+uy*dy<0){ux=-ux;uy=-uy;} if(!k&&rf()<.5f){ux=-ux;uy=-uy;}
      dx=dx*.5f+ux*.5f;dy=dy*.5f+uy*.5f; float l=sqrtf(dx*dx+dy*dy)+1e-4f;dx/=l;dy/=l; x+=dx*sd;y+=dy*sd; }
    if(cnt<2)continue; int hgt=90+(int)(rf()*120);
    float X0=1e9,X1=-1e9,Y0=1e9,Y1=-1e9; for(int k=0;k<cnt;k++){X0=fminf(X0,px[k]);X1=fmaxf(X1,px[k]);Y0=fminf(Y0,py[k]);Y1=fmaxf(Y1,py[k]);}
    int a0=fmaxf(0,X0-r0-1),a1=fminf(W-1,X1+r0+1),b0=fmaxf(0,Y0-r0-1),b1=fminf(H-1,Y1+r0+1); float tot=(cnt-1)*sd;
    for(int yy=b0;yy<=b1;yy++)for(int xx=a0;xx<=a1;xx++){ float best=1e9,bs=0,bt=0;
      for(int k=0;k+1<cnt;k++){ float ex=px[k+1]-px[k],ey=py[k+1]-py[k],fx=xx-px[k],fy=yy-py[k]; float t=(fx*ex+fy*ey)/(ex*ex+ey*ey+1e-6f); t=t<0?0:t>1?1:t;
        float gx=fx-ex*t,gy=fy-ey*t,d=gx*gx+gy*gy; if(d<best){best=d;bs=(ex*fy-ey*fx)>0?1:-1;bt=(k+t)*sd;} }
      float d=sqrtf(best); if(d>r0)continue; float across=bs*d/r0; float fb=(across*.5f+.5f)*(R>6?22:8); int bi=fb; float ff=fb-bi; float b=br[bi]*(1-ff)+br[bi+1]*ff;
      float al=fminf(1,(r0-d)*(R>6?.45f:.8f)); float along=tot>0?bt/tot:0; al*=1-fmaxf(0,along-.55f)*1.5f*b; al*=.80f+.2f*b; if(al<=0)continue;
      int t=yy*W+xx; float sh=(b-.5f)*(fine?6:13); for(int k=0;k<3;k++){float v=cv[t*3+k]*(1-al)+(c[k]+sh)*al; cv[t*3+k]=v<0?0:v>255?255:v;}
      rel[t]=rel[t]*(1-al)+al*(hgt*.6f+b*95+30*fabsf(across)); }
  } free(o); }
