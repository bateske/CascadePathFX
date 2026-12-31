// CHASE. The driving camera, one strip for every stretch of road. We ride low
// behind the wagon's near shoulder with the road running to the landmark.
//
// The wagon stands still at the origin and faces +x, the country runs under it
// towards -x. Everything that moves with the ground is placed by W, metres along
// the road, and repeats every P metres, which is what the wagon covers in one loop.
//@ loop chase-00 frames=384 fps=31.25 size=128,48 arg=0 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-01 frames=384 fps=31.25 size=128,48 arg=1 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-02 frames=384 fps=31.25 size=128,48 arg=2 sharp=.9 hold=.05 key=-.8,.6
//@ loop chase-03 frames=384 fps=31.25 size=128,48 arg=3 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-04 frames=384 fps=31.25 size=128,48 arg=4 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-05 frames=384 fps=31.25 size=128,48 arg=5 sharp=.9 hold=.05 key=-.8,.6
//@ loop chase-06 frames=384 fps=31.25 size=128,48 arg=6 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-07 frames=384 fps=31.25 size=128,48 arg=7 sharp=.9 hold=.05 key=-.8,.6
//@ loop chase-08 frames=384 fps=31.25 size=128,48 arg=8 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-09 frames=384 fps=31.25 size=128,48 arg=9 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-10 frames=384 fps=31.25 size=128,48 arg=10 sharp=.9 hold=.05 key=-.8,.6
//@ loop chase-11 frames=384 fps=31.25 size=128,48 arg=11 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-12 frames=384 fps=31.25 size=128,48 arg=12 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-13 frames=384 fps=31.25 size=128,48 arg=13 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-14 frames=384 fps=31.25 size=128,48 arg=14 sharp=.9 hold=.05 key=-.8,.6
//@ loop chase-15 frames=384 fps=31.25 size=128,48 arg=15 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-16 frames=384 fps=31.25 size=128,48 arg=16 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-17 frames=384 fps=31.25 size=128,48 arg=17 sharp=.9 hold=.05 key=-.8,.6
// The long miles in between, before the landmark has come over the horizon.
//@ loop chase-prairie frames=384 fps=31.25 size=128,48 arg=204 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-plains frames=384 fps=31.25 size=128,48 arg=206 sharp=.9 hold=.05 key=.8,.6
//@ loop chase-desert frames=384 fps=31.25 size=128,48 arg=211 sharp=.9 hold=.05 key=.8,.6
#include "core.glsl"
float UQ;                       // the loop on twos, for all that rocks and flutters. Wheels, feet and ground run on ones
float LT;                       // two turns in a loop, so sin(LT*n/2) always closes
#define T LT
#include "march.glsl"
#include "sky.glsl"
const float P=32.;
float TRAV,SWAY,HEAVE;
#define AR (ARG%100)
#define OPEN (ARG>=200)          // a road with no landmark on it yet

// Noise that closes after n cells in x.
float pn(vec2 p,float n){
    vec2 i=floor(p),f=p-i;f=f*f*(3.-2.*f);float a=mod(i.x,n),b=mod(i.x+1.,n);
    return mix(mix(hash(vec2(a,i.y)),hash(vec2(b,i.y)),f.x),mix(hash(vec2(a,i.y+1.)),hash(vec2(b,i.y+1.)),f.x),f.y);
}
// ---- the wagon, drawn for this one lens ----------------------------------
const int CLOTH=80,HOLE=81,PLANK=82,RAIL=83,TYRE=84,SPOKE=85,KSKIN=86,KHAIR=87,LAMP=88,PAIL=89;
float GALE=1.,KID=1.,INKY=1.,GEAR=1.;
float GLOW=0.;                  // 0 lit by the key, 1 the sun or a lamp shines through the cloth
float HOLEW=0.;                 // 1 when light stands in the mouth and the child is a silhouette
float WZ=0.;                    // which side of the wagon was hit
float WHEELS=1.;                // 0 leaves them out, so their shadow never lies on the cloth like a hair
void wheel(vec3 q,float r,float a,float n){
    float rr=length(q.xy),b=max(rr-r,abs(q.z)-.2);
    if(b>.3){put(b,TYRE,q);return;}
    put(length(max(abs(vec2(rr-r+.05,q.z))-vec2(.042,.02),0.))-.008,TYRE,vec3(rr/r,0,0));
    float an=atan(q.y,q.x)+a,k=TAU/n,u=(fract(an/k)-.5)*k;
    vec2 s=rr*vec2(cos(u),sin(u));
    put(length(vec2(max(abs(s.x-r*.45)-r*.42,0.),length(vec2(s.y,q.z))))-.032,SPOKE,q);
    put(max(rr-.15,abs(q.z)-.07),TYRE,vec3(0));
}
float clEnd(float y,float s){return s>0.?2.02+.34*ease(0.,1.6,y):1.98+.30*ease(0.,1.6,y);}
vec2 clMouth(vec3 c){vec2 q=vec2(c.z,c.y-.88)/vec2(.48,.62);return vec2((length(q)-1.)*.54,atan(q.x,q.y));}
const float BOW=1.05;
float clLoaf(vec3 c){
    float x=c.x,y=max(c.y,0.),h=1.62+(x>0.?.10:.075)*x*x,w=.95+.02*x*x;
    float t=fract(x/BOW+.5),s=4.*t*(1.-t);
    vec2 a=vec2(abs(c.z)/w,y/h);
    float d=(pow(pow(a.x,2.8)+pow(a.y,2.4),.4)-1.)*.8+.055*s
        +GALE*(.012*s*sin(x*2.+LT*6.+y*2.)+.010*sin(x*4.+LT*9.+c.z*3.));
    vec2 m=clMouth(c);float in_=max(m.x,0.);
    float e=(abs(x)-clEnd(c.y,x)-GALE*.022*sin(LT*7.+y*3.+c.z*2.))*.9+(x<0.?.20*exp(-in_*5.):.05);
    return smax(d,e,x>0.?.12:.20);
}
void hero(vec3 p,float roll){
    float b=sdBox(p-vec3(0,1.7,0),vec3(2.7,1.8,1.2));
    if(b>.6){put(b,PLANK,p);return;}
    if(WHEELS>0.)for(int s=-1;s<=1;s+=2){
        float f=float(s);vec3 q=p-vec3(-1.30,1.12,.95*f);q.z*=f;wheel(q,1.12,roll*TAU*18./5.+.3*f,5.);
        q=p-vec3(1.42,.82,.92*f);q.z*=f;wheel(q,.82,roll*TAU*20./4.+.5*f,4.);
    }
    put(sdBox(p-vec3(0,.66,0),vec3(1.95,.60,.62)),PLANK,p);                 // the dark under the box, for the wheels to turn against
    // The body rocks over the axles, the cloth a beat after it.
    vec3 q=p-vec3(0,.95+HEAVE,0);q.yz=rot(SWAY)*q.yz;q.xy=rot(.35*SWAY)*q.xy;
    float up=.05*q.x*q.x;vec3 r=q-vec3(0,up,0);
    put(sdBox(r-vec3(-.05,.24,0),vec3(1.86,.30,.58+.08*r.y))-.02,PLANK,r);
    put(sdBox(vec3(r.x+.05,r.y-.52,abs(r.z)-.66),vec3(1.92,.045,.04))-.015,RAIL,r);
    put(sdBox(r-vec3(-1.95,.52,0),vec3(.04,.045,.64))-.015,RAIL,r);
    put(sdBox(r-vec3(-2.04,.10,0),vec3(.12,.12,.46))-.02,PLANK,r);
    put(sdBox(r-vec3(-2.15,.22,0),vec3(.02,.035,.48))-.015,RAIL,r);
    // Pail under the tail.
    vec3 u=q-vec3(-1.95,-.08,-.34);u.xy=rot(.22*sin(TAU*9.*UQ)+.10*sin(TAU*4.*UQ))*u.xy;
    put(sdCap(u,vec3(0),vec3(0,-.2,0),.03),PLANK,u);
    put(max(length(u.xz)-.14-.15*(u.y+.35),abs(u.y+.36)-.14),PAIL,u);
    // Bonnet.
    vec3 c=q-vec3(0,.50,0);c.yz=rot(.012*sin(TAU*3.*UQ-.6))*c.yz;
    float so=clLoaf(c);vec2 m=clMouth(c);
    float t=fract(c.x/BOW+.5),hem=-.10+.09*(1.-pow(abs(2.*t-1.),2.))+.03*c.x*c.x;
    float sh=max(abs(so+.03)-.03,hem-c.y);
    sh=max(sh,-max(m.x,1.2+c.x));
    put(sh*.75,so<-.035?HOLE:CLOTH,c);
    // Whoever is looking back at us.
    if(KID>0.){
        vec3 h=c-vec3(-2.02,.86+.03*sin(TAU*5.*UQ),.04+.06*sin(TAU*2.*UQ));
        put(sdEll(h,vec3(.18,.23,.20)),KSKIN,h);
        put(sdEll(h-vec3(.07,.10,0),vec3(.20,.24,.29)),KHAIR,h);
        put(sdEll(h+vec3(-.02,.56,0),vec3(.16,.25,.36)),KSKIN,h);
        float w=smoothstep(.55,.62,UQ)*smoothstep(.93,.86,UQ);          // she waves once in a while
        if(w>0.){vec3 e=vec3(-.10,.12+.10*w,-.44-.10*sin(TAU*16.*UQ));put(sdLimb(h,vec3(0,-.45,-.26),e*w+vec3(0,-.45,-.26)*(1.-w),.08,.10),KSKIN,h);}
    }
}
float paintHero(vec3 n,vec3 rd,vec3 l,float sh,float px){
    float k=dot(n,l);
    if(M==KSKIN)return HOLEW>0.?0.:1.;
    if(M==KHAIR||M==PLANK)return 0.;
    if(M==LAMP)return 1.;
    if(M==HOLE)return HOLEW;
    if(M==RAIL)return step(.05,k)*sh*GEAR;
    if(M==PAIL)return step(.3,k)*GEAR;
    if(M==TYRE||M==SPOKE)return WZ>0.?GEAR:0.;
    float t=fract(Q.x/BOW+.5),db=min(t,1.-t)*BOW;
    vec2 m=clMouth(Q);
    float face=smoothstep(-.42,-.30,abs(Q.x)-clEnd(Q.y,Q.x));
    if(Q.x<0.&&face>.5&&m.x<.9){
        // Gathers run out from the drawstring.
        float g=m.y*1.35+.5,gi=floor(g),h=hash(gi+13.),reach=.20+.30*h;
        float ink=step(abs(g-gi-.5),.20*(1.-m.x/reach))*step(abs(gi),2.);
        if(GLOW>0.)return ink*step(m.x,reach*.8);
        return step(.0,k)*sh*(1.-ink);
    }
    float y=Q.y/1.7,sw=mix(1.,.35,smoothstep(.1,.5,y)*smoothstep(1.,.6,y));
    float side=sign(t-.5)*(l.x>0.?1.:-1.);
    float ink=step(db,(side>0.?.13:.05)*sw*INKY);
    if(GLOW>0.){
        if(GLOW>1.5&&length(vec2(Q.x*.62+.55,(Q.y-.75)*1.15))>1.)return 0.;
        // Light soaks through between the bows and dies at every edge.
        float fc=sat(-dot(n,rd)),top=1.62+(Q.x>0.?.10:.075)*Q.x*Q.x;
        return step(.42,fc)*step(.10+.05*(1.-sw),db)*step(Q.y,top*.86)*step(.16+.10*sin(Q.x*3.),Q.y)*step(Q.x,1.75);
    }
    return step(.12,k+.10*(1.-4.*t*(1.-t)))*sh*(1.-ink);
}

void scene(vec3 p){hero(p,U);}
Cam C;vec3 RO,RD;vec2 UV,VP,G;float ROL=0.;
Cam rig(vec3 ro,vec2 vp,float foc,float roll){
    float b=-atan(vp.y/foc),a=atan(-vp.x*cos(b)/foc);
    return lens(ro,ro+vec3(cos(b)*cos(a),sin(b),-cos(b)*sin(a)),foc,roll);
}
// Lay something down if nothing nearer is there. z is depth along the lens.
void ink(float v,float z){if(z<DEPTH){INK=v;DEPTH=z;ID=1.;RIM=0.;SPECK=0.;}}
void ink(vec2 v,float z){if(v.y>.5&&z<DEPTH){INK=v.x;DEPTH=z;ID=1.;RIM=0.;SPECK=0.;}}
float BEND=0.;                          // the road swings away in the distance
float BACK=.6;                          // how far ahead of the lens a thing at the roadside starts its next lap
float bend(float x){x=max(x-14.,0.);return BEND*x*x/(x+60.);}
// Metres on a card standing at the roadside. X is along the road, m counts copies ahead.
vec2 card(float X,float z,float y,int m,out float d,out float px){
    float x=mod(X-TRAV-RO.x-BACK,P)+RO.x+BACK+P*float(m);
    vec3 s=toScreen(C,vec3(x,y,z+bend(x)));d=s.z;px=s.z*PIX/C.foc;
    return (UV-s.xy)*s.z/C.foc;
}
// A wall standing along the road at z. q.x metres along it (moving), q.y up. pw, ph: a pixel along and up.
bool wall(float z,out vec2 q,out float d,out float pw,out float ph){
    float t=(z-RO.z)/RD.z;q=vec2(0);d=pw=ph=0.;if(t<=0.)return false;
    vec3 p=RO+RD*t;d=t*dot(RD,C.f);q=vec2(p.x+TRAV,p.y);ph=d*PIX/C.foc;pw=ph*length(vec2(RD.x,RD.z))/max(abs(RD.z),.02);return true;
}

// ---- roadside, all in metres with the root at the origin -------------------
float SUN=-1.;                          // side the light comes from on the panel
float noisy(float x,float s){return noise(vec2(x,s*17.3))-.5;}
float tuft(vec2 q,float h,float px,float seed,float lean){     // a few long blades from one root
    h*=smoothstep(3.,8.,h/px);
    if(h<px*1.5||q.y>h*1.05||abs(q.x)>h*1.3||q.y<-.03)return 0.;
    for(int i=0;i<5;i++){
        if(h<px*11.&&(i&1)==1)continue;
        float f=float(i)-2.;vec2 r=hash2(vec2(f,seed));float H=h*(.45+.55*r.x)*(1.-.10*abs(f)),v=q.y/H;if(v>1.)continue;
        float cx=f*max(h*.10,px*(h<px*11.?1.25:2.2))+((f+(r.y-.5)*1.4)*.10+lean+.06*sin(LT*(3.+floor(r.y*3.))+f*2.+seed))*H*pow(v,1.5);
        if(abs(q.x-cx)<max(h*.020,px*.56)*(1.15-v*.6))return 1.;
    }
    return 0.;
}
vec2 stone(vec2 q,float w,float seed,float lit){
    if(abs(q.x)>w*1.2||q.y>w*1.2||q.y<-.1*w)return vec2(0);
    float d=q.y-w*.72;                                   // hewn by a few straight blows
    for(int i=0;i<6;i++){float a=-.25+float(i)/5.*(PI+.5);a+=(hash(float(i)+seed)-.5)*.5;vec2 n=vec2(cos(a),sin(a));d=max(d,dot(q-vec2(0,.12*w),n)-w*(.52+.30*hash(float(i)*3.1+seed)*abs(n.x)));}
    if(d>0.)return vec2(0);
    float e=q.x*-SUN+q.y*(.35+.4*hash(seed))-w*.12*(1.+hash(seed+2.));       // one arris between light and dark
    float top=q.y-w*(.44+.1*hash(seed+5.))+.20*q.x*SUN;
    return vec2(lit*max(step(e,-w*.05*0.)*step(.08*w,q.y),step(0.,top)),1.);
}
vec2 sage(vec2 q,float w,float seed,float lit){
    if(abs(q.x)>w*1.3||q.y>w*1.4||q.y<-.05*w)return vec2(0);
    float d=9.,e=9.;
    for(int i=0;i<5;i++){vec2 r=hash2(vec2(float(i),seed));vec2 c=vec2((float(i)-2.)*.30+.1*(r.x-.5),.30+.35*r.y*(1.-.2*abs(float(i)-2.)))*w;float R=w*(.26+.14*r.x);
        d=min(d,length(q-c)-R);e=min(e,length(q-c-vec2(SUN*.12,.12)*w)-R*.80);}
    d+=.10*w*noisy(atan(q.x,q.y-.2*w)*6.,seed);
    return d<0.&&q.y>0.?vec2(lit*step(e,0.),1.):step(abs(q.x),.07*w)*step(q.y,.3*w)*vec2(0,1);
}
vec2 fir(vec2 q,float h,float px,float seed,float lit){
    float u=q.y/h;if(u<0.||u>1.||abs(q.x)>h*.32)return vec2(0);
    float sd=q.x<0.?0.:1.,x=q.x-h*.012*sin(u*9.+seed);
    float n=6.5,k=u*n+.35*sd+.3*sin(seed),f=fract(k),i=floor(k);
    float w=h*(.015+.26*pow(1.-u,.9)*(1.-.62*f)*(.75+.5*hash(vec2(i+sd*31.,seed))))*step(.09,u);
    w=max(w,max(h*.016*(1.-u*.5),px*.5));
    if(abs(x)>w)return vec2(0);
    return vec2(lit*step(.25*w,x*SUN)*step(f,.62)*step(.12,u),1.);
}
// Trunk of a great tree, crown out of sight.
vec2 bole(vec2 q,float r,float px,float seed,float lit){
    float R=r*(1.+1.1*exp(-max(q.y,0.)/r*.9))*(1.-.008*q.y)+.04*r*sin(q.y*1.3+seed),x=q.x-.03*q.y*sin(seed*3.);
    if(q.y<-.05||abs(x)>R)return vec2(0);
    float u=x/R*SUN;                                           // 1 on the lit side
    float bark=step(abs(u-.55-.12*sin(q.y*1.1+seed)),.09)*step(.3,noise(vec2(q.y*.7,seed)));
    return vec2(lit*step(.18+.12*noisy(q.y*1.2,seed),u)*(1.-bark),1.);
}
vec2 cotton(vec2 q,float h,float px,float seed,float lit){
    if(abs(q.x)>h*.62||q.y>h*1.08||q.y<0.)return vec2(0);
    float tr=abs(q.x-.05*h*sin(q.y/h*4.+seed))-max(h*.035*(1.3-q.y/h),px*.7),d=9.,tone=0.;
    float hz=-1.;
    for(int i=0;i<7;i++){
        vec2 r=hash2(vec2(float(i),seed));float a=float(i)*2.4+seed;
        vec2 c=h*(vec2(0,.66)+vec2(cos(a)*.27,sin(a)*.19)*(.45+.65*r.x));float R=h*(.15+.08*r.y);
        vec2 v=q-c;float e=dot(v,v)/R/R;
        if(e<1.){d=-1.;float z=sqrt(1.-e)*R+.03*h*r.x;if(z>hz){hz=z;tone=step(.12,dot(v/R*.6+(q/h-vec2(0,.66))*1.3,normalize(vec2(SUN,.8))));}}
    }
    if(d<0.)return vec2(tone*lit,1.);
    if(tr<0.&&q.y<.7*h)return vec2(lit*step(.0,(q.x)*SUN),1.);
    return vec2(0);
}
vec2 tipi(vec2 q,float h,float px,float seed){
    float u=q.y/h;if(u<0.||u>1.32||abs(q.x)>h*.6)return vec2(0);
    float w=h*.46*(1.-u*.93);
    if(u<1.&&abs(q.x)<w){
        float door=max(abs(q.x-.10*h*-SUN)-.09*h*(1.-q.y/(.36*h)),q.y-.34*h);
        float edge=step(w-px*1.2,abs(q.x));                     // the far edge catches light, or it is half a tent
        return vec2(max(edge,step(-.12*w,q.x*SUN)*(1.-step(door,0.))*(1.-step(abs(u-.62),.03))),1.);
    }
    float g=0.;for(int i=-1;i<=1;i++){float f=float(i)*.9+.15;if(abs(q.x-f*(u-.95)*h*.42)<max(.012*h,px*.6)&&u>.9&&u<1.20-.04*abs(f))g=1.;}
    return vec2(1.,g);
}

// ---- the wheel's dust ------------------------------------------------------
void dust(vec3 at,float size,float tone,float n){              // n puffs a loop, each lives a couple of metres
    const int N=6;vec2 v=vec2(0);float dz=1e3;
    for(int i=0;i<N;i++){
        float f=fract(U*n+float(i)/float(N)),id=mod(floor(U*n+float(i)/float(N))*float(N)-float(i),n*float(N));
        vec2 r=hash2(vec2(id,3.));
        vec3 w=at+vec3(-f*2.4,size*(.15+.9*f*(.5+r.x)),(r.y-.5)*.4);
        vec3 s=toScreen(C,w);float R=size*(.22+.62*sqrt(f))*(.7+.5*r.y)*(1.-smoothstep(.55,1.,f));
        vec2 q=(UV-s.xy)*s.z/C.foc;float d=length(q*vec2(.85,1.1))-R;
        if(d<0.){v=vec2(tone*step(-.35*R,dot(q,vec2(SUN*.5,.85))),1.);dz=min(dz,s.z);}
    }
    ink(v,dz);
}

// ---- distances, drawn in panel pixels from the vanishing point ---------------
bool bx(vec2 p,float x0,float x1,float y0,float y1){return p.x>x0&&p.x<x1&&p.y>y0&&p.y<y1;}
bool gable(vec2 p,float x,float w,float y0,float eave,float top){return abs(p.x-x)<w&&p.y>y0&&p.y<eave+(top-eave)*(1.-abs(p.x-x)/w);}
bool spire(vec2 p,float x,float w,float y0,float y1){return p.y>y0&&p.y<y1&&abs(p.x-x)<w*(1.-(p.y-y0)/(y1-y0));}
// A mountain: a white face and a black one, the line between them hacked by rock.
// at is the summit, l and r how far each skyline runs out per pixel of drop.
float zig(float x){return abs(fract(x)-.5)*4.-1.;}
vec2 peak(vec2 p,vec2 at,float l,float r,float seed){
    vec2 q=(p-at)*vec2(-SUN,1.);float y=-q.y;if(y<0.)return vec2(0);
    float j=min(y*.16,1.),a=-l*y+j*zig(y*.19+seed),b=r*y+j*zig(y*.16+seed*1.7+.3);
    if(q.x<a||q.x>b)return vec2(0);
    float t=min(y*.28,2.4)*zig(y*.115+seed*.7)+.14*y*sin(seed*5.);
    float v=step(q.x,t);
    if(y>4.&&abs(q.x-t+.55*l*(y-4.)-.8*zig(y*.21))<.45+.05*(y-4.))v=0.;       // one gully in shadow
    if(q.x>b-1.25||q.x>t&&y>6.&&abs(q.x-t-.42*r*(y-6.))<.62)v=1.;                // light runs down the far ridge
    return vec2(v,1.);
}
// A flag on a pole, the cloth rolling out to the right.
bool flagAt(vec2 p,vec2 at,float h,float L,float H){
    vec2 q=p-at;if(abs(q.x)<.55&&q.y>0.&&q.y<h)return true;
    q.y-=h-.3;float u=q.x/L;if(u<0.||u>1.)return false;
    float w=.9*u*sin(u*6.-LT*6.);return q.y<w&&q.y>w-H*(1.-.15*u);
}
vec2 fortLaramie(vec2 p){
    vec2 v=vec2(0);
    if(p.y<-1.)return v;
    if(bx(p,-17.,17.,-1.,6.6))v=vec2(1.,1.);
    if(p.x>-17.&&p.x<17.&&p.y>5.8&&p.y<7.4&&fract(p.x*.25)<.55)v=vec2(1.,1.);
    if(bx(p,17.,20.,-1.,6.))v=vec2(0.,1.);
    if(bx(p,-21.,-14.,-1.,9.))v=vec2(p.x<-15.5?1.:0.,1.);
    if(spire(p,-17.5,4.6,9.,12.6))v=vec2(0.,1.);
    if(bx(p,-4.,5.,-1.,11.))v=vec2(p.x<3.3?1.:0.,1.);
    if(p.y>11.&&p.y<15.6&&abs(p.x-.5)<5.8*(1.-(p.y-11.)/6.))v=vec2(0.,1.);
    if(bx(p,-2.,1.8,-1.,5.)||length(p-vec2(-.1,5.))<1.9)v=vec2(0.,1.);
    if(v.y<.5&&flagAt(p,vec2(.5,14.),7.,7.,3.6))v=vec2(1.,1.);
    return v;
}
vec2 whaleRock(vec2 p){
    float x=(p.x-1.)/29.;if(abs(x)>1.||p.y<-1.)return vec2(0);
    float top=15.5*pow(1.-pow(abs(x),2.3),.62)*(1.-.16*x)+1.2*(noise(p.x*.22+3.)-.5);
    if(p.y>top)return vec2(0);
    float v=1.,u=p.y/max(top,1.);
    v*=step(.5+.10*sin(u*4.),abs(p.x+7.+5.*u*u-1.6*sin(u*5.)));
    v*=1.-step(abs(p.x-7.-7.*u+.8*sin(u*7.)),.55)*step(.25,u);
    v*=1.-step(abs(u-.56-.12*sin(p.x*.18+1.)),.055)*step(-15.,p.x)*step(p.x,6.);
    v*=1.-step(16.+5.*u-3.*u*u+1.5*noisy(p.y*.5,2.),p.x);
    v*=1.-step(u,.17+.2*noisy(p.x*.4,5.));
    return vec2(v,1.);
}
// ---- ground -----------------------------------------------------------------
float ruts(vec2 w,float z,float px,float wide){       // both wheel tracks, w.x moves
    float wob=.10*sin(TAU*w.x/P*2.);
    return step(abs(abs(z-wob)-.92),max(wide*(.8+.4*pn(vec2(w.x*.25,1.),8.)),px*.72));
}
float road(vec2 w,float z,float half_){                // inside the worn road, edges eaten by grass
    float e=half_+.9*(pn(vec2(w.x*.25,z>0.?3.:9.),8.)-.5);
    return step(abs(z),e);
}
// Clods and stones lying flat. Bold enough to be shapes, gone before they are specks.
float clods(vec2 w,float cell,float dens,float px,float pz,float seed){
    vec2 c=w/cell,i=floor(c);float g=0.,n=P/cell;
    for(int a=-1;a<=1;a++)for(int b=-1;b<=1;b++){
        vec2 j=i+vec2(a,b),h=hash2(vec2(mod(j.x,n),j.y+seed*7.));if(hash(vec2(mod(j.x,n)+.5,j.y+seed))>dens)continue;
        vec2 q=(c-j-.2-.6*h)*cell,r=cell*vec2(.16,.22)*(.6+.8*h.yx);
        r*=smoothstep(1.2,2.6,r.y/px)*smoothstep(.35,.8,r.x/pz);
        if(len2(q/max(r,1e-3))<1.)g=1.;
    }
    return g;
}

// ---- the shots ----------------------------------------------------------------
vec3 K=normalize(vec3(-.60,.62,.45));      // the key
float LEVEL=0.,EDGE=1.;            // team lit or ink, ground level, burning edge on the wagon
float SHADE=0.;                            // 1 lays a pool of shade under the wagon for its wheels to stand against
vec2  LONG=vec2(0);                        // and a long shadow thrown along x and across z
float FORD=0.;                             // the wagon stands in water that mirrors everything
float W,Z,GX,PW,PZ,GD;                     // ground under this sample: along (moving), across, along (still), pixel sizes, depth
float HY;                                  // horizon on this column

// Rows of growth along the road, n to a period between z0 and z1. One table and
// one loop for all of them, so eighteen roads compile as quickly as one.
const int TUFT=0,STONE=1,SAGE=2,PINE=3,BOLE=4,COTTON=5,TIPI=6,BEAM=7,STEAM=8,WRECK=9,SKULL=10,BAR=11,CLUMP=12;
struct Row{int kind,n,copies;float z0,z1,h,tone,seed,lean;};
Row RW[8];int RN=0;float REACH=0.;           // how far off the grass begins, where it would cross the landmark
void row(int kind,int n,float z0,float z1,float h,float tone,float seed,int copies,float lean){RW[RN++]=Row(kind,n,copies,z0,z1,h,tone,seed,lean);}
float beam(vec2 q,float h){return step(abs(q.x-q.y*.62*-SUN-.2),.10*h+.05*q.y)*step(0.,q.y);}
vec2 steam(vec2 q,float h,float s){                     // puffs climbing, each in front of the one above
    if(q.y<0.||q.y>h*1.25||abs(q.x)>h*.7)return vec2(0);
    vec2 v=vec2(0);float top=1e3;
    for(int i=0;i<6;i++){
        float f=fract(UQ*8.+float(i)/6.+s*.37),R=h*(.035+.17*f)*(1.-smoothstep(.80,1.,f));
        vec2 e=q-vec2(-SUN*h*.22*f*f+h*.035*sin(f*7.+s+float(i)*2.),h*(.03+.92*f));
        if(length(e)<R&&f<top){top=f;v=vec2(step(-.38*R,dot(e,normalize(vec2(SUN,.7)))),1.);}
    }
    if(abs(q.x)<h*.035&&q.y<h*.35)v=vec2(1.);
    return v;
}
vec2 wreck(vec2 q,float r,float px){                     // a wheel somebody left, sunk to the hub, a piece of the rim gone
    vec2 p=rot(.30)*(q-vec2(0.,.42*r))*vec2(1.22,1.);float d=length(p)/r,a=atan(p.y,p.x),w=max(.085,px/r*.62);
    if(d>1.||q.y<0.)return vec2(0);
    float k=PI/3.,u=abs(fract(a/k+.2)-.5)*k*d;
    return vec2(0.,d<.24||u<w&&d<.9||d>1.-w*2.1&&abs(a-1.05)>.30?1.:0.);
}
float clump(vec2 q,float h,float px,float s,float lean){  // a tuft of prairie grass: one narrow foot, blades arching out of it like water
    if(q.y<-.08*h||h<px*3.)return 0.;
    int n=h>px*9.?3:2;float g=step(length((q-vec2(0.,.05*h))/vec2(.20,.12)/h),1.),k=.42/float(n);if(q.y<0.)return g;
    for(int i=-n;i<=n;i++){float f=float(i)*k,r=hash(vec2(float(i)*3.1,s)),H=h*(.66+.34*r)*(1.-1.6*f*f),v=q.y/H;if(v>1.)continue;
        float cx=f*h*.32+(f*1.5+lean+.05*sin(LT*3.+float(i)*.7+s))*h*pow(v,1.7);g=max(g,step(abs(q.x-cx),(.055*h+px*.35)*(1.-v)+px*.26));}
    return g;
}
float lens_(vec2 q,float w,float k,float px,float s){     // a long flat shape lying on the ground or the water
    float u=q.x/w;if(abs(u)>1.)return 0.;
    float h=max(w*k,.62*px)*pow(1.-u*u,.7);return step(abs(q.y-.35*h*sin(u*3.+s)),h);
}
vec2 skull(vec2 q,float r){                            // an ox that did not make it
    float x=abs(q.x),v=0.;
    float hd=min(length((q-vec2(0,.52*r))/vec2(.30,.26))-r,max(x-r*(.20+.10*q.y/r),abs(q.y-.24*r)-.26*r));
    float hn=max(abs(length((vec2(x,q.y)-vec2(.55,1.02)*r)/vec2(1.,1.))-.44*r)-.085*r,q.y-1.05*r-.4*(x-.55*r));
    if(min(hd,hn)>0.||q.y<0.)return vec2(0);
    return vec2(1.-step(length((vec2(x,q.y)-vec2(.15,.46)*r)/r),.095),1.);
}
void plant(){
    for(int k=0;k<RN;k++){
        Row w=RW[k];
        for(int i=0;i<w.n;i++){
            vec2 r=hash2(vec2(float(i),w.seed));float s=float(i)+w.seed;
            float X=(float(i)+.1+.8*r.x)*P/float(w.n),z=mix(w.z0,w.z1,r.y),H0=w.h*(.65+.7*hash(s*1.7)),H,d,px;
            if(AR==13&&w.kind==CLUMP&&(z>7.1||G.y<38.))continue;               // no grass across the lamplight, it would look like a hand in a pool
            for(int m=0;m<w.copies;m++){
                vec2 q=card(X,z,LEVEL,m,d,px);
                bool tall=w.kind==BOLE||w.kind==BEAM;float far=REACH>0.&&(w.kind==CLUMP||w.kind==WRECK)?REACH:P*float(w.copies)-6.;H=tall?H0:H0*smoothstep(far,far*.6,d);       // it grows out of the distance, nothing pops
                if(d<.35||w.kind==BAR&&d<1.2||w.z0<0.&&w.z1<0.&&G.x>(tall?29.:58.))continue;     // the far side of the road is only seen past the tailgate
                if(d>DEPTH||abs(q.x)>H*(tall?9.:1.5)||q.y>H*1.4&&!tall||q.y<-.3*H)continue;
                vec2 v=vec2(0);
                switch(w.kind){
                case TUFT:v=vec2(w.tone,tuft(q,H,px,s,w.lean));break;
                case STONE:v=stone(q,H,s,w.tone);break;
                case SAGE:v=sage(q,H,s,w.tone);break;
                case PINE:v=fir(q,H,px,s,w.tone);break;
                case BOLE:v=bole(q,H,px,s,w.tone);break;
                case COTTON:v=cotton(q,H,px,s,w.tone);break;
                case TIPI:v=tipi(q,H,px,s);break;
                case BEAM:v=vec2(1.,beam(q,H));break;
                case STEAM:v=steam(q,H,s);break;
                case WRECK:v=wreck(q,H,px);break;
                case BAR:v=vec2(w.tone,lens_(q,H,w.lean*(RO.y-LEVEL)/d,px,s));break;
                case CLUMP:v=vec2(w.tone,clump(q,H*smoothstep(3.,8.,H/px),px,s,w.lean));break;
                case SKULL:v=skull(q,H);break;
                }
                ink(v,d);
            }
        }
    }
}
void railing(float z,float tone,float gap,float h){           // split rails on leaning posts
    vec2 q;float d,pw,ph;if(!wall(z,q,d,pw,ph)||q.y<-.1||q.y>h*1.3||d>120.)return;
    float n=P/gap,c=q.x/gap,i=floor(c),f=(c-i-.5)*gap,s=hash(mod(i,n)+3.);
    float post=step(abs(f-(q.y)*(s-.5)*.14),max(.075,pw*.5))*step(q.y,h*(1.+.16*s));
    float g=post;
    for(int k=0;k<2;k++){float y=h*(.42+.40*float(k)),u=fract(c+.5),a=hash(mod(floor(c+.5),n)+float(k)*7.);
        y+=.10*(a-.5)*(u-.5)*2.-.05*sin(u*PI)*h;g=max(g,step(abs(q.y-y),max(.045,ph*.55)));}
    if(g>.5)ink(tone,d);
}
void basalt(float z){                                 // the cut face of the gorge road, columns shoulder to shoulder
    vec2 q;float d,pw,ph;if(!wall(z,q,d,pw,ph)||q.y<0.||d>70.)return;
    float c=q.x/.8,i=mod(floor(c),40.),f=fract(c),top=3.1+.7*sin(i*TAU/20.)+1.3*hash(i+3.);
    if(q.y>top||G.x>30.)return;
    float lit=step(f,.72*smoothstep(31.,22.,G.x));
    if(abs(q.y-top*(.35+.35*hash(i+9.)))<ph*.62)lit=0.;       // each one cracked across once
    ink(lit,d);
}
// A hill line, h pixels over the horizon at p.x pixels from the vanishing point.
float hills(float x,float s,float f,float h){return h*(fbm(vec2(x*f+s*7.3,s),3)*1.6-.5);}
vec2 heap(vec2 p,float s,float w){                     // one heaped cloud, light on its shoulder, w wide
    float d=9.,t=0.;
    for(int i=0;i<9;i++){vec2 r=hash2(vec2(float(i),s));float u=float(i)/8.*2.-1.,R=w*(.13+.17*(1.-u*u)*(.5+r.x));
        vec2 c=vec2(u*w*.78,R*.5+w*.26*r.y*(1.-u*u)),v=p-c;float e=length(v)-R+w*.012*sin(atan(v.y,v.x)*8.+float(i));
        if(e<0.){d=-1.;t=step(-.05,dot(v/R,normalize(vec2(SUN*.8,.7))));}}
    return vec2(t,d<0.&&p.y>-.02*w+.03*w*sin(p.x/w*9.)?1.:0.);
}
void over(vec2 v){if(v.y>.5)INK=v.x;}
void starry(float y0,float dens){if(UV.y-HY>y0&&stars(UV,dens,4.)>.5){INK=1.;SPECK=1.;}}
float ranks(vec2 p,float y,float s,float h){            // a far wood on the skyline
    float g=step(p.y,y);
    for(int j=-1;j<=1;j++){float w=2.6,i=floor(p.x/w)+float(j),H=h*(.5+.7*hash(i+s));vec2 q=vec2(p.x-(i+.5)*w-.8*(hash(i*3.+s)-.5),p.y-y);
        if(q.y>0.&&q.y<H&&abs(q.x)<H*.30*(1.-q.y/H)*(.7+.6*fract(q.y*.4+hash(i))))g=1.;}
    return g;
}
bool slab(vec2 p,int i){return p.y>-9.&&abs(p.x-86.-float(i)*9.+.62*p.y)<(i==1?1.4:2.6)+.03*(24.-p.y);}      // light through the crowns
// ---- three places drawn by hand --------------------------------------------------
// The spring, the Snake and the end of the road are painted on the panel itself.
// G is in OLED pixels from the top left, laid out with the wagon on the left and the
// road running off to the right. chase-12 is this picture seen in a mirror.
vec2 hand(vec2 p,float s){return p+1.1*vec2(noise(p*.31+s)-.5,noise(p*.31+s+40.)-.5);}      // nobody rules a line
// A skyline through eight points, rounded or hewn.
float hillAt(float x,vec2 k[8]){float y=k[0].y;for(int i=1;i<8;i++)y=mix(y,k[i].y,ease(k[i-1].x,k[i].x,x));return y;}
float rockAt(float x,vec2 k[8]){float y=k[0].y;for(int i=1;i<8;i++)y=mix(y,k[i].y,remap(k[i-1].x,k[i].x,x));return y;}
float crowns(float x,float w,float s){                  // round heads of trees, shoulder to shoulder
    float o=floor(x/w),h=0.;
    for(int j=-1;j<=1;j++){float i=o+float(j),r=w*(.62+.40*hash(i+s)),d=x-(i+.5+.4*(hash(i*3.1+s)-.5))*w;if(abs(d)<r)h=max(h,sqrt(r*r-d*d)*(.75+.7*hash(i*1.7+s+5.)));}
    return h;
}
void spring(vec2 g){
    if(g.x<66.||g.y>42.)return;
    vec2 p=hand(g,3.);if(g.y<21.||g.x>90.)INK=0.;
    // Moonlight behind the rim, and two great cedars against it.
    float rim=rockAt(p.x,vec2[8](vec2(70,-1),vec2(74,5.),vec2(81,9.4),vec2(90,11.),vec2(103,11.),vec2(106,9.8),vec2(115,9.6),vec2(130,11.5)))+.5*sin(p.x*1.1)*sin(p.x*.37);
    if(p.y<rim)INK=1.;
    if(fir(vec2(g.x-94.,33.-g.y)*vec2(.66,1.),36.,.7,4.,0.).y>.5||fir(vec2(g.x-123.5,34.-g.y)*vec2(.66,1.),36.,.7,9.,0.).y>.5)INK=0.;
    // The pool, and rings running out from under the fall.
    float r=length((p-vec2(109.,34.2))/vec2(22.,4.6));
    if(r<1.){INK=1.;for(int i=0;i<2;i++){float f=fract(UQ*6.+float(i)*.5);if(abs(r-.38-.60*f)<.075&&p.y>34.)INK=0.;}}
    // The fall. It curls over the lip, comes down in one piece and breaks on the water.
    float u=p.y-12.4,c=109.4+.7*sin(p.y*.22),hw=3.3+.09*u+.4*sin(p.y*.9-LT*14.);
    if(u>0.&&p.y<31.&&abs(p.x-c)<hw*sqrt(sat((u+.3)/2.)))INK=1.;
    if(u>0.&&u<2.2&&p.x>c&&p.x<c+8.-1.5*u&&u<1.9-.12*(p.x-c))INK=1.;
    for(int i=0;i<2;i++){float f=float(i),e=9.5+4.*f+1.5*sin(LT*6.+f*2.);if(u>1.8+f&&u<e&&abs(p.x-c-(2.*f-1.)*(1.+.05*u))<.62*sat((e-u)*.35))INK=0.;}
    for(int i=0;i<5;i++){float f=float(i)-2.;if(length(p-vec2(c+3.1*f,30.6+.5*abs(f)))<2.4-.25*abs(f)+.4*sin(LT*8.+f*2.))INK=1.;}
}
// Timber on a long low island, a strip of sand, and all of it again in the water.
void island(vec2 g,vec2 c,float hw,float th,float s){
    float u=(g.x-c.x)/hw,y=g.y-c.y;if(abs(u)>=1.)return;
    if(y>0.)g.x+=1.2*sin(y*2.2+LT*4.+s);
    float v=(g.x-c.x)/hw,k=smoothstep(1.,.72,abs(v)),w=1.6+.34*th;
    float h=k*(th*(.42+.30*sin(v*2.4+s))+crowns(g.x,w,s)*.62)+.8*sqrt(sat(1.-v*v));
    if(y<0.&&-y<h||y>=0.&&y<.55*h)INK=0.;
    if(y>.1&&y<1.05&&th>2.5)INK=1.;
    if(th>5.&&abs(y-2.7)<.5&&abs(u-.25-.1*sin(LT))<.36)INK=1.;
}
void snake(vec2 g){
    vec2 p=hand(g,7.);
    // The sun is half down behind the lava benches, and all the light there is lies on the river.
    float far=rockAt(p.x,vec2[8](vec2(64,11.6),vec2(94,11.6),vec2(96,10.8),vec2(105,10.8),vec2(107,9.8),vec2(114,9.8),vec2(116,8.4),vec2(130,8.2)));
    INK=step(length(g-vec2(107.5,10.6)),9.2)*step(p.y,far)*(1.-step(abs(g.y-6.-.05*(g.x-107.)),.75*(1.-pow(abs(g.x-104.)/14.,2.))));
    if(g.y>12.6+.3*sin(g.x*.21))INK=1.;
    // Three islands, one behind another.
    island(g,vec2(112.,18.8),12.,1.8,1.2);
    island(g,vec2(115.5,27.2),11.5,3.4,1.9);
    island(g,vec2(106.5,38.8),19.,6.2,1.);
    // The bluffs at our shoulder stand up into the night, and the last sun lies along them.
    float b=rockAt(p.x,vec2[8](vec2(48,-9),vec2(56,-2),vec2(57,-1),vec2(58,2.4),vec2(62,3.),vec2(63,8),vec2(64,14),vec2(65,21)));
    if(p.y>b&&g.y<22.&&g.x<65.){INK=0.;
        float cap=rockAt(p.x,vec2[8](vec2(-2,4),vec2(9,4.4),vec2(11,6.8),vec2(20,7.2),vec2(22,9.6),vec2(31,10.4),vec2(33,13.),vec2(45,14))),d=p.y-cap;
        if(p.x<40.&&d>0.){INK=step(d,1.4);
            float w=(p.x+1.5*sin(p.y*.35))/8.2,i=floor(w),f=abs(w-i-.5)*2.;
            if(d>2.4&&f<.10+.10*(d-2.4)*(.8+.5*hash(i)))INK=1.;}
        if(p.y>18.6+.5*sin(p.x*.45)+.4*sin(p.x*1.3))INK=0.;
        if(p.y>21.)INK=1.;
    }
}
bool strand(vec3 p,out float v){                           // the road goes over the brink and down to the ford
    float e=.5*(pn(vec2(W*.5,3.),16.)-.5),x=hillAt(G.y,vec2[8](vec2(21,98),vec2(24,100),vec2(28,96),vec2(32,88),vec2(36,80),vec2(40,73),vec2(44,66),vec2(49,58)))+2.*e;
    float drop=.55*(G.y-25.4);v=0.;                          // its black flank, thicker as it comes to us
    if(G.x<=62.&&G.y<20.6||G.x>62.&&G.y<21.4||G.x>x+(drop<.9?0.:drop))return false;
    v=step(G.x,x)*(1.-ruts(vec2(W,Z),Z,PW,.13))*(1.-step(G.x,40.)*clods(vec2(W,Z),4.,.34,PW,PZ,3.));
    return true;
}
void arrival(vec2 g){
    vec2 p=hand(g,5.);
    // Night goes out on the left, morning stands on the right, and the mountain between them.
    INK=step(83.5+1.8*max(4.-g.y,0.),p.x);
    vec2 q=p-vec2(83.5,1.6);
    float l=-.62*q.y-.045*q.y*q.y,r=.55*q.y+.045*q.y*q.y;
    if(q.y>0.&&q.x>l&&q.x<r)INK=step(q.x,.2-.24*q.y+min(q.y*.35,1.5)*zig(q.y*.19+.1));
    if(p.y>14.2+.6*sin(p.x*.35)&&g.x>66.)INK=1.;                         // mist on the river
    // The first house over the orchard: the light on its gable, a window, and the smoke going up.
    vec2 h=vec2(g.x-13.5,15.-g.y);
    if(abs(h.y-8.+.86*abs(h.x))<.95&&abs(h.x)<7.||bx(h,-1.5,1.5,2.,5.)||bx(h,2.5,4.5,5.,9.))INK=1.;
    float sm=h.y-8.6;if(sm>0.&&abs(h.x-3.5-.10*sm-(.1+.24*sm)*sin(sm*.66-LT*2.))<.8+.17*sm)INK=1.;
    // The falls, white in the black of the hill, and a pool to catch them.
    float hill=rockAt(p.x,vec2[8](vec2(112.4,18),vec2(113.8,13.),vec2(115.,8.6),vec2(116.2,6.),vec2(117.4,2.6),vec2(119.,1.),vec2(121,-2),vec2(133,-4)))-.8*crowns(p.x,2.6,4.);
    if(p.x>112.4&&p.y>hill&&p.y<17.6)INK=0.;
    float u=p.y-3.4,v=p.x-121.6-.03*u;
    if(u>.12*v*v*step(v,0.)-.35*v&&abs(v)<3.6+.06*u&&p.y<15.4)INK=1.;
    for(int i=0;i<2;i++){float f=float(i),e=(i==0?8.:5.4)+.9*sin(LT*6.+f*2.4);            // rock parting the sheet at the lip
        if(u<e&&abs(v-(i==0?-1.:1.7))<.62*sat((e-u)*.5))INK=0.;}
    if(length((p-vec2(121.2,15.2))/vec2(7.,1.5+.25*sin(p.x*1.1-LT*6.)))<1.||length((p-vec2(121.6,13.6))/vec2(1.7,1.))<2.6+.4*sin(LT*7.))INK=1.;
    // The church on its knoll, black against the morning, daylight through the belfry.
    vec2 c=vec2(g.x-107.5,18.-g.y);
    bool k=c.y>-.2-.4*sin(g.x*.7)&&abs(c.x+2.)<8.5&&c.y<1.4*sqrt(1.-pow((c.x+2.)/8.5,2.));
    k=k||bx(c,-7.5,2.,0.,4.)||c.y>3.5&&c.y<7.&&c.x>-8.8+.55*(c.y-3.5)&&c.x<2.;
    k=k||bx(c,-2.5,2.5,0.,9.)||bx(c,-3.5,3.5,9.,10.)||spire(c,0.,2.6,10.,17.)||bx(c,-.5,.5,14.,18.)||bx(c,-1.5,1.5,16.,17.);
    if(k)INK=0.;
    if(bx(c,-6.5,-4.5,1.,4.)||bx(c,-1.5,1.5,5.,8.))INK=1.;
}
bool mainStreet(vec3 p,out float v){
    vec2 w=vec2(W,Z);v=0.;
    if(p.x>40.)return false;
    v=step(-3.3+.6*(pn(vec2(W*.25,3.),8.)-.5),Z)*(1.-ruts(w,Z,PW,.12));
    return true;
}
void orchard(){                                          // two straight rows of round trees, sun on the near side
    if(G.x>70.)return;
    for(int r=0;r<2;r++)for(int i=0;i<16;i++){
        float X=(float(i&7)+.5*float(r))*4.,z=-8.4-4.6*float(r),d,px;
        vec2 q=card(X,z,0.,i>>3,d,px);if(d>24.||d>DEPTH||q.y<.8||q.y>3.4||abs(q.x)>1.6)continue;
        vec2 e=(q-vec2(0.,1.75))/vec2(1.3,.94);float a=atan(e.y,e.x),R=1.+.05*sin(a*6.+float(i&7)*2.);
        ink(vec2(step(length(e-vec2(-.10,.08)),.80+.05*sin(a*5.+float(i&7))),step(length(e),R)),d);
    }
}

// ---- and the people of them ------------------------------------------------------
// Flat cut-outs, each a few pixels of ink, so the outline does all the talking. Root
// between the feet, y up, heading right. Everybody walks a whole number of steps a loop.
float ox(vec2 q,float ph){                             // 1.1 at the withers, 1.5 at the horn tips
    float w=TAU*ph,nod=.03*sin(2.*w+1.);q.y-=.02*cos(2.*w);
    vec2 b=vec2(q.x/.80,q.y),h=vec2(.74,.92+nod);
    float d=sdLimb(b,vec2(-.52,.84),vec2(.26,.82),.24,.25);
    d=smin(d,length(b-vec2(.22,.98))-.18,.20);
    d=smin(d,sdLimb(b,vec2(.36,.92),h,.20,.13),.1);
    d=min(d,sdLimb(b,h,h+vec2(.27,-.27),.13,.095));
    vec2 k=q-vec2(h.x*.80+.02,h.y+.09);
    for(int i=-1;i<=1;i+=2){float s=float(i);d=min(d,min(sdLimb(k,vec2(0,0),vec2(.19*s,.10),.07,.065),sdLimb(k,vec2(.19*s,.10),vec2(.20*s,.38),.065,.045)));}
    for(int l=0;l<4;l++){
        float hind=l<2?1.:0.,sd=(l&1)==0?1.:-1.,f=fract(ph+(hind>0.?0.:.25)+(sd>0.?0.:.5)),s=f<.6?.5-f/.6:-.5+(f-.6)/.4,up=f<.6?0.:sin((f-.6)/.4*PI)*.14;
        vec2 a=vec2(hind>0.?-.54:.26,.62),e=vec2(a.x+.05*sd+s*.44,.06+up),m=mix(a,e,.5)+vec2((hind>0.?-.05:.05)+up*.5,0.);
        d=min(d,min(sdLimb(b,a,m,.12,.08),sdLimb(b,m,e,.08,.07)));
    }
    return min(d,sdLimb(b,vec2(-.72,.98),vec2(-.90+.05*sin(w*.5),.46),.045,.06));
}
// The child, skipping, a flower held up to the morning. 1 to the top of her head.
vec2 ida(vec2 q,float ph){
    float w=TAU*ph,s=sin(w);q.y-=step(.6,abs(s))/18.;q.x-=.12*(q.y-.4);
    vec2 h=vec2(.0,.86);
    float d=length((q-h)/vec2(1.,1.05))-.135;
    for(int i=0;i<2;i++){float f=float(i),b=.04*sin(2.*w+f*1.5);d=min(d,sdLimb(q,h+vec2(-.08,.03-.06*f),h+vec2(-.36+.03*f,.12-.27*f+b),.05,.04));}
    d=min(d,sdLimb(q,vec2(.0,.70),vec2(-.01,.56),.065,.07));
    float k=q.x+.03-.10*s*(.6-q.y);                                                 // the skirt flies
    d=min(d,max(abs(k)-(.06+.62*(.60-q.y)),abs(q.y-.50)-.12+.02*sin(q.x*16.+w)));
    for(int i=0;i<2;i++){
        float f=TAU*(ph+.5*float(i)),x=.27*cos(f),y=.05+.20*max(-sin(f),0.);
        vec2 a=vec2(-.02,.42),e=vec2(x,y),m=mix(a,e,.55)+vec2(.07,.02);
        d=min(d,min(sdLimb(q,a,m,.055,.05),sdLimb(q,m,e,.05,.05)));d=min(d,sdLimb(q,e,e+vec2(.09,.01),.05,.045));
    }
    vec2 g=vec2(.30,1.02);
    d=min(d,min(sdLimb(q,vec2(.04,.67),vec2(.21,.78),.045,.045),sdLimb(q,vec2(.21,.78),g,.045,.04)));
    vec2 c=g+vec2(.04,.30),e=q-c;d=min(d,sdLimb(q,g,c,.035,.035));                 // five petals and an eye
    for(int i=0;i<5;i++){float a=1.57+TAU*float(i)/5.;d=min(d,length(e-.155*vec2(cos(a),sin(a)))-.075);}
    return vec2(step(length(e),.055),step(min(d,length(e)-.10),0.));
}
vec2 ada(vec2 q,float ph,float tone){                 // deep bonnet, shawl, long skirt
    float w=TAU*ph,s=sin(w);q.y-=.012*cos(2.*w);
    float d=min(sdLimb(q,vec2(-.01,.885),vec2(.10,.875),.105,.10),sdLimb(q,vec2(-.05,.84),vec2(-.09,.765),.07,.05));      // the slats, the curtain on her neck
    d=min(d,length((q-vec2(.0,.70))/vec2(1.15,.8))-.105);
    d=min(d,sdLimb(q,vec2(0.,.68),vec2(.0,.52),.12,.085));
    float k=q.x-.07*sin(w-.6)*sat(.55-q.y)*2.,hw=.075+.23*pow(sat((.56-q.y)/.54),.75);
    d=min(d,max(abs(k)-hw,max(q.y-.56,.045+.014*sin(q.x*20.+w)-q.y)));
    d=min(d,sdLimb(q,vec2(.08+.12*s,.05),vec2(.13+.12*s,.03),.04,.035));
    d=min(d,min(sdLimb(q,vec2(.09,.70),vec2(.17,.56),.05,.045),sdLimb(q,vec2(.17,.56),vec2(.12,.46),.045,.04)));
    float v=step(abs(k-.05-.20*(.5-q.y)),.024)*step(q.y,.40)*step(.12,q.y);                 // one fold
    return vec2(abs(v-tone),step(d,0.));
}
vec2 jonah(vec2 q,float ph,float tone){               // wide hat, long coat, the goad on his shoulder
    float w=TAU*ph,s=sin(w);q.y-=.012*cos(2.*w);
    float d=sdLimb(q,vec2(.0,.68),vec2(.0,.56),.125,.10);
    float k=q.x-.03*sin(w-.5)*sat(.6-q.y)*2.;
    d=min(d,max(abs(k)-(.09+.17*(.62-q.y)),abs(q.y-.45)-.17));                         // the coat's skirts
    d=min(d,length(q-vec2(.02,.83))-.075);
    d=min(d,sdLimb(q,vec2(-.17,.895),vec2(.20,.905),.032,.032));
    d=min(d,sdLimb(q,vec2(-.03,.94),vec2(.06,.95),.075,.07));
    for(int i=0;i<2;i++){float f=fract(ph+.5*float(i)),x=f<.6?.17-f/.6*.34:-.17+(f-.6)/.4*.34,y=f<.6?0.:.06*sin((f-.6)/.4*PI);d=min(d,sdLimb(q,vec2(0.,.36),vec2(x,.04+y),.06,.05));}
    d=min(d,min(sdLimb(q,vec2(-.09,.70),vec2(-.18-.03*s,.56),.05,.045),sdLimb(q,vec2(-.18-.03*s,.56),vec2(-.15-.08*s,.42),.045,.04)));
    return vec2(tone,step(d,0.));
}
vec3 spot(vec3 w){vec3 s=toScreen(C,w);return vec3(64.-s.x*64.,24.-s.y*64.,s.z);}       // where a point stands on G
vec2 at(vec2 s,float size){return vec2(G.x-s.x,s.y-G.y)/size;}
float DRIFT;                                             // what the operator's breathing does to things at the wagon's distance
void yokes(float tone,vec3 a,vec3 b){                   // wheelers and leaders: where the feet are, how big
    vec2 v=vec2(0);
    for(int i=1;i>=0;i--){
        vec3 w=i==0?a:b;w.x+=DRIFT*(i==0?.8:.6);
        float d=ox(at(w.xy,w.z),U*18.+.37*float(i))*w.z;
        if(d<0.)v=vec2(tone,1.);else if(d<1.&&v.y>.5)v.x=1.-tone;
    }
    vec3 s=spot(vec3(2.,.9,.3));
    if(v.y<.5&&sdLimb(G,s.xy,vec2(b.x-2.,b.y-.62*b.z),.6,.55)<0.)v=vec2(tone,1.);
    ink(v,8.4);
}
void company(){
    DRIFT=spot(vec3(0)).x-46.8;
    if(AR==2)yokes(1.,vec3(73.5,30.,9.6),vec3(87.,29.,8.4));
    else if(AR==12)yokes(0.,vec3(74.,29.6,9.6),vec3(89.5,28.4,8.8));
    else{
        yokes(0.,vec3(72.6,30.,9.),vec3(84.2,28.6,8.));
        float o=DRIFT*.3;
        vec2 a=vec2(103.2+o,46.2),b=vec2(96.4+o,45.8);
        vec2 e=ada(at(a,19.),U*13.+.5,0.),h=jonah(at(b,20.5),U*13.,0.);
        if(ada(at(a+vec2(-1.,0.),19.),U*13.+.5,0.).y>.5)h=vec2(1.);
        ink(h,2.6);ink(e,2.5);                          // nearer than any ground they stand on
        ink(ida(at(floor(vec2(115.4+o,47.2)),17.),U*20.),2.4);
    }
}
// ---- the road ahead, painted -------------------------------------------------------
// The other fifteen places on the same sheet. The team crosses between columns 64 and 98
// and has to stand clear: white oxen keep that ground black, black oxen keep it white from
// under their feet to over their horns. The landmark stands beyond them at the right.
vec2 from(float x,float y){return vec2(G.x-x,y-G.y);}    // x ahead and y up from a point on G
// Something in front of something else, a line of the other value along its crest.
void crest(float y,float v){if(G.y>y)INK=v;else if(G.y>y-1.15)INK=1.-v;}
// An ox for the panel. The hide is a contour, the horns sit on whole pixels and never
// shimmer. q in pixels from between the feet, heading +x.
float steer(vec2 q,float s,float ph){
    float w=TAU*ph,nod=step(.2,sin(2.*w+1.));vec2 p=q/s;
    float d=sdLimb(p,vec2(-4.3,7.6),vec2(1.8,7.7),2.2,2.5);              // barrel
    d=smin(d,length(p-vec2(1.6,8.9))-2.0,1.6);                           // hump
    d=smin(d,length(p-vec2(-4.7,8.4))-1.6,1.2);                          // hips
    vec2 h=vec2(6.2,8.4)-vec2(0.,nod/s);
    d=smin(d,sdLimb(p,vec2(2.6,8.4),h,1.9,1.4),1.);
    d=min(d,sdLimb(p,h,h+vec2(2.3,-2.6),1.4,.95));                       // the face hangs
    for(int l=0;l<4;l++){
        float hind=l<2?1.:0.,sd=(l&1)==0?1.:-1.,f=fract(ph+(hind>0.?0.:.25)+(sd>0.?0.:.5)),t=f<.6?.5-f/.6:-.5+(f-.6)/.4,up=f<.6?0.:sin((f-.6)/.4*PI)*1.2;
        vec2 a=vec2(hind>0.?-4.9:2.4,5.8),e=vec2(a.x+.6*sd+t*4.4,.6+up),m=mix(a,e,.5)+vec2((hind>0.?-.6:.5)+up*.4,0.);
        d=min(d,min(sdLimb(p,a,m,1.15,.8),sdLimb(p,m,e,.8,.7)));
    }
    d=min(d,sdLimb(p,vec2(-6.2,9.2),vec2(-7.2+.4*sin(w*.5),4.6),.5,.6))*s;
    vec2 c=floor(q-floor(vec2(6.6*s,9.2*s)+.5)+vec2(0.,nod));
    float hx=abs(c.x+.5);                                                 // a lyre: out from the poll, then up
    if(c.y==0.&&hx<2.||c.y>0.&&c.y<3.&&hx==1.5||c.y>1.&&c.y<5.&&hx==2.5)d=-1.;
    return d;
}
// Wheelers at a, leaders at b: where the feet are and how big. A line of the other value,
// halo pixels wide, keeps them off whatever is behind.
void team(float tone,vec3 a,vec3 b,float halo){
    vec2 v=vec2(0);
    for(int i=1;i>=0;i--){
        vec3 w=i==0?a:b;vec2 o=floor(vec2(w.x+DRIFT*(i==0?.8:.6),w.y)+.5);
        float d=steer(vec2(G.x-o.x,o.y-G.y),w.z,U*18.+.37*float(i));
        if(d<0.)v=vec2(tone,1.);else if(d<(v.y>.5?1.1:halo))v=vec2(1.-tone,1.);
    }
    vec3 s=spot(vec3(2.,LEVEL+.9,.3));
    if(v.y<.5&&sdLimb(G,s.xy,vec2(b.x-4.,b.y-6.4*b.z),.6,.55)<0.)v=vec2(tone,1.);
    ink(v,8.4);
}
void independence(vec2 g){                               // a county seat at first light
    vec2 p=hand(g,2.);
    INK=step(hillAt(p.x,vec2[8](vec2(56,24),vec2(66,11),vec2(76,9.),vec2(86,8.4),vec2(94,4.6),vec2(103,2.6),vec2(113,-1.5),vec2(130,-3))),p.y);
    vec2 c=from(110.5,22.),d=from(123.5,22.);
    bool k=bx(c,-6.5,6.5,-3.,7.)||abs(c.x)<7.6&&c.y>=7.&&c.y<8.+2.6*(1.-abs(c.x)/7.6);          // the courthouse, its pediment
    k=k||bx(c,-3.5,3.5,8.,12.)||c.y>=12.&&length((c-vec2(0.,12.))/vec2(4.1,4.8))<1.||bx(c,-.5,.5,15.,20.);   // drum, dome, spike
    k=k||bx(d,-2.5,2.5,-3.,10.)||abs(d.x)<3.5*(1.-(d.y-10.)/8.5)&&d.y>=10.&&d.y<18.||bx(d,-.5,.5,16.,21.)||bx(d,-1.5,1.5,19.,20.);     // the church
    k=k||d.x>0.&&d.y<6.8-.5*abs(d.x-5.)&&d.y>-3.;
    k=k||c.y<1.+.6*sin(p.x*.6)&&g.x>101.;
    if(k)INK=0.;
    if(bx(c,-5.5,-3.5,1.,5.)||bx(c,3.5,5.5,1.,5.)||bx(c,-1.5,1.5,0.,5.)||bx(d,-.5,.5,3.,8.))INK=1.;                                  // lamps already lit
}
void cottonwoods(vec2 g){                                // the Kansas, between its trees
    vec2 p=hand(g,4.);
    INK=step(hillAt(p.x,vec2[8](vec2(56,22),vec2(66,10),vec2(74,7.6),vec2(84,7.4),vec2(92,3.),vec2(100,2.4),vec2(108,-2),vec2(130,-3))),p.y);
    if(p.y>hillAt(p.x,vec2[8](vec2(97,21.8),vec2(101,20.4),vec2(105,19.6),vec2(110,18.8),vec2(114,18.4),vec2(120,18.),vec2(126,17.4),vec2(130,17.)))&&g.x>96.)INK=0.;
    if(cotton(from(107.5,20.4),14.5,.8,2.,0.).y>.5||cotton(from(120.,19.6),19.5,.9,4.,0.).y>.5)INK=0.;
}
void kearny(vec2 g){                                     // a flag over sod roofs, and a slot of light under the storm
    vec2 p=hand(g,2.);
    INK=step(hillAt(p.x,vec2[8](vec2(97,22),vec2(99,16.),vec2(101,9.),vec2(104,3.6),vec2(107,-1.),vec2(113,-3.),vec2(121,-4.),vec2(130,-5.))),p.y)*step(97.,g.x);
    vec2 c=from(114.,21.6);
    bool k=gable(c,-7.2,5.6,-3.,5.6,11.)||bx(c,-11.,-9.,7.,13.);                                 // the commander's house and its chimney
    k=k||bx(c,2.,17.,-3.,5.)||abs(c.x-10.)<9.4&&c.y>4.6&&c.y<7.6-.1*abs(c.x-10.);                   // a long sod barrack
    k=k||c.y<1.4+.5*sin(p.x*.4)&&g.x>99.;
    if(k)INK=0.;
    if(bx(c,-8.,-6.,1.6,4.6)||bx(c,-5.,-3.,1.6,4.6)||bx(c,7.,9.,1.4,4.4))INK=1.;
    if(flagAt(c,vec2(.5,0.),20.,11.,6.))INK=0.;
}
void chimney(vec2 g){                                    // the spire stands in the sun
    vec2 c=from(114.,21.8);
    INK=step(length(c-vec2(0.,9.6)),13.4);
    float w=c.y<9.?2.+11.5*pow(sat(1.-c.y/9.),1.9):2.-.05*(c.y-9.)+.4*step(.5,fract(c.y*.23));
    if(!OPEN&&c.y<20.-.45*c.x&&abs(c.x+.35*sin(c.y*.8))<w)INK=0.;
    if(OPEN&&min(abs(c.y-12.-.05*c.x)-1.4*sat(1.-abs(c.x+3.)/11.),abs(c.y-17.)-1.2*sat(1.-abs(c.x-4.)/8.))<0.)INK=0.;       // two bars of cloud on the sun instead
    vec2 p=hand(g,3.);
    crest(hillAt(p.x,vec2[8](vec2(-6,19.),vec2(20,15.),vec2(48,9.),vec2(70,9.6),vec2(86,11.6),vec2(96,13.4),vec2(102,19.4),vec2(108,22.4))),1.);
}
void laramie(vec2 g){                                    // Laramie Peak behind the white fort, a flag over the gate
    vec2 p=hand(g,1.),q=p-vec2(101.5,1.4),c=from(116.,26.);
    if(q.y>0.){float l=-.95*q.y-.03*q.y*q.y,r=.85*q.y+.03*q.y*q.y,t=.12*q.y+min(q.y*.3,1.5)*zig(q.y*.16+.1);
        if(q.x>l&&q.x<r)INK=1.-step(t,q.x)*step(q.x,t+.52*r)*step(1.5,q.y);}
    if(c.y<12.+1.2*sin(p.x*.23))INK=0.;
    vec2 v=vec2(0);
    if(bx(c,-13.,15.,-1.,7.)||bx(c,-13.,15.,6.,8.)&&fract((c.x+13.)*.25)<.6)v=vec2(1.,1.);         // whitewashed adobe
    if(bx(c,-6.,-5.,-1.,8.)||bx(c,6.,8.,-1.,8.))v=vec2(0.,1.);
    if(bx(c,-5.,6.,-1.,10.))v=vec2(1.,1.);
    if(c.y>=9.&&c.y<14.6&&abs(c.x-.5)<7.*(1.-(c.y-9.)/6.5))v=vec2(0.,1.);                            // the tower over the gate, its black hat
    if(bx(c,-2.,3.,-1.,4.)||length((c-vec2(.5,4.))/vec2(2.5,2.))<1.)v=vec2(0.,1.);
    if(bx(c,-11.,-9.,3.,6.)||bx(c,10.,12.,3.,6.))v=vec2(0.,1.);
    over(v);
    if(c.y>13.&&flagAt(c,vec2(.5,12.),12.,9.,6.))INK=1.;
    if(c.y<.5)INK=0.;
}
void whale(vec2 g){                                      // Independence Rock, asleep under the stars
    starry(.02,.010);
    if(OPEN){                                              // a young moon going down in front of us
        vec2 c=from(113.,15.);if(length(c)<6.6&&length(c-vec2(3.4,1.6))>6.)INK=1.,SPECK=0.;
        return;
    }
    vec2 p=hand(g,2.);
    float y=hillAt(p.x,vec2[8](vec2(96,22.5),vec2(100,16.),vec2(105,10.8),vec2(111,7.6),vec2(117,6.6),vec2(123,8.),vec2(128,12.),vec2(134,21.)));
    if(p.y<y||g.x<97.||g.y>21.4)return;
    float u=p.y-y;INK=1.;                                  // long cracks that follow its back
    if(abs(u-3.6-.16*(p.x-104.)+.5*sin(p.x*.4))<.62*sat((p.x-102.)*.3)*sat((121.-p.x)*.3))INK=0.;
    if(abs(u-8.6+.12*(p.x-106.)-.6*sin(p.x*.35))<.62*sat((p.x-107.)*.3)*sat((130.-p.x)*.3))INK=0.;
    if(p.y>20.4-.9*sin(p.x*.5))INK=0.;
}
void southPass(vec2 g){                                  // the Wind River wall, and a saddle a wagon can cross
    vec2 c=vec2(103.7-g.x,27.2-g.y);
    over(peak(c,vec2(-23.,17.),1.2,1.2,.4));over(peak(c,vec2(-9.5,26.),1.05,1.0,.15));
    if(c.y<3.4+1.2*zig(c.x*.08)+.5*zig(c.x*.21))INK=0.;
    vec2 p=hand(g,6.);
    crest(hillAt(p.x,vec2[8](vec2(-6,22.),vec2(20,19.),vec2(46,14.),vec2(68,14.4),vec2(86,16.),vec2(97,18.6),vec2(104,24.6),vec2(112,27.2))),1.);
}
void greenRiver(vec2 g){                                 // the river, silver in its bends under a great moon
    starry(.08,.009);
    vec2 m=from(111.,11.);if(length(m)<10.6)INK=1.;
    if(abs(m.y-2.6-.4*sin(m.x*.3))<1.1*(1.-pow(abs(m.x-1.)/18.,2.)))INK=0.;
    vec2 p=hand(g,8.);
    if(p.y>rockAt(p.x,vec2[8](vec2(94,23.6),vec2(97,18.),vec2(99.,13.8),vec2(104.,13.4),vec2(110.,13.6),vec2(111.,12.2),vec2(121,12.4),vec2(127,14.))))INK=0.;
}
void bridger(vec2 g){                                    // hewn logs coming out of the mist
    INK=1.;
    vec2 p=hand(g,3.);
    if(p.x<60.)INK=0.;
    for(int i=0;i<3;i++){float f=float(i);vec2 q=from(63.5-f*11.,25.);if(fir(q*vec2(.62,1.),24.+2.*f,.7,f+3.,0.).y>.5)INK=0.;}
    vec2 c=from(115.,21.8);
    float i=floor(c.x/3.),f=abs(c.x/3.-i-.5)*2.;
    bool k=c.x>-10.&&c.y>-3.&&c.y<6.8+1.2*hash(i+2.)-1.8*f*f;
    k=k||bx(c,-12.,-4.,-3.,8.)||bx(c,-13.6,-2.4,7.6,12.)||c.y>11.6&&c.y<17.&&abs(c.x+8.)<7.*(1.-(c.y-11.6)/5.6);     // the blockhouse leans out
    k=k||flagAt(c,vec2(3.5,6.),15.,9.,5.4)||p.x>99.&&c.y<.8+.6*sin(p.x*.5);
    if(k)INK=0.;
    if(bx(c,-12.,-10.,8.8,11.8)||bx(c,-6.,-4.,8.8,11.8)||bx(c,1.,6.,0.,4.6))INK=1.;
}
void spouts(vec2 g){                                     // Soda Springs: the big one goes up beside the road
    vec2 c=from(110.5,24.);float top=9.;
    if(c.y>0.&&c.y<8.&&abs(c.x-.02*c.y*c.y)<2.+.12*c.y)INK=1.;
    for(int i=0;i<8;i++){                                  // puffs climbing, each in front of the one above
        float f=fract(UQ*12.+float(i)/8.),R=(1.5+5.2*f)*(1.-smoothstep(.72,1.,f));
        vec2 q=c-vec2(5.5*f*f+(.4+1.6*f)*sin(f*7.+float(i)*2.4),3.+22.*f);
        if(length(q)<R&&f<top){top=f;INK=step(-.42*R,dot(q,normalize(vec2(-.6,.8))));}
    }
    if(c.y>-1.6+.3*sin(c.x)&&c.y<3.&&abs(c.x)<6.4-1.5*c.y)INK=c.x<2.6-.5*c.y?1.:0.;                            // the cone it built
}
void hall(vec2 g){                                       // whitewash, and the last of the storm going off behind it
    vec2 c=from(116.,21.6),p=hand(g,2.),q=vec2(p.x-83.-1.2*sin(LT),9.4-p.y);
    float s=min(min(length(q-vec2(-9.,.6))-3.2,length(q-vec2(-3.,2.4))-4.6),min(length(q-vec2(4.5,1.6))-4.,length(q-vec2(11.,.2))-2.6));
    if(q.y>0.&&s<0.||abs(q.x-1.)<18.*sat(1.-abs(q.y)/1.3))INK=1.;
    if(OPEN){                                              // two buttes a long way off
        float b=max(9.-.62*abs(c.x+5.)+.5*sin(c.x*1.1),6.-.55*abs(c.x-8.));
        if(c.y<b&&c.y>=.4)INK=c.x+5.<.18*(9.-c.y)||c.x>5.&&c.x<8.+.2*(6.-c.y)?0.:1.;
        if(c.y<b&&c.y>b-1.2&&c.y>=.4)INK=1.;
        if(c.y<.4)INK=0.;
        return;
    }
    vec2 v=vec2(0);
    if(bx(c,-13.,16.,-1.,7.))v=vec2(1.,1.);
    if(bx(c,-15.,-7.,-1.,10.6))v=vec2(1.,1.);
    if(bx(c,-7.,-5.8,-1.,10.))v=vec2(0.,1.);                                                       // the bastion throws a shadow
    if(bx(c,-13.,-11.,9.6,11.)||bx(c,-10.,-8.,9.6,11.))v=vec2(0.,1.);
    if(bx(c,-1.4,4.4,-1.,4.6)||length((c-vec2(1.5,4.4))/vec2(2.9,1.7))<1.)v=vec2(0.,1.);            // the gate
    if(bx(c,-12.,-10.,3.6,6.4)||bx(c,8.,10.,2.6,5.4))v=vec2(0.,1.);
    over(v);
    if(c.y>6.8&&flagAt(c,vec2(1.5,6.),14.,10.,6.))INK=1.;
    if(c.y<.4)INK=0.;
}
void boise(vec2 g){                                      // adobe by starlight, the gate standing open
    starry(.06,.016);
    vec2 c=from(114.,21.6),v=vec2(0);
    if(bx(c,-3.,15.,-1.,6.))v=vec2(1.,1.);
    if(bx(c,-5.,2.,-1.,10.4))v=vec2(1.,1.);
    if(bx(c,-3.,-1.,9.,11.)||bx(c,0.,2.,9.,11.)||bx(c,2.,3.2,-1.,9.))v=vec2(0.,1.);
    if(bx(c,-3.,-1.,3.6,6.6))v=vec2(0.,1.);
    if(bx(c,6.,10.,-1.,3.8)||length((c-vec2(8.,3.6))/vec2(2.,1.4))<1.)v=vec2(0.,1.);
    over(v);
    if(c.y>5.8&&flagAt(c,vec2(5.5,5.),14.,8.,5.6))INK=1.;
    if(c.y<.4)INK=0.;
}
void wallaWalla(vec2 g){                                 // a wall of dust stands up behind the post, rolling
    vec2 p=hand(g,2.);
    float e=hillAt(p.x,vec2[8](vec2(57,22),vec2(63,14.),vec2(70,10.),vec2(80,8.),vec2(90,5.),vec2(100,2.),vec2(112,-2.),vec2(130,-4.)));
    for(int i=0;i<7;i++){float f=float(i),x=64.+f*8.6+1.4*sin(LT*2.+f*2.),R=4.4+1.4*sin(f*2.4);
        float y=hillAt(x,vec2[8](vec2(57,22),vec2(63,14.),vec2(70,10.),vec2(80,8.),vec2(90,5.),vec2(100,2.),vec2(112,-2.),vec2(130,-4.)))+R*.55;
        if(length(g-vec2(x,y))<R)INK=1.;
    }
    if(g.y>e+2.4)INK=1.;
    // The two towers of Wallula over the log post.
    vec2 c=from(111.,22.);
    if(abs(c.x-10.4-.05*c.y)<2.8-.05*c.y+.3*zig(c.y*.13)&&c.y<17.4-.35*c.x*.4||abs(c.x-16.5-.04*c.y)<2.2+.3*zig(c.y*.15+.4)&&c.y<14.5)INK=0.;
    float i=floor(c.x/3.),f=abs(c.x/3.-i-.5)*2.;
    bool k=c.x>-8.&&c.y>-3.&&c.y<6.-1.5*f*f||bx(c,-10.,-4.,-3.,8.)||bx(c,-11.,-3.,7.,10.)||c.y>=10.&&c.y<14.&&abs(c.x+7.)<5.*(1.-(c.y-10.)/4.4);
    k=k||bx(c,1.,2.,5.,16.)||flagAt(c,vec2(1.5,5.),11.3,6.,4.4);
    if((k||c.y<1.+.6*sin(p.x*.7))&&g.x>99.)INK=0.;
    if(bx(c,-8.,-6.,2.,5.)||bx(c,-1.,1.,0.,4.))INK=1.;
}
void dalles(vec2 g){                                     // Mount Hood, alone, over the black walls of the gorge
    // The mountain of side-16: snow on the face towards the light, the other one night with a lit skyline.
    vec2 p=hand(g,5.),q=vec2(114.6-p.x,p.y-2.);float y=q.y,l=-1.25*y-.8+min(y*.2,.7)*zig(y*.15+.75),r=1.15*y+.7+min(y*.2,.7)*zig(y*.13+.35);
    if(y>0.&&q.x>l&&q.x<r){
        INK=step(q.x,.2+.28*y+min(y*.25,1.5)*zig(y*.115+.05));                    // the line between them, hacked by rock
        if(y>5.5&&y<11.6&&abs(q.x+2.6+1.05*(y-5.5))<.62+.08*(y-5.5))INK=0.;     // one gully, down along the slope
        if(r-q.x<2.1-.09*y&&y<11.5||y>12.8+1.4*zig(p.x*.11+.3)&&q.x<10.5)INK=1.;     // light runs down the far ridge, and lies at its foot
    }
    if(p.y>18.4+.9*zig(p.x*.071+.2)+.6*zig(p.x*.19))INK=0.;
}
void blueMountains(vec2 g){                              // the sun comes down through the crowns in slabs
    vec2 p=(UV-VP)/PIX;p.y=(UV.y-HY)/PIX;INK=0.;
    for(int i=0;i<2;i++)if(slab(p,i))INK=1.;
    if(p.y<0.)INK=0.;
}
void firs(vec2 g){                                       // and three old firs stand in it, half in the light and half lost in the dark
    vec4 F[3]=vec4[3](vec4(115.,30.,37.,.2),vec4(105.4,28.6,17.,.7),vec4(124.5,31.4,25.,.45));
    for(int i=0;i<3;i++){
        float h=F[i].z;vec2 q=from(F[i].x,F[i].y);float u=1.-q.y/h;if(u<0.||u>1.10)continue;
        float k=u*h/6.+F[i].w+.28*step(0.,q.x),f=fract(k),n=floor(k)+F[i].w*9.+(q.x<0.?0.:20.),w=u>1.?1.:h*.33*pow(u,.85)*(.36+.64*f)*(.8+.4*hash(n))+.5;
        if(abs(q.x)<w+1.)INK=0.;
        if(abs(q.x)<w&&(u>1.||q.x<w*(-.30+1.25*f)))INK=1.;
    }
}
void sky(){
    vec2 p=(UV-VP)/PIX;float y=UV.y-HY;p.y=y/PIX;
    if(AR==0)independence(G);
    else if(AR==1)cottonwoods(G);
    else if(AR==3)kearny(G);
    else if(AR==4)chimney(G);
    else if(AR==5)laramie(G);
    else if(AR==6)whale(G);
    else if(AR==7)southPass(G);
    else if(AR==8)greenRiver(G);
    else if(AR==9)bridger(G);
    else if(AR==10)starry(.10,.010);
    else if(AR==11)hall(G);
    else if(AR==12)snake(G);
    else if(AR==13)boise(G);
    else if(AR==14)blueMountains(G);
    else if(AR==15)wallaWalla(G);
    else if(AR==16)dalles(G);
    else if(AR==17)arrival(G);
}
// Shadows of the trunks lying across the road, some wide, some narrow.
float gobo(float w,float z){
    float c=(w+z*.55)/P*8.,i=floor(c),h=hash(mod(i,8.)+21.),f=abs(c-i-.5-.3*(h-.5))+.03*sin(z*1.7+i);
    return step(.10+.22*h,f);
}
// Moonlight let down between the leaves: long rounded pieces lying flat across the road, one
// to every four metres. They grow out of the dark ahead and keep off the wheels.
float moonlit(vec3 p){
    vec2 w=vec2(W,Z)+vec2(1.2,.9)*(vec2(pn(vec2(W*.5,Z*.45+3.),16.),pn(vec2(W*.25,Z*.4+9.),8.))-.5);
    float c=(w.x-w.y*.65)/4.,i=floor(c);vec2 h=hash2(vec2(mod(i,8.),24.));
    float z0=.7+1.6*(h.x-.5),k=smoothstep(2.2,-1.,(i+.5)*4.+.65*z0-TRAV);
    vec2 q=vec2((c-i-.5)*4.,w.y-z0)/max(vec2(.8+.6*h.y,3.)*k,.01);
    return step(dot(q,q),1.)*step(0.,sdBox(p.xz-vec2(-.25,.5),vec2(2.4,1.1))-.25-.06*sin(p.x*3.));
}
// Bars lying flat on water or ice, about lng by tall pixels at any distance.
float bars(vec2 w,float lng,float tall,float seed){
    float a=clamp(log2(PZ*tall),-3.,4.),b=log2(PW*lng),s=exp2(floor(a)),r=exp2(floor(b)),fa=fract(a),fb=fract(b);
    float n0=mix(pn(vec2(w.x/s,w.y/r+seed),P/s),pn(vec2(w.x/s,w.y/r*.5+seed),P/s),fb);
    float n1=mix(pn(vec2(w.x/s*.5,w.y/r+seed),P/s*.5),pn(vec2(w.x/s*.5,w.y/r*.5+seed),P/s*.5),fb);
    return mix(n0,n1,fa);
}
// Salt crust, broken into plates. 1 on a crack.
float cracks(vec2 w,float cell,float wide){
    float n=P/cell;vec2 c=w/cell,i=floor(c),b1=vec2(0),b2=vec2(0);float d1=9.,d2=9.;
    for(int a=-1;a<=1;a++)for(int b=-1;b<=1;b++){vec2 j=i+vec2(a,b),o=j+.15+.7*hash2(vec2(mod(j.x,n),j.y+40.))-c;float d=dot(o,o);
        if(d<d1){d2=d1;b2=b1;d1=d;b1=o;}else if(d<d2){d2=d;b2=o;}}
    vec2 e=normalize(b2-b1);float d=dot((b1+b2)*.5,e)*cell;
    return step(d,wide+.42*(abs(e.x)*PZ+abs(e.y)*PW));
}
// How the wagon stands on lit ground: shade beneath it, the long shadow, the ruts broken there.
float shade(vec2 x){
    float e=.12*sin(x.x*3.);
    float g=SHADE*step(sdBox(x-vec2(-.25,.55),vec2(2.5,1.45))-.35-e*.4,0.);
    if(LONG!=vec2(0)){vec2 d=normalize(LONG),q=x-vec2(-.4,0.);float a=dot(q,d),b=dot(q,vec2(-d.y,d.x));
        g=max(g,step(0.,a)*step(a,length(LONG))*step(abs(b),1.15+.10*sin(a*3.)-.35*smoothstep(.75,1.,a/length(LONG))));}
    return g;
}
void ground(){
    float t=(LEVEL-RO.y)/RD.y;if(RD.y>-1e-4)return;
    vec3 p=RO+RD*t;GD=t*dot(RD,C.f);if(GD>400.)GD=400.;
    GX=p.x;W=p.x+TRAV;Z=p.z-bend(p.x);PW=GD*PIX/C.foc;PZ=PW*GD/(RO.y-LEVEL);
    float v=0.;vec2 w=vec2(W,Z);
    bool team=p.x>2.&&p.x<15.&&abs(Z)<1.9;
    float r=team?0.:ruts(w,Z,PW,.13);
    float past=step(60.,G.x);                             // beyond the wagon, where the team walks
    if(AR==0||AR==9){
        v=road(w,Z,5.)*(1.-r*(1.-past));if(past>.5&&(Z<0.||GD>50.&&G.x<101.))v=1.;
    }else if(AR==2)v=moonlit(p)*(1.-r*step(0.,Z));
    else if(AR==12){if(!strand(p,v))return;}
    else if(AR==3)v=r*step(GD,60.)*(1.-past);
    else if(AR==4)v=(1.-r*(1.-past))*(1.-(1.-past)*clods(w,2.,.30,PW,PZ,2.));
    else if(AR==5){v=past>.5?step(hillAt(G.x,vec2[8](vec2(58,41.),vec2(66,40.),vec2(74,39.),vec2(82,37.8),vec2(90,36.),vec2(97,33.),vec2(103,29.),vec2(107,26.6)))+.8*(pn(vec2(W*.5,7.),16.)-.5),G.y)*step(Z,4.7+.7*(pn(vec2(W*.5,3.),16.)-.5)):step(-2.6+.9*(pn(vec2(W*.25,9.),8.)-.5),Z)*step(Z,4.7+.7*(pn(vec2(W*.5,3.),16.)-.5))*(1.-r);}
    else if(AR==6)v=r*(1.-past);
    else if(AR==7)v=1.-(team?0.:ruts(w,Z,PW,.16))*(1.-past);
    else if(AR==8){
        v=r*(1.-past);
        float y=G.y-22.,c=hillAt(y,vec2[8](vec2(1,111),vec2(2.4,109.),vec2(6.6,120.),vec2(12.,104.5),vec2(14.,104.5),vec2(20.,122.),vec2(26.,112.),vec2(28.,106.))),h=.8+.13*y+.006*y*y;
        c+=.6*sin(y*1.3+1.);if(y>1.4&&abs(G.x-c)<h*1.5)v=1.-step(abs(fract(y*.21-.1)-.5),.055)*step(abs(G.x-c-h*.5*sin(y+LT*2.)),h*.7);
    }
    else if(AR==10){
        vec2 c=w/8.,i=floor(c);vec2 h=hash2(vec2(mod(i.x,4.),i.y+3.));vec2 q=(c-i-.3-.4*h)*8.;float R=(1.2+.6*h.x)*smoothstep(30.,18.,GD)*step(3.2,abs((i.y+.3+.4*h.y)*8.)),d=length(q)+.08*sin(atan(q.y,q.x)*5.+h.x*9.);
        v=max(r,0.);if(d<R){float k=d/R;v=step(.17,abs(fract(k-U*8.)-.5)+step(PW*3.,R*0.));if(R<PZ*5.)v=1.;}else if(d<R+.35)v=0.;
        if(past>.5&&Z<2.1)v=0.;
    }else if(AR==11)v=r*(1.-past);
    else if(AR==13){
        float b=p.x+2.3,n=pn(vec2(W,Z*.7),32.)-.5;                     // lamplight out of the tail of the wagon
        v=step(b,0.)*step(abs(p.z+.05)+.5*n,.55-.42*b)*step(-5.2,b)*(1.-r);
        vec2 q=(G-vec2(112.5,34.5))/vec2(11.5,2.75);v=max(v,step(length(q)+.25*(pn(vec2(W*.25,2.),8.)-.5),1.));      // and out of the lantern, on the road before his boots
    }else if(AR==14)v=step(.5,1.-gobo(W+2.,-Z))*step(abs(Z),3.4)*(1.-r)*step(G.x,62.-1.7*(G.y-36.)+3.*(pn(vec2(W*.5,3.),16.)-.5));
    else if(AR==15)v=1.-r*(1.-past);
    else if(AR==16){
        if(Z>3.7+.8*pn(vec2(W*.5,2.),16.)){
            // Over the edge, and the river a long way down.
            float k=(RO.y+44.)/(RO.y-LEVEL);vec3 f=RO+RD*t*k;float e=GD*k;PW*=k;PZ*=k;
            v=step(26.+9.*sin(f.x*.012),f.z)*step(bars(vec2(W*.25+f.x*.05,f.z),24.,2.6,3.),.62);INK=v;DEPTH=e;return;
        }
        v=G.x>43.?0.:road(w,Z,2.6)*(1.-r);
    }else if(AR==17){if(!mainStreet(p,v))return;}
    if(AR==14&&past<.5){vec2 s=(UV-VP)/PIX;s.y=(UV.y-HY)/PIX;for(int i=0;i<2;i++)if(slab(s,i)||length((s-vec2(91.6+9.*float(i),-9.))*vec2(1.,2.6))<(i==1?3.6:5.4))v=1.;}
    if(AR==1){INK=2.;DEPTH=GD;return;}
    if(SHADE>0.||LONG!=vec2(0))v*=1.-shade(p.xz);
    INK=v;DEPTH=GD;ID=0.;
}
// March, light and paint the wagon, the team and whoever walks with them. The set
// is called from two places only, or the driver takes all day to compile it.
bool wagonAndTeam(vec3 o,vec3 e,float near){
    vec3 p,n=vec3(0,1,0);float t=0.,sh=1.,px=0.,near_=1e3;int m=0,mn=0;vec3 q=vec3(0);
    for(int k=0;k<2;k++){
        vec3 a=k==0?o:p+n*.03,b=k==0?e:K;bool got=false;t=k==0?near:.05;
        if(k==1&&m==CLOTH)WHEELS=0.;                    // the canvas keeps only its folds
        for(int i=0;i<150;i++){
            float d=map(a+b*t);
            if(k==0&&d/t<near_){near_=d/t;mn=M;}
            if(d<(k==0?PIX/FOC*.06*t+1e-4:.012)){got=true;break;}
            t+=d*(k==0?.88:1.);if(t>(k==0?46.:6.))break;
        }
        if(k==1){sh=got?0.:1.;break;}
        if(!got){if(mn==CLOTH&&near_<.95*PIX/FOC&&INK>.5){INK=0.;SPECK=0.;}return false;}
        if(t*dot(e,C.f)>DEPTH)return false;
        p=o+e*t;m=M;q=Q;px=footprint(t);
        if(FORD>0.&&p.y<LEVEL-.02)return false;
        float h=px*.12;n=vec3(0);
        for(int i=0;i<4;i++){vec3 v=.5773*(2.*vec3((((i+3)>>1)&1),((i>>1)&1),(i&1))-1.);n+=v*map(p+v*h);}
        n=normalize(n);DEPTH=t*dot(e,C.f);
        if(GLOW>0.)break;
    }
    M=m;Q=q;WZ=p.z;
    if(M==CLOTH&&AR==14)sh*=max(step(.016,abs(fract((p.x+p.y*.5+TRAV)/P*2.)-.5)),step(1.42,q.y));
    INK=paintHero(n,RD,K,sh,px);
    ID=3.;SPECK=0.;RIM=M==CLOTH?EDGE:0.;return true;
}
// The ford. The whole sky lies on the water, the wagon and its oxen hang under themselves in it.
void ford(){
    INK=1.;
    for(int k=0;k<3;k++){
        vec3 a=k==0?vec3(47.,35.6,19.5):k==1?vec3(72.5+DRIFT*.8,30.4,8.):vec3(89.+DRIFT*.6,29.4,7.);
        for(int i=0;i<(k==0?4:2);i++){float f=float(i),y=a.y+(k==0?5.3*f-.52*f*f:3.1*f),L=a.z*(1.-.17*f),H=k==0?2.1-.5*f:1.25-.45*f;
            vec2 q=vec2(G.x-a.x-(.8+.5*f)*sin(LT*2.+f*2.+float(k)),G.y-y-(k==0?-.07*(G.x-a.x)*(1.-.3*f):0.));
            float u=q.x/L;if(abs(u)<1.&&abs(q.y)<H*pow(1.-u*u,.55)+.25*sin(q.x*.7+LT*3.))INK=0.;}
    }
    SPECK=0.;ID=0.;
}
void shoot(vec2 uv){
    UQ=floor(U*96.+.01)/96.;LT=UQ*2.*TAU;TRAV=P*U;
    SWAY=.030*sin(TAU*3.*UQ+.4)+.016*sin(TAU*8.*UQ+1.);HEAVE=.02*sin(TAU*7.*UQ)+.012*sin(TAU*13.*UQ+2.);
    vec3 ro=vec3(-5.5,1.5,5.95);VP=vec2(-.62,.04);float foc=.95;bool flip=false;
    const vec3 FRONT=normalize(vec3(.40,.45,.6)),REAR=normalize(vec3(-.9,.5,-.1)),BOTH=normalize(vec3(-.45,.62,.55));
    K=FRONT;
    if(AR!=2&&AR!=12&&AR!=17)BACK=-.7;
    vec3 near_=vec3(72.5,30.,1.02),far_=vec3(89.,28.8,.94);float hide=0.;     // the team: wheelers, leaders, black or white
    if(AR==0){
        SHADE=1.;BEND=.05;
        row(CLUMP,8,5.2,6.2,.7,0.,1.,2,.12);
    }else if(AR==1){
        ro.y=1.35;LEVEL=.42;FORD=.42;near_.y=29.4;far_.y=28.4;
        row(BAR,6,7.4,13.,1.3,0.,3.,1,.30);row(BAR,5,-12.,-4.,1.6,0.,7.,1,.30);
    }else if(AR==2){
        flip=true;K=BOTH;SUN=-1.;
    }else if(AR==3){
        ro.y=1.2;BEND=-.03;hide=1.;near_.y=28.6;far_.y=27.4;
        REACH=9.;row(CLUMP,6,6.4,8.4,.8,1.,4.,1,.18);
    }else if(AR==4){
        SHADE=1.;LONG=vec2(-14.,-2.2);
        row(CLUMP,6,6.4,12.,.8,0.,1.,1,.14);row(CLUMP,5,-12.,-3.5,.9,0.,4.,1,.14);
    }else if(AR==5){
        flip=true;K=BOTH;SUN=-1.;VP.y=-.03;hide=1.;near_.y=34.4;far_.y=33.;
        row(TIPI,2,-13.,-7.5,4.6,1.,6.,2,0.);REACH=8.;row(CLUMP,4,6.6,8.,.75,1.,2.,1,.1);
    }else if(AR==6){
        K=BOTH;hide=1.;
        REACH=9.;row(CLUMP,6,6.4,9.,.75,1.,1.,1,.12);row(STONE,4,-14.,-4.,.9,1.,4.,2,0.);
    }else if(AR==7){
        flip=true;SHADE=1.;SUN=-1.;VP.y=-.05;near_.y=35.8;far_.y=34.6;
        row(CLUMP,4,-12.,-4.,1.,0.,3.,1,.14);row(CLUMP,6,6.6,12.,.8,0.,7.,1,.14);
    }else if(AR==8){
        ro=vec3(-5.4,1.05,5.6);VP.y=-.06;hide=1.;near_=vec3(73.5,34.,1.02);far_=vec3(90.,33.,.94);
        REACH=8.;row(CLUMP,5,6.4,8.,.55,1.,3.,1,.14);row(CLUMP,4,-12.,-4.5,.9,1.,4.,1,.14);
    }else if(AR==9){
        SHADE=1.;row(CLUMP,7,5.2,6.2,.75,0.,5.,2,.1);
    }else if(AR==10){
        flip=true;SUN=-1.;hide=1.;K=BOTH;
        row(STEAM,1,10.,11.,3.4,1.,2.,3,0.);row(STEAM,2,-14.,-6.,4.6,1.,5.,4,0.);
    }else if(AR==11){
        hide=1.;row(BAR,4,8.,12.,3.,1.,1.,1,.44);row(BAR,5,-12.,-4.,2.,1.,5.,1,.42);
    }else if(AR==12){
        ro.y=2.4;VP.y=.155;SHADE=1.;
    }else if(AR==13){
        HOLEW=1.;hide=1.;
        REACH=8.;row(CLUMP,7,6.5,8.4,.7,1.,4.,1,.1);row(STONE,5,-9.,-3.5,.7,1.,9.,2,0.);
    }else if(AR==14){
        flip=true;ROL=.08;SUN=-1.;ro.y=1.25;VP.y=.0;hide=1.;near_.y=31.2;far_.y=30.8;
        row(BOLE,3,-15.,-6.,.8,1.,6.,3,0.);
    }else if(AR==15){
        GALE=3.;SHADE=1.;
        REACH=14.;row(WRECK,1,7.2,7.2,.84,0.,1.,1,0.);row(CLUMP,5,7.,11.,.9,0.,3.,1,-.30);row(BAR,4,7.,12.,1.7,0.,4.,1,.14);row(BAR,4,-12.,-4.,1.8,0.,6.,1,.14);
    }else if(AR==16){
        SHADE=1.;ro=vec3(-5.6,1.9,5.6);VP.y=.04;hide=1.;near_=vec3(73.5,32.4,1.02);far_=vec3(90.,31.2,.94);
    }else if(AR==17){
        flip=true;SHADE=1.;SUN=-1.;KID=0.;
    }
    if(flip)uv.x=-uv.x;
    vec3 rest=ro;
    ro+=vec3(0.,.05*sin(TAU*UQ+1.),.16*sin(TAU*UQ));             // the operator breathes
    C=rig(ro,VP,foc,ROL);RO=ro;RD=ray(C,uv);UV=uv;HY=VP.y+(uv.x-VP.x)*tan(ROL);
    G=vec2(64.,24.)-UV/PIX;
    sky();ground();
    if(AR==0&&G.x<60.)railing(-6.4,1.,8.,1.45);
    if(AR==16&&G.x<60.)basalt(-3.6);
    if(AR==2)spring(G);
    if(AR==10)spouts(G);
    if(AR==14)firs(G);
    if(AR==17&&G.x<70.){railing(-5.,1.,4.,1.05);orchard();}
    if(AR==2||AR==12||AR==17)company();
    if(AR!=2&&AR!=12&&AR!=17){
        Cam still=C;still.ro=rest;DRIFT=64.*(toScreen(still,vec3(0)).x-toScreen(C,vec3(0)).x);
        if(INK>1.5)ford();
        team(hide,near_,far_,hide>.5?1.3:0.);
        if(AR==13){                                             // Jonah has gone ahead with the lantern
            vec2 o=floor(vec2(105.5+DRIFT*.5,32.));vec2 q=vec2(G.x-o.x,o.y-G.y),v=jonah(q/15.5,U*13.,1.);
            if(v.y<.5&&jonah((q+vec2(1.2,0.))/15.5,U*13.,1.).y+jonah((q-vec2(1.2,0.))/15.5,U*13.,1.).y+jonah((q-vec2(0.,1.2))/15.5,U*13.,1.).y>.5&&q.y>1.)v=vec2(0.,1.);
            // Cap, glass and base hang from the bail, with the dark kept off them all round.
            float s=round(.8*sin(TAU*U*13.));vec2 k=floor(q)-vec2(6.,0.);if(k.y<7.)k.x-=s;float hx=abs(k.x);
            if(k.y>2.&&k.y<8.&&hx<4.&&v.x<.5)v=vec2(0.,1.);
            if(k.y==7.&&hx==1.||(k.y==6.||k.y==3.)&&hx<3.||k.y<6.&&k.y>3.&&hx<2.||sdLimb(q,vec2(1.,9.8),vec2(6.5,8.6),.75,.6)<0.)v=vec2(1.,1.);
            ink(v,8.3);
        }
    }
    plant();
    wagonAndTeam(RO,RD,2.);
    if(AR==2&&G.x>28.&&G.x<34.&&G.y>27.&&G.y<32.3)INK=0.;       // the sliver of road behind the wheel
    if(INK<-.5)INK=0.;
}
#include "head.glsl"
