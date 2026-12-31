// CARDS. Ten views from the road for the engraver. tools/saloon/cards.py puts a
// `#define CARD n` on top (the number of the place in the game) and shoots each one
// once, in small tiles. Nothing here is a picture yet: every sample says how much
// light it gets, what it is, how far off, which way it faces and which way a burin
// would run over it. The engraver does the rest.
//   oInk    light 0..1, how dark the thing itself is, KEY (what it is made of), shade term
//   oDepth  metres
//   oNorm   normal, and a label that keeps the lines of one thing out of the next
//   oDir    the burin's way on the plate (x, y), grass 0..1, size of a stroke
#define PEOPLE_MAX 6
#include "core.glsl"
layout(location=2) out vec4 oNorm;
layout(location=3) out vec4 oDir;
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "wild.glsl"
#include "land.glsl"
#include "build.glsl"
#include "nature.glsl"
uniform sampler2D WORDS;                              // eight lines of lettering, one under the other
uniform vec2 AT,ALL;                                   // this tile's corner and the whole plate, in samples

// what a thing is made of, for the colourist
const int SKY=0,CLOUD=1,GRASS=2,EARTH=3,STONE=4,FAR=5,LEAF=6,WATER=7,FOAM=8,SAIL=9,TIMBER=10,HIDE=11,PALE=12,DARKHIDE=13,FLESH=14,RED=15,BLUE=16,OCHRE=17,FELT=18,BRICK=19,LIME=20,SHAKE=21,FLAG=22,SNOW=23,STEEL=24,STEAM=25,ROOFRED=26;
const int SOIL=100,PLAIN=101,TREE=102,BARK=103,CONE=104,ISLE=105,MUD=106,WET=107,BRK=108,TRIM=109,PANE=110,HILL=111,LODGE=112,POLE=113,BUSH=114,SLAB=115,SKULL=116,SPRAY=117,PLANK=118;

Cam C;vec3 L;                                          // the lens and the sun
float A=1.,GR=0.,SZ=1.;int KEY=0;vec3 WAY=vec3(0);     // what paint() says of a surface
#if CARD==16||CARD==17
float HAZE=900.;
#else
float HAZE=2600.;
#endif
vec3 AX=vec3(1,0,0);                                   // which way the last thing hit is heading
#define HEADS(call,a) {float d0=D;call;if(D<d0)AX=vec3(cos(a),0,sin(a));}

// The library has its own step and stops early; a plate this big wants the exact edge.
float reach(vec3 ro,vec3 rd,float tmin,float tmax){
    float t=tmin,k=.6/(FOC*ALL.x*.5);
    for(int i=0;i<460;i++){
        float d=map(ro+rd*t);if(d<k*t){map(ro+rd*t);return t;}
        t+=d*.80;if(t>tmax)break;
    }
    return -1.;
}
float soft(vec3 p,vec3 l,float tmax,float k){
    int m=M;vec3 q=Q;float r=1.,t=.03;
    for(int i=0;i<90;i++){float d=map(p+l*t);r=min(r,.5+.5*k*d/t);if(r<.02||t>tmax)break;t+=clamp(d,.02+t*.01,tmax*.10);}
    M=m;Q=q;r=sat(r);return r*r*(3.-2.*r);
}
vec3 yaw(vec3 p,float a){p.xz=rot(a)*p.xz;return p;}   // +x of the thing then points along (cos a, sin a) in x, z
float lie(vec2 p);                                      // height of the ground, card by card
// Into the space of a thing that stands at `at` and heads along a, on whatever slope is there.
vec3 onto(vec3 p,vec2 at,float a,float half_){
    vec2 d=vec2(cos(a),sin(a))*half_;float f=lie(at+d),b=lie(at-d);
    p-=vec3(at.x,(f+b)*.5,at.y);p=yaw(p,a);p.xy=rot(atan(f-b,2.*half_))*p.xy;return p;
}
void wagonFar2(vec3 p){wagon(p,1.,0.,.3);}
// The hood of a wagon lashed down on a raft.
void raftHood(vec3 p){vec3 q=p-vec3(.2,-.85,0);float b=sdBox(q-vec3(0,2.2,0),vec3(2.6,1.6,1.3));if(b>.5){put(b,CANVAS,p);return;}float t=wgTongue;wgTongue=0.;wagon(q,0.,0.,.3);wgTongue=t;}
// A round-headed tree: trunk, boughs and heaps of leaves that catch the light one by one.
void leafy(vec3 p,float h,float w,float seed){
    float b=sdEll(p-vec3(0,h*.62,0),vec3(w,h*.46,w)*1.12);
    if(b>h*.15&&length(p.xz)>h*.09){put(b,TREE,p);return;}
    vec3 q=p;q.x+=.05*h*sin(p.y/h*3.+seed);
    put(sdLimb(q,vec3(0,-.3,0),vec3(0,h*.55,0),h*.034,h*.016)*.8,BARK,q);
    put(sdLimb(q,vec3(0,h*.3,0),vec3(w*.5,h*.62,.1*w),h*.017,h*.008)*.8,BARK,q);
    put(sdLimb(q,vec3(0,h*.34,0),vec3(-w*.5,h*.66,-.2*w),h*.016,h*.008)*.8,BARK,q);
    float d=1e3;
    for(int i=0;i<11;i++){
        vec3 k=hash3(vec3(float(i),seed,3.));float a=TAU*(float(i)/11.+.3*k.x),y=.36+.56*k.y,r=w*.72*sqrt(max(0.,1.-pow((y-.60)/.42,2.)));
        vec3 c=vec3(cos(a)*r*(.35+.6*k.z),y*h,sin(a)*r*(.35+.6*k.z));
        d=smin(d,length((p-c)*vec3(1,1.25,1))-w*(.27+.20*k.z),w*.10);
    }
    if(d<w*.4){float g=h*.055;d+=1.25*g*(natPuffs(p/g*.62+seed)*-1.+.55)+.50*g*(noise(p/g*1.9)-.5);}
    put(d*.62,TREE,p);
}
// Fir or cedar: boughs in ragged tiers, thin at the top.
void pine(vec3 p,float h,float w,float seed){
    float b=max(length(p.xz)-w*1.2,abs(p.y-h*.5)-h*.56);
    if(b>h*.10){put(b,CONE,p);return;}
    vec3 q0=p;p.x+=.012*h*sin(p.y/h*4.+seed);
    float y=p.y/h,a=atan(p.z,p.x),r=length(p.xz);
    put(max(r-h*.014,p.y-h*.9)*.8,BARK,p);
    float n=13.,u=y*n+.9*noise(vec2(a*1.6+seed*3.,seed))+.35*sin(a*3.+seed*5.)+r/w*1.1,i=floor(u),f=u-i;
    float k=max(1.-y,0.),arm=noise(vec2(a*3.+i*2.3,i+seed));
    float R=w*pow(k,.85)*(.50+.62*(1.-f)*(.5+arm))*(.72+.5*hash(i+seed))+.004*h;
    R*=smoothstep(.07,.15,y);
    float d=(r-R)*.40+min(.10*w,R*.5)*(noise(p/h*38.+seed)-.5)+min(.05*w,R*.3)*(noise(p/h*95.)-.5);
    put(max(d,max(p.y-h,h*.07-p.y)),CONE,q0);
}
// Sage and greasewood, a hummock of twigs.
void sage(vec3 p,float s,float seed){
    float b=length(p-vec3(0,s*.35,0))-s*.9;if(b>s*.5){put(b,BUSH,p);return;}
    float d=sdEll(p-vec3(0,s*.32,0),vec3(s*.62,s*.44,s*.55));
    d+=s*.30*(noise(p/s*5.+seed)-.5)+s*.22*(noise(p/s*13.+seed)-.5);
    put(d*.55,BUSH,p);
}
void boulder(vec3 p,vec3 s,float seed){
    float b=sdEll(p,s*1.25);if(b>s.x*.4){put(b,SLAB,p);return;}
    float d=sdEll(p,s)+.30*s.y*(noise(p/s.y*1.3+seed)-.5)+.10*s.y*(noise(p/s.y*4.1+seed)-.5);
    vec3 q=p;q.xz=rot(seed)*q.xz;d=smax(d,q.x-s.x*.72,.08*s.x);d=smax(d,-q.z*.8+q.y*.5-s.y*.75,.08*s.x);
    put(d*.7,SLAB,p);
}
vec3 rot2x(vec3 p,float a){p.xy=rot(a)*p.xy;return p;}
// Lettering cut or painted on a face: q runs 0..1 along the line and up it.
float word(vec2 q,float row){if(q.x<0.||q.x>1.||q.y<0.||q.y>1.)return 0.;return texture(WORDS,vec2(q.x,(row+1.-q.y)/8.)).r;}
// ---- what people built -------------------------------------------------
// Windows on a wall: u along it, v up it, d how far in front of it.
void panes(vec3 q,vec2 s,int m){           // q.xy from the middle of a window, q.z out of the wall
    put(max(sdBox(q.xy,s+.10),abs(q.z)-.07),TRIM,q);
    float g=max(sdBox(q.xy,s),abs(q.z)-.085);
    g=max(g,.035-min(abs(q.x),min(abs(q.y-s.y*.33),abs(q.y+s.y*.33))));
    put(g,PANE,q);
}
// A shop on the square. Front at x=0 facing +x, w half its width, h to the eaves, dp half its depth.
void shop(vec3 p,float w,float h,float dp,int wall,float seed,float row){
    float b=sdBox(p-vec3(-dp+1.2,h*.6,0),vec3(dp+1.6,h*.75,w+.4));if(b>2.){put(b,wall,p);return;}
    vec3 q=p-vec3(-dp,0,0);
    float S=.62,roof=(q.y-(h+S*w-S*abs(q.z)))*.85;
    put(max(sdBox(q-vec3(0,h*.5+1.,0),vec3(dp,h*.5+3.,w)),roof)*.9,wall,vec3(p.x+p.z,p.y,seed));
    put(max(max(abs(roof-.08)-.08,abs(q.x)-dp-.1),abs(q.z)-w-.25)*.9,B_SHAKE,q);
    float step_=hash(seed)>.5?.8*step(abs(p.z),w*.55):0.;                // the false front
    put(sdBox(p-vec3(.05,h*.5+.6,0),vec3(.12,h*.5+.9+step_,w+.05))*.9,wall,vec3(p.z,p.y,seed));
    put(sdBox(p-vec3(.12,h+1.5+step_,0),vec3(.26,.10,w+.15)),TRIM,p);
    float c=clamp(floor(p.z/2.1+.5),-floor((w-.8)/2.1),floor((w-.8)/2.1));
    if(h>4.5)panes(vec3(p.z-c*2.1,p.y-h+1.15,p.x-.17),vec2(.42,.72),0);
    if(abs(c)<.5)panes(vec3(p.z,p.y-1.15,p.x-.17),vec2(.55,1.15),0);else panes(vec3(p.z-c*2.1,p.y-1.5,p.x-.17),vec2(.62,.66),0);
    // the porch over the boards
    put(sdBox(rot2x(p-vec3(1.25,3.05,0),.16),vec3(1.35,.07,w+.1)),B_SHAKE,p);
    float n=floor(w/1.6),k=clamp(floor(p.z/(w/n)+.5),-n,n);
    put(sdBox(p-vec3(2.4,1.4,k*(w-.15)/n),vec3(.08,1.5,.08)),TRIM,p);
    put(sdBox(p-vec3(1.25,.12,0),vec3(1.4,.12,w)),PLANK,p);
    if(row>=0.){vec3 s=p-vec3(.24,h>4.5?3.75:3.9,0);put(sdBox(s,vec3(.05,.34,w*.72)),TRIM,vec3(s.z/(w*1.44)+.5,s.y/.68+.5,40.+row));}
}
// The court house: brick, two floors, a hipped roof and a cupola. Front faces +x.
void courthouse(vec3 p){
    float b=sdBox(p-vec3(0,8.,0),vec3(8.4,9.5,9.4));if(b>2.5){put(b,BRK,p);return;}
    vec3 a=abs(p);
    put(sdBox(p-vec3(0,3.7,0),vec3(6.5,4.1,7.5)),BRK,vec3(p.x+p.z,p.y,0));
    put(sdBox(p-vec3(0,7.85,0),vec3(6.95,.22,7.95)),TRIM,p);
    put(sdBox(p-vec3(0,.35,0),vec3(6.7,.45,7.7)),B_STONE,p);
    float r=max(max((a.x-7.1)*.5+(p.y-8.)*.86,(a.z-8.1)*.5+(p.y-8.)*.86),7.9-p.y);put(max(r,p.y-11.2),B_SHAKE,vec3(p.x+p.z,p.y,0));
    float z=clamp(floor(p.z/2.8+.5),-2.,2.),x=clamp(floor(p.x/2.8+.5),-2.,2.);
    for(int i=0;i<2;i++){
        float y=i==0?2.1:5.7;
        if(!(i==0&&abs(z)<.5))panes(vec3(p.z-z*2.8,p.y-y,a.x-6.52),vec2(.52,1.0),0);
        panes(vec3(p.x-x*2.8,p.y-y,a.z-7.52),vec2(.52,1.0),0);
    }
    put(sdBox(vec3(p.x-6.5,p.y-1.5,p.z),vec3(.12,1.5,.85)),PANE,p);put(sdBox(vec3(p.x-6.45,p.y-1.75,p.z),vec3(.11,1.75,1.1)),TRIM,p);
    for(int i=0;i<2;i++)put(sdBox(p-vec3(6.9+.4*float(i),.42-.2*float(i),0),vec3(.5,.18,1.9-.0*float(i))),B_STONE,p);
    vec3 c=p-vec3(0,11.2,0);
    put(sdBox(c-vec3(0,.6,0),vec3(1.9,1.0,1.9)),TRIM,c);
    put(sdBox(c-vec3(0,1.65,0),vec3(2.15,.12,2.15)),TRIM,c);
    float o=max(max(abs(c.x),abs(c.z)),(abs(c.x)+abs(c.z))*.7071);
    put(max(o-1.35,abs(c.y-2.9)-1.2),TRIM,c);
    float m=min(abs(c.x),abs(c.z)),k=max(abs(c.x),abs(c.z));put(max(max(abs(k-1.35)-.05,m-.30),abs(c.y-2.9)-.8),PANE,c);
    put(max(o-1.62,abs(c.y-4.15)-.10),TRIM,c);
    put(max(sdEll(c-vec3(0,4.2,0),vec3(1.4,1.5,1.4)),4.2-c.y),B_SHAKE,c);
    put(sdCap(c,vec3(0,5.6,0),vec3(0,7.1,0),.05),B_IRON,c);put(sdSphere(c-vec3(0,6.2,0),.17),B_IRON,c);
}
// A lodge of hides on its poles, smoke flaps open.
void lodge(vec3 p,float h,float a){
    float b=sdBox(p-vec3(0,h*.65,0),vec3(h*.6,h*.72,h*.6));if(b>1.){put(b,LODGE,p);return;}
    p=yaw(p,a);vec3 q=p;q.x+=.10*p.y;
    float an=atan(q.z,q.x),r=length(q.xz),R=h*.44*(1.-p.y/(h*1.06))+.03*h;
    float seam=cos(an*7.);r+=.012*h*seam*(1.-p.y/h);
    float d=max((r-R)*.88,max(p.y-h,-.05-p.y));
    d=max(d,-max(max(abs(q.z)-.10*h*(1.-p.y/(h*.42)),p.y-h*.36),-q.x));  // the door
    d=max(d,-max(max(abs(q.z)-.05*h,h*.80-p.y),-q.x));
    put(d,LODGE,vec3(an,p.y/h,0));
    float k=TAU/7.,i=floor(an/k+.5);vec2 e=vec2(cos(i*k),sin(i*k));
    vec3 top=vec3(0,h*1.02,0);put(sdLimb(q,top-vec3(e.x,2.2,e.y)*h*.10,top+vec3(e.x*.13,.26+.06*hash(i+h),e.y*.13)*h,.045,.03),POLE,p);
}
// How the burin goes over each material, and how dark the material is.
void paint(vec3 p,vec3 n,vec3 rd,float t){
    vec3 up=vec3(0,1,0),level=cross(n,up),fall=up-n*n.y;
    if(dot(level,C.r)<0.)level=-level;
    A=.9;GR=0.;SZ=1.;WAY=level+C.r*.02;KEY=EARTH;
    if(M==CANVAS){A=1.;KEY=SAIL;WAY=cross(n,AX);}
    else if(M==HOLLOW){A=.42;KEY=SAIL;}
    else if(M==WOOD||M==WG_KEG||M==WG_SPOKE){A=M==WG_SPOKE?.50:.62;KEY=TIMBER;}
    else if(M==IRON||M==WG_DARK){A=.25;KEY=STEEL;}
    else if(M==WG_ROLL){A=.7;KEY=OCHRE;}
    else if(M==PCOAT){A=.34;KEY=BLUE;}else if(M==PHAT){A=.40;KEY=FELT;}else if(M==PSKIN){A=.86;KEY=FLESH;}
    else if(M==PHAIR){A=.28;KEY=FELT;}else if(M==PLINEN){A=.97;KEY=SAIL;}else if(M==PCALICO){A=.60;KEY=RED;}
    else if(M==PLEATHER){A=.30;KEY=FELT;}else if(M==PWOOD){A=.5;KEY=TIMBER;}else if(M==PPITCH){A=.05;KEY=STEEL;}
    else if(M==OXHIDE||M==HORSEHIDE){
        float coat=floor((Q.z+4.)/8.);bool leg=Q.x>=30.;
        A=coat==0.?.92:coat==1.?.42:noise(vec2(Q.x*2.6+3.1,Q.y*2.6+(Q.z-coat*8.>0.?7.:1.7)))>.5?.95:.38;
        KEY=coat==1.?HIDE:A>.6?PALE:HIDE;
    }
    else if(M==HORN){A=.8;KEY=PALE;}else if(M==BEASTEYE){A=.05;KEY=STEEL;}else if(M==YOKE){A=.6;KEY=TIMBER;}else if(M==CHAIN||M==TACK){A=.2;KEY=STEEL;}
    else if(M==MANE){A=.2;KEY=DARKHIDE;}else if(M==RIDER){A=Q.x>10.?.42:.8;KEY=Q.x>10.?BLUE:OCHRE;}
    else if(M==WHIDE||M==WPALE){A=.50;KEY=HIDE;}else if(M==WSHAG){A=.24;KEY=DARKHIDE;SZ=.8;}else if(M==WHORN){A=.55;KEY=STEEL;}else if(M==WDARK||M==WEYE){A=.10;KEY=STEEL;}
    else if(M==SPIRE||M==DOME||M==CRAG||M==SLAB||M==BASALT){A=M==BASALT?.58:.86;KEY=STONE;WAY=mix(level,fall,smoothstep(.15,.6,length(fall)));}
    else if(M==FIR||M==CONE){A=.40;KEY=LEAF;SZ=.8;}else if(M==TREE){A=.55;KEY=LEAF;SZ=.8;}else if(M==BUSH){A=.58;KEY=LEAF;SZ=.7;}
    else if(M==BARK){A=.45;KEY=TIMBER;}
    else if(M==B_LOG||M==PLANK){A=.60;KEY=TIMBER;}else if(M==B_SHAKE){A=.55;KEY=SHAKE;}else if(M==B_STONE){A=.7;KEY=STONE;}
    else if(M==B_CLOTH){A=.92;KEY=SAIL;}else if(M==B_IRON){A=.2;KEY=STEEL;}else if(M==B_LIME||M==TRIM){A=.97;KEY=LIME;}
    else if(M==B_GLOW||M==PANE){A=.10;KEY=STEEL;}else if(M==B_SPILL){A=1.;KEY=FOAM;}else if(M==B_SOD){A=.7;KEY=EARTH;}
    else if(M==BRK){A=.60;KEY=BRICK;}else if(M==LODGE){A=.95;KEY=SAIL;}else if(M==POLE){A=.35;KEY=TIMBER;}else if(M==SKULL){A=1.;KEY=PALE;}
    else if(M==SPRAY){A=1.;KEY=FOAM;}else if(M==WET){A=.74;KEY=WATER;WAY=C.r;SZ=.9;}
    else if(M==SOIL||M==SOD){A=.84;KEY=GRASS;GR=1.;WAY=C.r+level*3.;}
    if(M<=9)SZ=.74;else if(M<=19)SZ=.60;else if(M>=30&&M<=39)SZ=.64;else if(M>=40&&M<=49)SZ=.62;
    if(M>=30&&M<=39||M==WHIDE)WAY=abs(n.y)>.75?AX+.01*level:mix(cross(n,AX),level,(M==OXHIDE||M==HORSEHIDE)&&Q.x>=30.?1.:.25);
    if(M==TRIM&&Q.z>=40.&&word(Q.xy,Q.z-40.)>.5){A=.08;KEY=STEEL;M=PANE;}
}

// ---- sky ---------------------------------------------------------------
// Heaped clouds a few kilometres off, over a sky that is darkest overhead.
float skyTone(vec3 rd,vec4 heaps[5],int n,float top,out int key){
    key=SKY;float v=mix(.93,top,smoothstep(.02,.62,rd.y/length(rd.xz)));
    float near=1e9;
    for(int i=0;i<n;i++){
        float t;vec3 at=vec3(heaps[i].x,heaps[i].y,heaps[i].z*0.+9.+float(i));
        vec2 k=cumulus(vec3(0),normalize(vec3(rd.x,rd.y*1.55,rd.z)),L,at*vec3(1,1.1,1),heaps[i].z,heaps[i].w,float(1+3*i),t);
        if(k.x>0.&&t<near){near=t;key=CLOUD;v=clamp(.50+.62*k.y,.48,1.);}
    }
    return v;
}
// Some drivers lose the knees of a long cast. Whoever stands has them straight.
void upright(int i){CAST[i].kr=mix(CAST[i].ur,CAST[i].ar,.5)+CAST[i].fwd*.03;CAST[i].kl=mix(CAST[i].ul,CAST[i].al,.5)+CAST[i].fwd*.03;}
// ---- the plates --------------------------------------------------------
void stage();                                           // lens, sun and actors, once per sample
void scene(vec3 p);
bool behind(vec3 ro,vec3 rd,float t,inout float lit,inout vec3 n,inout float dist);   // what stands beyond the set
float heaven(vec3 rd,out int key);
// Far hills: spurs that run down from the ridge. The side turned from the sun starts as a point up there and widens on the way down.
float fold(float u,float y,float down){
    float k=u*.62+1.9*noise(vec2(u*.27,2.))+down*(26.*noise(vec2(u*.17,9.))-13.)+.22*(noise(vec2(u*3.1,y*70.))-.5)+.10*(noise(vec2(u*9.,y*190.))-.5),f=fract(k),c=floor(k);
    float wide=(.10+.42*hash(c+3.))*smoothstep(-.004,.035+.03*hash(c+8.),down)*smoothstep(-.012,.02,y);
    return .5+.5*smoothstep(-.035,.035,wide-abs(f-.5));}
void finish(vec3 p,vec3 n,float t);                     // last word of the card on a surface

#if CARD==4
// Chimney Rock. The train comes past us and goes on towards it.
Body WALK[2];
vec4 road(int i){return i==0?vec4(-7.5,20.,1.05,0.):i==1?vec4(5.,46.,1.22,0.):i==2?vec4(17.,84.,1.05,0.):i==3?vec4(47.,141.,1.0,0.):vec4(96.,226.,1.05,0.);}
float path(float z){return -14.+.39*z+7.*sin(z*.021)-1.*sin(z*.09);}                   // x of the ruts
float lie(vec2 p){
    float off=abs(p.x-path(p.y)),h=5.*(fbm(p*.012+3.,3)-.45)+1.1*(noise(p*.055+9.)-.5);
    h*=smoothstep(3.,40.,off);h+=.10*noise(p*.9)*smoothstep(1.2,3.,off);
    h-=.035*smoothstep(.25,.08,abs(off-.8));
    h+=2.1*smoothstep(12.,3.,p.y)*smoothstep(-3.,-9.,p.x)+1.5*smoothstep(11.,2.,p.y)*smoothstep(2.5,8.,p.x);
    return h-4.*smoothstep(260.,700.,p.y);
}
void scene(vec3 p){
    put((p.y-lie(p.xz))*.6,SOIL,p);put(p.y+3.1,WET,p);
    {vec3 r=(p-vec3(118.,-5.,440.))/vec3(1.,1.24,1.);float d0=D;chimney(r);if(D<d0&&M==SPIRE&&D<9.)D+=1.7*(noise(p*vec3(.24,.05,.24)+3.)-.5)+.5*(noise(p*vec3(.7,.35,.7))-.5)+.5*(smoothstep(.40,.5,abs(fract(p.y*.06+.2*noise(p.xz*.1))-.5))-.3)*smoothstep(48.,62.,p.y);}
    // Court House and the bluffs stand a long way behind
    for(int i=0;i<5;i++){
        vec4 r=road(i);if(length(p.xz-r.xy)>16.)continue;
        vec3 q=onto(p,r.xy,r.z,2.);
        HEADS(wagon(q,float(i)*3.7+1.,.02*sin(float(i)*3.),.6),r.z)
        HEADS(teamAndTongue(q,float(i)*2.3+.4,3),r.z)
    }
    company(p);
    if(p.z<16.&&p.y<4.){
        for(int i=0;i<9;i++){vec2 k=hash2(vec2(float(i),4.));vec2 at=vec2(i%2==0?-7.5+4.5*k.x:3.2+5.*k.x,6.+6.*k.y);sage(p-vec3(at.x,lie(at),at.y),.55+.5*k.y,float(i));}
        boulder(p-vec3(4.9,lie(vec2(4.9,7.6))+.10,7.6),vec3(.62,.38,.5),2.);
        boulder(p-vec3(5.9,lie(vec2(5.9,8.6))+.05,8.6),vec3(.40,.26,.35),5.);
    }
}
void stage(){
    C=lens(vec3(0,3.0,0),vec3(4.4,5.9,40.),1.75);L=normalize(vec3(.60,.56,-.46));
    wgPx=bsPx=PEOPLE_PX=.012;bPx=.02;
    CASTN=5;
    vec2 a=vec2(-1.6,22.5),b=vec2(-10.4,16.4),c=vec2(-9.3,15.7),d=vec2(9.,41.),e=vec2(12.,43.);
    CAST[0]=stage(WHO_JONAH,poseWalk(.22,.62),vec3(a.x,lie(a),a.y),1.05);
    CAST[1]=stage(WHO_ADA,poseWalk(.55,.56),vec3(b.x,lie(b),b.y),1.0);
    CAST[2]=stage(WHO_IDA,poseWalk(.1,.50),vec3(c.x,lie(c),c.y),1.05);
    CAST[3]=stage(WHO_NELL,poseWalk(.7,.6),vec3(d.x,lie(d),d.y),1.1);
    CAST[4]=stage(WHO_EMMET,poseWalk(.3,.6),vec3(e.x,lie(e),e.y),1.1);
}
bool behind(vec3 ro,vec3 rd,float t,inout float lit,inout vec3 n,inout float dist){
    // low bluffs along the south, no more than a breath of ink
    float az=rd.x/rd.z,h=.012+.010*noise(az*9.)+.028*smoothstep(-.62,-.50,az)*smoothstep(-.20,-.36,az)*(.8+.3*noise(az*30.))+.02*smoothstep(.36,.6,az)*noise(az*14.+3.);
    if(t<0.&&rd.y/rd.z<h){lit=.80-.10*noise(vec2(az*60.,rd.y*90.));n=normalize(vec3(sin(az*40.)*.4,.2,-1));dist=6000.;KEY=FAR;WAY=vec3(.15,1,0);return true;}
    return false;
}
float heaven(vec3 rd,out int key){
    return skyTone(rd,vec4[5](vec4(-3.3,3.5,1.0,2.5),vec4(4.4,3.9,.85,2.3),vec4(-.6,2.05,.5,2.7),vec4(-5.0,1.6,.45,2.6),vec4(0)),4,.62,key);
}
void finish(vec3 p,vec3 n,float t){
    if(M==SOIL){float off=abs(p.x-path(p.z));GR=smoothstep(1.4,2.6,off)*smoothstep(.25,.6,noise(p.xz*.35)+.35);if(off<2.2+.6*noise(p.xz*.6)){KEY=EARTH;A=.93-.16*smoothstep(.30,.12,abs(off-.8));GR*=.3;}A*=.86+.2*noise(p.xz*vec2(.2,.07));}
    if(M==WET)A=.80+.14*noise(p.xz*vec2(.03,.2));
}
#endif

#if CARD==4||CARD==3||CARD==16||CARD==17||CARD==12
#define SKIM WATER
#else
#define SKIM GRASS
#endif
#if CARD==0
// Independence. The court house square on a spring morning, everybody buying.
float lie(vec2 p){return .10*(noise(p*.6)-.5)+.05*(noise(p*2.1)-.5);}
void scene(vec3 p){
    put((p.y-lie(p.xz))*.75,SOIL,p);
    courthouse(yaw(p-vec3(9.5,.1,52.),-PI/2.-.42));
    // north side and west side of the square
    if(p.x<-7.){
        shop(yaw(p-vec3(-12.5,0,19.5),-.10),4.2,5.6,6.,B_LIME,1.,0.);
        shop(yaw(p-vec3(-13.2,0,28.6),-.06),3.9,3.9,6.,B_LOG,2.3,1.);
        shop(yaw(p-vec3(-13.6,0,37.6),-.06),4.5,5.8,6.,BRK,3.,2.);
        shop(yaw(p-vec3(-14.4,0,47.5),-.04),4.3,4.0,6.,B_LIME,5.2,-1.);
        shop(yaw(p-vec3(-14.6,0,57.),-.04),4.,5.5,6.,B_LOG,4.,-1.);
    }
    if(p.z>66.){
        shop(yaw(p-vec3(-6.,0,80.),-PI/2.),5.,5.6,6.,BRK,1.,-1.);shop(yaw(p-vec3(5.5,0,81.),-PI/2.),4.8,4.,6.,B_LIME,2.,-1.);
        shop(yaw(p-vec3(34.,0,78.),-PI/2.),5.,5.6,6.,B_LIME,3.,-1.);shop(yaw(p-vec3(46.,0,76.),-PI/2.),4.6,4.,6.,B_LOG,4.,-1.);
        for(int i=0;i<5;i++)leafy(p-vec3(-20.+19.*float(i),0,98.+4.*sin(float(i)*4.)),11.+2.*sin(float(i)*3.),5.5,float(i));
    }
    if(p.x>17.){shop(yaw(p-vec3(29.,0,41.),PI+.25),4.6,5.6,6.,B_LIME,1.,-1.);shop(yaw(p-vec3(27.5,0,30.),PI+.2),4.4,4.,6.,BRK,2.,-1.);}
    leafy(p-vec3(-1.6,0,50.),8.2,3.6,3.);leafy(p-vec3(20.5,0,49.),9.,4.,7.);leafy(p-vec3(1.4,0,64.),9.4,4.2,5.);
    if(abs(p.z-41.)<3.)railFence(p-vec3(0,0,41.),-1.,19.,2.);
    // one wagon being loaded, one pulling out, one far down the street
    HEADS(wagon(onto(p,vec2(4.6,20.5),2.72,1.5),0.,0.,.3),2.72)
    vec3 q=onto(p,vec2(-4.2,31.),-1.25,1.5);HEADS(wagon(q,1.,.02,.5),-1.25)HEADS(teamAndTongue(q,1.7,2),-1.25)
    HEADS(wagon(onto(p,vec2(-5.5,60.),1.5,1.5),2.,0.,.3),1.5)
    HEADS(horseman(onto(p,vec2(14.2,30.),2.5,1.),.6,HORSE_WALK,1.,2.,BARE),2.5)
    if(p.z<24.&&p.y<3.){
        vec3 b=p-vec3(1.2,0,17.3);barrel(b);barrel(b-vec3(.72,0,.35));barrel(yaw(b-vec3(.30,0,-.72),1.));
        crate(yaw(p-vec3(7.7,.0,18.2),.4),vec3(.55,.32,.40),1.);crate(yaw(p-vec3(7.55,.64,18.25),.7),vec3(.42,.28,.34),2.);crate(yaw(p-vec3(9.1,.0,18.9),.1),vec3(.5,.36,.45),3.);
        put((sdEll(p-vec3(2.9,.20,16.8),vec3(.55,.26,.36))+.03*noise(p*6.))*.8,B_CLOTH,p);put((sdEll(p-vec3(3.3,.55,17.0),vec3(.50,.24,.33))+.03*noise(p*6.))*.8,B_CLOTH,p);put((sdEll(p-vec3(3.8,.18,16.9),vec3(.52,.24,.36))+.03*noise(p*6.))*.8,B_CLOTH,p);
    }
    company(p);
}
void stage(){
    C=lens(vec3(0,5.6,0),vec3(1.6,4.4,40.),1.55);L=normalize(vec3(.46,.66,-.52));
    wgPx=bsPx=PEOPLE_PX=.012;bPx=.02;CASTN=6;
    Pose carry=doCarry(poseWalk(.3,.5));
    CAST[0]=stage(WHO_JONAH,doReach(doReach(poseStand(1.),vec4(.42,-.12,.12,0),false),vec4(.42,-.10,-.12,0),true),vec3(7.75,.0,21.2),2.6);
    CAST[1]=stage(WHO_ADA,poseStand(2.4),vec3(-2.4,.0,17.6),.35);
    CAST[2]=stage(WHO_IDA,doReach(poseStand(3.),vec4(.42,.02,-.1,0),false),vec3(-1.5,.0,17.3),.6);
    CAST[3]=stage(WHO_NELL,poseWalk(.35,.56),vec3(-8.6,.0,27.),-1.35);
    CAST[4]=stage(WHO_EMMET,carry,vec3(1.8,.0,22.4),.1);
    CAST[5]=stage(WHO_RIDER,doAkimbo(poseStand(5.)),vec3(-8.9,.0,20.6),.35);
}
bool behind(vec3 ro,vec3 rd,float t,inout float lit,inout vec3 n,inout float dist){return false;}
float heaven(vec3 rd,out int key){return skyTone(rd,vec4[5](vec4(-3.9,3.6,.75,2.6),vec4(5.0,3.9,.8,2.4),vec4(.6,2.5,.42,2.6),vec4(0),vec4(0)),3,.60,key);}
void finish(vec3 p,vec3 n,float t){
    if(M==SOIL){
        float green=smoothstep(.8,-.4,sdBox(p.xz-vec2(9.5,52.),vec2(10.5,10.6)))+smoothstep(88.,92.,p.z);
        KEY=green>.5?GRASS:EARTH;GR=green>.5?.8:.5*smoothstep(.66,.8,noise(p.xz*.45));A=green>.5?.80:.93;A*=.90+.14*noise(p.xz*vec2(.3,.8));
    }
}
#endif

#if CARD==3
// The Platte below Fort Kearny, and the herd that belongs to it.
Beast B0,B1,B2;
float lie(vec2 p){
    float h=4.*(fbm(p*.010+7.,3)-.45)*smoothstep(30.,90.,p.y)+.8*(noise(p*.08+4.)-.5);
    h+=5.8*smoothstep(44.,6.,p.y+.10*p.x)*(.90+.2*noise(p*.05));
    h-=3.2*smoothstep(170.,215.,p.y+.1*p.x);
    return h+2.0*smoothstep(520.,640.,p.y);
}
float bar(vec2 p){return noise(p*vec2(.010,.030)+2.)+.35*noise(p*vec2(.035,.09)+9.);}         // where the river lets its sand show
void herd(vec3 p,float g,float z0,float z1,float seed){
    if(p.z<z0-g||p.z>z1+g)return;
    const mat2 TW=mat2(.80,.60,-.60,.80);vec3 wp=p;p.xz=TW*p.xz;
    vec2 c=floor(p.xz/g);vec2 f=abs(p.xz-(c+.5)*g);float wall=g*.5-max(f.x,f.y);
    vec2 h=hash2(c+seed);vec2 ctr=(c+.32+.36*h.yx)*g*TW;float there=step(.55,noise(ctr*.040+seed)*1.05+.34*h.x-.08)*step(z0,ctr.y)*step(ctr.y,z1);
    put(max(wall,0.)+.35*g,WSHAG,p);
    if(there<.5)return;
    vec2 at=ctr;float a=PI*step(.42,h.y)+1.5*(h.x-.5);
    vec3 q=onto(wp,at,a,.8);float s=.85+.3*h.x;q/=s;float d0=D;D=1e4;
    int m=M;vec3 k=Q;if(h.x<.45)bison(q,B0);else if(h.x<.8)bison(q,B1);else bison(q,B2);
    if(D*s<d0){D=D*s;AX=vec3(cos(a),0,sin(a));}else{D=d0;M=m;Q=k;}
}
void scene(vec3 p){
    put((p.y-lie(p.xz))*.6,SOIL,p);put(p.y+2.35,WET,p);
    HEADS(bison(onto(p,vec2(-2.9,9.0),-.38,.8),B0),-.38)
    HEADS(bison(onto(p,vec2(4.4,14.6),2.75,.8)/.88,B1),2.75)
    HEADS(bison(onto(p,vec2(8.2,17.5),3.4,.8)/.92,B2),3.4)
    HEADS(bison(onto(p,vec2(-9.4,17.5),.25,.8)/.9,B1),.25)
    HEADS(bison(onto(p,vec2(5.4,13.0),2.6,.8)/.55,B0),2.6)
    herd(p,5.6,34.,185.,3.);
    if(p.z>200.)for(int i=0;i<7;i++){float k=float(i);vec2 at=vec2(-150.+48.*k+14.*sin(k*5.),300.+60.*sin(k*2.3));leafy(p-vec3(at.x,-2.6,at.y),11.+3.*sin(k*7.),6.5,k);leafy(p-vec3(at.x+9.,-2.6,at.y+5.),8.,5.,k+9.);leafy(p-vec3(at.x-10.,-2.6,at.y+9.),7.,5.,k+4.);}
    if(p.z<9.&&p.y<5.)for(int i=0;i<5;i++){vec2 k=hash2(vec2(float(i),14.));vec2 at=vec2(-4.+2.9*float(i),5.6+1.6*k.y);sage(p-vec3(at.x,lie(at)-.05,at.y),.28+.25*k.x,float(i));}
}
void stage(){
    C=lens(vec3(0,lie(vec2(0))+2.9,0),vec3(0.,5.6,34.),1.6);L=normalize(vec3(.55,.60,-.42));
    float px=.010;B0=wildStand(BISON,.8,.35,.3,0.,px);B1=wildStand(BISON,2.,0.,0.,1.,px);B2=wildWalk(BISON,.7,px);
    wgPx=bsPx=PEOPLE_PX=.012;bPx=.02;
}
bool behind(vec3 ro,vec3 rd,float t,inout float lit,inout vec3 n,inout float dist){
    float az=rd.x/rd.z,h=.006+.012*smoothstep(.35,.65,noise(az*5.+2.))+.006*noise(az*17.);
    if((t<0.||t>1500.)&&rd.y/rd.z<h){lit=.78-.08*noise(vec2(az*60.,rd.y*90.));n=vec3(0,.2,-1);dist=6000.;KEY=FAR;WAY=vec3(.3,1,0);return true;}
    return false;
}
float heaven(vec3 rd,out int key){return skyTone(rd,vec4[5](vec4(-3.6,2.7,1.0,2.5),vec4(3.0,3.4,1.1,2.6),vec4(5.6,1.5,.55,2.2),vec4(-.6,1.5,.42,2.6),vec4(0)),4,.60,key);}
void finish(vec3 p,vec3 n,float t){
    if(M==SOIL){GR=smoothstep(.25,.6,noise(p.xz*.3)+.3);A*=.84+.22*noise(p.xz*vec2(.05,.16));if(p.z>195.&&p.z<560.){KEY=EARTH;A=.95;GR=.2;}}
    if(M==WET){float b=bar(p.xz);A=.80+.12*noise(p.xz*vec2(.02,.16));if(b>.86){KEY=EARTH;A=.98;M=SOIL;}else A*=.92;}
}
#endif

#if CARD==5
// Fort Laramie. No soldiers yet: mud walls, a gate, and everybody trading.
float lie(vec2 p){
    float h=2.6*(fbm(p*.014+5.,3)-.45)*smoothstep(40.,130.,length(p-vec2(18.,92.)))+.25*(noise(p*.21)-.5);
    float bank=p.y-33.-4.*sin(p.x*.05+1.);
    h-=2.7*smoothstep(11.,5.,abs(bank))*(1.-smoothstep(-90.,-140.,p.x));
    return h+1.4*smoothstep(12.,3.,p.y);
}
void adobe(vec3 p){                                       // 38 by 32 m, front towards -z
    float b=sdBox(p-vec3(0,5.,0),vec3(25.,8.,22.));if(b>4.){put(b,LIME+200,p);return;}
    float rough=.07*(noise(p*1.1)-.5)+.03*(noise(p*3.7)-.5);
    vec3 a=abs(p);float batter=.03*p.y;
    float wall=abs(sdBox(p.xz,vec2(19.,16.)))-.45+batter;
    put(max(wall,p.y-4.6-.12*noise(p.xz*.7))*.9+rough,B_LIME,vec3(p.x+p.z,p.y,0));
    // pickets along the top of the walls
    float u=abs(p.x)>abs(p.z)*19./16.?p.z:p.x,c=(fract(u/.42)-.5)*.42;
    put(max(max(length(vec2(c,sdBox(p.xz,vec2(19.,16.))))-.10,p.y-5.9-.18*hash(floor(u/.42))),4.2-p.y)*.8,B_LOG,p);
    // bastions at two corners, with roofs
    for(int i=0;i<2;i++){
        float s=i==0?-1.:1.;vec3 q=p-vec3(19.*s,0,16.*s);
        put((sdBox(q-vec3(0,3.2,0),vec3(3.1,3.5,3.1))+batter)*.9+rough,B_LIME,vec3(q.x+q.z,q.y,0));
        float m=max(abs(q.x),abs(q.z));put(max((m-3.6)*.55+(q.y-6.7)*.83,6.6-q.y)*.9,B_SHAKE,vec3(q.x+q.z,q.y,0));
        put(max(max(abs(m-3.05)-.18,min(abs(q.x),abs(q.z))-.28),abs(q.y-4.9)-.22),PANE,q);
    }
    // the gate with a blockhouse over it
    vec3 g=p-vec3(0,0,-16.4);
    put((sdBox(g-vec3(0,2.6,.4),vec3(3.6,2.8,1.4))+batter*.5)*.9+rough,B_LIME,vec3(g.x,g.y,0));
    D=max(D,-max(max(abs(g.x)-1.75,g.y-3.3),abs(g.z)-3.));
    put(max(max(abs(g.x)-1.75,g.y-3.3),abs(g.z-1.1)-.05),PANE,g);
    for(int i=-1;i<=1;i+=2){vec3 d=g-vec3(1.75*float(i),0,-1.1);d.xz=rot(float(i)*1.05)*d.xz;put(sdBox(d-vec3(-.85*float(i),1.6,0),vec3(.85,1.6,.07)),PLANK,d);}
    put(sdBox(g-vec3(0,6.7,.5),vec3(2.5,1.45,2.1)),B_LOG,vec3(g.x+g.z,g.y,0));
    put(sdBox(g-vec3(0,5.35,.4),vec3(3.8,.14,1.6)),B_LOG,g);
    float m=max(abs(g.x)-.4,abs(g.z-.5));put(max((m-2.7)*.60+(g.y-8.1)*.80,8.-g.y)*.9,B_SHAKE,vec3(g.x+g.z,g.y,0));
    put(max(abs(abs(g.x)-1.1)-.30,max(abs(g.y-6.8)-.38,abs(g.z+1.6)-.08)),PANE,g);
    // roofs of the rooms that lean on the walls inside, and the flag of the Company
    put(sdBox(rot2x(p-vec3(-13.5,5.0,0),.10),vec3(4.8,.15,14.)),B_SHAKE,p);put(sdBox(rot2x(p-vec3(13.5,5.1,0),-.10),vec3(4.8,.15,14.)),B_SHAKE,p);
    put(sdBox(p-vec3(4.,5.6,12.),vec3(7.,2.2,3.)),B_LIME,p);put(max(abs(p.z-12.)*.62+(p.y-9.4)*.78,abs(p.x-4.)-7.4),B_SHAKE,p);
    put(sdBox(p-vec3(-1.,9.6,12.),vec3(.45,1.1,.45)),B_STONE,p);put(sdBox(p-vec3(9.,9.6,12.),vec3(.45,1.1,.45)),B_STONE,p);
    flagpole(p-vec3(-6.,0,2.),17.5,PI/2.+.2,.7);
}
void scene(vec3 p){
    put((p.y-lie(p.xz))*.6,SOIL,p);put(p.y+1.75,WET,p);
    adobe(yaw(p-vec3(17.,.1,92.),-.36));
    lodge(p-vec3(-20.,lie(vec2(-20.,62.)),62.),6.2,.6);lodge(p-vec3(-31.,lie(vec2(-31.,76.)),76.),6.6,.2);lodge(p-vec3(-13.5,lie(vec2(-13.5,82.)),82.),6.,.9);
    lodge(p-vec3(-44.,lie(vec2(-44.,95.)),95.),6.4,.4);lodge(p-vec3(-27.,lie(vec2(-27.,104.)),104.),6.3,.5);lodge(p-vec3(-60.,lie(vec2(-60.,118.)),118.),6.2,.4);
    HEADS(horse(onto(p,vec2(-10.,57.),2.7,1.),.0,HORSE_STAND,1.,3.),2.7)HEADS(horse(onto(p,vec2(-6.6,60.),.4,1.),.0,HORSE_STAND,1.,7.),.4)
    // the train comes up from the ford
    vec3 q=onto(p,vec2(-2.4,49.5),.72,2.);HEADS(wagon(q,1.,.02,.4),.72)HEADS(teamAndTongue(q,.9,2),.72)
    HEADS(wagon(onto(p,vec2(32.,64.),2.9,2.),1.,0.,.3),2.9)HEADS(wagon(onto(p,vec2(39.,68.),.3,2.),1.,0.,.3),.3)
    HEADS(horseman(onto(p,vec2(-5.4,16.6),.72,1.),.5,HORSE_WALK,.7,2.,BARE),.72)
    company(p);
    if(p.x>10.&&p.z>10.){leafy(p-vec3(17.5,-.4,27.),8.8,4.0,2.);leafy(p-vec3(26.,-.4,31.),10.,4.6,6.);}
    if(p.x<-20.){leafy(p-vec3(-33.,-1.,40.),9.,4.2,4.);}
    if(p.z<14.&&p.y<4.){boulder(p-vec3(5.4,lie(vec2(5.4,8.6))+.1,8.6),vec3(.8,.5,.6),3.);for(int i=0;i<6;i++){vec2 k=hash2(vec2(float(i),24.));vec2 at=vec2(i<3?-7.+2.*float(i):2.4+2.1*float(i-3),7.6+3.*k.y);sage(p-vec3(at.x,lie(at)-.05,at.y),.45+.35*k.x,float(i));}}
}
void stage(){
    C=lens(vec3(0,5.4,0),vec3(3.2,5.6,60.),1.72);L=normalize(vec3(-.52,.60,-.52));
    wgPx=bsPx=PEOPLE_PX=.012;bPx=.02;CASTN=5;
    vec2 a=vec2(5.0,17.6),b=vec2(6.1,18.2),c=vec2(4.4,51.2),d=vec2(-17.,58.),e=vec2(-15.6,57.4);
    CAST[0]=stage(WHO_ADA,poseStand(2.0),vec3(a.x,lie(a),a.y),1.9);
    CAST[1]=stage(WHO_IDA,doReach(poseStand(3.),vec4(.42,.02,-.1,0),false),vec3(b.x,lie(b),b.y),1.5);
    CAST[2]=stage(WHO_JONAH,poseWalk(.2,.6),vec3(c.x,lie(c)+.05,c.y),.8);
    CAST[3]=stage(WHO_NELL,poseStand(3.),vec3(d.x,lie(d),d.y),.2);
    CAST[4]=stage(WHO_RIDER,poseStand(4.),vec3(e.x,lie(e),e.y),3.3);
    upright(0);upright(1);upright(3);upright(4);
}
bool behind(vec3 ro,vec3 rd,float t,inout float lit,inout vec3 n,inout float dist){
    // Laramie Peak and the Black Hills of the old maps
    float az=rd.x/rd.z,h=.020+.014*noise(az*11.)+.008*noise(az*31.);
    float pk=.105*exp(-pow(abs(az+.10)/.095,1.25))+.050*exp(-pow(abs(az-.30)/.16,1.4))+.045*exp(-pow(abs(az+.42)/.13,1.3));
    float r=h+pk*(.90+.22*noise(az*46.)),y=rd.y/rd.z;
    if((t<0.||t>1200.)&&y<r){
        float g=fold(az*36.,y,r-y);lit=.80-.26*smoothstep(.55,.95,g);if(y<h){lit=.72;KEY=FAR;}else KEY=FAR;
        n=vec3(0,.2,-1);dist=y<h?4000.:9000.;WAY=vec3(g>.5?.8:-.6,1,0);return true;}
    return false;
}
float heaven(vec3 rd,out int key){return skyTone(rd,vec4[5](vec4(3.7,3.3,.95,2.6),vec4(-3.9,3.0,.8,2.5),vec4(.2,3.9,.6,2.4),vec4(6.0,2.2,.5,2.4),vec4(0)),4,.58,key);}
void finish(vec3 p,vec3 n,float t){
    if(M==SOIL){GR=smoothstep(.3,.6,noise(p.xz*.3)+.25);A*=.86+.2*noise(p.xz*vec2(.06,.2));
        float road=abs(p.x-6.5-.09*(p.z-45.)-2.*sin(p.z*.06));if(road<2.2+noise(p.xz*.5)&&p.z>10.){KEY=EARTH;A=.94;GR*=.2;}
        if(length(p.xz-vec2(17.,92.))<34.){KEY=EARTH;A=.94;GR*=.25;}}
    if(M==B_CLOTH&&Q.z==9.){bool blue=Q.x<1.35&&Q.y<1.8;KEY=blue?BLUE:fract(Q.x*2.31)<.5?FLAG:SAIL;A=blue?.34:KEY==FLAG?.62:1.;}
    if(M==WET)A=.70+.2*noise(p.xz*vec2(.12,.9));
}
#endif

#if CARD==6
// Independence Rock. Every party leaves its name and the date.
float lie(vec2 p){
    float h=1.8*(fbm(p*.016+2.,3)-.45)*smoothstep(150.,60.,p.y)+.2*(noise(p*.3)-.5);
    float r=p.y-74.-16.*sin(p.x*.022+.6);h-=2.4*smoothstep(13.,5.,abs(r));
    return h+1.3*smoothstep(13.,3.,p.y);
}
const vec3 SLAB_AT=vec3(4.6,.0,12.2);
void scene(vec3 p){
    put((p.y-lie(p.xz))*.6,SOIL,p);put(p.y+1.5,WET,p);
    {float d0=D;independence(vec3(p.x+6.,p.y+1.,p.z-190.)*vec3(-1,1,1)/1.12);if(D<d0&&M==DOME)D*=1.;}
    // the slab with the names
    vec3 q=yaw(p-SLAB_AT-vec3(0,lie(SLAB_AT.xz)-.1,0),-.16);q.yz=rot(-.26)*q.yz;
    if(length(q)<5.){
        float d=sdBox(q-vec3(0,1.1,.9),vec3(2.35,1.75,.95))-.12;
        d=smax(d,(q.x*.62+q.y*.78)-2.55-.15*noise(q.xy*2.),.2);d=smax(d,(-q.x*.85+q.y*.52)-2.55,.2);
        d+=.16*(noise(q*.9+3.)-.5)*smoothstep(-.02,.35,q.z)+.018*(noise(q*5.)-.5)+.03*smoothstep(.02,.0,abs(q.x+.9*q.y-1.9+.3*noise(q.xy*3.)));
        put(d*.8,SLAB,vec3(q.xy,50.));
    }
    boulder(p-vec3(7.6,lie(vec2(7.6,11.))+.2,11.),vec3(1.2,.8,.9),4.);boulder(p-vec3(3.4,lie(vec2(3.4,10.))+.05,10.),vec3(.42,.28,.4),1.);
    // camp under the rock
    for(int i=0;i<6;i++){float k=float(i),a=-.35+k*.62;vec2 at=vec2(-34.,116.)+vec2(cos(a),sin(a))*vec2(19.,13.);HEADS(wagonFar2(onto(p,at,a+PI/2.,1.5)),a+PI/2.)}
    vec3 w=onto(p,vec2(-15.5,40.),.55,2.);HEADS(wagon(w,1.,.02,.4),.55)HEADS(teamAndTongue(w,.7,2),.55)
    for(int i=0;i<7;i++){float k=float(i);vec2 at=vec2(8.+9.*k+5.*sin(k*3.),104.+13.*sin(k*2.1));HEADS(ox(onto(p,at,k*2.4,.8),k*.4,OX_STAND,1.,k*1.7),k*2.4)}
    company(p);
    if(p.z<16.&&p.y<4.)for(int i=0;i<7;i++){vec2 k=hash2(vec2(float(i),34.));vec2 at=vec2(-8.+1.55*float(i),8.+5.*k.y);sage(p-vec3(at.x,lie(at)-.05,at.y),.4+.4*k.x,float(i));}
}
void stage(){
    C=lens(vec3(0,3.5,0),vec3(-1.6,5.4,40.),1.62);L=normalize(vec3(-.55,.62,-.46));
    wgPx=bsPx=PEOPLE_PX=.012;bPx=.02;CASTN=4;
    vec2 a=vec2(2.35,10.9),b=vec2(.9,11.8),c=vec2(-10.,41.),d=vec2(.05,11.3);
    CAST[0]=stage(WHO_EMMET,doReach(doReach(poseStand(1.),vec4(.50,.10,-.02,0),false),vec4(.44,-.04,-.10,0),true),vec3(a.x,lie(a),a.y),.95);
    CAST[1]=stage(WHO_ADA,poseStand(2.),vec3(b.x,lie(b),b.y),.05);
    CAST[2]=stage(WHO_JONAH,poseWalk(.2,.6),vec3(c.x,lie(c),c.y),.5);
    CAST[3]=stage(WHO_IDA,doReach(poseStand(3.),vec4(.42,.2,-.05,0),false),vec3(d.x,lie(d),d.y),.10);
}
bool behind(vec3 ro,vec3 rd,float t,inout float lit,inout vec3 n,inout float dist){
    float az=rd.x/rd.z,y=rd.y/rd.z,h=.018+.030*noise(az*6.+4.)+.014*noise(az*22.)+.05*smoothstep(.25,.6,az)*noise(az*12.+1.);
    if((t<0.||t>1000.)&&y<h){float g=fold(az*40.,y,h-y);lit=.80-.2*smoothstep(.55,.95,g);n=vec3(0,.2,-1);dist=7000.;KEY=FAR;WAY=vec3(g>.75?.7:-.5,1,0);return true;}
    return false;
}
float heaven(vec3 rd,out int key){return skyTone(rd,vec4[5](vec4(3.4,4.0,.9,2.7),vec4(-3.7,4.2,.8,2.4),vec4(.1,5.2,.6,2.4),vec4(0),vec4(0)),3,.58,key);}
void finish(vec3 p,vec3 n,float t){
    if(M==SOIL){GR=smoothstep(.3,.6,noise(p.xz*.3)+.3);A*=.86+.2*noise(p.xz*vec2(.06,.2));}
    if(M==WET)A=.70+.2*noise(p.xz*vec2(.12,.9));
    if(M==SLAB&&Q.z==50.&&dot(n,C.f)<-.3){
        vec2 q=Q.xy;float k=0.;
        k=max(k,word((q-vec2(-1.75,1.92))/vec2(2.2,.38),3.));k=max(k,word((q-vec2(-.95,1.38))/vec2(2.5,.42),4.));
        k=max(k,word((q-vec2(-2.0,.86))/vec2(2.3,.38),5.));k=max(k,word((q-vec2(.05,.42))/vec2(1.9,.34),6.));k=max(k,word((q-vec2(-1.9,.30))/vec2(1.6,.36),7.));
        if(k>.5){A=.06;KEY=STEEL;M=PANE;}
    }
    if(M==DOME){float c=abs(noise(Q.xz*vec2(.030,.10)+7.+.6*noise(Q.xz*.05))-.5);A=.90*(.55+.45*smoothstep(.0,.03,c));A*=.9+.2*noise(Q.xz*.11);}
}
#endif

#if CARD==7
// South Pass. You hardly notice it, and behind you every river runs the other way.
Beast P0,P1;
vec4 road(int i){return i==0?vec4(6.5,26.,1.72,0.):i==1?vec4(1.8,58.,1.85,0.):i==2?vec4(-9.,96.,1.95,0.):i==3?vec4(-27.,142.,1.9,0.):vec4(-48.,205.,1.75,0.);}
float path(float z){return 10.5-.0*z-.0016*z*z+1.5*sin(z*.05);}
float lie(vec2 p){
    float off=abs(p.x-path(p.y)),h=5.*(fbm(p*.010+1.,3)-.45)+.8*(noise(p*.07+9.)-.5);
    h*=smoothstep(3.,40.,off);h+=.10*noise(p*.9)*smoothstep(1.2,3.,off);
    h+=1.6*smoothstep(13.,3.,p.y)*smoothstep(4.,-4.,p.x);
    h+=3.*smoothstep(120.,300.,p.y)-26.*smoothstep(300.,900.,p.y);
    return h;
}
void scene(vec3 p){
    put((p.y-lie(p.xz))*.6,SOIL,p);
    for(int i=0;i<5;i++){vec4 r=road(i);if(length(p.xz-r.xy)>16.)continue;vec3 q=onto(p,r.xy,r.z,2.);HEADS(wagon(q,float(i)*2.7+1.,.02*sin(float(i)*3.),.8),r.z)HEADS(teamAndTongue(q,float(i)*2.3+.4,i==0?2:3),r.z)}
    company(p);
    HEADS(deer(onto(p,vec2(-6.4,16.5),.30,.5),P0),.30)HEADS(deer(onto(p,vec2(-8.6,18.4),.75,.5),P1),.75)
    if(p.y<6.){                                          // sage to the edge of the world
        float g=3.1;vec2 c=floor(p.xz/g);vec2 h=hash2(c+3.);float off=abs((c.x+.5)*g-path((c.y+.5)*g));
        vec2 f=abs(p.xz-(c+.5)*g);put(max(g*.5-max(f.x,f.y),0.)+.5,BUSH,p);
        if(off>4.&&h.x>.30+.5*noise(c*.17)&&c.y*g>8.&&c.y*g<150.&&length((c+.5)*g-vec2(-7.4,17.4))>4.){vec2 at=(c+.3+.4*h.yx)*g;sage(p-vec3(at.x,lie(at)-.06,at.y),.42+.60*h.y*h.y,h.x*9.);}
        for(int i=0;i<4;i++){vec2 k=hash2(vec2(float(i),44.));vec2 at=vec2(i<2?-5.6+2.6*float(i):2.6+1.9*float(i-2),6.6+1.2*k.y);sage(p-vec3(at.x,lie(at)-.05,at.y),.5+.4*k.x,float(i)+3.);}
    }
}
void stage(){
    C=lens(vec3(0,3.9,0),vec3(-1.4,7.4,40.),1.55);L=normalize(vec3(-.62,.52,-.50));
    P0=wildStand(PRONG,1.,.5,.5,0.,.008);P1=wildStand(PRONG,2.,0.,0.,1.,.008);
    wgPx=bsPx=PEOPLE_PX=.012;bPx=.02;CASTN=4;
    vec2 a=vec2(3.3,31.),b=vec2(9.8,19.6),c=vec2(10.9,20.2),d=vec2(-1.8,55.);
    CAST[0]=stage(WHO_JONAH,poseWalk(.2,.6),vec3(a.x,lie(a),a.y),1.7);
    CAST[1]=stage(WHO_ADA,poseWalk(.55,.55),vec3(b.x,lie(b),b.y),1.75);
    CAST[2]=stage(WHO_IDA,poseWalk(.1,.5),vec3(c.x,lie(c),c.y),1.7);
    CAST[3]=stage(WHO_NELL,poseWalk(.7,.6),vec3(d.x,lie(d),d.y),1.8);
}
bool behind(vec3 ro,vec3 rd,float t,inout float lit,inout vec3 n,inout float dist){
    if(t>0.&&t<800.)return false;
    vec3 o=vec3(.9,.40,-3.4);rd=normalize(vec3(rd.x*1.05,rd.y*1.75,rd.z));float k=reachPeaks(o,rd,PEAKS,2.,22.);
    if(k<0.)return false;
    vec3 p=o+rd*k;float px=footprint(k);n=peakNormal(p.xz,PEAKS,px*2.);
    float lam=max(0.,dot(n,L)),s=peakShadow(p+vec3(0,.03,0),L,PEAKS);
    float snow=smoothstep(-.03,.03,p.y-1.15+.75*(noise(p.xz*1.4)-.5)+.8*(n.y-.6));
    float al=mix(.52,1.,snow);lit=al*(.36+.16*n.y+.62*lam*s);lit=mix(lit,.88,.18);
    KEY=snow>.5?SNOW:FAR;dist=2500.+k*500.;WAY=normalize(vec3(0,1,0)-n*n.y+cross(n,vec3(0,1,0))*.25);
    return true;
}
float heaven(vec3 rd,out int key){return skyTone(rd,vec4[5](vec4(-3.3,5.3,.7,2.6),vec4(4.0,5.0,.7,2.6),vec4(.6,6.4,.5,2.6),vec4(0),vec4(0)),3,.56,key);}
void finish(vec3 p,vec3 n,float t){
    if(M==SOIL){float off=abs(p.x-path(p.z));GR=smoothstep(1.4,2.6,off)*smoothstep(.35,.6,noise(p.xz*.35)+.2);if(off<2.2+.6*noise(p.xz*.6)){KEY=EARTH;A=.93;GR*=.3;}A*=.86+.2*noise(p.xz*vec2(.2,.07));}
}
#endif

#if CARD==10
// Soda Springs. The Steamboat Spring breathes at the edge of Bear River.
const vec3 MOUTH=vec3(3.0,.0,13.6);
float lie(vec2 p){
    float r=length(p-MOUTH.xz),h=1.5*(fbm(p*.05+2.,3)-.45)*smoothstep(3.,14.,r);
    h+=1.25*exp(-r*r/7.)+.25*exp(-r*r*2.)-.45*exp(-r*r*9.)+.05*(fract(r*1.7+1.5*noise(p*.55)+.5*noise(p*1.7))-.5)*exp(-r*r/16.);   // terraces of its own stone
    float b=p.y-24.-3.*sin(p.x*.07+2.);h-=2.6*smoothstep(-3.,2.,b)*smoothstep(46.,38.,p.y);
    h+=30.*pow(smoothstep(60.,330.,p.y),1.5)*(.55+.9*fbm(p*.007+8.,4))+.9*smoothstep(11.,3.,p.y)*smoothstep(0.,-6.,p.x);
    return h;
}
void scene(vec3 p){
    put((p.y-lie(p.xz))*.55,SOIL,p);put(p.y+1.15,WET,p);
    // water thrown up in beads and ropes
    vec3 q=p-MOUTH-vec3(0,1.0,0);float y=q.y;
    if(length(q.xz)<2.&&y>-.6&&y<2.4){
        float a=atan(q.z,q.x),R=.10+.16*sat(y/1.5)*sat(y/1.5);
        float d=max(length(q.xz)-R-.10*(noise(vec3(a*2.,y*3.,1.))-.4),y-1.35-.35*noise(vec2(a*3.,2.)));
        for(int i=0;i<16;i++){vec3 k=hash3(vec3(float(i),2.,5.));float b=TAU*k.x,u=k.y;float rr=.15+.95*u*(.4+.6*k.z);d=min(d,length(q-vec3(cos(b)*rr,1.5*(.5+k.z)*(u*1.9-u*u*2.1)+.3,sin(b)*rr))-.028-.03*k.z);}
        put(d*.7,SPRAY,p);
    }else put(max(max(length(q.xz)-1.6,y-2.),.3),SPRAY,p);
    company(p);
    HEADS(wagon(onto(p,vec2(-8.6,19.5),.30,2.),0.,.01,.4),.30)HEADS(ox(onto(p,vec2(-3.2,20.6),2.6,.8),.3,OX_STAND,1.,1.2),2.6)HEADS(ox(onto(p,vec2(-1.2,22.2),.5,.8),.8,OX_STAND,1.,4.4),.5)
    pine(p-vec3(12.2,lie(vec2(12.2,21.)),21.),8.6,2.1,1.);pine(p-vec3(15.6,lie(vec2(15.6,24.)),24.),10.4,2.5,4.);pine(p-vec3(-14.6,lie(vec2(-14.6,24.)),24.),8.6,2.2,2.);
    if(p.z>40.){float g=11.;vec2 c=floor(p.xz/g),h=hash2(c+5.);vec2 f=abs(p.xz-(c+.5)*g);put(max(g*.5-max(f.x,f.y),0.)+1.,CONE,p);
        if(h.x>.40&&c.y*g<250.&&c.y*g>43.&&noise(c*.21)>.36){vec2 at=(c+.32+.36*h.yx)*g;pine(p-vec3(at.x,lie(at)-.3,at.y),6.+5.*h.y,1.7+1.2*h.x,h.x*7.);}}
    if(p.z<12.&&p.y<3.){boulder(p-vec3(-4.6,lie(vec2(-4.6,8.2))+.1,8.2),vec3(.7,.42,.5),3.);boulder(p-vec3(6.6,lie(vec2(6.6,9.))+.1,9.),vec3(.9,.5,.7),6.);
        for(int i=0;i<5;i++){vec2 k=hash2(vec2(float(i),54.));vec2 at=vec2(i<3?-6.4+1.5*float(i):4.6+1.6*float(i-3),7.+1.4*k.y);sage(p-vec3(at.x,lie(at)-.05,at.y),.35+.3*k.x,float(i));}}
}
void stage(){
    C=lens(vec3(0,3.0,0),vec3(.4,3.3,20.),1.5);L=normalize(vec3(-.60,.56,-.44));
    wgPx=bsPx=PEOPLE_PX=.010;bPx=.02;CASTN=5;
    vec2 a=vec2(.9,12.6),b=vec2(4.9,12.4),c=vec2(5.9,13.4),d=vec2(-.3,13.8),e=vec2(-1.5,12.2);
    Pose cup=doReach(poseKneel(1.),vec4(.50,-.18,-.04,0),false);
    CAST[0]=stage(WHO_NELL,cup,vec3(a.x,lie(a),a.y),.35);
    CAST[1]=stage(WHO_EMMET,doWave(poseStand(1.),1.,.3),vec3(b.x,lie(b),b.y),2.6);
    CAST[2]=stage(WHO_ADA,poseStand(2.),vec3(c.x,lie(c),c.y),2.95);
    CAST[3]=stage(WHO_JONAH,doAkimbo(poseStand(3.)),vec3(d.x,lie(d),d.y),.05);
    CAST[4]=stage(WHO_IDA,poseRun(.2),vec3(e.x,lie(e),e.y),.4);
}
bool behind(vec3 ro,vec3 rd,float t,inout float lit,inout vec3 n,inout float dist){
    float az=rd.x/rd.z,y=rd.y/rd.z,h=.10+.07*noise(az*4.+4.)+.02*noise(az*15.)+.006*noise(az*50.);
    if((t<0.||t>900.)&&y<h){float g=fold(az*30.,y,h-y);lit=.80-.22*smoothstep(.55,.95,g);n=vec3(0,.2,-1);dist=7000.;KEY=FAR;WAY=vec3(g>.75?.7:-.5,1,0);return true;}
    return false;
}
#define VEIL
// Steam leans away on the wind, one body that billows below and comes apart above. How high it stands towards us.
float plume(vec2 p){
    float up=sat((p.y-1.9)/5.2),s=-1.;vec2 o=p;
    p+=(.10+.30*up)*vec2(fbm(p*1.3+3.,3)-.5,fbm(p*1.3+11.,3)-.5)+.07*vec2(noise(o*5.)-.5,noise(o*5.+3.)-.5);
    for(int i=0;i<26;i++){float u=float(i)/25.,y=1.9+5.2*pow(u,1.12);vec3 h=hash3(vec3(float(i),3.,11.));
        float w=.17+.66*u*(1.65-u);vec2 c=vec2(.075*y*y-.33+(h.x-.5)*w*1.35,y+(h.y-.5)*w*.6);
        float r=w*(.66+.42*h.z)*smoothstep(1.18,.80,u);vec2 d=(p-c)/max(r,.01);float a=r*(1.-dot(d,d)),k=.10+.10*u,q=max(k-abs(a-s),0.)/k;
        s=max(a,s)+q*q*k*.25;}
    return s-.75*smoothstep(.35,1.05,up)*fbm(o*vec2(1.5,2.4)+5.,4)*(1.+up)-2.*smoothstep(.72,.86,up);
}
int veil(vec3 ro,vec3 rd,float t,out vec3 nn){
    float k=(MOUTH.z-ro.z)/rd.z;nn=vec3(0,0,-1);if(t>0.&&t<k)return 0;
    vec2 p=(ro+rd*k).xy-MOUTH.xy;if(p.y<1.3||p.y>8.||abs(p.x-1.6)>4.5)return 0;
    float s=plume(p);if(s<=0.)return 0;const vec2 e=vec2(.03,0);
    nn=normalize(vec3(s-plume(p+e.xy),s-plume(p+e.yx),-.03*1.1));return 1;
}
float heaven(vec3 rd,out int key){return skyTone(rd,vec4[5](vec4(-3.3,3.1,.8,2.6),vec4(.5,3.3,.6,2.5),vec4(-5.4,2.0,.45,2.6),vec4(0),vec4(0)),3,.56,key);}
void finish(vec3 p,vec3 n,float t){
    if(M==SOIL){float r=length(p.xz-MOUTH.xz);GR=smoothstep(4.,6.,r+1.5*noise(p.xz))*smoothstep(.3,.6,noise(p.xz*.4)+.25);A*=.86+.2*noise(p.xz*vec2(.2,.3));
        if(r<4.2+1.4*noise(p.xz*.7)){KEY=STONE;A=.95-.18*smoothstep(.45,.6,noise(p.xz*vec2(2.,.6)))*smoothstep(4.,1.,r);WAY=cross(n,vec3(0,1,0));if(r<.42)A=.2;}
        if(p.z>60.){A*=.92;WAY=mix(WAY,vec3(0,1,0)-n*n.y,.6);}}
    if(M==WET)A=.72+.2*noise(p.xz*vec2(.2,1.2));
}
#endif

#if CARD==12
// Three Island Ford. Down from the rim, over the Snake from island to island.
float stream(vec2 p){return p.y-205.-24.*sin(p.x*.008+.5);}               // across the river, 0 in the middle
vec3 isle(int i){return i==0?vec3(-26.,162.,1.):i==1?vec3(26.,204.,1.15):vec3(78.,246.,1.);}
float lie(vec2 p){
    float r=stream(p),h=-1.6+2.4*smoothstep(76.,92.,abs(r));
    for(int i=0;i<3;i++){vec3 k=isle(i);vec2 q=rot(-.10)*(p-k.xy);float e=length(q/vec2(46.,12.)/k.z)+.18*(noise(p*.07+float(i))-.5);h=max(h,mix(-1.6,1.1,smoothstep(1.08,.80,e)));}
    // our bluff, broken, forty metres up
    float rim=39.*smoothstep(92.,23.,p.y+.10*p.x+14.*(noise(p*.03+4.)-.5))+7.5*smoothstep(17.,2.,p.y);rim+=2.2*(fbm(p*.05,3)-.45)*smoothstep(0.,20.,rim);
    // and the lava wall of the other side
    float w=r+46.*(noise(p.x*.013+3.)-.5)+20.*(noise(p.x*.041)-.5)+7.*(noise(p.x*.13)-.5)+4.*(noise(p.x*.37)-.5),far_=(15.+9.*noise(p.x*.011+7.))*smoothstep(150.,163.,w)+(11.+15.*noise(p.x*.017+2.))*smoothstep(174.+14.*noise(p.x*.05),190.,w)+(14.+12.*noise(p.x*.012+4.)+2.5*noise(p.x*.3))*smoothstep(210.+10.*noise(p.x*.08),226.,w)+.02*max(w-230.,0.)+11.*smoothstep(96.,150.,w);
    return h+rim+far_+.3*(noise(p*.2)-.5)*step(-1.2,h);
}
void scene(vec3 p){
    put((p.y-lie(p.xz))*.42,SOIL,p);put(p.y+.55,WET,p);
    // the crossing: wagons in line from bank to island to island
    for(int i=0;i<8;i++){
        float k=float(i);vec2 a=k<2.?vec2(-62.+13.*k,124.+13.*k):k<4.?vec2(-10.+15.*(k-2.),171.+13.*(k-2.)):k<6.?vec2(40.+15.*(k-4.),213.+12.*(k-4.)):vec2(92.+13.*(k-6.),256.+10.*(k-6.));
        if(length(p.xz-a)>22.)continue;
        float h=max(lie(a),-1.7),w=.78;vec3 q=yaw(p-vec3(a.x,h,a.y),w)/1.6;float d1=D;D=D/1.6;HEADS(wagon(q,k,.03*sin(k*3.),.3),w)HEADS(teamAndTongue(q,k*.7,2),w)D*=1.6;
    }
    // the last ones, on the way down past us
    vec3 q=onto(p,vec2(5.4,18.6),1.95,2.);HEADS(wagon(q,1.,-.03,.5),1.95)HEADS(teamAndTongue(q,.9,2),1.95)
    HEADS(horseman(onto(p,vec2(-7.6,17.4),1.25,1.),.4,HORSE_STAND,1.,5.,BARE),1.25)
    company(p);
    if(p.z<16.&&p.y>34.){boulder(p-vec3(-3.6,lie(vec2(-3.6,9.))+.15,9.),vec3(1.1,.6,.8),3.);boulder(p-vec3(-5.6,lie(vec2(-5.6,9.4))+.1,9.4),vec3(.8,.7,.6),8.);
        for(int i=0;i<6;i++){vec2 k=hash2(vec2(float(i),64.));vec2 at=vec2(-8.+2.9*float(i),8.+2.6*k.y);sage(p-vec3(at.x,lie(at)-.05,at.y),.45+.4*k.x,float(i));}}
    if(p.z>130.&&p.y<12.)for(int i=0;i<3;i++){vec3 k=isle(i);for(int j=0;j<4;j++){vec2 h=hash2(vec2(float(i),float(j)));leafy(p-vec3(k.x-28.+18.*float(j)+6.*h.x,.6,k.y+1.5*(h.y-.5)+4.),5.+3.*h.y,3.2,h.x*9.);}}
}
void stage(){
    C=lens(vec3(0,lie(vec2(0))+3.8,0),vec3(4.,28.5,90.),1.45);L=normalize(vec3(-.58,.58,-.40));
    wgPx=bsPx=PEOPLE_PX=.012;bPx=.02;CASTN=3;
    vec2 a=vec2(-1.7,14.8),b=vec2(-.6,15.2),c=vec2(3.2,22.);
    CAST[0]=stage(WHO_ADA,doReach(poseStand(1.),vec4(.42,.08,-.1,0),false),vec3(a.x,lie(a),a.y),1.35);
    CAST[1]=stage(WHO_IDA,poseStand(2.),vec3(b.x,lie(b),b.y),1.5);
    CAST[2]=stage(WHO_JONAH,poseWalk(.2,.55),vec3(c.x,lie(c),c.y),1.95);
}
bool behind(vec3 ro,vec3 rd,float t,inout float lit,inout vec3 n,inout float dist){
    float az=rd.x/rd.z,y=rd.y/rd.z,h=.012+.030*noise(az*5.+1.)+.012*noise(az*19.);
    if((t<0.||t>1500.)&&y<h){float g=fold(az*40.,y,h-y);lit=.82-.2*smoothstep(.55,.95,g);n=vec3(0,.2,-1);dist=7000.;KEY=FAR;WAY=vec3(g>.75?.7:-.5,1,0);return true;}
    return false;
}
float heaven(vec3 rd,out int key){return skyTone(rd,vec4[5](vec4(3.4,1.6,.85,2.6),vec4(-3.6,1.5,.7,2.6),vec4(.2,2.4,.6,2.4),vec4(0),vec4(0)),0,.58,key);}
void finish(vec3 p,vec3 n,float t){
    if(M==SOIL){GR=smoothstep(.35,.6,noise(p.xz*.3)+.2)*smoothstep(.75,.92,n.y);A*=.88+.2*noise(p.xz*vec2(.08,.1));
        if(n.y<.80||(p.z>300.&&n.y<.93)){KEY=STONE;A=.70+.16*noise(vec2(p.x*.35,p.y*.12));WAY=vec3(0,1,0)-n*n.y;GR=0.;}else if(p.z<110.)KEY=noise(p.xz*.12)>.52?EARTH:GRASS;}
    if(M==WET)A=.66+.24*noise(p.xz*vec2(.030,.25));
}
#endif

#if CARD==16
// Mount Hood from The Dalles. The road ends here and the river goes on.
float lie(vec2 p){
    float shore=p.y-24.-10.*smoothstep(4.,-22.,p.x)-3.*noise(p.x*.13);
    float st=noise(p*.11+2.)*4.+.35*noise(p*.6),h=.9+.45*(floor(st)+smoothstep(.62,1.,fract(st)))-7.*smoothstep(-2.,2.5,shore);
    h+=.12*(noise(p*1.7)-.5)+2.2*smoothstep(10.,3.,p.y)*smoothstep(-2.,-9.,p.x);
    float f=p.y-190.-40.*noise(p.x*.012+2.)+.25*p.x;
    h=max(h,-5.+smoothstep(-10.,30.,f)*(8.+30.*smoothstep(0.,300.,f)*(.35+1.*fbm(p*.006+3.,4))));
    float s=-p.x-95.-20.*noise(p.y*.01);h=max(h,-5.+smoothstep(0.,60.,s)*(40.+60.*fbm(p*.010+1.,3)));
    return h;
}
void scene(vec3 p){
    put((p.y-lie(p.xz))*.5,SOIL,p);put(p.y+1.2,WET,p);
    // a raft with a wagon's bed and hood on it, two at the sweeps
    vec3 r=yaw(p-vec3(7.5,-1.15,44.),2.75);
    HEADS(raft(vec3(r.x,r.y,r.z),.25,0.,1.),2.75)HEADS(raftHood(r),2.75)
    vec3 u=yaw(p-vec3(40.,-1.15,104.),2.95);HEADS(raft(u,-.3,0.,1.),2.95)HEADS(raftHood(u),2.95)
    HEADS(wagon(onto(p,vec2(-10.0,20.5),.12,1.5),0.,.01,.3),.18)
    HEADS(ox(onto(p,vec2(-3.6,23.4),.35,.8),.3,OX_STAND,1.,1.2),.5)
    company(p);
    pine(p-vec3(12.4,lie(vec2(12.4,16.))-.2,16.),13.5,2.9,3.);pine(p-vec3(16.6,lie(vec2(16.6,18.))-.2,18.),10.5,2.5,6.);pine(p-vec3(-19.5,lie(vec2(-19.5,23.))-.2,23.),12.,2.7,1.);
    if((p.z>150.||p.x<-80.)&&p.y<110.){float g=13.;vec2 c=floor(p.xz/g),h=hash2(c+5.);vec2 f=abs(p.xz-(c+.5)*g);put(max(g*.5-max(f.x,f.y),0.)+2.6,CONE,p);
        vec2 at=(c+.32+.36*h.yx)*g;float y=lie(at);if(h.x>.22&&y>3.&&at.y<620.)pine(p-vec3(at.x,y-.4,at.y),9.+8.*h.y,2.3+1.2*h.x,h.x*7.);}
    if(p.z<12.&&p.y<5.){for(int i=0;i<6;i++){vec2 k=hash2(vec2(float(i),74.));vec2 at=vec2(i<3?-7.4+1.9*float(i):3.4+1.9*float(i-3),7.2+1.6*k.y);sage(p-vec3(at.x,lie(at)-.05,at.y),.4+.3*k.x,float(i));}}
    barrel(p-vec3(.9,lie(vec2(.9,21.)),21.));crate(yaw(p-vec3(1.9,lie(vec2(1.9,20.6)),20.6),.5),vec3(.5,.33,.4),2.);
}
void stage(){
    C=lens(vec3(0,8.2,0),vec3(1.2,6.6,40.),1.5);L=normalize(vec3(-.66,.50,-.40));
    wgPx=bsPx=PEOPLE_PX=.012;bPx=.02;CASTN=5;
    vec2 a=vec2(-3.7,18.4),b=vec2(-2.6,18.8);
    vec3 s=vec3(7.5,-1.15,44.);
    CAST[0]=stage(WHO_ADA,poseStand(1.),vec3(a.x,lie(a),a.y),.75);
    CAST[1]=stage(WHO_IDA,doWave(poseStand(2.),1.,.3),vec3(b.x,lie(b),b.y),.9);
    CAST[2]=stage(WHO_JONAH,poseSweep(1.,.2),s+vec3(1.1,.28,-.45),2.75+PI);
    CAST[3]=stage(WHO_NELL,poseStand(4.),s+vec3(-1.9,.28,.6),2.75);
    CAST[4]=stage(WHO_EMMET,doAkimbo(poseStand(2.)),vec3(-1.2,lie(vec2(-1.2,20.4)),20.4),1.0);
}
bool behind(vec3 ro,vec3 rd,float t,inout float lit,inout vec3 n,inout float dist){
    if(t>0.&&t<1500.)return false;
    vec3 o=vec3(-1.5,.34,-9.2);rd=normalize(vec3(rd.x,rd.y*1.22,rd.z));float k=reachPeaks(o,rd,HOOD,2.,22.);
    if(k<0.)return false;
    vec3 p=o+rd*k;float px=footprint(k);n=peakNormal(p.xz,HOOD,px*2.);
    float lam=max(0.,dot(n,L)),s=peakShadow(p+vec3(0,.03,0),L,HOOD);
    float snow=smoothstep(-.03,.03,p.y-1.02+.55*(noise(p.xz*1.8)-.5)+.5*(n.y-.6));
    float al=mix(.50,1.,snow);lit=al*(.40+.16*n.y+.62*lam*s);lit=mix(lit,.88,.16);
    KEY=snow>.5?SNOW:FAR;dist=2500.+k*500.;WAY=normalize(vec3(0,1,0)-n*n.y+cross(n,vec3(0,1,0))*.25);
    return true;
}
float heaven(vec3 rd,out int key){return skyTone(rd,vec4[5](vec4(-3.2,2.35,.75,2.6),vec4(4.7,2.5,.65,2.6),vec4(-.9,3.0,.42,2.6),vec4(0),vec4(0)),3,.56,key);}
void finish(vec3 p,vec3 n,float t){
    if(M==SOIL){GR=smoothstep(.4,.6,noise(p.xz*.4)+.15)*smoothstep(.75,.92,n.y);A*=.88+.2*noise(p.xz*vec2(.2,.2));
        if(n.y<.80||(p.z<60.&&p.y<.4)){KEY=STONE;A=.55;WAY=vec3(0,1,0)-n*n.y;GR=0.;}else if(p.z<60.)KEY=noise(p.xz*.3)>.55?EARTH:GRASS;
        if(p.z>150.){KEY=LEAF;A=.62;GR=0.;WAY=mix(WAY,vec3(0,1,0),.4);}}
    if(M==WET){float g=noise(p.xz*vec2(.035,.32)+.6*noise(p.xz*.05));A=.62+.34*g;}
}
#endif

#if CARD==17
// The falls of the Willamette at Oregon City. The end of the road, and there is a mill.
// One bank carries everything people have built: the mill with its feet in the pool, the road up from it,
// the town on the shelf above. The river comes between two shores, goes over the edge and lies still.
const float LIP=10.;
const vec2 AT_MILL=vec2(-24.,64.);
float brink(float x){float u=(x-17.)/34.;return 106.-26.*pow(abs(u),2.2)/(1.+.3*u*u)+3.5*sin(x*.16+.6)+2.2*sin(x*.37)+1.6*noise(x*.7);}   // z of the edge
// how far inland of either shore, in metres
float inL(vec2 p){
    vec2 q=p-AT_MILL;float a=min(-15.5-.20*max(p.y-82.,0.)-p.x,.247*q.x+.969*q.y+2.4),b=min(-32.-p.x,p.y-18.);
    return -smin(-a,-b,1.6)+(1.7*(noise(p*.23)-.5)+.8*(noise(p*.8)-.5))*smoothstep(6.5,10.,length(q));
}
float inR(vec2 p){return p.x-mix(9.,46.,smoothstep(25.,66.,p.y))-.13*max(p.y-66.,0.)+2.2*(noise(p*.21+7.)-.5)+.9*(noise(p*.8+3.)-.5);}
float STEEP=0.;                                                               // 1 where a bank drops to the water
float lie(vec2 p){
    float z=p.y-brink(p.x),h=mix(-2.,LIP-.6,smoothstep(-1.2,.9,z)),l=inL(p),r=inR(p);h=mix(h,LIP+7.5,smoothstep(222.,262.,p.y));STEEP=smoothstep(9.,5.,min(abs(l-1.),abs(r-1.)));   // the river bends away
    float climb=smoothstep(67.,86.,p.y),back=smoothstep(90.,145.,p.y);
    float tl=mix(.9+4.9*smoothstep(-29.8,-32.0,p.x),LIP+2.,climb)+5.5*back,tr=mix(1.5,LIP+2.6,smoothstep(50.,80.,p.y))+7.*back+.12*clamp(r,0.,20.);
    float tall=smoothstep(4.,9.,p.y>60.?max(tl,tr):0.);                                       // a high bank comes down in two steps
    h=max(h,max(mix(-3.,tl,smoothstep(-1.2,1.2,l)*mix(1.,.62,tall)+.38*tall*smoothstep(2.2,4.4,l+1.5*noise(p*.5+4.))),mix(-3.,tr,smoothstep(-1.2,1.2,r)*mix(1.,.62,tall)+.38*tall*smoothstep(2.2,4.4,r+1.5*noise(p*.5+9.)))));
    h+=.7*(noise(p*.33)-.5)*smoothstep(-.6,2.,max(l,r))*smoothstep(7.,12.,length(p-AT_MILL));
    h+=52.*smoothstep(225.,470.,p.y)*(.35+.9*fbm(p*.007+2.,4));
    float rk=4.2*smoothstep(5.2,1.2,length((p-vec2(16.0,35.4))*vec2(.62,1.)));                  // the rock the fishers stand on
    return max(h,-2.+rk+(rk>.1?.5*(noise(p*.8)-.5):0.));
}
// How far the ledges step out below the brink, u 0 at the lip and 1 at the pool.
float steps(float x,float u){
    float j=.16*(noise(x*.23+3.)-.5),a=.35+1.5*noise(x*.17+7.),b=.6+3.2*noise(x*.11+1.),c=.8+2.6*noise(x*.27+5.);
    return a*smoothstep(.16+j,.24+j,u)+b*smoothstep(.44-j,.54-j,u)+c*smoothstep(.74+j,.82+j,u)+.5*u;
}
// Noses of basalt part the water from the lip right down to the pool.
float wetAt(float x,float u){return smoothstep(.34,.43,noise(vec2(x*.155+2.6,u*.30))+.30*(noise(vec2(x*.75+4.,u*2.6))-.5)-.07*u);}
void house(vec3 p,vec2 at,float a,vec3 h,float ridge,float seed){vec2 f=at+h.x*vec2(cos(a),sin(a));bHouse(yaw(p-vec3(at.x,lie(f)-.15,at.y),a),h,ridge,B_LIME,seed);}
void scene(vec3 p){
    float g0=p.y-lie(p.xz);if(STEEP>0.&&abs(g0)<8.)g0+=STEEP*(1.5*(noise(p*vec3(.42,.26,.42))-.5)+.8*(noise(p*vec3(1.1,.7,1.1)+5.)-.5))*smoothstep(7.,11.,length(p.xz-AT_MILL))*smoothstep(3.6,6.5,length((p.xz-vec2(15.4,35.2))*vec2(.8,1.)));   // broken basalt
    put(g0*mix(.55,.27,STEEP),SOIL,p);put(p.y+.9,WET,p);
    float z=p.z-brink(p.x);
    if(p.x>-20.&&p.x<82.){
        put(max((p.y-LIP),-z),WET,vec3(p.x,p.y,7.));                          // the river above
        float u=sat((LIP-p.y)/(LIP+1.)),f=steps(p.x,u),w=wetAt(p.x,u),dry=1.-w;
        float face=-(z+f+1.5*dry)*.62+1.0*(noise(vec3(p.x*.5,p.y*.45,3.))-.5)+.26*(noise(p*1.4)-.5);
        put(max(face,max(p.y-LIP+.35-1.0*dry+.5*(noise(p.x*.8)-.3),z-6.))*.5,SLAB,vec3(p.xy,9.));
        float s=p.x-.8*p.z*clamp((p.x-17.)/4.,-1.,1.);                             // along the edge, which runs towards us at either end
        float rope=.30*(noise(vec2(s*1.7+.9*noise(p.y*.35),p.y*.12))-.5)+.20*(noise(vec2(s*4.4+.6*noise(p.y*.8),p.y*.22))-.5)+.10*(noise(vec2(s*9.5,p.y*.4))-.5);
        float skin=-(z+f)*.75-(1.15*w-.62)-rope*(.4+.6*u)-.35*smoothstep(0.,.06,u);
        put(max(skin,max(p.y-LIP-.15,z-3.5))*.42,SPRAY,vec3(p.x,p.y,1.));
        float hop=noise(p.x*.21+4.);                                             // it boils where it lands
        put((length(vec2((z+f+1.8)*.55,(p.y+1.1)*1.15))-(.9+1.3*hop)*(.45+.55*w)+1.0*(natPuffs(p*.55)*-1.+.5)+.5*(noise(p*1.9)-.5))*.42,SPRAY,vec3(p.x,p.y,2.));
    }
    mill(yaw(p-vec3(AT_MILL.x,-.5,AT_MILL.y),-.25),.4);
    put((sdEll(p-vec3(-21.1,-1.,58.5),vec3(1.7,.75,1.3))+.35*(noise(p*1.7)-.5)+.2*(noise(p*4.)-.5))*.7,SPRAY,vec3(p.x,p.y,2.));       // where the wheel lets go of its water
    if(p.x<-16.&&p.z>80.){
        church(yaw(p-vec3(-44.,lie(vec2(-44.,108.))-.1,108.),-1.0));
        shop(yaw(p-vec3(-52.,lie(vec2(-52.,95.))-.1,95.),-.85),4.,5.4,5.,B_LIME,2.,-1.);
        house(p,vec2(-32.5,106.),-.70,vec3(4.2,3.4,3.4),6.8,1.);house(p,vec2(-41.,132.),-1.9,vec3(4.4,3.5,3.4),7.0,3.);house(p,vec2(-62.,126.),-1.5,vec3(4.4,3.5,3.4),7.0,5.);
    }
    company(p);
    if(p.z>50.){float g=12.;vec2 c=floor(p.xz/g),h=hash2(c+5.);vec2 f=abs(p.xz-(c+.5)*g);put(max(g*.5-max(f.x,f.y),0.)+1.,CONE,p);
        vec2 at=(c+.32+.36*h.yx)*g;float y=lie(at);if(h.x>.25&&at.y<520.&&(inR(at)>4.&&at.y>64.||at.y>240.||at.y>146.&&inL(at)>5.))pine(p-vec3(at.x,y-.4,at.y),11.+9.*h.y,2.6+1.2*h.x,h.x*7.);}
    boulder(p-vec3(21.6,1.2,37.),vec3(4.2,2.5,3.4),2.);boulder(p-vec3(27.,1.4,42.),vec3(5.2,3.4,3.8),6.);boulder(p-vec3(13.0,-.6,38.),vec3(1.8,1.0,1.4),4.);boulder(p-vec3(19.4,.4,32.),vec3(3.2,1.9,2.2),11.);
    boulder(p-vec3(-6.4,-1.1,45.4),vec3(2.4,1.7,1.8),8.);boulder(p-vec3(-3.6,-1.2,44.2),vec3(1.7,1.1,1.4),3.);boulder(p-vec3(-9.2,-1.2,44.),vec3(1.4,.9,1.2),5.);boulder(p-vec3(9.,-1.3,66.),vec3(2.8,1.6,2.0),12.);boulder(p-vec3(-13.6,-1.1,60.),vec3(2.0,1.3,1.6),9.);
    // the platform of the people who have always fished here, and the long net
    vec3 k=p-vec3(15.0,2.35,34.6);
    put(sdBox(k-vec3(-1.6,.0,.6),vec3(1.7,.05,.7)),PLANK,k);put(sdCap(k,vec3(-3.,.0,.1),vec3(-1.5,-3.6,1.),.06),POLE,k);put(sdCap(k,vec3(-3.,.0,1.1),vec3(-1.3,-3.6,.9),.06),POLE,k);
    vec3 n0=vec3(-2.6,1.35,.55),n1=vec3(-5.6,-3.2,1.1);put(sdCap(k,n0+(n0-n1)*.14,n1,.032),POLE,k);
    vec3 e=k-n1;put(length(vec2(length(e.xz)-.6,e.y))-.04,POLE,k);
}
void stage(){
    C=lens(vec3(0,14.5,0),vec3(2.,8.7,70.),1.55);L=normalize(vec3(.50,.58,-.56));
    wgPx=bsPx=PEOPLE_PX=.014;bPx=.02;CASTN=2;
    CAST[0]=stage(WHO_RIDER,doReach(doReach(poseStand(1.),vec4(.45,-.02,.02,0),false),vec4(.28,.10,-.05,0),true),vec3(12.6,2.40,35.2),PI-.15);
    CAST[1]=stage(WHO_EMMET,poseSit(1.,1.),vec3(16.0,lie(vec2(16.0,35.4))+.02,35.4),2.8);
}
bool behind(vec3 ro,vec3 rd,float t,inout float lit,inout vec3 n,inout float dist){
    float az=rd.x/rd.z,y=rd.y/rd.z,h=.085+.05*noise(az*5.+1.)+.012*noise(az*19.);
    if((t<0.||t>1500.)&&y<h){float g=fold(az*40.,y,h-y);lit=.80-.2*smoothstep(.55,.95,g);n=vec3(0,.2,-1);dist=7000.;KEY=FAR;WAY=vec3(g>.75?.7:-.5,1,0);return true;}
    return false;
}
float heaven(vec3 rd,out int key){return skyTone(rd,vec4[5](vec4(3.1,2.25,.75,2.6),vec4(-2.0,2.35,.65,2.6),vec4(.7,2.9,.42,2.5),vec4(0),vec4(0)),3,.56,key);}
void finish(vec3 p,vec3 n,float t){
    if(M==SOIL){GR=smoothstep(.4,.6,noise(p.xz*.4)+.2)*smoothstep(.75,.92,n.y);A*=.88+.2*noise(p.xz*vec2(.2,.2));
        float road=abs(p.x-mix(-18.5,-41.,smoothstep(66.,99.,p.z))-.8*sin(p.z*.3));
        if(n.y<.72&&p.z<215.){KEY=STONE;A=.50+.14*noise(p.xz);WAY=vec3(0,1,0)-n*n.y+vec3(.25,0,0);GR=0.;}else if(p.z>225.||p.z>62.&&p.x>20.){KEY=LEAF;A=.60;GR=0.;}else if(n.y<.76||p.y<.3||p.x>0.&&p.z<60.){KEY=STONE;A=.52+.12*noise(p.xz);WAY=vec3(0,1,0)-n*n.y+vec3(.3,0,0);GR=0.;}
        else if(p.z>65.&&p.z<101.&&road<1.5){KEY=EARTH;A=.98;GR=0.;}}
    if(M==WET){float g=noise(p.xz*vec2(.07,.42)+.6*noise(p.xz*.05));A=.62+.36*g+.3*smoothstep(26.,4.,brink(p.x)-p.z)*step(p.y,3.);}
    if(M==B_SPILL){WAY=cross(n,vec3(.247,0,.969))+vec3(0,.05,0);A=.70+.40*noise(vec2(Q.y*4.,Q.x*.5));}   // the wheel's water runs the way the wheel does
    if(M==SPRAY){WAY=Q.z<1.5?vec3(.05,1,0)-n*n.y:cross(n,vec3(0,1,0))+vec3(0,.6,0);A=1.06;SZ=1.0;
        if(Q.z<1.5){float x=p.x,u=sat((LIP-p.y)/(LIP+1.)),j=.16*(noise(x*.23+3.)-.5);                // under every ledge the sheet hangs in its own shade
            float a=smoothstep(.20+j,.25+j,u)*smoothstep(.44+j,.27+j,u),b=smoothstep(.49-j,.55-j,u)*smoothstep(.74-j,.57-j,u);
            A=(1.02-.26*smoothstep(.45,.7,noise(vec2(x*1.1+.5*noise(p.y*.3),p.y*.10)))-.24*smoothstep(.5,.7,noise(vec2(x*2.7,p.y*.2+4.))))*(1.-.42*max(a,b)*(.5+noise(x*.5)));}}
    if(M==SLAB&&Q.z==9.)A=.34;
}
#endif

void shoot(vec2 uv){
    stage();
    vec3 ro=C.ro,rd=ray(C,uv);
    float t=reach(ro,rd,.6,1800.);vec3 ax=AX;
    float lit=1.,sh=1.;vec3 n=vec3(0,0,-1);int key=SKY,label=0;vec3 way=C.r;float gr=0.,sz=1.,alb=1.;
    if(t>0.){
        vec3 p=ro+rd*t;float e=max(1.1*t/(FOC*ALL.x*.5),.0006);n=normal(p,e);AX=ax;label=M;
        paint(p,n,rd,t);finish(p,n,t);key=KEY;way=WAY;gr=GR;sz=SZ;alb=A;
        float lam=dot(n,L),k=max(lam,0.),s=t<900.&&lam>0.?soft(p+n*e*3.,L,min(60.,8.+t*.5),18.):1.,ao=mix(1.,occlusion(p,n,clamp(t*.02,.12,2.5)),.8);
        sh=k*s;lit=alb*((.24+.14*n.y+.05*max(0.,dot(n,-rd)))*ao+.80*k*s);
        if(M==SPRAY)lit=clamp(.44+.60*lit,0.,1.);
        lit=mix(lit,.90,1.-exp(-max(t-30.,0.)/HAZE));
    }else t=-1.;
    if(t<0.&&rd.y<-.0004){t=min(1700.,ro.y/-rd.y);n=vec3(0,1,0);key=KEY=SKIM;label=M=WET;lit=.80;way=C.r;}
    float dist=t;bool far_=behind(ro,rd,t,lit,n,dist);
    if(far_){key=KEY;way=WAY;label=200+KEY;gr=0.;}
    else if(t<0.){lit=heaven(rd,key);way=C.r;label=0;dist=1e5;n=-rd;}
#ifdef VEIL
    {vec3 v;int id=veil(ro,rd,t,v);if(id>0){key=STEAM;label=id+150;gr=0.;dist=60.;n=v;lit=mix(.46,1.05,smoothstep(-.60,.15,dot(v,normalize(vec3(-.55,.70,-.45)))));alb=1.;way=normalize(C.r*-v.y+C.u*v.x+1e-3);sz=1.;}}
#endif
    // the burin's way, laid on the plate
    vec3 at=rd*max(min(dist,1e4),1.);vec3 a=vec3(dot(at,C.r),dot(at,C.u),dot(at,C.f));way=normalize(way+1e-6);
    vec3 b=a+vec3(dot(way,C.r),dot(way,C.u),dot(way,C.f))*a.z*.001;
    vec2 d=b.xy/b.z-a.xy/a.z;d/=max(length(d),1e-9);
    oInk=vec4(lit,alb,float(key),sh);oDepth=dist;oNorm=vec4(dot(n,C.r),dot(n,C.u),dot(n,C.f),float(label+key*300));oDir=vec4(d,gr,sz);
}
void main(){shoot((gl_FragCoord.xy+AT-ALL*.5)*2./ALL.x);}
