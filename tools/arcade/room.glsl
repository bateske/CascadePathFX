//@ picture room size=1920,1080 arg=0 ss=3 ink=1.7 quality=90
//@ picture room-tall size=1080,1920 arg=1 ss=3 ink=1.7 quality=90
//@ picture room-near size=1920,1080 arg=2 ss=3 ink=1.7 quality=90
//@ sign 0 size=700,240 text=OXEN
//@ sign 1 size=700,240 text=DRINK
//@ sign 2 size=400,240 text=NO
//@ sign 3 size=1200,150 text=ON_THE_PREMISES
//@ sign 4 size=700,240 text=FREE
//@ sign 5 size=1100,220 text=DRINK_FREE
//@ sign 6 size=1000,240 text=DYSENTERY
// THE SALOON. One room, three views. ARG 0 is the wide one, ARG 1 the tall one. ARG 2 is
// the wide one again for 4:3 windows, where less shows beside the machine: all moves closer.
// x right, y up, z away from us, metres. The lens is 1.5 m up at z 0 and looks
// straight at the back wall. Groups stand where place() puts them; inside a
// group the numbers are its own. IN() skips a group that cannot be the nearest.
#include "core.glsl"
#include "march.glsl"
#include "lamp.glsl"
const int FLOOR=1,WALL=2,BEAM=3,BAR=4,TOP=5,BRAS=6,MIRR=7,SHELF=8,BOTT=9,IRO=10,PAPR=11,GLAS=12,FLAM=13,HIDE=14,HEAD=15,HORN=16,EYE=17,HOOF=18,
    MUG=19,FOAM=20,SIGNA=21,SIGNB=22,ROP=23,PIANO=24,KEYS=25,FELT=26,CARD=27,COIN=28,STAG=29,ANTL=30,WHEEL=31,CHAIR=32,WAX=33,PLAQ=34,CEIL=35,TUMB=36,SIDE=37,COLL=38,EMPT=39,LID=40;
const float BACKZ=7.5,BARZ=6.15;                // the back wall, the front of the long bar
#define WIDE (ARG!=1)
float WINGX,MIRX,LONG,SA=1.,SB=1.;                          // the bar's corner, the middle of the mirror, the bar's right end
int SH=0;                                       // the light being traced: 1 room and lamp, 2 chandelier, 3 candle. None is in its own way
vec3 OXAT,LAMPAT,WHEELAT,PIANOAT,TABLEAT,SGNA,SGNB,STAGAT,KEYAT;vec2 OXF,OXG;float TR,CS,STAGS;
#define IN(c,h) (sdBox(p-(c),h)<D)
void place(){
    bool w=WIDE;float a=.42;
    WINGX=w?-2.39:-.86;MIRX=w?0.:-.95;LONG=w?2.25:3.4;
    OXF=vec2(-cos(a),-sin(a));OXG=vec2(sin(a),-cos(a));
    if(ARG==2){WINGX=-1.98;SA=.88;SB=.70;}
    OXAT=vec3(WINGX+1.12*cos(a),0,5.30);
    LAMPAT=w?vec3(-3.23,2.62,4.95):vec3(-1.52,2.02,4.75);
    WHEELAT=w?vec3(0,3.25,4.5):vec3(.05,2.45,4.7);
    PIANOAT=w?vec3(3.82,0,7.1):vec3(9,0,9);
    TABLEAT=w?vec3(1.88,.75,3.35):vec3(.02,.75,-.186);TR=w?.52:.90;CS=w?1.6:.94;
    SGNA=w?vec3(-3.07,3.04,6.2):vec3(.86,2.05,6.3);SGNB=w?vec3(3.99,2.52,7.44):vec3(-.056,.788,.632);
    STAGAT=w?vec3(3.62,3.175,7.42):vec3(2.32,2.18,7.42);
    STAGS=w?.76:.84;
    if(ARG==2){SGNA.x=-2.87;SGNB.x=3.50;STAGAT=vec3(3.42,3.02,7.42);TABLEAT.x=1.76;PIANOAT.x=3.62;}
    KEYAT=w?vec3(-3.9,3.8,1.4):vec3(-3.2,3.7,1.4);
}
// ---- things of the house -------------------------------------------------
float ringD(vec3 p,float R,float r){return length(vec2(length(p.xy)-R,p.z))-r;}
float rodX(vec3 p,float r){return length(p.yz)-r;}
// One bottle on a shelf, foot at the origin. s picks its shape.
void bottle(vec3 p,float s){
    float h=.24+.10*hash(s+.3),r=.036+.014*hash(s+.7),l=length(p.xz),y=p.y;
    float w=mix(r,.013,smoothstep(h*.52,h*.52+.05+.05*hash(s+.1),y));
    float d=max(l-w,abs(y-h*.5)-h*.5)*.8-.003;
    d=min(d,sdCyl(p-vec3(0,h,0),.017,.008)-.002);
    put(d,BOTT,vec3(p.x/r,y/h,s));
}
void backBar(vec3 p){
    if(!IN(vec3(0,1.9,7.2),vec3(2.55,1.15,.34)))return;
    vec3 q=p-vec3(0,0,7.5);float ax=abs(p.x);
    put(sdBox(q-vec3(0,.98,-.28),vec3(2.5,.045,.30))-.008,SHELF,p);
    // The mirror in its frame.
    vec2 m=q.xy-vec2(0,1.86);float fr=sdBox(m,vec2(.90,.74));
    put(max(max(fr-.10,-fr),abs(q.z+.10)-.055)-.006,SHELF,p.yxz+vec3(3.));
    put(max(abs(fr-.012)-.014,abs(q.z+.17)-.018),BRAS,p);
    put(max(fr,abs(q.z+.05)-.02),MIRR,p);
    // Turned columns, the shelves between them, a cornice and its crest.
    float cx=min(abs(ax-1.09),abs(ax-2.42)),cy=p.y;
    float cr=.045+.016*step(abs(fract(cy*2.1)-.5),.06)+.010*sin(cy*13.);
    put(max(length(vec2(cx,q.z+.42))-cr,abs(cy-1.86)-.84)*.8,SHELF,vec3(p.y,cx,0));
    float sx=ax-1.755;
    for(int i=0;i<2;i++)put(sdBox(vec3(sx,q.y-(1.44+.42*float(i)),q.z+.18),vec3(.62,.014,.15))-.003,SHELF,p);
    put(sdBox(q-vec3(0,2.74,-.24),vec3(2.52,.045,.27))-.01,SHELF,p);
    put(sdBox(q-vec3(0,2.82,-.27),vec3(2.58,.028,.32))-.008,SHELF,p+vec3(0,0,5));
        // Bottles, shoulder to shoulder, a few missing.
    float row=clamp(floor((p.y-1.02)/.42),0.,2.),y0=row<.5?1.033:row<1.5?1.457:1.877;
    float n=clamp(floor(sx/.118),-5.,4.);
    for(int i=-1;i<=1;i++){
        float k=clamp(n+float(i),-5.,4.),s=k*1.7+row*9.1+(p.x>0.?31.:0.);
        if(hash(s+5.)<.10)continue;
        bottle(vec3(sx-(k+.5)*.118+.02*(hash(s)-.5),p.y-y0,q.z+.19+.05*hash(s+2.)),s);
    }
}
void bar(vec3 p){
    // The long bar, across the room behind everything.
    float mid=(WINGX+LONG)*.5,hw=(LONG-WINGX)*.5;
    if(IN(vec3(mid,.62,BARZ+.25),vec3(hw+.2,.66,.55))){
        vec3 q=p-vec3(mid,0,BARZ);
        float pan=abs(mod(q.x+.45,.9)-.45),in2=sdBox(vec2(pan,p.y-.60),vec2(.33,.32));
        float f=sdBox(q-vec3(0,.52,.30),vec3(hw,.52,.30))-.006;
        f=max(f,-max(in2,abs(q.z)-.028));f=min(f,max(max(sdBox(vec2(pan,p.y-.60),vec2(.25,.24)),abs(q.z-.018)-.024),abs(q.x)-hw));
        put(f,BAR,vec3(q.x,p.y,floor((q.x+.45)/.9)));
        put(sdBox(q-vec3(0,.05,-.02),vec3(hw,.06,.04))-.006,BAR,vec3(q.x,p.y,9));
        put(sdBox(q-vec3(0,1.085,.26),vec3(hw+.06,.030,.40))-.014,TOP,q);
        float b=mod(q.x+.6,1.2)-.6;
        put(max(rodX(q-vec3(0,.21,-.16),.024),abs(q.x)-hw),BRAS,p);
        put(min(sdBox(vec3(b,q.y-.21,q.z+.08),vec3(.012,.012,.08)),length(vec3(b,q.y-.21,q.z+.16))-.036),BRAS,p);
    }
    // The corner that comes towards us, where the ox stands.
    if(IN(vec3(WINGX-.32,.62,5.0),vec3(.6,.66,1.25))){
        vec3 q=p-vec3(WINGX,0,BARZ);float L=1.15;
        vec3 r=vec3(q.z+L,q.y,-q.x);                        // r.x along, r.z into the bar
        float pan=abs(mod(r.x+.38,.76)-.38),in2=sdBox(vec2(pan,p.y-.60),vec2(.27,.32));
        float f=sdBox(r-vec3(0,.52,.32),vec3(L,.52,.32))-.006;
        f=max(f,-max(in2,abs(r.z)-.028));f=min(f,max(max(sdBox(vec2(pan,p.y-.60),vec2(.19,.24)),abs(r.z-.018)-.024),abs(r.x)-L));
        f=max(f,-max(sdBox(vec2(r.z-.32,p.y-.60),vec2(.23,.33)),abs(r.x+L)-.026));
        put(f,BAR,vec3(r.x+r.z*.7,p.y,floor((r.x+.38)/.76)+20.));
        put(sdBox(r-vec3(0,.05,-.02),vec3(L,.06,.04))-.006,BAR,vec3(r.x,p.y,29));
        put(sdBox(r-vec3(0,1.085,.28),vec3(L+.06,.030,.42))-.014,TOP,r);
        float b=mod(r.x+.5,1.)-.5;
        put(max(rodX(r-vec3(0,.21,-.16),.024),abs(r.x)-L),BRAS,p);
        put(length(r-vec3(-L,.21,-.16))-.038,BRAS,p);
        put(min(sdBox(vec3(b,r.y-.21,r.z+.08),vec3(.012,.012,.08)),length(vec3(b,r.y-.21,r.z+.16))-.036),BRAS,p);
    }
}
const vec3 HTIP=vec3(-.05,.50,.40);
// ---- the customer --------------------------------------------------------
// Faces +x, stands on y 0, bar at x 1.12. z>0 is our side.
void ox(vec3 p){
    vec3 c=p-vec3(.30,1.1,0);if(sdBox(c,vec3(1.5,1.15,.62))>D)return;
    vec3 a=vec3(p.xy,abs(p.z));
    float d=sdEll(p-vec3(-.08,.97,0),vec3(.70,.45,.39));
    d=smin(d,sdEll(p-vec3(.40,1.09,0),vec3(.40,.46,.31)),.14);
    d=smin(d,sdEll(p-vec3(-.58,1.13,0),vec3(.35,.31,.28)),.12);
    d=smin(d,sdCap(p,vec3(-.84,1.35,0),vec3(.10,1.40,0),.05),.12);
    d=smin(d,sdEll(p-vec3(.38,1.44,0),vec3(.26,.13,.13)),.14);
    d=smin(d,sdEll(a-vec3(-.46,1.33,.19),vec3(.13,.075,.085)),.15);
    d=smin(d,sdSphere(a-vec3(-.86,1.27,.10),.06),.09);
    d=smax(d,-sdEll(a-vec3(-.36,1.12,.42),vec3(.14,.17,.10)),.14);
    const vec3 PL=vec3(.98,1.60,0);
    d=smin(d,sdLimb(p*vec3(1,1,1.15),vec3(.48,1.18,0),PL-vec3(.06,.08,0),.30,.165),.16);
    vec2 da=vec2(.60,.76),db=vec2(.98,1.26);
    d=smin(d,max(sdLimb(p.xy,da,db,.15,.06),abs(p.z)-.03)-.025,.12);
    for(int i=0;i<4;i++){
        bool hind=i<2;float s=(i&1)==0?1.:-1.,z=s*(hind?.165:.175);
        vec3 foot=vec3(hind?-.62-.15*s:.56,0,z*.92),up,mid;
        if(!hind&&s>0.)foot=vec3((WINGX+.16-OXAT.x-OXG.x*.17)/OXF.x-.02,.235,.17);
        bool rail=foot.y>.1;
        up=hind?vec3(-.60,1.14,z*.9):vec3(.36,1.29,z*1.02);
        mid=hind?vec3(-.42,.83,z*1.12):rail?vec3(.55,.86,z*1.1):vec3(.45,.82,z*1.05);
        vec3 end=foot+vec3(-.035,.135,0);
        vec3 j=joint(mid,end,hind?.42:.37,hind?.42:.34,vec3(hind?-1.:1.,rail?.8:0.,0));
        d=smin(d,sdLimb(p,up,mid,hind?.19:.115,hind?.135:.115),hind?.14:.16);
        d=smin(d,sdLimb(p,mid,j,hind?.135:.115,.072),.09);
        d=smin(d,sdSphere(p-j,.070),.03);
        d=smin(d,sdLimb(p,j,end,.060,.055),.03);
        d=smin(d,sdSphere(p-end,.060),.04);
        vec3 h=p-foot;h.z=abs(h.z)-.032;
        put(smax(sdLimb(h,vec3(-.025,.095,0),vec3(.035,.035,0),.045,.055),-h.y,.02),HOOF,h);
    }
    put(d*.9,HIDE,p);
    vec3 ax=normalize(vec3(.88,.47,0));float st=dot(p-vec3(.76,1.36,0),ax)+1.1*p.z*p.z;          // collar and bell
    put(max(abs(d-.004)-.010,abs(st)-.030)*.8,COLL,vec3(st,.24*atan(p.z,dot(p-vec3(.76,1.30,0),vec3(-ax.y,ax.x,0))),0));
    vec3 bl=p-vec3(.872,.985,.085);put(max(length(bl.xz)-mix(.062,.036,sat(bl.y/.10+.5)),abs(bl.y)-.055)*.8-.006,BRAS,p);
    // Head.
    const float HS=1.2,pit=-.50;float yaw=WIDE?-.12:-.42;
    vec3 h=p-PL;h.xz=rot(yaw)*h.xz;h.xy=rot(pit)*h.xy;h/=HS;
    if(length(h-vec3(.2,.1,0))-.75<D){
        vec3 m=vec3(h.xy,abs(h.z));
        float e=sdEll(h-vec3(.09,-.03,0),vec3(.18,.15,.145));
        e=smin(e,sdLimb(h*vec3(1,1,.94),vec3(.10,-.05,0),vec3(.46,-.075,0),.135,.092),.08);
        e=smin(e,sdEll(h-vec3(.50,-.07,0),vec3(.085,.088,.112)),.06);
        e=smin(e,sdLimb(h,vec3(.06,-.13,0),vec3(.43,-.155,0),.085,.048),.035);
        e=smin(e,sdEll(m-vec3(.16,.05,.105),vec3(.075,.04,.045)),.05);
        e=smin(e,sdEll(h-vec3(-.01,.10,0),vec3(.10,.07,.11)),.06);
        e=smin(e,sdEll(m-vec3(.13,-.12,.07),vec3(.13,.075,.06)),.05);
        e=smax(e,-sdEll(m-vec3(.572,-.045,.062),vec3(.030,.016,.022)),.012);
        e=smax(e,-sdSphere(m-vec3(.215,.003,.156),.040),.03);
        vec3 r=m-vec3(-.03,-.03,.12);r.xz=rot(.10)*r.xz;r.yz=rot(.42)*r.yz;
        float ear=sdEll(r-vec3(0,0,.15),vec3(.078,.028,.165));
        put(smin(e,ear,.04)*HS*.9,HEAD,vec3(h.x,h.y,ear<e?h.z+9.*sign(h.z):h.z));
        vec3 y=m-vec3(.200,.006,.121);put(sdSphere(y,.031)*HS,EYE,y);y.xy=rot(-.30)*(y.xy-vec2(.0,.020));put(sdEll(y-vec3(0,.004,.004),vec3(.044,.017,.036))*HS,LID,h);
        float hn=smin(sdBez(m,vec3(-.03,.08,.05),vec3(-.02,.09,.27),vec3(.05,.22,.35),.056,.044),
                      sdBez(m,vec3(.05,.22,.35),vec3(.115,.34,.42),vec3(-.05,.50,.40),.044,.015),.015);
        put(hn*HS,HORN,m);
        put((length(m-HTIP)-.030)*HS,BRAS,p);
    }
    // Tail.
    put(sdBez(p,vec3(-.90,1.32,0),vec3(-1.05,1.1,.02),vec3(-.99,.62,.05),.034,.024),HIDE,p);
    put(sdLimb(p,vec3(-.99,.66,.05),vec3(-1.0,.44,.06),.034,.050),HOOF,p);
}
// His mug. Foot at the origin.
void mug(vec3 p){
    if(!IN(vec3(0,.15,0),vec3(.20,.2,.12)))return;
    put(sdCyl(p-vec3(0,.12,0),.082-.012*p.y/.24,.115)-.006,MUG,p);
    put(ringD((p-vec3(.105,.12,0))*vec3(1,.8,1),.055,.014),MUG,p+vec3(0,0,9));
    float f=sdEll(p-vec3(0,.245,0),vec3(.090,.036,.090));f=smin(f,length(p-vec3(-.045,.27,-.02))-.032,.02);f=smin(f,length(p-vec3(.035,.275,.0))-.036,.02);
    f=smin(f,sdLimb(p,vec3(.03,.24,-.078),vec3(.035,.19,-.082),.018,.012),.01);
    put(f,FOAM,p);
}
// One he has had before.
void empty(vec3 p){
    if(!IN(vec3(.03,.13,0),vec3(.17,.16,.12)))return;
    float r=length(p.xz)-.080+.012*p.y/.24;
    put(max(max(r,abs(p.y-.12)-.115),-max(r+.012,.03-p.y))-.004,EMPT,p);
    put(ringD((p-vec3(.105,.12,0))*vec3(1,.8,1),.055,.014),EMPT,p+vec3(0,0,9));
}
// ---- light ---------------------------------------------------------------
void oilLamp(vec3 p){
    if(!IN(vec3(0,.6,0),vec3(.22,1.05,.22)))return;
    put(sdCyl(p-vec3(0,-.17,0),.075,.022)-.012,BRAS,p);put(sdEll(p-vec3(0,-.12,0),vec3(.10,.055,.10)),BRAS,p);
    put(max(length(p*vec3(1,.72,1))-.082,abs(p.y-.02)-.10),GLAS,p);
    float y=p.y-.17;put(max(length(p.xz)-(.172-y*1.0),abs(y)-.055)*.7-.004,BRAS,p+vec3(0,0,3));
    put(sdCyl(p-vec3(0,.25,0),.035,.03)-.006,BRAS,p);
    vec3 a=vec3(abs(p.x),p.yz);put(min(sdCap(a,vec3(.105,-.15,0),vec3(.105,.16,0),.005),sdCap(a,vec3(.10,.19,0),vec3(.012,.47,0),.005)),IRO,p);
    float k=abs(fract(p.y/.06)-.5)*.06;put(max(length(vec2(length(vec2(p.x,k*.7))-.012,p.z))-.004,.47-p.y)*.7,IRO,p);
}
void chandelier(vec3 p){
    float R=WIDE?.68:.56;
    if(!IN(vec3(0,.35,0),vec3(R+.12,.75,R+.12)))return;
    float r=length(p.xz),a=atan(p.z,p.x);
    float rim=max(abs(r-R+.03)-.032,abs(p.y)-.036)-.004;
    put(rim,WHEEL,vec3(a*R,p.y,0));
    put(max(abs(r-R-.008)-.006,abs(p.y)-.030),IRO,p);
    put(max(r-.095,abs(p.y)-.09)-.008,WHEEL,vec3(p.y,a*.1,2));put(max(r-.10,abs(abs(p.y)-.065)-.014),IRO,p);
    float n=10.,s=TAU/n,i=floor(a/s+.5),b=a-i*s;vec3 q=vec3(r*cos(b),p.y,r*sin(b));
    put(sdLimb(q,vec3(.08,0,0),vec3(R-.05,0,0),.026,.020),WHEEL,vec3(q.x,q.z,i+4.));
    float n2=5.,s2=TAU/n2;b=a+.3;i=floor(b/s2+.5);b-=i*s2;q=vec3(r*cos(b)-R+.02,p.y,r*sin(b));
    put(sdCyl(q-vec3(0,.045,0),.045,.008)-.003,BRAS,q);put(sdCyl(q-vec3(0,.11,0),.021,.06)-.003,WAX,q);
    if(SH==0)put(length((q-vec3(0,.215,0))*vec3(1.,.42,1.))-.017,FLAM,q-vec3(0,.215,0));
    if(SH==1)return;
    // Three ropes to one ring.
    float s3=TAU/3.;b=a+.9;b-=floor(b/s3+.5)*s3;q=vec3(r*cos(b),p.y,r*sin(b));
    put(sdSeg(q,vec3(R-.03,.03,0),vec3(0,.62,0))-.012,ROP,q);
    put(sdSeg(p,vec3(0,.6,0),vec3(0,1.2,0))-.016,ROP,p);
}
// ---- the walls -----------------------------------------------------------
void stagHead(vec3 p){                          // p.z out of the wall
    if(!IN(vec3(0,.25,.25),vec3(.62,.72,.42)))return;
    float sh=max(length(vec2(abs(p.x)+.12,p.y+.02))-.32,-p.y-.24);
    put(max(sh,abs(p.z-.025)-.022)-.006,PLAQ,p);
    vec3 m=vec3(abs(p.x),p.yz);
    float d=sdLimb(p,vec3(0,-.08,.04),vec3(0,.10,.26),.150,.098);
    vec3 h=p-vec3(0,.17,.30);h.yz=rot(.80)*h.yz;vec3 k=vec3(abs(h.x),h.yz);
    d=smin(d,sdEll(h-vec3(0,.02,.02),vec3(.078,.092,.11)),.05);
    d=smin(d,sdLimb(h,vec3(0,.0,.08),vec3(0,-.035,.25),.064,.042),.05);
    d=smin(d,sdEll(k-vec3(.05,.045,.09),vec3(.03,.024,.045)),.02);
    put(d*.9,STAG,vec3(h.xy,h.z));
    put(sdEll(h-vec3(0,-.022,.285),vec3(.036,.028,.026)),HOOF,h);
    put(length(k-vec3(.068,.030,.115))-.017,EYE,vec3(9));
    vec3 e=k-vec3(.075,.07,-.01);e.xy=rot(-.38)*e.xy;
    put(max(sdEll(e-vec3(.105,.0,0),vec3(.125,.046,.05)),-sdEll(e-vec3(.115,.0,.045),vec3(.095,.028,.03)))*.8,STAG,vec3(9,9,e.x));
    // Antlers.
    k=vec3(abs(p.x),p.y-.17,p.z-.30);vec3 A=vec3(.035,.08,.0),B=vec3(.30,.26,-.04),C=vec3(.33,.62,.02);k.x+=.012*sign(p.x)*k.y;
    float t=sdBez(k,A,B,C,.026,.010);
    t=min(t,sdBez(k,vec3(.075,.13,.0),vec3(.12,.20,.10),vec3(.10,.30,.11),.017,.006));
    t=min(t,sdBez(k,vec3(.20,.25,-.02),vec3(.20,.36,.06),vec3(.155,.47,.06),.018,.006));
    t=min(t,sdBez(k,vec3(.29,.38,-.01),vec3(.38,.44,.04),vec3(.46,.56,.04),.017,.006));
    t=min(t,sdBez(k,vec3(.31,.46,.0),vec3(.27,.54,.05),vec3(.235,.66,.05),.015,.006));
    put(t,ANTL,k);
}
void signs(vec3 p){
    vec3 q=(p-SGNA)/SA;vec2 h=WIDE?vec2(.57,.50):vec2(.80,.29);
    if(sdBox(q-vec3(0,.5,0),vec3(h.x+.1,h.y+.6,.08))*SA<D){
        vec3 s=q;s.xy=rot(WIDE?-.02:.015)*s.xy;
        put(board(s,vec3(h,.028),7.)*SA,SIGNA,vec3(s.xy/h,s.z));
        float x=abs(s.x)-h.x*.925;put(max(length(vec2(x,s.z+.03))-.013,abs(s.y-h.y-.65+.06)-.65)*SA,ROP,s);
        put((length(vec3(x,s.y-h.y+.05,s.z+.03))-.022)*SA,IRO,s);
    }
    q=(p-SGNB)/SB;h=WIDE?vec2(.91,.43):vec2(.0775,.0368);float k=WIDE?1.:.11;
    if(sdBox(q,vec3(h+.04,.10*k+.02))*SB<D){
        vec3 s=q;s.xy=rot(WIDE?.018:-.02)*s.xy;
        put((sdBox(s,vec3(h,.030*k)-.006*k)-.006*k)*SB,SIGNB,vec3(s.xy/h,s.z/k));
        vec2 a=abs(s.xy)-h+.05*k;put((length(vec3(a,(s.z+.030*k)*1.6))-.020*k)*SB,IRO,s);
    }
}
// ---- the music -----------------------------------------------------------
void piano(vec3 p){
    if(!IN(vec3(0,.80,0),vec3(.92,.88,.50)))return;
    vec3 a=vec3(abs(p.x),p.yz);
    float d=sdBox(p-vec3(0,.64,.20),vec3(.78,.62,.17))-.008;
    d=max(d,-(max(sdBox(vec2(a.x-.38,p.y-1.03),vec2(.30,.16)),abs(p.z-.02)-.03)));
    put(d,PIANO,vec3(p.xy,0));
    put(sdBox(p-vec3(0,1.285,.17),vec3(.84,.022,.23))-.008,PIANO,vec3(p.xz,1));
    put(sdBox(p-vec3(0,.72,-.10),vec3(.78,.040,.17))-.008,PIANO,vec3(p.xy,2));
    put(sdBox(a-vec3(.74,.80,-.10),vec3(.045,.060,.17))-.008,PIANO,vec3(p.xy,3));
    vec3 k=p-vec3(0,.785,-.10);k.yz=rot(-.62)*k.yz;put(sdBox(k,vec3(.685,.012,.085)),KEYS,k);
    put(max(length(a.xz-vec2(.70,-.20))-.040-.014*sin(p.y*19.),abs(p.y-.34)-.34)*.7,PIANO,vec3(p.y,a.x,4));
    put(sdBox(p-vec3(0,.05,-.02),vec3(.80,.05,.24))-.006,PIANO,vec3(p.xy,5));
    vec3 s=p-vec3(-.02,1.02,-.03);s.yz=rot(-.15)*s.yz;put(sdBox(vec3(abs(s.x)-.125,s.yz),vec3(.115,.15,.004)),PAPR,vec3(s.xy,step(0.,s.x)));
    vec3 c=p-vec3(.52,1.315,.12);
    put(sdCyl(c-vec3(0,.012,0),.075,.008)-.004,BRAS,c);put(sdCyl(c-vec3(0,.03,0),.030,.025)-.004,BRAS,c);
    put(sdCyl(c-vec3(0,.12,0),.024,.085)-.003,WAX,c);if(SH==0)put(length((c-vec3(0,.265,0))*vec3(1.,.42,1.))-.021,FLAM,c-vec3(0,.265,0));
}
void stool(vec3 p){
    if(!IN(vec3(0,.28,0),vec3(.28,.32,.28)))return;
    put(sdCyl(p-vec3(0,.52,0),.19,.022)-.012,CHAIR,p.xzy);
    vec3 a=vec3(abs(p.x),p.y,abs(p.z));put(sdLimb(a,vec3(.07,.5,.07),vec3(.17,0,.17),.022,.018),CHAIR,p.yxz);
    put(sdBox(a-vec3(.0,.2,.13),vec3(.13,.012,.012)),CHAIR,p);
}
// ---- the game ------------------------------------------------------------
void chair(vec3 p){                             // seat at y .45, back at z .2
    if(!IN(vec3(0,.5,0),vec3(.27,.55,.30)))return;
    vec3 a=vec3(abs(p.x),p.yz);
    put(sdBox(p-vec3(0,.45,0),vec3(.20,.016,.20))-.012,CHAIR,p.xzy);
    put(sdLimb(a,vec3(.17,.45,-.17),vec3(.20,0,-.20),.020,.017),CHAIR,p.yxz);
    put(sdBez(a,vec3(.20,0,.22),vec3(.165,.45,.17),vec3(.18,.98,.26),.020,.018),CHAIR,p.yxz);
    float z=p.z-.17-.09*sat((p.y-.45)/.5);
    put(sdBox(vec3(p.x,p.y-.90,z),vec3(.185,.055,.008))-.008,CHAIR,p);put(sdBox(vec3(p.x,p.y-.62,z),vec3(.18,.018,.006))-.006,CHAIR,p);
    put(max(length(vec2(abs(abs(p.x)-.06)-.0,z))-.009,abs(p.y-.75)-.13),CHAIR,p.yxz);
    put(min(sdCap(a,vec3(.185,.2,-.19),vec3(.185,.2,.21),.010),sdCap(p,vec3(-.19,.26,-.185),vec3(.19,.26,-.185),.010)),CHAIR,p);
}
void cardTable(vec3 p){                         // the origin is the middle of the top
    if(sdBox(p-vec3(0,-.25,0),vec3(TR+.05,.62,TR+.05))>D)return;
    float r=length(p.xz);
    float rim=WIDE?.050:.030;
    put(max(max(r-TR,abs(p.y+.020)-.020),-max(r-TR+rim,-p.y-.012))-.003,CHAIR,vec3(p.xz,7));
    put(max(r-TR+rim-.004,abs(p.y+.016)-.010),FELT,p);
    if(WIDE){
        put(max(length(p.xz)-.045-.02*sin(p.y*23.),abs(p.y+.30)-.26)*.7,CHAIR,p.yxz);put(sdEll(p-vec3(0,-.57,0),vec3(.060,.045,.060)),CHAIR,p.yxz);
        vec3 a=p;float an=atan(p.z,p.x)+.4,s=TAU/3.;an-=floor(an/s+.5)*s;a=vec3(r*cos(an),p.y,r*sin(an));
        put(sdBez(a,vec3(.03,-.52,0),vec3(.22,-.55,0),vec3(.36,-.72,0),.034,.028),CHAIR,a);
    }
    // Four aces and a card nobody has looked at. The player left in a hurry.
    vec2 c0=WIDE?vec2(-.05,-.17):vec2(.108,.826);
    for(int i=0;i<5;i++){
        float f=float(i)-2.;vec3 q=p-vec3(c0.x,-.004+.0014*float(i)*CS,c0.y);q.xz/=CS;
        q.xz=rot(WIDE?.1:.06)*q.xz;
        q.x-=f*.047+.003*hash(f+3.);q.z-=-.0055*f*f+.006*hash(f+9.);q.xz=rot(f*.15+.07*(hash(f+4.)-.5))*q.xz;
        put(sdBox(q,vec3(.0315,.0009*CS,.0445))-.0004,CARD,vec3(q.xz/vec2(.0315,.0445),float(i)));
    }
    if(WIDE){
        vec3 q=p-vec3(.20,.0,.14);
        put(max(length(q.xz)-mix(.040,.014,smoothstep(.15,.22,q.y)),abs(q.y-.14)-.14)*.8-.003,BOTT,vec3(q.x/.04,q.y/.28,2.));
        q=p-vec3(-.24,.0,.02);put(max(max(length(q.xz)-.034-.05*q.y,abs(q.y-.045)-.045),-max(length(q.xz)-.027-.05*q.y,.016-q.y)),TUMB,q);
    }
    // His stake: a pile, a smaller one and some loose change.
    for(int i=0;i<4;i++){
        vec4 o=WIDE?vec4[4](vec4(.07,.03,5,1),vec4(.14,.00,3,2),vec4(.02,-.02,1,3),vec4(.20,-.06,1,4))[i]
                     :vec4[4](vec4(-.122,.785,4,1),vec4(-.081,.781,2,2),vec4(-.043,.789,1,3),vec4(-.006,.779,1,4))[i];
        float h=.0026*CS,y=p.y+.006,j=clamp(floor(y/(2.*h)),0.,o.z-1.);
        vec3 q=p-vec3(o.x+.003*CS*(hash(j+o.w*7.)-.5),(2.*j+1.)*h-.006,o.y+.003*CS*(hash(j+o.w*3.)-.5));
        put((sdCyl(q,.0165*CS,h-.0008)-.0006)*.8,COIN,vec3(q.xz/(.0165*CS),j+o.w*9.));
    }
}
void spittoon(vec3 p){
    if(!IN(vec3(0,.12,0),vec3(.20,.15,.20)))return;
    float y=p.y,r=y<.13?.13-.35*abs(y-.07)*step(.0,y-.07)-.2*max(.07-y,0.):mix(.095,.18,smoothstep(.13,.21,y));
    float l=length(p.xz);put(max(max(l-r,abs(y-.105)-.105),-max(l-r+.016,.10-y))*.6-.003,BRAS,p+vec3(0,0,l<r-.012&&y<.19?50.:0.));
}
void scene(vec3 p){
    put(p.y,FLOOR,p);put(BACKZ-p.z,WALL,p);put(5.75-abs(p.x),SIDE,p);
    if(p.y>1.5){
        put(4.15-p.y,CEIL,p);
        put(sdBox(p-vec3(0,3.80,6.55),vec3(9,.17,.15))-.012*noise(p.xy*vec2(1.5,7.))-.004,BEAM,vec3(p.x,p.y+p.z,1));
        float j=mod(p.x+.75,1.5)-.75;put(sdBox(vec3(j,p.y-4.05,p.z-4.),vec3(.085,.12,4.))-.006,BEAM,vec3(p.z,j+p.y,2.+floor((p.x+.75)/1.5)));
    }
    float px=abs(p.x)-(WIDE?5.08:2.75);
    put(sdBox(vec3(px,p.y-1.9,p.z-6.55),vec3(.12,1.9,.12))-.010*noise(vec2(p.y*2.,p.x*9.))-.004,BEAM,vec3(p.y,p.x+p.z,5));
    vec3 b=vec3(px+.34,p.y-3.42,p.z-6.52);b.xy=rot(.80)*b.xy;put(sdBox(b,vec3(.46,.065,.07))-.006,BEAM,vec3(b.xy,6));
    if(WIDE)piano(p-PIANOAT);
    backBar(p-vec3(MIRX,0,0));
    bar(p);
    vec3 q=p-OXAT;ox(vec3(dot(q.xz,OXF),q.y,dot(q.xz,OXG)));
    mug(p-vec3(WINGX-.50,1.13,OXAT.z-.80));
    if(WIDE){vec3 g=p-vec3(WINGX-.74,1.13,4.62);empty(vec3(-g.x,g.yz));}
    if(SH!=1)oilLamp(p-LAMPAT);if(SH!=2&&(SH!=1||WIDE))chandelier(p-WHEELAT);
    signs(p);
    stagHead(vec3(1,1,-1)*(p-STAGAT)/STAGS);
    if(WIDE){stool(p-vec3(PIANOAT.x-.1,0,6.35));
        q=p-vec3(TABLEAT.x+.22,.21,4.35);q.xz=rot(.45)*q.xz;chair(vec3(q.x,-q.z+.45,q.y));}
    cardTable(p-TABLEAT);
    spittoon(p-(WIDE?vec3(WINGX+.41,0,4.02):vec3(-.9,0,3.6)));
}
// ---- the ink -------------------------------------------------------------
const int CREAM[5]=int[5](0x59422c,0x937352,0xcbaa7c,0xeed8a8,0xfff3d2);
const int CHEST[5]=int[5](0x2a120a,0x552512,0x8b4520,0xbb6c34,0xe0a05c);
const int AMBER[5]=int[5](0x2a1206,0x6b330c,0xb8661a,0xeda33c,0xffe39a);
const int HOUSE[5]=int[5](0x130b07,0x20130b,0x34200f,0x563517,0x8a5a2a);      // walls, floor, ceiling
float PX;
// Quieter grain, for the floor one looks down on: few lines, each swelling and running out to a point.
float lines(vec2 p,float seed,float gap,float much){
    p+=seed*vec2(3.7,1.3);float w=p.y/gap+1.6*(noise(vec2(p.x*.9,p.y*5.))-.5)+.5*(noise(vec2(p.x*3.,p.y*17.))-.5),i=floor(w);
    float wide=(.06+.22*hash(i*1.7+3.))*smoothstep(1.-much,1.25-much,noise(vec2(p.x*.9+i*5.7,i*3.1)));
    return step(abs(fract(w)-.5),wide)*step(.045,wide);
}
// Tone of a planked face. g.x along the boards, g.y across, w their width, z enlarges the grain.
int planks(float L,vec2 g,float w,float z,float seed,out float line){
    float k=floor(g.y/w),f=g.y-k*w,cut=floor(g.x/2.6+hash(k+seed)*7.),e=min(f,w-f);
    float x=abs(fract(g.x/2.6+hash(k+seed)*7.)-.5)*2.6;x=1.3-x;
    line=step(min(e,x),max(.004,PX*.75));
    int t=tone(L+(hash(vec2(k,cut)+seed)-.5)*.10,noise(vec2(g.x*5.,g.y*42.)),.10);
    if(hash(vec2(k+3.,cut)+seed)<.35)return t;                       // every third board is a calm one
    return max(t-int(seed==3.?lines(g,k+seed+cut*3.,.034,.52):grain(g/z,k+seed+cut*3.,PX/z)),0);
}
int plain(float L,vec2 g,float z,float seed){return max(tone(L,noise(vec2(g.x*7.,g.y*50.)),.08)-int(grain(g/z,seed,PX/z)),0);}
float crease(vec3 n){vec3 a=floor(n*1.6+.5);return dot(a,vec3(.37,.61,.83));}
float sq(float x){return x*x;}
float suit(vec2 p,int s){                       // spade, heart, diamond, club. p up, about -1..1
    p.x=abs(p.x);
    if(s==2)return p.x*.85+abs(p.y)*.62-.62;
    float stem=max(p.x-.06-.55*sq(sat(-p.y-.35)),abs(p.y+.58)-.36);
    if(s==3)return min(min(min(length(p-vec2(0,.48))-.38,length(p-vec2(.42,-.10))-.38),length(p-vec2(0,.05))-.2),stem);
    vec2 q=(s==1?vec2(p.x,p.y+.86):vec2(p.x,.92-p.y))/1.55;            // a heart with its point at 0
    float d=q.x+q.y>1.?length(q-vec2(.25,.75))-.35355:max(q.x-q.y,-q.y);
    return s==1?d:min(d,stem);
}
float coat(vec3 q){                             // his chestnut patches, below 0 inside one
    q+=.10*(vec3(noise(q*7.),noise(q*7.+19.),0.)-.5);
    float d=length((q-vec3(.40,1.36,.10))/vec3(.27,.34,.60))-1.;
    d=min(d,length((q-vec3(-.80,1.20,.10))/vec3(.27,.30,.60))-1.);
    d=min(d,length((q-vec3(-.24,.92,.36))/vec3(.150,.120,.20))-1.);
    d=min(d,length((q-vec3(-.02,1.20,.36))/vec3(.060,.050,.20))-1.);
    d=min(d,length((q-vec3(.12,.80,.36))/vec3(.055,.045,.20))-1.);
    return d+.55*(noise(q*5.5+3.)-.5);
}
vec3 mirror(vec3 p,vec3 rd){                    // the doors behind us, and the night
    vec3 r=vec3(rd.xy,-rd.z);float t=(p.z+3.2)/rd.z;vec2 q=p.xy+rd.xy*t;q.x-=WIDE?0.:-1.02;
    vec3 c=hex(0x15100c);
    q.y=(q.y-1.5)*.62+(WIDE?1.5:1.18);q.x*=.62;                                 // nearer than it should be, so that it reads
    float d=sdBox(q-vec2(0,1.2),vec2(1.0,1.36));
    if(d<.10)c=hex(OAK[2]);
    if(d<.035)c=hex(OAK[0]);
    if(d<0.){c=hex(MOON[2]);if(q.y<1.36+.05*step(.3,fract(q.x*2.3+.4))+.04*step(.62,fract(q.x*1.1)))c=hex(MOON[1]);
        if(length(q-vec2(WIDE?.60:.46,2.16))<.13)c=hex(MOON[4]);
        // Whoever has just come in: hat, shoulders, coat.
        vec2 v=vec2(abs(q.x+.12),q.y);float f=min(sdBox(v-vec2(0,1.845),vec2(.235,.012))-.012,sdBox(v-vec2(0,1.93),vec2(.095-.10*(v.y-1.93),.075))-.012);
        f=min(f,length((v-vec2(0,1.74))*vec2(1.15,.9))-.105);f=min(f,sdLimb(v,vec2(0,1.50),vec2(.17,1.44),.09,.075));f=min(f,sdBox(v-vec2(0,1.0),vec2(.235+.05*(1.4-v.y),.45)));
        if(f<0.)c=hex(NIGHT[1]);}
    vec2 g=p.xy-vec2(MIRX,1.86);float s=g.x+g.y*.55;
    if(abs(s+.42)<.055||abs(s+.27)<.018)c=mix(c,hex(0x8d8a74),.55);
    return c;
}
vec4 paint(vec2 at){
    place();
    vec2 uv=screen(at);bool w=WIDE;
    vec3 rd=view(uv,w?1.25:2.2,vec2(0,w?-.0333:-1.13)),ro=vec3(0,1.5,0);
    float t=walk(ro,rd,.2,14.);if(t<0.)return vec4(hex(NIGHT[0]),1);
    vec3 p=ro+rd*t;int m=M;vec3 q=Q;vec3 n=normal(p,.0007*t);
    if(m==HIDE||m==HEAD)n=normal(p,.011);                            // broad planes on the beast
    PX=2.*t/(SIZE.x*FOC);
    SH=1;float key=lamp(p,n,KEYAT,8.),near=lamp(p,n,LAMPAT+vec3(.02,.0,-.10),1.9);
    SH=2;float mid=lamp(p,n,WHEELAT+vec3(0,.05,0),3.2);SH=0;
    if(!w)near*=sat((3.0-length(p-LAMPAT))*1.5);                    // the pool ends before the bar's own shadow does
    float L=.04+.54*key+1.05*near+.34*mid;
    if(w){SH=3;float cd=lamp(p,n,PIANOAT+vec3(.52,1.60,.10),1.0);SH=0;L+=.95*cd;}
    float id=float(m),e=0.;vec3 c=vec3(1,0,1);float ln=0.;int k;
    if(m==FLOOR){float d=length(p.xz-vec2(0,w?3.4:2.3));L+=.42*sat(1.-d*d/(w?3.2:1.9));       // the light the machine will stand in
        k=planks(L,p.zx+vec2(0,.07),.21,3.6,3.,ln);c=under(HOUSE,k+1);if(ln>0.)c=hex(HOUSE[0]);}
    else if(m==WALL){k=planks(L*.9,p.xy,.20,2.4,5.,ln);c=under(HOUSE,k);if(ln>0.)c=hex(HOUSE[0]);}
    else if(m==SIDE){k=planks(L*.7,p.zy,.20,2.4,8.,ln);c=under(HOUSE,k);if(ln>0.)c=hex(HOUSE[0]);}
    else if(m==CEIL){k=planks(L*.6,p.zx,.24,2.4,9.,ln);c=under(HOUSE,k);if(ln>0.)c=hex(HOUSE[0]);}
    else if(m==BEAM){k=plain(L*.9,q.xy,2.2,q.z);c=under(HOUSE,k);e=crease(n);}
    else if(m==BAR){k=plain(L,q.yx,1.6,q.z);c=under(OAK,k);e=crease(n)+q.z*.13;}
    else if(m==TOP){k=plain(L*1.15+.08,q.xz,2.,2.);c=under(OAK,k+1);e=crease(n);}
    else if(m==BRAS){c=cel(BRASS,.15+.55*L+.45*pow(sat(dot(reflect(rd,n),normalize(KEYAT-p))),3.));if(q.z>30.)c=hex(BRASS[0]);}
    else if(m==MIRR)c=mirror(p,rd);
    else if(m==SHELF){k=plain(L,q.xy,1.6,4.);c=under(OAK,k);e=crease(n);}
    else if(m==BOTT){
        float s=hash(q.z+.9);id+=s*7.;
        float g=L*1.1+(q.x<-.35&&q.x>-.62?.45:0.)+(q.x>.4?-.15:.08);
        k=tone(g,.5,0.);c=s<.36?under(GREEN,k):s<.68?under(AMBER,k):s<.84?under(OAK,k):under(PAPER,k-1);
        if(q.y>.16&&q.y<.42&&hash(q.z+3.3)>.35)c=under(PAPER,k);
    }
    else if(m==IRO)c=cel(IRON,L*1.2+.05);
    else if(m==PAPR){k=tone(L*1.2+.1,.5,0.);c=under(PAPER,k);float y=q.y+.10;if(abs(q.x)>.02&&abs(q.x)<.22&&abs(y-.03)<.17&&abs(fract(y/.05)-.5)<.10)c=under(PAPER,k-2);}
    else if(m==GLAS)c=length(q.xy*vec2(1.7,.8)-vec2(0,.005))<.050?FLAME:FIRE;
    else if(m==FLAM)c=length(q.xy*vec2(1.,.5)+vec2(0,.006))<.010?FLAME:FIRE;
    else if(m==WAX)c=cel(PAPER,L+.35);
    else if(m==HIDE||m==HEAD){
        float u;bool ch;
        if(m==HIDE)ch=coat(q)<0.;
        else{ch=abs(q.z)>.080+.07*q.x+.03*noise(q.xy*14.)&&q.x<.29+.03*noise(q.yz*20.)&&q.y>-.125||abs(q.z)>5.;}
        k=tone(L*1.12,noise(q.xy*13.),.05);c=ch?under(CHEST,k):under(CREAM,k);
        if(m==HEAD){if(q.x>.505-.25*(q.y+.07)&&q.y>-.125)c=under(CHEST,k-2);if(q.x>.36&&abs(q.y+.128-.05*(q.x-.36))<.0055)c=hex(NIGHT[0]);}
        id=float(HIDE);
    }
    else if(m==LID)c=under(CHEST,tone(L,.5,0.)-1);
    else if(m==HORN){k=tone(L*1.1,.5,0.);c=under(PAPER,length(q-HTIP)<.17?k-1:k);}
    else if(m==EYE){c=hex(NIGHT[0]);if(q.x<5.){if(length(q.xy-vec2(.006,-.004))<.0055)c=hex(PAPER[4]);}}
    else if(m==HOOF)c=cel(OAK,L*.7);
    else if(m==MUG){k=tone(L*1.1+.2+(abs(q.x+.035)<.012?.4:0.),.5,0.);c=under(AMBER,k);if(q.z>5.)c=under(BRASS,k-1);}
    else if(m==FOAM)c=cel(PAPER,L+.45);
    else if(m==SIGNA){
        k=plain(L*1.05,q.xy*vec2(.8,.36),1.8,3.);c=under(PINE,k);
        vec2 u=vec2(q.x*.5+.5,.5-q.y*.5);
        float a=w?min(min(carve(0,vec2((u.x-.5)*1.08+.5,(u.y-.05)/.31)),carve(1,vec2((u.x-.5)*1.08+.5,(u.y-.35)/.31))),carve(4,vec2((u.x-.5)*1.08+.5,(u.y-.65)/.31))):
            min(carve(0,vec2((u.x-.5)*1.6+.5,(u.y-.06)/.50)),carve(5,vec2((u.x-.5)*1.06+.5,(u.y-.555)/.36)));
        if(a<0.&&q.z<0.)c=under(BARN,min(k,2)-1);
    }
    else if(m==SIGNB){
        k=tone(L*1.25+(w?.10:.50),noise(q.xy*vec2(7,60)),.05);c=under(PAPER,k);
        vec2 u=vec2(q.x*.5+.5,.5-q.y*.5);
        float a=min(carve(2,vec2((u.x-.5)*3.2+.5,(u.y-.09)/.27)),carve(6,vec2((u.x-.5)*1.10+.5,(u.y-.33)/.36)));
        if(a<0.)c=under(BARN,k-1);
        if(u.y>.17&&u.y<.28&&abs(u.y-.225)<.055*sat((abs(u.x-.5)-.17)*9.)*sat((.43-abs(u.x-.5))*9.)*.35)c=under(BARN,k-1);
        a=carve(3,vec2((u.x-.5)*1.16+.5,(u.y-.685)/.23));if(a<0.)c=under(OAK,k-2);
        vec2 b=abs(q.xy);if((b.x>.955&&b.x<.975||b.y>.88&&b.y<.93)&&b.x<.975&&b.y<.93)c=under(BARN,k-1);
        if(q.z>-.02)c=under(OAK,k-1);
    }
    else if(m==ROP)c=cel(ROPE,L,step(.5,fract((q.x+q.y)*22.)),.3);
    else if(m==PIANO){k=plain(L*1.05,q.xy,2.,q.z);c=under(OAK,k);e=crease(n)+q.z*.17;}
    else if(m==KEYS){float x=q.x/.0265,i=floor(x),o=mod(i,7.);k=tone(L+.3,.5,0.);c=under(PAPER,k);if(fract(x)<.10)c=under(PAPER,1);
        float x2=floor(x+.5),o2=mod(x2,7.);if(abs(x-x2)<.30&&o2!=0.&&o2!=3.&&q.z>-.030)c=hex(NIGHT[1]);}
    else if(m==FELT)c=under(GREEN,tone(L,noise(p.xz*9.),.06));
    else if(m==COLL){c=under(OAK,min(tone(L,.5,0.),2));if(length(vec2(q.x,abs(mod(q.y+.03,.06)-.03)))<.009)c=under(BRASS,3);}
    else if(m==EMPT){bool in2=length(q.xz)<.074-.012*q.y/.24;id+=in2?.4:0.;c=hex(0x4a4330);if(in2||q.y<.035||q.z>5.)c=hex(0x7d7354);if(!in2&&(abs(q.x-.045)<.009||q.x<-.066))c=hex(PAPER[2]);if(!in2&&q.y>.165+.012*sin(q.x*70.)&&q.y<.205)c=hex(PAPER[3]);}
    else if(m==CARD){
        id+=q.z*.31;k=tone(L*1.2+.25,.5,0.);c=under(PAPER,k);int s=int(q.z+.5)-1;if(s==0)s=3;else if(s==3)s=0;if(s<0)s=4;
        vec2 u=vec2(q.x,q.y*1.4);
        if(s==4){vec2 b=abs(q.xy);if(max(b.x*.98,b.y)<.86)c=under(BARN,k-1);vec2 g=abs(fract(u*2.4)-.5);if(max(b.x*.98,b.y)<.76&&g.x+g.y<.24)c=under(PAPER,k);}
        else if(suit(vec2(q.x,q.y*1.4)/.54,s)<0.)c=s==1||s==2?under(BARN,2):hex(NIGHT[1]);
    }
    else if(m==COIN){id+=q.z*.27;k=tone(L*1.1+.1,.5,0.);float r=length(q.xy);if(r<.80&&r>.70||n.y<.5&&fract(atan(q.y,q.x)*7.)<.5)k--;c=under(BRASS,k);}
    else if(m==TUMB)c=cel(PAPER,L*.8);
    else if(m==STAG){k=tone(L*1.1,noise(q.xy*40.),.05);c=under(CHEST,k);if(q.y<-.045&&q.z>.05&&q.x<5.)c=under(CREAM,k-1);}
    else if(m==ANTL)c=cel(PAPER,L);
    else if(m==PLAQ)c=under(OAK,plain(L,q.yx,1.,6.));
    else if(m==WHEEL)c=under(OAK,plain(L+.12,q.xy,1.,q.z)+0);
    else if(m==CHAIR){k=plain(L*1.05,q.xy,1.2,q.z+3.);c=under(OAK,k);}
    outline(id+e,t);
    return vec4(c,1);
}
