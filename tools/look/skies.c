// A sky with real cloud volumes, seen from the ground. args: out seed cover(0..1) tall haze. Equirectangular, horizon at the bottom.
#include "noise.h"
#define W 4096
#define H 1024
static f cov,tall; static const f LO=900,HI0=2700; static f HI;
static f den(f x,f y,f z){ f h=(y-LO)/(HI-LO); if(h<=0||h>=1)return 0; f m=smp(V1,x/17000.f,.13f,z/17000.f)*.62f+smp(V1,x/6100.f+.4f,.7f,z/6100.f)*.38f; f c=sst(.70f-cov*.42f,.90f-cov*.34f,m+.06f); if(c<=0)return 0;
 f sh=sst(0,.09f,h)*sst(1.f,.25f+.4f*c,h); f n=smp(V1,x/2600.f,y/2600.f,z/2600.f); f d=(n-.30f)*1.5f*sh-(1-c)*.75f; if(d<=0)return 0; f e=smp(V2,x/820.f,y/820.f,z/820.f)*.65f+smp(V2,x/260.f,y/260.f,z/260.f)*.35f; d-=(1-e)*.30f*(1-d); return cl(d*2.2f); }
int main(int c,char**v){ vol(atoi(v[2])); cov=atof(v[3]); tall=atof(v[4]); f hz=atof(v[5]); HI=LO+(HI0-LO)*tall; f*O=malloc(W*H*12);
 f el=38*M_PI/180, az=-55*M_PI/180; f S[3]={sinf(az)*cosf(el),sinf(el),cosf(az)*cosf(el)};
 #pragma omp parallel for schedule(dynamic,4)
 for(int py=0;py<H;py++)for(int px=0;px<W;px++){ f ph=(px+.5f)/W*2*M_PI, th=(1-(py+.5f)/H)*M_PI/2; f d[3]={sinf(ph)*cosf(th),sinf(th),cosf(ph)*cosf(th)}; f mu=d[0]*S[0]+d[1]*S[1]+d[2]*S[2];
  f up=d[1]; f sky[3]; f k=powf(1-up,3.2f); f z[3]={.105f,.235f,.52f},ho[3]={.62f,.70f,.76f}; f g=powf(cl(mu),6)*.16f+powf(cl(mu),60)*.35f; for(int i=0;i<3;i++)sky[i]=z[i]+(ho[i]-z[i])*k+g*(i==0?1.f:i==1?.86f:.62f);
  // thin high streaks
  f cx=d[0]/fmaxf(up,.05f),cz=d[2]/fmaxf(up,.05f); f ci=smp(V1,cx*.11f+.2f*smp(V1,cx*.3f,cz*.3f,.2f),cz*.035f,.4f); ci=sst(.60f,.92f,ci)*.38f*sst(.05f,.35f,up); for(int i=0;i<3;i++)sky[i]=L(sky[i],.92f,ci);
  f T=1,C[3]={0,0,0}; f R=6371000; f far=0,fw=0;
  if(up>.012f){ f b=R*up; f t0=-b+sqrtf(b*b+2*R*LO),t1=-b+sqrtf(b*b+2*R*HI); if(t0<60000){ t1=fminf(t1,t0+14000); int M=72; f st=(t1-t0)/M; f j=r01(hs(px,py,3,5));
   for(int i=0;i<M&&T>.01f;i++){ f t=t0+(i+j)*st; f x=d[0]*t,zz=d[2]*t,y=up*t+(x*x+zz*zz)/(2*R); f q=den(x,y,zz); if(q<=.002f)continue; f a=1-expf(-q*st*.0085f);
    f s=0,ls=70; f lx=x,ly=y,lz=zz; for(int m=0;m<7;m++){lx+=S[0]*ls;ly+=S[1]*ls;lz+=S[2]*ls;s+=den(lx,ly,lz)*ls;ls*=1.42f;}
    f o=s*.0085f; f pw=1-.75f*expf(-q*3.f); f pf=.62f+.9f*powf(cl(mu),5)+.5f*powf(cl(mu),40); f l=(.80f*expf(-o)+.20f*expf(-o*.25f)+.06f*expf(-o*.06f))*pw*pf*1.75f; f h=cl((y-LO)/(HI-LO)); f am=.34f+.34f*h;
    f lc[3]={l*1.0f+am*.80f,l*.945f+am*.92f,l*.85f+am*1.10f}; for(int i2=0;i2<3;i2++)C[i2]+=T*a*lc[i2]; far+=T*a*t;fw+=T*a; T*=1-a; } } }
  f fd=fw>0?far/fw:0; f fo=1-expf(-fd*hz*.00004f); for(int i=0;i<3;i++){ f cc=C[i]; f al=1-T; cc=L(cc,sky[i]*al,fo); f o=sky[i]*T+cc; o=L(o,ho[i]*.98f,sst(.10f,.0f,up)*.75f); O[(py*W+px)*3+i]=o; } }
 fwrite(O,12,W*H,fopen(v[1],"wb")); return 0; }
