// 08 LIGHTNING. The light goes out behind them and something is standing in the dark.
//
// 0 the last strip of daylight, a wall of rain walking up on one wagon
//@ shot 2.6 sharp=.8 hold=.05 key=-.7,.7
// 1 Jonah, under the hat. By the third stroke he has seen it and we have not
//@ shot 1.7 sharp=.8 hold=.05 key=.1,-1
// 2 first tableau. The lead ox goes up, black on a white sky
//@ shot .95 sharp=.8 hold=.03 key=-.6,.8
// 3 second tableau. The roof goes, white on a black sky, then black on a white one
//@ shot .95 sharp=.8 hold=.03 key=-.6,.8
// 4 third tableau. Ida has only one thing she wants to save
//@ shot 1.12 sharp=.8 hold=.03 key=.6,.8
// 5 the same hill as the first shot. Dark. One stroke shows them, the next shows it
//@ shot 2.7 sharp=.8 hold=.03 key=-.6,.8
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "faces.glsl"
#include "fire.glsl"
#include "land.glsl"
const int GROUND=80;
const float BIG=1.35;
float X,WIND,TORN;
Face F;float TURN;
float FT;                                           // the time the lightning has stopped at
float roll(float x){return 1.5*noise(x*.085+4.)+.16*noise(x*.45);}
// ---- the pen. Some things here are drawn on the glass instead of built: at this size a
// drawn animal is worth ten modelled ones. Units are panel pixels, x from the left edge,
// y down from the top. A shape is a list of points and the line flows between them,
// a point given twice is a corner.
vec2 panel(vec2 uv){return vec2(uv.x/PIX+64.,32.-uv.y/PIX);}
#define DRAWN(fn,pts,n) bool fn(vec2 p){\
    bool on=false;vec2 u=mix(pts[n-1],pts[0],.5);\
    for(int i=0;i<n;i++){\
        vec2 s=u,b=pts[i],m=mix(b,pts[(i+1)%n],.5);\
        if(p.y>=min(min(s.y,m.y),b.y)&&p.y<=max(max(s.y,m.y),b.y))for(int k=1;k<=5;k++){\
            float t=float(k)*.2;vec2 v=mix(mix(s,b,t),mix(b,m,t),t);\
            if((u.y>p.y)!=(v.y>p.y)&&p.x<(v.x-u.x)*(p.y-u.y)/(v.y-u.y)+u.x)on=!on;u=v;}\
        u=m;}\
    return on;}
// a line that swells from ra to rb along a bend. True inside it
bool bent(vec2 p,vec2 a,vec2 b,vec2 c,float ra,float rb){return sdBez(vec3(p,0),vec3(a,0),vec3(b,0),vec3(c,0),ra,rb)<0.;}
bool limb(vec2 p,vec2 a,vec2 b,float ra,float rb){return sdLimb(p,a,b,ra,rb)<0.;}
vec2 swing(vec2 p,vec2 at,float a){return at+rot(a)*(p-at);}
// The ox on his hind legs. Trunk and neck in one line, then the head on its own.
const vec2 OXB[17]=vec2[17](vec2(68,14),vec2(75,11),vec2(82,11),vec2(88,12),vec2(94,19),vec2(100,27),vec2(107,33),vec2(112,40),vec2(110,49),vec2(103,52),
    vec2(95,49),vec2(86,46),vec2(77,42),vec2(69,38),vec2(66,33),vec2(64,28),vec2(64,22));
DRAWN(oxTrunk,OXB,17)
const vec2 OXH[13]=vec2[13](vec2(73,12),vec2(68,10),vec2(62,12),vec2(55,15),vec2(49,17),vec2(47,18),vec2(46,23),vec2(48,26),vec2(53,26),vec2(56,25),vec2(61,27),vec2(68,25),vec2(74,20));
DRAWN(oxHead,OXH,13)
const vec2 OXHIP=vec2(102,42),OXFOOT=vec2(104,60);
vec2 oxHung(vec2 v,float up){return OXFOOT+.85*(swing(v,OXHIP,mix(.06,-.25,up))-OXFOOT);}   // from the drawing to the glass
// up 0 is halfway, 1 is as high as he goes. t moves his feet and his head.
// 0 nothing, 1 ink, 2 a cut in it
int wildOx(vec2 p,float up,float t){
    p=OXFOOT+(p-OXFOOT)/.85;
    vec2 q=swing(p,OXHIP,-mix(.06,-.25,up)),h=swing(q,vec2(72,17),.05*sin(t*9.));
    bool on=oxTrunk(q)||oxHead(h);
    // the cuts that make a beast of him: a rolling eye, the jaw, the shoulder, the flank
    if(on){
        bool cut=bent(h,vec2(60.5,15.5),vec2(62,14.6),vec2(63.5,15.8),1.15,.9)
            ||bent(h,vec2(65,25),vec2(70,23),vec2(71,16),.35,1.1)
            ||bent(q,vec2(79,38),vec2(88,33),vec2(86,20),.3,1.4)
            ||bent(q,vec2(94,46),vec2(95,39),vec2(101,35),1.3,.3);
        if(cut)return 2;
    }
    // two horns, thick, with the sky between them
    on=on||bent(h,vec2(67,12),vec2(58,9),vec2(57,-1),2.3,.8)||bent(h,vec2(72,12),vec2(81,8),vec2(80,-2),2.3,.8);
    // forelegs, folded at the knee, striking at nothing
    float a=1.6*sin(t*11.),b=1.6*sin(t*11.+2.);
    vec2 k0=vec2(57,36+a),f0=vec2(54,46+a*1.6),k1=vec2(65,46+b),f1=vec2(59,54+b);
    on=on||limb(q,vec2(74,35),k0,4.8,2.5)||limb(q,k0,f0,2.3,1.8)||limb(q,f0,f0+vec2(-2.,1.6),2.1,2.7);
    on=on||limb(q,vec2(78,38),k1,4.6,2.4)||limb(q,k1,f1,2.2,1.8)||limb(q,f1,f1+vec2(-2.,1.4),2.0,2.6);
    // hind legs stay where they are
    on=on||limb(p,vec2(100,44),vec2(95,51),6.2,3.3)||limb(p,vec2(95,51),vec2(95,59),2.9,2.3)||limb(p,vec2(94.5,59),vec2(92,60),2.4,2.8);
    on=on||limb(p,vec2(107,44),vec2(111,51),5.7,3.1)||limb(p,vec2(111,51),vec2(109,59),2.8,2.3)||limb(p,vec2(108.5,59),vec2(106,60),2.4,2.8);
    // the tail, flung out
    on=on||bent(q,vec2(110,37),vec2(120,33),vec2(121,42),1.5,1.3)||limb(q,vec2(121,42),vec2(119,48),1.4,2.8);
    return on?1:0;
}
// The wagon with its roof gone, seen from a little ahead: a box like a boat, two wheels,
// and the hoops standing up bare. b is measured from under the middle of the box on the
// ground, y up, in drawing units, about 58 of them from end to end. px is a panel pixel
// in those units, so the same drawing serves near and far. bend is the wind in the hoops.
// 0 nothing, 1 the wood, 2 the dark it stands in front of
int wheelDrawn(vec2 p,float r,float spin,int n,float w){
    float l=length(p),k=TAU/float(n),a=(fract((atan(p.y,p.x)+spin)/k)-.5)*k;
    if(l>r+w*2.2)return 0;
    return abs(l-r)<w||(n>4&&l<w*1.9)||(l<r&&abs(l*sin(a))<w*(n>4?.62:.5))?1:2;
}
int bareWagon(vec2 b,float px,int hoops,float bend,float spin){
    float w=max(1.15,px*.95);
    int o=wheelDrawn(b-vec2(-16.,8.6),8.,spin,px>1.5?4:8,w);if(o>0)return o;
    o=wheelDrawn(b-vec2(16.,10.2),9.6,spin*.8,px>1.5?4:8,w);if(o>0)return o;
    // the box, high at both ends
    float top=19.4+.007*b.x*b.x,bot=12.6+.0022*b.x*b.x;
    if(b.y>bot&&b.y<top&&abs(b.x+.5)<23.5+(b.y-12.)*.42)return 1;
    if(limb(b,vec2(-25,13.5),vec2(-37,8.),w,w*.8))return 1;                 // the tongue
    // hoops: two straight legs and half a circle, leaning with the wind
    for(int i=0;i<hoops;i++){
        float n=float(hoops)-1.,h=n<3.?6.6:5.2,x=mix(-19.8,20.6,float(i)/n),y=b.y-18.,q=max(y,0.)/20.;if(y<-1.||y>24.)continue;
        vec2 e=vec2(b.x-x-bend*q*q*(.8+.4*hash(float(i)+3.)),max(y-13.,0.));
        if(abs(length(e)-h)<w)return 1;
    }
    return 0;
}
// The roof itself, one piece, going. It hangs on by a corner to the last hoop.
const vec2 CLB[20]=vec2[20](vec2(0,0),vec2(0,0),vec2(4,10),vec2(12,20),vec2(23,24),vec2(34,20),vec2(43,19),vec2(53,25),vec2(56,25),vec2(53,18),vec2(58,13),vec2(58,13),vec2(50,9),
    vec2(53,0),vec2(53,0),vec2(42,-3),vec2(32,-3),vec2(23,1),vec2(14,1),vec2(7,-4));
DRAWN(cloth,CLB,20)
int roofGone(vec2 q,float t){
    q.y+=1.6*sin(q.x*.13-t*9.)*smoothstep(4.,40.,q.x);
    if(!cloth(q))return 0;
    // the folds run the way the wind does, out of the corner that holds
    bool cut=bent(q,vec2(6,4),vec2(15,18),vec2(34,14),.4,1.4)||bent(q,vec2(12,3),vec2(25,11),vec2(48,5),.3,1.4)||bent(q,vec2(37,17),vec2(44,17),vec2(51,21),1.,.3);
    return cut?2:1;
}
// The wildflower in Ida's fist, in the units of faces.glsl. Its face is to the lens.
const int PETAL=81,HEART=82,FIST=83;
vec3 BLOOM;
void bloom(vec3 p){
    float b=length(p)-1.6;if(b>.5){put(b,PETAL,p);return;}
    vec3 q=p;q.yz=rot(-.35)*q.yz;q.xy=rot(.30)*q.xy;
    float r=length(q.xy),a=atan(q.y,q.x),k=TAU/8.,i=floor(a/k),f=(fract(a/k)-.5)*k;
    vec2 e=r*vec2(cos(f),sin(f));float ln=.52+.07*hash(i+3.);
    put(max((length((e-vec2(ln*.62,0.))/vec2(ln*.44,.135))-1.)*.13,abs(q.z+.12*r)-.035)*.8,PETAL,q);
    put(sdEll(q-vec3(0,0,-.05),vec3(.15,.15,.10)),HEART,q);
    put(sdBez(p,vec3(0,0,.06),vec3(.05,-.4,.1),vec3(.12,-1.1,.0),.045,.05),PETAL+9,p);
    // four small fingers and a thumb round the stem
    for(int j=0;j<4;j++){float s=float(j);put(sdLimb(p,vec3(-.20,-.70-.17*s,-.16),vec3(.36,-.66-.17*s,-.10),.100,.105),FIST,p);}
    put(sdLimb(p,vec3(.30,-.62,-.2),vec3(-.06,-.56,-.22),.11,.09),FIST,p);
}
// What was standing behind them. One black shape: a trumpet under the cloud, a rope at the
// ground, on a leaning S. Panel pixels. s runs from the cloud, 0, to the ground, 1.
const float DECK=8.,EARTH=55.;
float spine(float s,float t){return 91.+9.*s*s+4.6*sin(5.6*s-t*.9+.4)*smoothstep(0.,.35,s);}
float girth(float s){return mix(9.,2.4,pow(sat(s),.7))+13.*exp(-max(s,0.)*13.);}
// len is how far down it has come. 0 white, 1 black, 2 a cut of light going round it
int twister(vec2 P,float t,float len){
    if(P.y<DECK+4.6*(noise(P.x*.052+t*.30)-.5))return 1;
    float s=(P.y-DECK)/(EARTH-DECK);
    if(s>len||s>1.03)return 0;
    float w=girth(s)*(1.+.05*sin(s*19.-t*9.))*(len<1.?pow(1.-pow(s/len,2.2),.6):1.),u=(P.x-spine(s,t))/w;
    if(abs(u)>1.)return 0;
    if(len>=1.)for(int k=0;k<3;k++){
        // it climbs as it turns, thin at both ends, and never cuts the outline
        float f=fract(t*.42+float(k)/3.),at=mix(.62,.10,f),x=remap(-.74,.80,u),y=P.y-(DECK+at*(EARTH-DECK))-girth(at)*(.20*u+.85*sqrt(1.-u*u)-.7);
        if(abs(y)<1.15*pow(sin(PI*x),.6)*bump(0.,.18,.80,1.,f))return 2;
    }
    return 1;
}
// The ground going up at its foot: a low boiling skirt, and lumps of prairie thrown out of it.
bool torn(vec2 P,float t){
    vec2 q=P-vec2(spine(1.,t),EARTH);
    if(abs(q.x)>34.||q.y<-26.)return false;
    if(dot(q/vec2(15.,4.),q/vec2(15.,4.))<1.)return true;
    for(int i=0;i<7;i++){
        float f=float(i),an=t*3.4+f*TAU/7.;vec2 h=hash2(vec2(f+.5,4.));
        if(length(q-vec2(cos(an)*(10.+3.*h.x),-3.-2.2*h.y+1.2*sin(an)))<3.3+1.6*h.x)return true;
    }
    for(int i=0;i<4;i++){
        float n=t*.95+float(i)/4.,f=fract(n),id=float(i)+7.*floor(n);vec2 h=hash2(vec2(id,8.3));
        float e=i%2==0?1.:-1.;
        vec2 z=q-vec2(e*(9.+(10.+11.*h.x)*f),-5.-(44.+26.*h.y)*f*(1.-f)+6.*f*f);
        z=rot(t*7.*e+h.x*6.)*z;
        if(sdBox(z,vec2(2.2+.8*h.y,1.3))<0.)return true;
    }
    return false;
}
// What it has already taken goes round with it, close in: a wheel and two boards.
// 0 nothing, 1 black, 2 the sky through the spokes
int loot(vec2 P,float t){
    float s=(P.y-DECK)/(EARTH-DECK);if(abs(P.x-spine(s,t))<girth(s)+1.4)return 0;      // it passes behind, with air round it
    float an=2.6-t*2.1;vec2 q=P-vec2(spine(.5,t)+17.*cos(an),31.+3.5*sin(an));
    q.x/=.78+.22*abs(cos(t*2.+.4));int k=wheelDrawn(q,5.2,t*4.,4,1.0);if(k>0)return k;
    for(int i=0;i<2;i++){
        an=5.2-t*(2.5+.4*float(i))+2.6*float(i);q=P-vec2(spine(.32,t)+(20.+3.*float(i))*cos(an),21.+3.*sin(an)+4.*float(i));
        vec2 e=3.4*vec2(cos(t*6.+float(i)),sin(t*6.+float(i)));
        if(sdSeg(q,-e,e)<1.1)return 1;
    }
    return 0;
}
// The same wagon a hundred paces off, and the last ox. b in panel pixels from the ground
// under the middle of the box, y up. 0 nothing, 1 black, 2 the sky through the spokes
int farWagon(vec2 b,float bend,float spin,float t){
    float top=13.+.007*b.x*b.x,bot=8.4+.003*b.x*b.x;
    if(b.y>bot&&b.y<top&&abs(b.x)<12.6+(b.y-8.)*.42)return 1;
    int o=wheelDrawn(b-vec2(-8.2,4.4),4.3,spin,4,.85);if(o>0)return o;
    o=wheelDrawn(b-vec2(8.6,5.),4.9,spin*.8,4,.85);if(o>0)return o;
    if(limb(b,vec2(-12,8.),vec2(-21,6.2),.9,.8))return 1;
    for(int i=0;i<3;i++){
        float x=mix(-9.8,9.4,float(i)*.5),y=b.y-12.5,q=max(y,0.)/12.;if(y<-1.||y>17.)continue;
        if(abs(length(vec2(b.x-x-bend*q,max(y-8.6,0.)))-2.75)<.72)return 1;
    }
    return 0;
}
bool farOx(vec2 b,float t){
    b/=.9;
    float a=1.3*sin(t*9.),c=1.3*sin(t*9.+2.2);
    return limb(b,vec2(1.5,8.6),vec2(10.5,8.2),3.5,3.1)||limb(b,vec2(1.8,10.4),vec2(4.6,10.2),2.4,2.)
        ||limb(b,vec2(0,8.6),vec2(-4.6,7.6),3.,2.1)||limb(b,vec2(-4.6,7.6),vec2(-7.6,5.2),2.1,1.6)
        ||bent(b,vec2(-4.,9.4),vec2(-7.6,10.),vec2(-7.8,13.4),1.05,.7)
        ||limb(b,vec2(1.,7.),vec2(-.6+a,3.4),1.6,1.1)||limb(b,vec2(-.6+a,3.4),vec2(.2+a,-.6),1.1,1.)
        ||limb(b,vec2(3.4,6.5),vec2(3.2+c,3.4),1.5,1.1)||limb(b,vec2(3.2+c,3.4),vec2(4.+c,-.6),1.1,1.)
        ||limb(b,vec2(11.4,7.5),vec2(12.6-c,3.4),1.8,1.1)||limb(b,vec2(12.6-c,3.4),vec2(12.-c,-.6),1.1,1.)
        ||bent(b,vec2(13.2,9.6),vec2(16.,9.),vec2(16.4,5.4),.8,.9);
}
vec3 ROPE,HOLD;
// Where a point of the head lands on the panel. h is in the head's own space.
vec2 onFace(Cam c,Face f,vec3 h,vec3 pivot){
    vec3 p=h-pivot;p.yz=p.yz*rot(f.roll);p.xy=p.xy*rot(f.pitch);p.xz=p.xz*rot(f.yaw);p+=pivot;
    float a=cos(TURN),b=sin(TURN);return panel(toScreen(c,vec3(-a*p.x+b*p.z,p.y,-b*p.x-a*p.z)).xy);
}
// A narrowed eye: one white almond and one black iris hanging from the lid. p from its
// middle, w half its width, up and lo how far the lids stand apart, ix where he looks.
float almond(vec2 p,float w,float up,float lo,float ix,float r){
    float k=1.-p.x*p.x/(w*w);if(k<0.||-p.y>up*pow(k,.8)||p.y>lo*k)return 0.;
    return step(r,length(vec2(p.x-ix,p.y+up-r*.62)));
}
void scene(vec3 p){
    if(SHOT==0){
        put((p.y-roll(p.x)+.3+.02*max(p.z-1.5,0.)*max(p.z-1.5,0.))*.8,GROUND,p);
        vec3 q=p;q.x=-q.x-X;q.y-=roll(p.x)-.42;
        wagon(q,X,wagonSway(X)*1.6,3.);
        teamAndTongue(q,X,2);
        company(p/BIG);                                      // caricature: people a third over life size
    }else if(SHOT==1)jonah(faceTurn(p,TURN),F);
    else if(SHOT==5){
        put((p.y-roll(p.x)+.3+.02*max(p.z-1.5,0.)*max(p.z-1.5,0.))*.8,GROUND,p);
        vec3 q=p;q.x=-q.x-X;q.y-=roll(p.x)-.24;
        rope(p,HOLD,vec3(-X-4.7,roll(-X-4.7)+.95,0),.0);
        company(p/1.75);
    }
    else if(SHOT==4){ida(faceTurn(p,TURN),F);bloom(p-BLOOM);}
    else if(SHOT==3){
        put((p.y+.06-.12*noise(p.xz*.8))*.9,GROUND,p);
        vec3 q=p;q.x=-q.x;
        wagon(q,0.,.10*sin(FT*7.)+.06,3.);
    }
    else if(SHOT==2){
        company(p);
        rope(p,ROPE,ROPE+vec3(-.45,-.75,-.1),.12);
    }
}
// Rain that a stroke has stopped, placed by hand where nothing else is being said.
// x and y of the head of each streak, and how long it is.
const vec3 STRA[8]=vec3[8](vec3(121,30,10),vec3(14,2,14),vec3(33,10,12),vec3(56,-3,13),vec3(45,30,9),vec3(118,8,16),vec3(108,-4,10),vec3(4,18,9));
const vec3 STRB[8]=vec3[8](vec3(9,6,15),vec3(28,2,13),vec3(50,-4,15),vec3(90,34,14),vec3(108,38,13),vec3(77,41,10),vec3(3,30,11),vec3(122,28,12));
bool streaked(vec2 P,const vec3 s[8]){for(int i=0;i<8;i++){vec2 e=normalize(vec2(.55,.84));if(limb(P,s[i].xy,s[i].xy+e*s[i].z,.55,.95))return true;}return false;}
// Rain for the ink: a few long strokes, not a screen of dots. Frozen when FT is.
float gale(vec2 uv,float t){
    return max(fxRainSheet(uv,t,.75,PIX*13.,PIX*13.,4.6,.80,.36,3.),fxRainSheet(uv,t,.62,PIX*27.,PIX*24.,8.,1.05,.50,9.));
}
// Shot 0. The storm comes over like a breaking wave: heads of cloud roll down
// its face, turn under at the lip and are drawn back into the dark.
// Returns tone and cover.
vec2 TIP;
vec2 lipPath(float s){                                  // 0 high on the face, .5 the tip, 1 far back underneath
    vec2 a=mix(vec2(.62,.66),vec2(.13,.26),sat(s*2.8)),b=vec2(.10,.02),c=mix(vec2(.24,-.10),vec2(1.0,-.16),sat((s-.62)*2.7));
    return mix(mix(a,b,ease(.22,.50,s)),c,ease(.48,.72,s));
}
vec2 wave(vec2 uv){
    vec2 q=uv-TIP;if(q.x<-.25)return vec2(0);
    vec2 w=(vec2(noise(q*6.+T*.3),noise(q*6.+9.-T*.3))-.5)*.05;
    fxClear(PIX);
    float n=11.,go=T*.55;
    for(int i=0;i<11;i++){
        float s=(float(i)+fract(go))/n,id=float(i)-floor(go);
        vec2 r=hash2(vec2(id,3.7));
        float big=mix(.20,.105,bump(.0,.5,.55,1.,s))*(.85+.4*r.x)*ease(0.,.06,s);
        fxBall(q+w,lipPath(s)+(r-.5)*.05,big,id,-s*5.);
    }
    float body=max(step(0.,fxH),fxIn(max(min(length((q+w-vec2(1.2,.40))/vec2(1.,.62))-.98,length((q+w-vec2(.62,.14))/vec2(.46,.22))-1.),-.10-q.y),PIX));
    // the plates it is stacked from, three long cuts that follow the lip round
    float d=9.,at=0.;vec2 u=lipPath(.12),z=q+w*.8;
    for(int i=1;i<=14;i++){
        vec2 v=lipPath(.12+.80*float(i)/14.),e=v-u,g=z-u;float h=sat(dot(g,e)/dot(e,e)),k=length(g-e*h);
        if(k<d){d=k;at=(float(i-1)+h)/14.;}
        u=v;
    }
    float cut=0.;
    for(int i=0;i<3;i++){
        float f=float(i),a0=.10+.09*f,a1=(i==2?.42:.88-.10*f)+.04*sin(T+f);
        float x=remap(a0,a1,at),wd=(.028-.005*f)*pow(sin(PI*x),.6)*(.55+.8*noise(at*9.-T*.9+f*5.));
        cut=max(cut,fxIn(abs(d-.052-.066*f-.02*noise(at*6.-T*.7+f*9.))-wd,PIX)*step(.002,x)*step(x,.998)*step(0.,dot(z-lipPath(.5),vec2(1,.25))));
    }
    return vec2(cut,body);
}
void shoot(vec2 uv){
    Cam c;vec3 l;
    if(SHOT==0){
        uv+=shake(.004,3.);
        X=T*2.1+3.;
        c=lens(vec3(-X-1.9-T*.15,.9,-34.),vec3(-X-1.9-T*.15,4.7,0),2.7,-.03+.03*U);l=normalize(vec3(-.9,.25,-.4));
        vec3 rd=ray(c,uv);
        INK=1.;
        TIP=vec2(mix(.62,-1.25,ease(-.12,1.05,U)),mix(.13,.02,U));
        // the wall of rain
        float e=TIP.x+mix(.62,.50,U)+.40*(uv.y+.25)+.16*(noise(uv.y*3.+T*1.3)-.5)+.08*(noise(uv.y*9.-T*2.)-.5);
        if(uv.x>e)INK=0.;
        vec2 s=wave(uv);INK=mix(INK,s.x,s.y);
        PEOPLE_PX=wgPx=bsPx=footprint(34.);wgThru=1.15;
        float ax=-X+3.9,ix=-X+5.7,jx=-X-9.9;vec3 hold=vec3(-X+4.85,roll(ax)+.85,-.6)/BIG;
        CASTN=3;CAST[0]=stage(WHO_JONAH,poseHaul(gait(WHO_JONAH,X,.60)),vec3(jx,roll(jx)-.42,-.9)/BIG,PI);
        vec3 aa=vec3(ax,roll(ax)-.42,-.6)/BIG,ia=vec3(ix,roll(ix)-.42,-.6)/BIG;
        CAST[1]=stage(WHO_ADA,poseRun(T*1.7),aa,PI);
        CAST[1]=stage(WHO_ADA,doReach(poseRun(T*1.7),vec4(into(CAST[1],hold),1),true),aa,PI);
        CAST[2]=stage(WHO_IDA,poseRun(T*2.1+.4),ia,PI);
        CAST[2]=stage(WHO_IDA,doReach(poseRun(T*2.1+.4),vec4(into(CAST[2],hold),1),false),ia,PI);
        float t=march(c.ro,rd,29.,60.);
        if(t>0.){
            vec3 p=c.ro+rd*t,n=normal(p,.02);DEPTH=t;
            if(M==GROUND)INK=0.;
            else if(M<10)INK=paintWagon(n,rd,normalize(vec3(-.3,.3,1.)),1.,footprint(t),0.);
            else INK=0.;
        }
        INK*=step(T,SEC-.14);
        return;
    }
    if(SHOT==1){
        // eyes first, then the lamp of God, then what he does about it
        float see=glide(.62,.95,T),on=step(.42,T)*step(T,.50)+step(.60,T)*step(T,1.10)+step(1.38,T)*step(T,1.66);
        uv+=shake(.010,5.);
        F=face();TURN=1.20+.16*see;F.wet=T>.419&&T<.51?0.:1.;F.wind=.9;F.breath=.5+.5*sin(T*7.);
        F.brow=mix(-.9,.9,see);F.lid=.10*(1.-see)+blink(T,.12);
        F.gaze=vec2(mix(-.18,.42,glide(.62,.78,T)),mix(-.05,.42,glide(.66,.92,T)));
        F.pitch=.16*glide(.80,1.5,T);F.yaw=.10*see;
        l=normalize(vec3(.55,.12,-.75));
        faceLamp(l,TURN);
        vec3 at=vec3(.0,.10+.05*see,0);c=lens(at+vec3(0,0,-9.),at,7.6+.7*U,.05);
        vec3 rd=ray(c,uv);
        float t=march(c.ro,rd,3.,14.);INK=0.;
        if(t>0.){
            vec3 p=c.ro+rd*t,n=normal(p,.004);DEPTH=t;
            float sh=on*faceShadow(p,n,l,14.)*faceCrease(p,n,.16);
            ID=M==FFELT||M==FSTEEL?2.:1.;RIM=M==FFELT&&noise(p.x*2.7+4.)>.38?1.:0.;
            INK=paintFace(n,rd,l,sh,footprint(t),.03);
        }
        // until he has seen it his eyes are two slits, and slits are drawn, not lit
        if(T<.82){
            float wide=glide(.60,.82,T);vec3 piv=vec3(-.28,-1.05,0);
            vec2 P=panel(uv),far=P-onFace(c,F,vec3(.88,0.,-.40),piv),near=P-onFace(c,F,vec3(.88,0.,.40),piv);
            far.x-=2.5*wide;
            if(length(far*vec2(1.,1.4))<14.){RIM=0.;INK=almond(rot(-.05)*far,mix(8.5,9.5,wide),mix(3.6,4.8,wide),mix(3.,3.8,wide),mix(-1.2,4.,wide),3.1);}
            if(on<.5&&length(near*vec2(1.,1.4))<16.){RIM=0.;INK=almond(rot(.05)*near,10.,3.9,3.2,-1.6,3.3);}
        }
        INK*=step(T,SEC-.12);
        return;
    }
    if(SHOT==2){
        float a=.13,b=.44,on=step(a,T)*step(T,a+.13)+step(b,T)*step(T,b+.36);
        FT=T<b-.05?a+.12*(T-a):b+.12*(T-b);
        uv+=shake(.012,9.);
        c=lens(vec3(-7.6+.3*U,.30,-6.6),vec3(-7.3+.2*U,2.0,0),1.50+.12*U,-.07);
        vec3 rd=ray(c,uv);l=normalize(vec3(-.3,.5,.8));
        bsPx=PEOPLE_PX=footprint(6.6);wgPx=footprint(8.);
        // first he has hold of the ox, then the ox has hold of him
        bool lost=T>b-.05;vec3 at=vec3(-10.0+(lost?.25:0.),0,-.2),MUZZLE=vec3(-6.9,lost?3.1:2.6,-.2);
        Pose h=poseStand(0.);h.wind=2.;h.look=vec3(0,.35,0);
        if(lost){h.hip=vec3(.10,.03,0);h.lean=.30;h.fr=vec3(-.22,.10,-.10);h.fl=vec3(-.02,.05,.12);h.toe=vec2(.9,.6);h.lag=vec3(.22,.05,0);ROPE=at+vec3(.62,1.72,0);}
        else{h.hip=vec3(-.34,-.20,0);h.lean=-.62;h.fr=vec3(.42,0,-.12);h.fl=vec3(.16,0,.14);h.lag=vec3(.16,.05,0);ROPE=at+vec3(.36,1.30,0);}
        CASTN=1;Body b0=stage(WHO_JONAH,h,at,0.);
        h.hr=vec4(into(b0,ROPE),1);h.hl=vec4(into(b0,ROPE+normalize(MUZZLE-ROPE)*.22),1);
        CAST[0]=stage(WHO_JONAH,h,at,0.);
        INK=on;
        float t=march(c.ro,rd,.3,40.);
        if(t>0.){
            vec3 p=c.ro+rd*t,n=normal(p,.004);DEPTH=t;
            INK=0.;
        }
        // the ox, and the line between them. He goes up on the second stroke
        vec2 P=panel(uv);float up=lost?1.+.10*(T-b):.35;
        vec2 hd=panel(toScreen(c,ROPE).xy),mz=oxHung(vec2(54,25),up);
        if(P.y>mix(56.5,60.5,ease(0.,66.,P.x))-4.5*ease(106.,130.,P.x)+1.2*noise(P.x*.09))INK=0.;
        if(bent(P,hd,mix(hd,mz,.5)+vec2(0,1.5),mz,.8,.8))INK=0.;
        int o=wildOx(P,up,lost?T:T*.5);if(o>0)INK=float(o-1);
        // no streak may cross him, or the horns and the rope stop being horns and a rope
        INK=on>.5?(streaked(P-vec2(6.,9.)*(lost?T-b:T-a),STRA)&&o==0?0.:INK):gale(uv,T);SPECK=1.;
        return;
    }
    if(SHOT==3){
        float a=.10,b=.42,on=step(a,T)*step(T,a+.13)+step(b,T)*step(T,b+.38);
        FT=T<b-.05?a+.12*(T-a):b+.5+.12*(T-b);wgTorn=T<b-.05?.45:1.;
        uv+=shake(.012,9.);
        bool bare=wgTorn>.9;
        c=lens(vec3(-3.6+.3*U,.55,-4.6),vec3(.0+.1*U,2.15,0),1.34,.06);
        vec3 rd=ray(c,uv);l=normalize(vec3(-.50,.42,-.62));
        wgPx=bsPx=PEOPLE_PX=footprint(6.);wgInk=.8;CASTN=0;
        INK=0.;
        if(on>.5&&bare){
            float g=T-b;vec2 P=panel(uv),B=rot(-.045)*vec2(P.x-41.,58.-P.y);
            int k=bareWagon(B,1.,4,3.4+1.2*sin(T*17.),.25);if(k>0)INK=float(2-k);
            k=roofGone(B-vec2(26.,35.)-vec2(5.,1.)*g,T);if(k>0)INK=float(2-k);
            if(streaked(P-vec2(6.,9.)*g,STRB))INK=1.;
            // the wet ground, a few level strokes that thin out at the ends
            if(k==0)for(int i=0;i<4;i++){float f=float(i);vec2 e=(P-vec2(20.+31.*f+4.*hash(f),59.5+1.6*hash(f+7.)))/vec2(15.+6.*hash(f+2.),1.3);if(dot(e,e)<1.)INK=1.;}
        }else if(on>.5){
            float t=march(c.ro,rd,.3,40.);
            if(t>0.){
                vec3 p=c.ro+rd*t;float px=footprint(t);vec3 n=normal(p,max(.003,px*.12));DEPTH=t;
                float sh=shadow(p+n*.01,l,.03,6.,18.);
                if(M==GROUND)INK=.95*sh*step(.62,noise(p.xz*vec2(.5,1.9)+9.));
                else INK=paintWagon(n,rd,l,sh,px,.03);
            }
        }
        if(on<.5||!bare)INK=max(INK,gale(uv,on<.5?T:FT));SPECK=1.;
        return;
    }
    if(SHOT==4){
        float a=.12,b=.50,on=step(a,T)*step(T,a+.16)+step(b,T)*step(T,b+.52);
        bool up=T>b-.06;float g=glide(b+.05,b+.40,T);
        FT=T;F=face();TURN=.92;F.wind=1.;F.breath=.5+.5*sin(T*8.);
        F.pitch=up?.02+.16*g:-.22;F.roll=up?.0:.10;F.lid=up?0.:.96;F.brow=up?.5+.5*g:-.2;F.mouth=up?.35+.65*g:-.2;F.gaze=up?vec2(.10,.05+.36*g):vec2(0,-.2);
        BLOOM=vec3(-.92,-1.30+.06*g,-1.75);
        l=normalize(vec3(-.40,.18,-.85));faceLamp(l,TURN);
        uv+=shake(.010,8.);
        vec3 at=vec3(-.10,-.30,0);c=lens(at+vec3(0,-.3,-9.),at,3.55+.25*U,.06);
        vec3 rd=ray(c,uv);INK=0.;
        if(on>.5){
            float t=march(c.ro,rd,3.,14.);
            if(t>0.){
                vec3 p=c.ro+rd*t,n=normal(p,.004);DEPTH=t;ID=M>=80?2.:1.;
                if(M==PETAL)INK=1.;else if(M==HEART||M>=90)INK=M>=90?1.:0.;
                else if(M==FIST)INK=step(.35,dot(n,l));
                else INK=paintFace(n,rd,l,faceShadow(p,n,l,14.)*(up?faceCrease(p,n,.09):1.),footprint(t),.03);
                if(!up&&M==FINK&&dot(Q,Q)<.12)INK=1.;                    // her lids are drawn, further down
                RIM=M==PETAL||M==FIST?-1.:0.;
            }
        }
        if(on>.5&&!up){                                      // screwed shut against the rain: two short lids, two lashes each
            vec3 piv=vec3(-.22,-.85,0);
            vec2 P=panel(uv),n=P-onFace(c,F,vec3(.86,-.02,.36),piv),f=P-onFace(c,F,vec3(.86,-.02,-.36),piv);
            if(bent(n,vec2(-4.5,-1.),vec2(0.,3.6),vec2(5.,-1.4),.8,1.1)||limb(n,vec2(3.,1.),vec2(5.6,3.4),.75,.5)||limb(n,vec2(.2,1.6),vec2(1.2,4.4),.75,.5))INK=0.;
            if(bent(f,vec2(-3.2,-1.2),vec2(-.6,3.),vec2(3.,-1.),1.,.8)||limb(f,vec2(-1.6,.8),vec2(-3.2,3.),.7,.5))INK=0.;
        }
        INK=max(INK,gale(uv,on>.5?(up?b:a):T));SPECK=1.;
        return;
    }
    if(SHOT==5){
        // Dark. One stroke for them, and a cloud with something hanging out of it. Dark.
        // Then it is down, and the last stroke stays on, and on
        float a=.36,b=.94,e=2.44;
        float on=step(a,T)*step(T,a+.23)+step(b,T)*step(T,b+.10)+step(b+.16,T)*step(T,e);
        bool down=T>b-.05;float g=max(T-b,0.);
        float cx=3.+.8*T,drag=max(T-1.55,0.);X=cx-1.5*drag*drag;uv+=shake(.008,7.);
        c=lens(vec3(-cx-1.0,.9,-34.),vec3(-cx+3.2,5.2,0),2.35+.08*U,.02);
        vec3 rd=ray(c,uv);vec2 P=panel(uv);
        PEOPLE_PX=wgPx=bsPx=footprint(34.);
        float jx=-X-8.8;Pose h=poseHaul(gait(WHO_JONAH,X,.60));h.lean=.75;h.wind=2.;h.hip=vec3(.10,-.16,0);h.fr=vec3(-.52,.0,-.1);h.toe=vec2(1.,0);h.fl=vec3(.38+.06*sin(T*5.),0,.1);h.lag=vec3(-.25,.10,0);h.look=vec3(0,-.1,0);
        CASTN=1;CAST[0]=stage(WHO_JONAH,h,vec3(jx,roll(jx)-.24,-.6)/1.75,PI);HOLD=outof(CAST[0],handR(CAST[0]))*1.75;
        if(on<.5){INK=gale(uv,T)*step(T,SEC-.26);SPECK=1.;return;}
        int k=twister(P,T,down?(T<b+.13?.86:1.05):.34+.25*(T-a));
        INK=k==1?0.:1.;
        if(down&&T>b+.13){int o=loot(P,T);if(o>0&&k==0)INK=float(o-1);if(torn(P,T))INK=0.;}
        // the wagon, its tail coming off the ground, and the ox who will not let go of it
        vec2 w=panel(toScreen(c,vec3(-X+1.6,roll(-X)-.24,0)).xy);
        float lift=down?.04+.025*sin(T*9.)+.15*ease(b+.4,e,T):.02;
        vec2 B=vec2(P.x-w.x,w.y-P.y),W=vec2(-8.,0.)+rot(lift)*(B-vec2(-8.,0.));
        int o=farWagon(W,1.8+.7*sin(T*15.),PI*.25,T);if(o>0)INK=float(o-1);
        if(farOx(B-vec2(-33.,0.),T))INK=0.;
        if(P.y>EARTH+.6-.02*(P.x-64.)+.7*sin(P.x*.05+1.))INK=0.;
        float t=march(c.ro,rd,29.,60.);
        if(t>0.)INK=0.;
        return;
    }
}
#include "head.glsl"
