// The journal, first half. Nine engravings above the camp talk, landmarks 0 to 8.
// Each is one moment from tools/tales.py. Plates 0 and 7 are played close to the
// lens and lit by a single lamp, modelled in the round: heads from faces.glsl, hands
// and clothes built here. There one unit is TEN CENTIMETRES, y up, z into the picture,
// and set() says how many units one pixel covers. Plates 2, 4 and 8 are wide views,
// cut straight on the picture plane with the graver. Plates 1, 3, 5 and 6 and the
// wagon in 8 are drawn with the burin, in pixels.
//@ loop letters-east frames=9 size=128,32 loop=0 fps=1 sharp=.7 hold=0 crumb=5 key=-.7,.7
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "faces.glsl"
#include "people.glsl"
#ifdef ONLY
#define PLATE(n) (ONLY==n)
#else
#define PLATE(n) (FRAME==n)
#endif

// ---- camera and lamp ---------------------------------------------------
const int FLESH=80,WOOL=81,LINEN=82,SOOT=83,CHALK=84,IRON=85,TIMBER=86,WATER=87,STONE=88;
Cam CAM;vec3 RD;float U1;
// Long lens on `mid` looking along f, u units to a pixel, `far` units away.
void set(vec3 mid,vec3 f,float u,float far){U1=u;f=normalize(f);CAM=lens(mid-f*far,mid,far*PIX/u);}
vec3 LAMP=vec3(0);          // where the flame is, or the direction of the sun
bool SUN=false;             // true: LAMP is a direction
float REACH=1e3;            // a small flame lights nothing further off than this
float DARKHAIR=1.;           // light taken by hair
float CREASE=.13,GRIP=.13,WICK=.3,AMB=.02;   // how far folds are inked (on hands GRIP), how close to the flame shadows start
float thrown(vec3 p,vec3 n,vec3 l,float far){
    int m=M;vec3 q=Q;float r=1.,t=.04;p+=n*.025;
    for(int i=0;i<100;i++){float d=map(p+l*t);r=min(r,14.*d/t);if(r<.004||t>far)break;t+=clamp(d,.014,.7);}
    M=m;Q=q;return step(.5,r);
}
float marks(vec2 q,float px,float w,float a){return strokes(q,px,w,a);}
float paintEast(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    if(M==FHAIR&&Q.x<-5.)sh*=DARKHAIR;
    if(M>=20&&M<=29)return paintFace(n,rd,l,sh,px,amb);
    if(M==SOOT)return 0.;if(M==CHALK)return 1.;
    if(M==WATER)return .9*pow(sat(dot(reflect(rd,n),l)),14.)*sh;
    float k=sat(dot(n,l)*1.05+.10),b;
    if(M==FLESH)return fcInk(amb+k*sh,marks(vec2(Q.y+Q.z,Q.x*1.3),px,1.2,4.),1.7,.18);
    if(M==LINEN)return fcInk(amb+1.25*k*sh,marks(vec2(Q.y,Q.x),px,2.5,5.),1.6,.4);
    if(M==WOOL)return fcInk(amb*.3+.70*k*sh,marks(vec2(Q.y,Q.x),px,2.8,5.),1.6,.5);
    if(M==IRON)return sat(1.15*pow(sat(dot(reflect(rd,n),l)),4.)+.45*k)*sh;
    if(M==TIMBER)return fcInk(.92*k*sh,marks(vec2(Q.y,Q.x),px,1.6,7.),1.6,.5);
    if(M==STONE)return fcInk(.46*k*sh,marks(Q.xy,px,3.,3.),1.8,.3);
    return k*sh;
}
// Light whatever the last map() found at p.
float lit(vec3 p,vec3 rd,float t,float amb){
    vec3 n=normal(p,.0045),l=SUN?normalize(LAMP):LAMP-p;float far=SUN?7.:length(l)-WICK;
    if(!SUN)l/=far+WICK;
#ifdef CLAY
    {float o=occlusion(p,n,.3),k=sat(dot(n,l))*(.25+.75*thrown(p,n,l,far));return M==SOOT||M==FINK?.02:M==FEYE?.9:.12*o+.15*o*(.5+.5*n.y)+.7*k;}
#endif
    float sh=thrown(p,n,l,far)*faceCrease(p,n,M==FLESH?GRIP:CREASE)*step(far,REACH);
    return paintEast(n,rd,l,sh,footprint(t),amb);
}

// ---- hands -------------------------------------------------------------
// A hand has a wrist at `at`, points along fwd, and shows its back to `back`.
// Inside it x runs to the fingers, y to the thumb side, z out of the back.
struct Hand{vec3 at;mat3 R;float s;vec3 k[4],a[4],b[4],c[4];vec3 t1,t2,t3;float bone;};
vec3 hdBase(int i){return i==0?vec3(.98,.35,.02):i==1?vec3(1.04,.12,.07):i==2?vec3(.98,-.12,.05):vec3(.87,-.34,-.03);}
vec3 hdLen(int i){return i==0?vec3(.50,.31,.24):i==1?vec3(.55,.36,.25):i==2?vec3(.51,.33,.25):vec3(.40,.24,.21);}
// side 1 is a right hand, -1 a left. bend[i] is the knuckle, middle and tip joint
// of each finger in radians, fan spreads them, t1 t2 t3 the joints of the thumb.
Hand hand(vec3 at,vec3 fwd,vec3 back,float s,float side,mat4x3 bend,float fan,vec3 t1,vec3 t2,vec3 t3){
    Hand h;h.at=at;h.s=s;h.bone=0.;fwd=normalize(fwd);back=normalize(back-fwd*dot(back,fwd));
    h.R=mat3(fwd,side*cross(fwd,back),back);
    for(int i=0;i<4;i++){
        float o=(1.5-float(i))*.12*fan+.02*(1.5-float(i));vec3 L=hdLen(i),e=bend[i],p=hdBase(i);
        h.k[i]=p;float g=e.x;
        p+=L.x*vec3(cos(g)*cos(o),cos(g)*sin(o),-sin(g));h.a[i]=p;g+=e.y;
        p+=L.y*vec3(cos(g)*cos(o),cos(g)*sin(o),-sin(g));h.b[i]=p;g+=e.z;
        p+=L.z*vec3(cos(g)*cos(o),cos(g)*sin(o),-sin(g));h.c[i]=p;
    }
    h.t1=t1;h.t2=t2;h.t3=t3;return h;
}
vec3 onHand(Hand h,vec3 q){return h.at+h.R*(q*h.s);}      // a place on the hand, in the world
float hdDist(vec3 p,Hand h,out vec3 q){
    q=(p-h.at)*h.R/h.s;
    float far=length(q-vec3(.85,.05,-.2))-1.6;if(far>.35)return far*h.s;
    float d=1e3;
    for(int i=0;i<4;i++){                                 // the bones of the palm
        vec3 w=vec3(.0,.17-.11*float(i),.0);
        d=smin(d,sdLimb(q,w,h.k[i]-vec3(.04,0,.035),.18,i==3?.15:.165),.12);
    }
    d=smin(d,sdLimb(q,vec3(.06,.14,-.06),h.t1,.20,.175),.18);                       // ball of the thumb
    d=smin(d,sdLimb(q,h.t1*.9,vec3(.80,.33,-.03),.12,.10),.18);                     // web to the first finger
    d=smin(d,sdEll(q-vec3(.38,-.28,-.10),vec3(.38,.17,.16)),.14);                   // heel
    d=smax(d,-sdEll(q-vec3(.62,-.02,-.35),vec3(.36,.24,.19)),.10);                  // the hollow
    for(int i=0;i<4;i++)d=smin(d,sdEll(q-h.k[i]-vec3(-.02,0,.05),vec3(.16,.115,.12)),.07);   // knuckles
    float f=1e3;
    for(int i=0;i<4;i++){
        float r=i==3?.130:i==1?.156:.150;
        float g=sdLimb(q,h.k[i],h.a[i],r*1.08,r*.98);
        g=smin(g,sdLimb(q,h.a[i],h.b[i],r*1.01,r*.90),.05);
        g=smin(g,sdLimb(q,h.b[i],h.c[i],r*.92,r*.74),.05);
        f=min(f,g);
    }
    d=smin(d,f,.05);
    float t=sdLimb(q,h.t1,h.t2,.170,.155);
    t=smin(t,sdLimb(q,h.t2,h.t3,.160,.115),.06);
    return smin(d,t,.07)*h.s*.9;
}
void drawHand(vec3 p,Hand h){vec3 q;float d=hdDist(p,h,q);if(d<D){D=d;M=FLESH;Q=q;}}
void wrist(vec3 p,Hand h,vec3 elbow,float r){
    vec3 y=h.R[1]*.10*h.s,a=onHand(h,vec3(.12,0,-.01));
    float d=smin(sdLimb(p,a+y,elbow+y,.20*h.s,r),sdLimb(p,a-y,elbow-y,.20*h.s,r),.1);
    meld(d,FLESH,p,.16);
}
// A sleeve from the cuff a to the elbow b. Folds run round and across it.
float sq(float x){return x*x;}
float fold(vec2 q){return smoothstep(.62,1.,1.-abs(2.*noise(q)-1.));}
void sleeve(vec3 p,vec3 a,vec3 b,float ra,float rb,int m,float seed){
    vec3 u=normalize(b-a),v=normalize(cross(u,vec3(.13,.2,1.))),w=cross(u,v),e=p-a;float L=length(b-a);
    vec3 q=vec3(dot(e,u),dot(e,v),dot(e,w));float x=sat(q.x/L),r=length(q.yz),g=atan(q.z,q.y);
    if(r>max(ra,rb)+.5||q.x<-.5){put(max(r-max(ra,rb)-.2,-q.x-.2),m,q);return;}
    float R=mix(ra,rb,sqrt(x));
    float d=r-R+.10*R*sin(g*2.+q.x*3.4+seed)+.11*R*fold(vec2(q.x*2.1/R*.55+.5*sin(g+seed),g*.55+seed));
    float cuff=abs(d)-.035;d=mix(cuff,d,step(.10,q.x));
    put(max(d,-q.x-.04*sin(g*3.+seed))*.7,m,q);
}
#ifndef BENCH
// ---- 0 Independence. The clock key ---------------------------------------
Hand H0;Face F0;
const mat4x3 PINCH=mat4x3(.95,1.15,.55, 1.15,1.35,.7, 1.3,1.5,.8, 1.4,1.55,.8);
void scene0(vec3 p){
    ada(faceTurn(p-vec3(1.72,.20,0),1.0),F0);
    drawHand(p,H0);wrist(p,H0,vec3(1.3,-3.2,-1.6),.34);
    sleeve(p,vec3(.30,-1.05,-1.65),vec3(1.6,-3.0,-1.7),.40,.6,WOOL,3.);
    // the key, by its bow
    vec3 k=(p-onHand(H0,vec3(1.62,.46,-.42)))*H0.R/1.1;k.xy=rot(.02)*k.xy;
    float d=length(vec2(length(k.xy*vec2(1.,.80))-.21,k.z))-.070;
    d=min(d,sdLimb(k,vec3(.24,0,0),vec3(1.34,0,0),.072,.066));
    d=min(d,length((k-vec3(.36,0,0))*vec3(1.8,1.,1.))-.125);
    d=min(d,sdBox(k-vec3(1.12,-.22,0),vec3(.17,.19,.04))-.015);
    d=max(d,-sdBox(k-vec3(1.12,-.33,0),vec3(.045,.12,.2)));
    put(d*1.05,CHALK,p);
}
void pose0(){
    F0.pitch=-.22;F0.gaze=vec2(-.1,-.42);F0.lid=.12;F0.brow=.8;F0.mouth=-.2;
    set(vec3(0,0,0),vec3(0,0,1),.050,30.);
    H0=hand(vec3(.05,-.55,-1.5),vec3(-1.,.16,-.1),vec3(-.1,.05,-1.),1.12,-1.,PINCH,.4,
        vec3(.50,.44,-.16),vec3(.92,.58,-.34),vec3(1.32,.56,-.46));
    LAMP=vec3(-3.0,1.3,-6.2);CLOTHGLOW=1.8;DARKHAIR=.3;CREASE=.08;
}

// ---- the burin -----------------------------------------------------------
// Faces and figures drawn straight on the block with flowing curves. Everything is
// in pixels from the top left corner, y down. shape() is a closed contour through
// the points (name one twice for a corner), stroke() an open cut that swells from
// w0 through w to w1.
float INKED;                                               // what has been cut so far, 1 is paper
vec2 spline(vec2 a,vec2 b,vec2 c,vec2 d,float t){return b+.5*t*(c-a+t*(2.*a-5.*b+4.*c-d+t*(3.*(b-c)+d-a)));}
#define BURIN(N) \
float shape(vec2 v,vec2 P[N]){\
    float d=1e6,s=1.;vec2 a=P[0];\
    for(int i=0;i<N*6;i++){\
        int k=i/6;vec2 b=spline(P[(k+N-1)%N],P[k],P[(k+1)%N],P[(k+2)%N],float(i%6+1)/6.),e=b-a,w=v-a;\
        d=min(d,len2(w-e*sat(dot(w,e)/max(dot(e,e),1e-6))));\
        if((a.y>v.y)!=(b.y>v.y)&&v.x<a.x+e.x*(v.y-a.y)/e.y)s=-s;\
        a=b;\
    }\
    return s*sqrt(d);\
}\
float stroke(vec2 v,vec2 P[N],float w0,float w,float w1){\
    float d=1e6;vec2 a=P[0];const int n=(N-1)*6;\
    for(int i=0;i<n;i++){\
        int k=i/6;vec2 b=spline(P[max(k-1,0)],P[k],P[k+1],P[min(k+2,N-1)],float(i%6+1)/6.),e=b-a,q=v-a;\
        float h=sat(dot(q,e)/max(dot(e,e),1e-6)),u=(float(i)+h)/float(n);\
        d=min(d,length(q-e*h)-.5*mix(mix(w0,w,sat(u*2.)),w1,sat(u*2.-1.)));\
        a=b;\
    }\
    return d;\
}
BURIN(2) BURIN(3) BURIN(4) BURIN(5) BURIN(6) BURIN(7) BURIN(8) BURIN(9) BURIN(10) BURIN(11) BURIN(12)
BURIN(13) BURIN(14) BURIN(15) BURIN(16) BURIN(17) BURIN(18) BURIN(19) BURIN(20) BURIN(21) BURIN(22) BURIN(23) BURIN(24)
void lay(float d,float tone){if(d<0.)INKED=tone;}
void lay(float d,float tone,float key){if(d<key)INKED=1.-tone;if(d<0.)INKED=tone;}
float ring(vec2 v,vec2 c,vec2 r,float w){vec2 q=v-c;float k=length(q/r);return abs(k*(k-1.)/max(length(q/(r*r)),1e-4))-w*.5;}
float egg(vec2 v,vec2 c,vec2 r,float a){vec2 q=rot(a)*(v-c);float k=length(q/r);return k*(k-1.)/max(length(q/(r*r)),1e-4);}
// A girl of seven, three-quarter face to the right. q from between her eyes, look moves
// them, joy is the corner of her mouth.
void girl(vec2 q,vec2 look,float joy){
    // hair: ink, with the light combed through it
    lay(shape(q,vec2[](vec2(-15.,3.),vec2(-15.,-6.),vec2(-10.,-13.),vec2(-1.,-16.5),vec2(8.,-15.),vec2(13.,-8.),vec2(13.,-1.),vec2(9.,6.),vec2(-9.,8.))),0.);
    lay(stroke(q,vec2[](vec2(1.,-16.),vec2(-6.,-13.4),vec2(-11.6,-7.),vec2(-13.6,1.)),.6,2.3,.6),1.);
    lay(stroke(q,vec2[](vec2(-6.,-17.),vec2(-12.,-12.),vec2(-16.,-4.)),.6,2.,.4),1.);
    lay(stroke(q,vec2[](vec2(4.,-15.6),vec2(9.6,-11.6),vec2(12.6,-5.)),.4,1.8,.4),1.);
    // face
    lay(shape(q,vec2[](vec2(-9.6,-6.),vec2(-5.,-9.6),vec2(2.2,-12.6),vec2(2.2,-12.6),vec2(6.4,-9.6),vec2(9.6,-5.4),vec2(10.4,-1.),vec2(12.2,4.),vec2(11.4,9.),vec2(7.6,12.6),vec2(2.4,14.4),vec2(-3.6,13.8),vec2(-9.8,10.4),vec2(-13.,5.),vec2(-11.6,-1.4))),1.);
    // eyes
    lay(stroke(q,vec2[](vec2(-9.2,1.),vec2(-5.2,-2.8),vec2(-.8,.4)),.9,2.,1.),0.);
    lay(stroke(q,vec2[](vec2(3.6,.2),vec2(7.,-2.6),vec2(10.,.8)),1.,1.9,.8),0.);
    vec2 a=q-vec2(-5.,1.3)-look,b=q-vec2(6.8,1.3)-look*.8;
    lay(length(a*vec2(1.,.88))-2.7,0.);lay(length(b*vec2(1.1,.88))-2.6,0.);
    a-=vec2(.9,-.9);b-=vec2(.8,-.9);
    if(max(abs(a.x),abs(a.y))<.8||max(abs(b.x),abs(b.y))<.8){INKED=1.;SPECK=1.;}
    // brows, the tip of a nose, a mouth
    lay(stroke(q,vec2[](vec2(-8.8,-4.6),vec2(-5.2,-6.4),vec2(-1.8,-5.6)),.6,1.3,.8),0.);
    lay(stroke(q,vec2[](vec2(4.4,-5.6),vec2(7.,-6.2),vec2(9.2,-4.4)),.8,1.2,.6),0.);
    float m=stroke(q,vec2[](vec2(2.,6.4),vec2(3.4,7.),vec2(4.8,6.2)),1.1,1.4,1.1);
    m=min(m,stroke(q,vec2[](vec2(-.4,10.6-joy),vec2(2.8,11.),vec2(5.8,10.4-joy)),.9,1.4,.9));
    if(m<0.){INKED=0.;SPECK=1.;}
    lay(shape(q,vec2[](vec2(-14.,-2.),vec2(-10.6,1.),vec2(-9.4,5.),vec2(-7.4,9.),vec2(-2.6,12.4),vec2(3.,13.6),vec2(3.,16.),vec2(-8.,16.),vec2(-14.,9.))),0.);
}
// A plait, strand over strand, from a down to b.
void plait(vec2 q,vec2 a,vec2 b,float w){
    vec2 d=b-a;float L=length(d);d/=L;q-=a;vec2 u=vec2(dot(q,vec2(-d.y,d.x)),dot(q,d));
    for(int i=0;i<6;i++){
        float y=float(i)*3.6+1.5,s=i%2==0?1.:-1.,r=w*(1.-.05*float(i));if(y>L)break;
        lay(egg(u,vec2(s*r*.25,y),vec2(r,2.4),-s*.6),1.,.9);
    }
}

// ---- 1 Kansas River. The night mail --------------------------------------
// She has just let go of it. The boat is whole and on its own: bark, a mast, a
// candle to see by, and her letter for a sail.
void draw1(vec2 v){
    INKED=0.;
    girl(rot(.06)*(v-vec2(35.,14.6)),vec2(1.7,.5),.3);
    plait(v,vec2(20.6,17.),vec2(17.,34.),2.8);
    // the hand that pushed it off, thumb up, fingers still out
    lay(shape(v,vec2[](vec2(49.,35.),vec2(53.,29.),vec2(58.,23.6),vec2(62.,21.),vec2(67.,20.4),vec2(69.,23.),vec2(68.,27.),vec2(65.,29.),vec2(61.,31.),vec2(59.,35.))),1.);
    lay(stroke(v,vec2[](vec2(58.6,24.),vec2(62.,18.6),vec2(66.4,15.4)),4.,3.2,2.4),1.);
    lay(stroke(v,vec2[](vec2(64.,22.4),vec2(71.,19.8),vec2(78.,18.)),3.6,3.2,2.4),1.,.6);
    lay(stroke(v,vec2[](vec2(65.,25.),vec2(72.,22.9),vec2(79.4,21.8)),3.6,3.2,2.4),1.,.8);
    lay(stroke(v,vec2[](vec2(65.,27.6),vec2(71.,26.2),vec2(77.4,25.6)),3.4,3.,2.2),1.,.8);
    lay(shape(v,vec2[](vec2(58.,24.),vec2(63.,22.4),vec2(67.,22.),vec2(67.6,25.),vec2(66.,28.),vec2(60.,30.))),1.);
    // the hull, both ends turned up
    lay(shape(v,vec2[](vec2(82.,12.6),vec2(82.,12.6),vec2(86.,18.4),vec2(92.,20.6),vec2(99.,21.),vec2(106.,20.4),vec2(113.,18.4),vec2(120.,10.6),vec2(120.,10.6),vec2(118.6,18.),vec2(112.,24.),vec2(104.,26.),vec2(95.,26.),vec2(88.,24.),vec2(83.,19.4))),1.);
    lay(stroke(v,vec2[](vec2(90.,22.5),vec2(95.,23.5),vec2(101.,23.5)),.4,1.5,.4),0.);
    // mast, and the letter hung on it
    lay(sdBox(v-vec2(99.,11.),vec2(1.,10.)),1.);
    lay(shape(v,vec2[](vec2(90.,4.),vec2(90.,4.),vec2(98.6,3.2),vec2(106.4,4.),vec2(106.4,4.),vec2(107.6,10.),vec2(106.4,17.),vec2(106.4,17.),vec2(98.,16.2),vec2(89.6,17.4),vec2(89.6,17.4),vec2(91.4,10.))),1.);
    lay(sdBox(v-vec2(99.,6.5),vec2(6.,.5)),0.);lay(sdBox(v-vec2(99.,9.5),vec2(6.,.5)),0.);lay(sdBox(v-vec2(97.,12.5),vec2(4.,.5)),0.);
    // the candle end
    lay(sdBox(v-vec2(112.5,16.5),vec2(1.5,2.5)),1.);
    lay(shape(v,vec2[](vec2(112.7,3.4),vec2(112.7,3.4),vec2(114.4,7.8),vec2(114.9,10.4),vec2(112.5,12.3),vec2(110.1,10.4),vec2(110.8,8.))),1.);
    // level light on the water
    lay(stroke(v,vec2[](vec2(87.,28.4),vec2(99.,28.2),vec2(112.,28.4)),.4,1.5,.4),1.);
    lay(stroke(v,vec2[](vec2(108.,30.4),vec2(117.,30.),vec2(126.,30.4)),.4,1.5,.4),1.);
    lay(stroke(v,vec2[](vec2(76.,30.4),vec2(84.,30.2),vec2(92.,30.4)),.4,1.5,.4),1.);
    INK=INKED;
}

// ---- the graver ---------------------------------------------------------
// Plates 2, 4, 6 and 8 are wide views, cut on the picture plane from the back of
// the scene forward. One unit is a pixel, the middle of the strip is the origin.
float PAPER;                                               // what has been cut so far
void cut(float d,float tone,float key){if(d<key)PAPER=1.-tone;if(d<0.)PAPER=tone;}   // a shape and the line round it
void cut(float d,float tone){if(d<0.)PAPER=tone;}
float curve(vec2 q,vec2 a,vec2 b,vec2 c,float ra,float rc){return sdBez(vec3(q,0),vec3(a,0),vec3(b,0),vec3(c,0),ra,rc);}
float oval(vec2 q,vec2 at,vec2 r,float turn){return sdEll(vec3(rot(turn)*(q-at),0),vec3(r,1.));}
// One cut of the graver from a to b, fine at both ends, `sag` pixels of belly.
float blade(vec2 q,vec2 a,vec2 b,float w,float sag){
    vec2 d=b-a;float u=sat(dot(q-a,d)/dot(d,d));return length(q-a-d*u+vec2(0,sag*4.*u*(1.-u)))-w*4.*u*(1.-u);
}
// A covered wagon seen from the side, facing left, wheels on y=0, 23 pixels
// long.
void schooner(vec2 q,float s){
    q/=s;float r=q.y-6.6-.014*q.x*q.x,y=q.y-6.5;
    float bed=max(abs(r)-1.2,abs(q.x+.3)-9.8);
    float side=max(-q.x-8.8-.30*y,q.x-8.8-.10*y),top=y-9.4-.016*q.x*q.x+.10*q.x-.35*cos(q.x*1.27);
    float hood=max(smax(side,top,3.2),-y);
    cut(hood*s,0.);
    cut(bed*s,0.);
    vec2 a=q-vec2(-6.3,2.7),b=q-vec2(5.6,3.3);
    float w=min(max(abs(length(a)-2.5)-.55,length(a)-3.),max(abs(length(b)-3.)-.55,length(b)-3.6));
    cut(w*s,0.);
}
void hub(vec2 q,vec2 at,float w){if(sdBox(q-at,vec2(w))<0.){PAPER=0.;SPECK=1.;}}

// ---- 2 Big Blue River. Minuet in mud -------------------------------------
// An upright going down by the bass end, and the owner in his good hat, playing.
void pianist(vec2 q){                                      // q from the middle of the crate's lid, he faces right
    // the crate, one corner under
    vec2 c=rot(.04)*(q+vec2(0,4.6));
    cut(sdBox(c,vec2(6.,4.4)),1.,1.2);
    // coat tails, seat, knees
    cut(curve(q,vec2(-2.4,2.2),vec2(-6.6,1.6),vec2(-7.4,-6.4),2.4,1.1),0.);
    cut(sdLimb(q,vec2(-2.,2.),vec2(6.4,2.6),2.5,2.1),0.);
    cut(sdLimb(q,vec2(6.6,2.6),vec2(7.4,-6.),2.,1.4),0.);
    // back, head, top hat
    cut(sdLimb(q,vec2(-2.2,2.6),vec2(-.8,10.),2.7,2.9),0.);
    cut(sdLimb(q,vec2(-.4,11.),vec2(.2,14.),1.3,1.2),0.);
    cut(min(length(q-vec2(.7,16.))-2.6,sdLimb(q,vec2(2.6,16.6),vec2(4.2,15.6),.9,.6)),0.);
    vec2 h=rot(-.16)*(q-vec2(.2,18.4));
    cut(min(sdBox(h,vec2(4.4,.6)),sdBox(h-vec2(0,2.5),vec2(2.7+.12*(h.y-1.),2.3))),0.);
    // arms out to the keys
    cut(min(sdLimb(q,vec2(.2,9.6),vec2(5.,5.),1.8,1.6),sdLimb(q,vec2(5.,5.),vec2(13.,4.4),1.6,1.2)),0.,1.);
}
void piano(vec2 q){                                        // q from the near bottom corner of its front, 34 wide, 27 high
    float front=sdBox(q-vec2(17.,13.),vec2(17.,13.)),side=max(max(34.-q.x,q.x-41.),max(-q.y,q.y-26.-.28*(q.x-34.)));
    cut(front,0.);cut(side,0.);
    cut(max(abs(q.x-34.4)-.5,abs(q.y-12.5)-12.),1.);
    cut(sdBox(q-vec2(18.,26.6),vec2(19.4,1.1)),0.);
    // the music
    cut(max(abs(q.x-19.)-5.6,abs(q.y-19.6-.02*sq(q.x-19.))-3.6),1.);
    cut(max(abs(q.x-19.)-4.2,min(abs(q.y-21.),abs(q.y-18.4))-.55),0.);
    // the keys, twos and threes
    float keys=sdBox(q-vec2(17.,11.),vec2(17.6,2.9));
    cut(keys,1.,1.);
    float o=mod(q.x+.6,15.6),b=min(min(abs(o-2.2),abs(o-4.4)),min(min(abs(o-8.8),abs(o-11.)),abs(o-13.2)));
    if(b<.62&&q.y>10.6&&keys<0.)PAPER=0.;
    if(keys<0.)SPECK=1.;
}
void draw2(vec2 q){
    float x=q.x,y=q.y;PAPER=1.;
    // far bank with its willows, and the river
    float bank=-2.6+.9*noise(x*.15)+3.8*max(0.,1.-sq((x+58.)/10.))+2.2*max(0.,1.-sq((x+46.)/7.));
    if(y<bank&&y>-3.8-.6*noise(x*.1))PAPER=0.;
    // the wagon that brought it
    schooner(rot(-.05)*(q-vec2(47.,-10.6)),1.25);
    // the piano, going down on the left
    vec2 o=rot(.13)*(q-vec2(-10.5,-18.5))/.9;
    piano(o);
    pianist((q-vec2(-21.,-5.4))/.86);
    if(abs(x+21.5)<5.&&(y>-8.&&y<-7.||y>-6.&&y<-5.))PAPER=0.;                  // the gaps between the slats of his crate
    // mud, thick as porridge, heaped up over whatever it is swallowing
    float mud=-9.4+.9*sin(x*.23+1.)+.6*sin(x*.61)+3.6*exp(-sq((x+9.5)/4.))+1.6*exp(-sq((x+1.)/3.))+1.8*exp(-sq((x-26.)/4.))-1.2*smoothstep(34.,42.,x);
    if(y<mud){
        PAPER=0.;
        // wet light on it, and the ruts the wagon came by
        cut(blade(q,vec2(0.,-11.7),vec2(15.,-11.5),1.1,-.5),1.);
        cut(blade(q,vec2(-46.,-12.),vec2(-27.,-11.4),1.1,-.8),1.);
        cut(blade(q,vec2(-20.,-13.8),vec2(-7.,-13.6),1.,-.5),1.);
        cut(blade(q,vec2(38.,-10.6),vec2(12.,-17.),1.4,-1.8),1.);
        cut(blade(q,vec2(54.,-11.4),vec2(38.,-18.),1.7,-1.4),1.);
    }
    hub(q,vec2(39.,-7.),1.);hub(q,vec2(54.,-7.),1.);
    INK=PAPER;
}

// ---- 3 Fort Kearny. The dead letters -------------------------------------
void draw3(vec2 v){
    INKED=0.;
    // fingers behind the letter
    lay(shape(v,vec2[](vec2(54,15),vec2(59.5,12.6),vec2(63.8,14.2),vec2(63.2,17.6),vec2(66.6,19),vec2(66.6,22),vec2(69.5,24),vec2(73,28),vec2(75,33),vec2(56,33))),1.);
    lay(stroke(v,vec2[](vec2(57,18.6),vec2(63.8,17.8)),1.1,1.1,.5),0.);
    lay(stroke(v,vec2[](vec2(57,23.4),vec2(67.,22.6)),1.1,1.1,.5),0.);
    // the letter
    vec2 e=rot(-.07)*(v-vec2(32.,14.6));
    lay(sdBox(e,vec2(25.,11.5)),1.,1.2);
    lay(stroke(e,vec2[](vec2(-25.,-10.5),vec2(-1.,2.5),vec2(25.,-10.5)),1.6,1.6,1.6),0.);
    lay(length(e-vec2(-1.,2.6))-3.2,0.);
    // thumb
    lay(shape(v,vec2[](vec2(45.,20.5),vec2(47.5,18.6),vec2(52.,19.6),vec2(58.,23.),vec2(64.,26.),vec2(68.,34.),vec2(56.,34.),vec2(53.,27.5),vec2(47.5,24.))),1.,1.2);
    lay(stroke(v,vec2[](vec2(46.8,21.6),vec2(49.2,21.),vec2(50.4,22.6)),.6,1.,.6),0.);
    // his head, bowed
    vec2 f=rot(-.10)*(v-vec2(93.,16.))+vec2(90.,15.);
    // ear and whiskers, out in the light again behind the hollow of his cheek
    lay(shape(f,vec2[](vec2(105.4,6.5),vec2(108.,4.6),vec2(111.4,6.),vec2(111.8,10.),vec2(109.2,14.),vec2(106.8,13.6))),1.);
    lay(stroke(f,vec2[](vec2(107.4,8.2),vec2(109.6,7.6),vec2(109.4,10.2),vec2(108.,11.6)),.6,1.2,.6),0.);
    lay(shape(f,vec2[](vec2(105.5,15.),vec2(109.,14.6),vec2(112.6,17.),vec2(112.6,17.),vec2(111.6,20.),vec2(114.5,23.),vec2(114.5,23.),vec2(112.,25.),vec2(113.,29.),vec2(113.,29.),vec2(108.,32.),vec2(104.,38.),vec2(92,36),vec2(97,29.5),vec2(102.4,24.5),vec2(105.,20))),1.);
    lay(stroke(f,vec2[](vec2(108.4,17.),vec2(107.6,22.),vec2(104.,27.)),.3,1.4,.3),0.);
    lay(stroke(f,vec2[](vec2(110.6,23.),vec2(107.,27.),vec2(103.,31.)),.3,1.4,.3),0.);
    // the lit plane
    lay(shape(f,vec2[](vec2(83,-5),vec2(79.5,1),vec2(78,7.5),vec2(79.,11),vec2(76.6,15.5),vec2(76,19),vec2(77.6,23),vec2(77.,27.),vec2(81,33),vec2(90,34),vec2(96,31),vec2(97.,26),vec2(99.5,21),vec2(103.,16),vec2(103.6,11.5),vec2(101.4,7),vec2(104,1),vec2(103,-5))),1.);
    // spectacles
    lay(ring(f,vec2(82.2,12.4),vec2(4.,4.6),1.1),0.);
    lay(ring(f,vec2(95.,12.6),vec2(5.8,5.1),1.1),0.);
    lay(stroke(f,vec2[](vec2(86.1,11.4),vec2(87.5,10.3),vec2(89.3,11.4)),1.1,1.1,1.1),0.);
    lay(stroke(f,vec2[](vec2(100.6,11.6),vec2(105.,10.6)),1.1,1.1,1.1),0.);
    // lowered eyes
    lay(stroke(f,vec2[](vec2(79.8,13.),vec2(82.,12.),vec2(84.4,13.4)),.8,1.5,.8),0.);
    lay(length(f-vec2(81.4,13.6))-1.35,0.);
    lay(stroke(f,vec2[](vec2(91.,13.3),vec2(94.6,11.7),vec2(98.6,13.6)),.8,1.7,.8),0.);
    lay(length(f-vec2(93.6,13.6))-1.6,0.);
    // brows
    lay(stroke(f,vec2[](vec2(79.6,6.),vec2(82.4,4.6),vec2(86.,3.4)),.6,1.4,1.2),0.);
    lay(stroke(f,vec2[](vec2(89.8,3.4),vec2(95.,3.8),vec2(100.6,6.4)),1.2,1.7,.6),0.);
    // nose
    lay(shape(f,vec2[](vec2(88.,13.5),vec2(89.4,17.),vec2(91.2,20.3),vec2(89.,22.),vec2(85.4,22.2),vec2(83.6,21.2),vec2(87.,20.6),vec2(88.4,19.),vec2(87.8,16.5))),0.);
    // moustache
    lay(stroke(f,vec2[](vec2(80.,26.6),vec2(83.,25.7),vec2(86.4,25.2),vec2(90.,25.4),vec2(94.,26.6)),.5,1.6,.5),0.);
    INK=INKED;
}

// ---- 4 Chimney Rock. Rooms with a view -----------------------------------
// The whole hotel: one iron bedstead on the open plain, two guests, a landlord
// with a candle, and the moon coming up behind the rock at no extra charge.
// Painted capitals, three pixels by five, top row in the high bits.
float letter3(vec2 q,int bits){ivec2 c=ivec2(floor(q));return c.x<0||c.x>2||c.y<0||c.y>4?0.:float(bits>>(c.y*3+2-c.x)&1);}
void guest(vec2 q,vec2 tail){                             // flat on his back, chin up, admiring the view
    cut(oval(q,vec2(-3.6,-3.6),vec2(9.,3.8),-.10),1.,1.3);                     // pillow
    vec2 up=vec2(-.86,.51);                                // where the crown of his head points
    cut(min(length(q)-4.7,length(q-vec2(4.4,3.0))-1.5),1.,1.3);
    float cap=smax(length(q)-5.2,1.6-dot(q,up),.3);
    cap=smin(cap,curve(q,up*3.6,vec2(tail.x*.72,6.4),tail,2.8,1.3),1.);
    cut(cap,1.,1.4);cut(length(q-tail-vec2(-.6,-1.6))-2.,1.,1.2);
    float eye=sdBox(q-vec2(2.,1.),vec2(1.,1.));cut(eye,0.);if(eye<0.)SPECK=1.;         // wide open
}
void sole(vec2 q,float side){
    q=rot(.14*side)*q;q.x*=side;
    float d=smin(oval(q,vec2(.1,-1.2),vec2(1.9,3.),0.),length(q-vec2(0,1.7))-2.3,.8);
    d=min(d,length(q-vec2(-1.5,4.6))-1.3);d=min(d,length(q-vec2(1.6,4.))-1.);
    cut(d,1.,1.2);
}
void host(vec2 q){                                         // q from the ground between his feet
    // legs and the back of his waistcoat, ink against the moon
    cut(min(sdLimb(q,vec2(2.,10.5),vec2(-1.,5.2),2.6,1.9),sdLimb(q,vec2(-1.,5.2),vec2(-1.2,.2),1.7,1.3)),0.);
    cut(min(sdLimb(q,vec2(3.,10.5),vec2(5.4,5.5),2.6,1.9),sdLimb(q,vec2(5.4,5.5),vec2(7.2,.4),1.7,1.3)),0.);
    cut(min(sdLimb(q,vec2(-1.2,0.),vec2(-3.8,-.3),1.2,1.),sdLimb(q,vec2(7.2,0.),vec2(5.,-.4),1.2,1.)),0.);
    cut(sdLimb(q,vec2(2.8,11.),vec2(-2.8,17.6),3.3,3.5),0.);
    // apron, tied behind and hanging straight while he bows
    float ap=max(max(abs(q.x+2.8+.14*(q.y-11.))-3.-.14*(12.-q.y),q.y-13.6),2.3-.10*q.x-q.y);
    cut(ap,1.,1.);
    // near arm, shirt sleeve, candlestick
    cut(min(sdLimb(q,vec2(-3.4,16.6),vec2(-7.6,12.),2.3,1.8),sdLimb(q,vec2(-7.6,12.),vec2(-13.,13.4),1.6,1.2)),1.,1.);
    vec2 f=q-vec2(-14.,13.);
    cut(sdBox(f-vec2(.5,.5),vec2(2.5,.5)),1.);cut(sdBox(f-vec2(0,2.5),vec2(1.,1.5)),1.);
    if(sdBox(f-vec2(0,5.),vec2(3.,5.))<0.)SPECK=1.;
    f-=vec2(0,7.3);cut(length(vec2(f.x,f.y*.62+.10*max(f.y,0.)))-1.5+.22*max(f.y,0.),1.,1.);
    // head, bald in front, moustache
    vec2 h=q-vec2(-6.4,20.2);
    cut(min(length(h)-3.7,length(h-vec2(-3.9,-.4))-1.1),1.,1.);
    cut(max(length(h-vec2(.8,-.2))-3.7,1.4-h.x+.3*h.y),0.);
    cut(sdLimb(h,vec2(-4.,-2.4),vec2(-1.,-2.),1.,.8),0.);
    cut(sdBox(h-vec2(-1.9,.6),vec2(.55,.8)),0.);
}
void draw4(vec2 q){
    float x=q.x,y=q.y;PAPER=0.;
    if(stars(q*PIX,.013,4.)>.5&&y>-4.&&x<0.){PAPER=1.;SPECK=1.;}
    cut(length(q-vec2(42.,-2.))-21.,1.,3.);
    // Chimney Rock and the rim of the plain
    float s=x-52.,w=y>1.?2.9-.13*(y-1.)+.6*(noise(y*.6)-.5):2.9+pow(max(1.-y,0.),1.35)*.75;
    if(abs(s)<w&&y<11.5+.5*s||y<-7.+.8*noise(x*.2))PAPER=0.;
    if(y<-8.6+.6*noise(x*.23+3.))PAPER=1.;
    // shade under the bed
    cut(max(abs(y+11.8)-2.9,abs(x+29.+.8*(y+11.))-25.),0.);
    // the iron, brass knobs
    cut(sdLimb(q,vec2(-55.,-14.),vec2(-55.,10.),1.,1.),y>-8.6?1.:0.);cut(length(q-vec2(-55.,11.))-1.9,1.);
    // guests, far one first
    guest(q-vec2(-28.,8.),vec2(-9.6,5.));
    float top=4.+1.6*exp(-sq((x+20.)/6.));
    cut(max(max(y-top,-4.-y),max(-28.-x+.4*(y-3.),x+13.)),1.,1.2);
    guest(q-vec2(-41.,2.),vec2(-11.4,1.));
    sole(q-vec2(-10.5,-.4),-1.);sole(q-vec2(-4.,.2),1.);
    top=-1.4+2.8*exp(-sq((x+29.)/6.))-.03*(x+30.);
    float hem=-10.2+.8*sin(x*.78);
    float foot=x+6.5+.5*sin(y);                            // the quilt: up over him, down over the side
    cut(min(max(max(y-top,-6.-y),max(-36.5-x+.5*(y+1.),foot)),max(max(y+3.,hem-y),max(-53.-x,foot))),1.,1.2);
    float u=(x+36.5)/8.;vec2 e=vec2((fract(u)-.5)*8.,y+6.5);
    if(x>-52.&&x<-10.&&abs(e.x)+abs(e.y)<2.6)PAPER=0.;
    // the foot of it does for a signpost
    cut(sdLimb(q,vec2(0.,-14.),vec2(0.,9.),1.,1.),y>-8.6?1.:0.,1.);
    vec2 g=q-vec2(-20.,7.);g.y-=floor(max(g.x,0.)/8.)-1.;
    cut(sdBox(g-vec2(10.5,3.5),vec2(11.5,3.6)),1.,1.);
    float ink=0.;const int H[5]=int[5](0x5BED,0x7B6F,0x7492,0x79A7,0x4927);
    for(int i=0;i<5;i++)ink=max(ink,letter3(g-vec2(1.+4.*float(i),1.),H[i]));
    if(ink>.5)PAPER=0.;
    if(sdBox(g-vec2(10.5,3.5),vec2(11.5,3.6))<0.)SPECK=1.;
    host(q-vec2(22.,-12.));
    INK=PAPER;
}

// ---- 5 Fort Laramie. The mule's trial ------------------------------------
// Nose to nose over what is left of the bill of sale.
void draw5(vec2 v){
    INKED=0.;
    // the judge: a bald dome, a brow, side whiskers down to the jaw
    vec2 j=v+vec2(3.,0.);
    lay(shape(j,vec2[](vec2(20.,-5.),vec2(17.,3.),vec2(18.,11.),vec2(21.,18.),vec2(23.,26.),vec2(27.,33.),vec2(37.,33.),vec2(43.,30.6),vec2(45.4,27.6),vec2(44.,25.),vec2(45.4,23.4),vec2(44.2,21.8),vec2(45.2,20.),vec2(44.,18.4),vec2(47.6,18.2),vec2(49.,16.),vec2(46.,12.4),vec2(42.6,8.6),vec2(43.8,5.4),vec2(43.,1.),vec2(39.,-5.))),1.);
    lay(shape(j,vec2[](vec2(22.,14.),vec2(29.,13.),vec2(31.,18.),vec2(35.,23.),vec2(38.4,27.),vec2(36.,31.),vec2(30.,32.),vec2(24.,27.),vec2(20.,21.))),1.,1.2);
    lay(stroke(j,vec2[](vec2(27.,17.),vec2(28.,23.),vec2(33.,28.6)),.4,1.6,.4),0.);
    lay(stroke(j,vec2[](vec2(23.4,18.),vec2(24.6,24.),vec2(28.4,29.6)),.4,1.6,.4),0.);
    lay(shape(j,vec2[](vec2(21.4,8.4),vec2(24.,6.4),vec2(27.2,8.),vec2(26.6,12.),vec2(24.,15.4),vec2(21.8,13.))),1.,1.2);
    lay(stroke(j,vec2[](vec2(23.4,9.4),vec2(25.2,9.6),vec2(24.2,12.6)),.8,1.2,.8),0.);
    lay(stroke(j,vec2[](vec2(33.4,5.6),vec2(37.6,2.6),vec2(43.,4.6)),1.,2.6,1.6),0.);
    lay(stroke(j,vec2[](vec2(34.4,10.6),vec2(38.,8.2),vec2(41.6,9.4)),.8,1.8,1.2),0.);
    lay(length(j-vec2(39.4,10.4))-1.7,0.);
    lay(stroke(j,vec2[](vec2(43.6,17.6),vec2(41.2,16.8),vec2(41.4,14.6)),1.2,1.2,.6),0.);
    lay(stroke(j,vec2[](vec2(45.4,21.9),vec2(41.4,22.),vec2(38.6,24.)),1.2,1.4,.8),0.);
    // what is left of the bill of sale
    vec2 q=rot(-.08)*(v-vec2(56.,24.4));
    float bill=max(sdBox(q,vec2(6.8,5.2)),2.4-min(length(q-vec2(6.6,-5.6)),min(length(q-vec2(2.6,-6.6)),length(q-vec2(9.,-2.4)))));
    lay(bill,1.,1.);
    lay(min(sdSeg(q,vec2(-4.6,-1.6),vec2(1.,-1.6)),sdSeg(q,vec2(-4.6,1.8),vec2(3.4,1.8)))-.6,0.);
    // the far ear, the near ear, both listening
    lay(shape(v,vec2[](vec2(92.,15.),vec2(88.6,8.),vec2(89.,2.),vec2(91.4,-.6),vec2(91.4,-.6),vec2(95.,4.),vec2(97.,10.),vec2(97.,15.))),1.);
    lay(stroke(v,vec2[](vec2(92.,3.),vec2(92.6,8.),vec2(94.6,13.)),.4,1.8,1.2),0.);
    lay(shape(v,vec2[](vec2(97.,15.),vec2(98.4,8.),vec2(104.,2.),vec2(110.4,-.4),vec2(110.4,-.4),vec2(110.4,6.),vec2(107.,12.),vec2(102.,16.6))),1.,1.2);
    lay(stroke(v,vec2[](vec2(107.6,2.6),vec2(104.6,8.),vec2(100.8,13.)),.4,2.2,1.2),0.);
    // a long sober face
    lay(shape(v,vec2[](vec2(68.,17.6),vec2(63.6,20.4),vec2(62.4,24.4),vec2(64.4,27.4),vec2(69.4,29.4),vec2(76.,28.6),vec2(83.,27.4),vec2(90.,29.),vec2(97.,28.),vec2(102.,23.),vec2(103.,17.),vec2(100.,13.),vec2(94.,11.6),vec2(87.,12.4),vec2(77.,15.4))),1.,1.2);
    // eye: a heavy lid and an innocent look
    lay(stroke(v,vec2[](vec2(82.4,18.6),vec2(86.4,15.6),vec2(91.4,17.4)),1.,1.8,.8),0.);
    lay(length((v-vec2(86.6,18.4))*vec2(1.,1.))-2.4,0.);
    if(max(abs(v.x-86.),abs(v.y-17.8))<.6){INKED=1.;SPECK=1.;}
    // nostril, mouth, jowl
    lay(egg(v,vec2(67.,21.4),vec2(1.8,1.2),.5),0.);
    lay(stroke(v,vec2[](vec2(62.,25.4),vec2(67.,25.6),vec2(72.6,24.2)),1.2,1.3,.5),0.);
    lay(stroke(v,vec2[](vec2(96.6,18.),vec2(97.6,22.6),vec2(94.,26.4)),.4,1.6,.4),0.);
    // the crest of his neck
    lay(stroke(v,vec2[](vec2(107.,15.),vec2(115.,17.),vec2(122.,23.),vec2(126.,33.)),1.,2.6,2.),1.);
    INK=INKED;
}

// ---- 6 Independence Rock. A name too high --------------------------------
// His father cut KANE from the top of a ladder and went on. Kit has two stools and
// all the arm he has got, and it is not enough.
// KANE, six pixels high, no two strokes quite alike. Rows from the top.
const int NAME[24]=int[24](0x66,0x6C,0x78,0x78,0x6C,0x66, 0x18,0x3C,0x3C,0x66,0x7E,0x66, 0x63,0x73,0x7B,0x6F,0x67,0x63, 0x7E,0x60,0x7C,0x60,0x60,0x7E);
bool chiselled(vec2 q){                                    // from the top left corner of the K
    ivec2 c=ivec2(floor(q));int i=c.x/9;if(c.x<0||i>3)return false;
    c.x-=i*9;return c.x<7&&c.y>=0&&c.y<6&&(NAME[i*6+c.y]>>(6-c.x)&1)==1;
}
void stool(vec2 q){                                        // q from the middle of the seat
    lay(min(sdBox(q-vec2(0.,.2),vec2(3.3,.75)),min(sdSeg(q,vec2(-2.2,.5),vec2(-2.8,5.))-.75,sdSeg(q,vec2(2.2,.5),vec2(2.8,5.))-.75)),0.);
}
void draw6(vec2 v){
    INKED=0.;
    if(v.x<34.&&v.y<20.&&stars(vec2(v.x-64.,16.-v.y)*PIX,.016,6.)>.5){INKED=1.;SPECK=1.;}
    // the flank of the rock, firelit as far as the light goes
    lay(shape(v,vec2[](vec2(30.,36.),vec2(34.,27.),vec2(37.,18.),vec2(43.,9.),vec2(50.,2.),vec2(58.,-6.),vec2(116.,-6.),vec2(119.,6.),vec2(117.4,16.),vec2(121.,25.),vec2(120.,38.))),1.);
    lay(stroke(v,vec2[](vec2(82.,28.6),vec2(92.,22.),vec2(105.,16.4),vec2(121.,13.6)),.3,3.,2.4),0.);
    lay(stroke(v,vec2[](vec2(97.,31.),vec2(106.,26.),vec2(122.,22.)),.3,2.4,2.4),0.);
    if(chiselled(v-vec2(66.,1.)))INKED=0.;
    // Kit, on two stools, on his toes
    vec2 k=v-vec2(61.,25.);
    stool(k-vec2(-4.6,.8));stool(k-vec2(4.6,.8));
    // seen a little from the left: chin up, both heels off the wood
    lay(sdLimb(k,vec2(-1.4,-4.6),vec2(-4.,.4),1.7,1.1),0.);
    lay(sdLimb(k,vec2(1.,-4.6),vec2(4.,.4),1.7,1.1),0.);
    lay(shape(k,vec2[](vec2(-3.2,-8.),vec2(-1.,-9.2),vec2(2.8,-9.6),vec2(3.4,-7.),vec2(2.8,-3.6),vec2(-3.,-3.6),vec2(-3.4,-6.))),0.);
    lay(egg(k,vec2(-1.6,-12.6),vec2(3.4,3.3),.3),0.);
    lay(sdLimb(k,vec2(2.4,-8.4),vec2(6.2,-15.4),1.4,1.05),0.);
    lay(stroke(k,vec2[](vec2(-2.8,-7.6),vec2(-6.4,-6.6),vec2(-7.6,-3.4)),2.2,2.1,1.8),0.);
    // the fire
    vec2 f=v-vec2(21.,28.);
    lay(min(sdSeg(f,vec2(-5.,2.),vec2(4.,1.)),sdSeg(f,vec2(-4.,.8),vec2(5.,2.)))-.9,0.);
    lay(shape(f,vec2[](vec2(-4.6,-1.),vec2(-4.4,-5.),vec2(-3.2,-7.6),vec2(-3.2,-7.6),vec2(-1.6,-4.6),vec2(.8,-11.),vec2(.8,-11.),vec2(2.4,-5.6),vec2(3.8,-8.),vec2(3.8,-8.),vec2(4.6,-3.),vec2(3.,.6),vec2(-2.,.8))),1.);
    if(abs(v.x-64.)<17.)SPECK=1.;
    INK=INKED;
}

// ---- 7 South Pass. Grandmother's chair -----------------------------------
const vec3 DUSK=vec3(-.06,.20,.98);                    // the sun, going down in the gap
vec3 CHAIR=vec3(2.9,0,1.0);
void rocker(vec3 p){
    vec3 q=p-CHAIR;q.xz=rot(.62)*q.xz;
    q.y-=.25;q.yz=rot(.10)*q.yz;
    if(length(q-vec3(0,5.5,0))>8.5){put(length(q-vec3(0,5.5,0))-7.5,TIMBER,q);return;}
    float x=abs(q.x),d=1e3;vec3 a=vec3(x,q.yz);
    float lean=.055*max(q.y-4.,0.)*(1.+.05*max(q.y-4.,0.)),w=2.15+.05*max(q.y-4.,0.);     // the back leans and opens
    vec3 b=vec3(x-w,q.y,q.z-1.7-lean);
    d=min(d,(max(length(b.xz)-.24-.07*sin(q.y*1.9),abs(q.y-5.6)-5.0))*.8);                // posts, turned on a lathe
    float top=10.4-.10*q.x*q.x;
    d=min(d,sdBox(vec3(q.x,q.y-top,q.z-1.7-lean),vec3(2.5,.62,.13))-.10);                 // crest rail
    float sx=(fract(q.x/1.05+.5)-.5)*1.05;
    if(x<2.0)d=min(d,max(length(vec2(sx,q.z-1.7-lean))-.13-.05*sin(q.y*1.3+1.),abs(q.y-7.)-3.)*.8);
    d=min(d,sdBox(q-vec3(0,4.0-.05*q.x*q.x*0.,-.2),vec3(2.45,.16,2.1))-.14);              // seat
    d=min(d,sdLimb(a,vec3(2.15,.6,-1.7),vec3(2.25,6.2,-1.75),.24,.20));                    // front legs up to the arms
    d=min(d,sdBez(a,vec3(2.3,6.5,1.8),vec3(2.45,6.7,-.6),vec3(2.55,6.0,-2.6),.22,.30));    // arms
    d=min(d,sdLimb(q,vec3(-2.1,2.2,-1.7),vec3(2.1,2.2,-1.7),.15,.15));
    float arc=length(vec2(length(vec2(q.y-15.6,q.z))-15.2,(x-2.2)))-.24;
    d=min(d,max(arc,max(abs(q.z+.2)-4.3,q.y-6.)));                                        // rockers
    put(d*.8,TIMBER,q);
    // her shawl over the corner of it, lifted by the wind
    vec3 s=q-vec3(-1.7,10.7,1.9);s.z-=.10*s.y;
    float out_=-s.x,fall=-s.y-.10*out_*out_*.0;
    s.y+=.35*sin(out_*1.1);
    float sh=max(abs(s.z-.25*sin(out_*1.3+s.y))-.20,max(max(abs(s.x+1.1)-1.9-.12*s.y,s.y-.3-.25*out_*.3),-s.y-2.6-.55*out_+.4*sin(out_*2.6)));
    put(sh*.6,LINEN,s);
}
void scene7(vec3 p){
    rocker(p);
    put((p.y+.10*sin(p.x*.6+p.z*.3)+.08*sin(p.x*.23-p.z*.7)+.06*noise(p.xz*.9))*.8,STONE,p);
}
void pose7(){
    set(vec3(0,4.6,0),vec3(0,.11,1),.265,17.);
    SUN=true;LAMP=DUSK;
}
float after7(vec2 uv,float t,vec3 p){
    vec2 q=uv/PIX;
    if(t>0.&&t<140.&&M!=STONE)return M==LINEN?lit(p,RD,t,.0):0.;
    vec2 h=skyScreen(CAM,vec3(0,0,1))/PIX;float x=q.x+4.,y=q.y-h.y;
    if(t>0.&&t<140.){                                     // the last of the light comes through the gap and along the ground
        vec3 n=vec3(0,1,0);vec2 u=normalize(DUSK.xz);float c=dot(p.xz,vec2(u.y,-u.x));
        float edge=13.+3.*noise(dot(p.xz,u)*.25)+.5*noise(p.xz*1.7);
        return step(abs(c-.8),edge)*thrown(p,n,normalize(DUSK),60.);
    }
    // the pass: two black shoulders, the sun between them and somebody small
    float ink=step(length(vec2(x-4.,(y-8.)*1.05)),49.+.35*noise(y*.5));
    float hill=max((-x-20.)*.50+1.5*noise(x*.35),(x-24.)*.45)+1.2*noise(x*.4+3.)+.4*noise(x*1.3);
    if(y<max(hill,.8))ink=0.;
    // she got out to walk
    vec2 g=vec2(x+17.,y-1.6)/1.15;g.x+=.10*g.y;
    float d=sdLimb(g,vec2(.6,-1.),vec2(.1,3.2),2.6,1.0);d=smin(d,sdLimb(g,vec2(.1,3.2),vec2(-.1,5.2),1.25,1.2),.6);
    d=min(d,length((g-vec2(.1,7.1))*vec2(.9,1.))-1.45);d=min(d,sdLimb(g,vec2(.0,7.9),vec2(1.7,7.2),.9,.5));
    d=min(d,sdLimb(g,vec2(.2,4.8),vec2(3.0,3.1),.6,.5));d=min(d,sdLimb(g,vec2(3.,3.2),vec2(3.4,-1.),.42,.42));
    if(d<0.)ink=0.;
    return ink;
}

// ---- 8 Green River. Five minutes late ------------------------------------
// The boat is loaded and has been since yesterday. He has its rope in one fist
// and holds a lantern out towards the road his brother should be coming down.
Body MAN;vec2 FIST,GLOW,HEAD,FEET;
vec2 spot(vec3 p){return toScreen(CAM,p).xy/PIX;}                            // where that is, in pixels
void scene8(vec3 p){p.x=.45+(p.x-.45)/1.16;person(p,MAN);D*=.95;}           // a broad man
void pose8(){
    set(vec3(0,1.02,0),vec3(0,0,1),.074,30.);
    PEOPLE_PX=.074;
    Pose a=poseStand(0.);
    a.hr=vec4(.12,-.30,-.02,0);a.hl=vec4(-.42,-.28,.10,0);a.elbow=.2;a.lean=.08;a.look=vec3(0,.05,0);
    MAN=stage(WHO_JONAH,a,vec3(.45,0,0),0.);
    FEET=spot(vec3(.45,0,0));FIST=spot(outof(MAN,handL(MAN)))-vec2(1.,0);HEAD=spot(outof(MAN,headOf(MAN)));GLOW=vec2(21.,5.);
}
// The wagon on the scow, in pixels from the top left. Wheels stand clear on the bright river.
void wheel(vec2 v,vec2 c,float r){
    vec2 q=v-c;float l=length(q);
    lay(l-r-.6,1.);
    lay(min(min(abs(l-r)-.58,l-1.1),max(min(abs(q.x),abs(q.y))-.5,l-r)),0.);
}
void aboard(vec2 v){
    lay(shape(v,vec2[](vec2(21.4,14.),vec2(19.8,10.),vec2(16.2,5.8),vec2(16.2,5.8),vec2(21.,3.6),vec2(28.,1.9),vec2(35.,1.2),vec2(42.,1.7),vec2(48.6,3.2),vec2(53.4,5.4),vec2(53.4,5.4),vec2(50.4,10.),vec2(48.4,14.))),0.);
    lay(stroke(v,vec2[](vec2(28.4,4.),vec2(26.6,8.),vec2(27.2,12.4)),1.2,1.5,.7),1.);
    lay(stroke(v,vec2[](vec2(39.4,3.6),vec2(38.6,8.),vec2(39.2,12.4)),1.2,1.5,.7),1.);
    lay(shape(v,vec2[](vec2(17.6,12.4),vec2(34.,13.4),vec2(51.,12.),vec2(51.,12.),vec2(49.4,15.4),vec2(49.4,15.4),vec2(34.,15.8),vec2(19.6,15.4),vec2(19.6,15.4))),0.);
    wheel(v,vec2(43.5,20.5),5.);wheel(v,vec2(25.5,21.5),4.);
}
void draw8(vec2 q,bool him){
    float x=q.x,y=q.y,ink=1.;
    // night, rolled away to the right as far as the lantern
    float night=15.2+.9*sin(y*.5+.4)+.24*sq(max(y-5.5,0.))+.5*sq(max(-5.-y,0.));
    if(x>night)ink=0.;
    // the far bank and the river
    float bank=1.1+1.5*noise(x*.11+4.)+3.*max(0.,1.-sq((x+62.)/16.))+1.2*max(0.,1.-sq((x+8.)/9.));
    if(y<bank&&y>.3-.8*noise(x*.09+9.)&&x<8.)ink=0.;
    if(blade(q,vec2(-70.,-5.2),vec2(-51.,-4.4),1.,.4)<0.||blade(q,vec2(-56.,-14.3),vec2(-18.,-13.7),1.2,.2)<0.)ink=0.;
    // our bank, and the road into the hills under a crack of daylight
    float land=-12.6+.8*noise(x*.3)+11.5*smoothstep(20.,34.,x)-20.*smoothstep(0.,-7.,x);
    if(y<land){
        float u=sat((y+16.)/15.),mid=29.+25.*u+6.5*sin(u*4.4+.2),w=mix(6.5,1.,sqrt(u));
        ink=step(abs(x-mid),w);
    }
    if(blade(q,vec2(37.,-.6),vec2(92.,.8),1.5,.5)<0.)ink=1.;
    // the scow and what is waiting on it
    vec2 b=q-vec2(-32.,-10.);
    float hull=max(abs(b.y)-1.3,abs(b.x)-17.-1.3*b.y);
    hull=min(hull,sdBox(b-vec2(17.5,1.6),vec2(.9,2.2)));
    INKED=ink;lay(hull,0.);aboard(vec2(x+64.,16.-y));ink=INKED;
    // him: coat, sleeves, hat, and the rope
    if(him)ink=0.;
    vec2 c=q-FEET;
    float coat=sdLimb(c,vec2(1.2,17.2),vec2(-.6,8.5),2.9,4.0);coat=max(min(coat,sdLimb(c,vec2(-.6,9.),vec2(-3.2,6.2),3.4,2.2)),5.4+.25*c.x-c.y);
    if(coat<0.)ink=0.;
    if(sdBez(vec3(q,0),vec3(FIST,0),vec3(-3.,-17.,0),vec3(-14.,-8.,0),.75,.75)<0.)ink=0.;
    if(sdLimb(q,FIST,FIST+vec2(1.,0.),1.5,1.4)<0.)ink=0.;
    if(sdLimb(q,HEAD+vec2(1.5,-5.),GLOW+vec2(-.5,0.),2.1,1.1)<0.)ink=0.;
    vec2 h=q-HEAD-vec2(0.,2.4);h.y+=.03*h.x*h.x-.06*h.x;
    if(sdLimb(h,vec2(-6.,0.),vec2(6.5,0.),.7,.7)<0.)ink=0.;
    if(abs(x-6.5)<.5&&abs(y+10.5)<1.5){ink=1.;SPECK=1.;}                     // daylight between his boots
    // the lantern
    vec2 g=q-GLOW-vec2(.5,-4.5);
    float glass=max(abs(g.x)-3.2+.12*sq(g.y),abs(g.y)-2.6),cap=max(abs(g.x)-2.2+max(g.y-4.,0.),abs(g.y-4.6)-1.);
    if(min(glass,cap)<0.||max(abs(g.x)-2.6,abs(g.y+4.)-.55)<0.)ink=1.;
    INK=ink;
}

void scene(vec3 p){
    if(PLATE(8))scene8(p);
    if(PLATE(7))scene7(p);
    if(PLATE(0))scene0(p);
}
void engrave(vec2 uv){
    if(PLATE(1)){draw1(vec2(64.+uv.x*64.,16.-uv.y*64.));return;}
    if(PLATE(2)){draw2(uv/PIX);return;}
    if(PLATE(3)){draw3(vec2(64.+uv.x*64.,16.-uv.y*64.));return;}
    if(PLATE(4)){draw4(uv/PIX);return;}
    if(PLATE(5)){draw5(vec2(64.+uv.x*64.,16.-uv.y*64.));return;}
    if(PLATE(6)){draw6(vec2(64.+uv.x*64.,16.-uv.y*64.));return;}
    F0=face();
    if(PLATE(0))pose0();
    if(PLATE(8))pose8();
    if(PLATE(7))pose7();
    RD=ray(CAM,uv);
    float t=march(CAM.ro,RD,PLATE(7)?3.:10.,PLATE(7)?160.:60.);vec3 p=CAM.ro+RD*t;
    if(PLATE(7)){INK=after7(uv,t,p);return;}
    if(PLATE(8)){draw8(uv/PIX,t>0.);return;}
    if(t<0.)return;
    INK=lit(p,RD,t,AMB);
}
void shoot(vec2 uv){
    engrave(uv);
    // type stands close under these: one dark row at the foot keeps the glow off it
    if(uv.y<-15./64.&&!PLATE(0)&&!PLATE(2)){INK=0.;SPECK=0.;}
}
#ifndef CLAY
#include "head.glsl"
#endif
#endif
