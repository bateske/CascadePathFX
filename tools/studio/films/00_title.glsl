// CASCADE PATH FX. The poster, and the title screen. One seamless loop of 240 frames.
//@ shot 7.68 loop=1 sharp=.6 hold=.04 key=0,1
//
// Wood type cut to the curve of the sun: the feet of CASCADE follow the disc, the heads
// of PATH follow it from inside, and the outfit walks along the bottom of it for ever.
// Everything is periodic in U. The bottom 8 rows belong to the menu and stay black.
#include "core.glsl"
#include "march.glsl"
#include "beasts.glsl"
const float WAY=9.92,K=4.95;              // metres the oxen walk in the loop, 8 strides, and pixels to a metre
const float FAR=WAY*K;                    // so the ridge goes by this many pixels
const vec2  SUN=vec2(66.,68.8);            // in pixels, x right, y down
const float SR=54.;
const float LAND=54.;                      // the ridge they walk on

// ---- the type ----------------------------------------------------------
// Each letter is one block: a list of knife cuts, y down, in a unit square.
const int TYPE_N=196;
const vec2 TYPE[TYPE_N]=vec2[TYPE_N](
    // C 0..30
    vec2(.97,.01),vec2(.96,.37),vec2(.81,.37),vec2(.75,.25),vec2(.62,.17),vec2(.50,.17),vec2(.39,.27),vec2(.355,.50),vec2(.39,.74),vec2(.50,.84),
    vec2(.63,.83),vec2(.76,.73),vec2(.82,.62),vec2(.98,.65),vec2(.95,.81),vec2(.80,.95),vec2(.58,1.0),vec2(.36,.99),vec2(.14,.90),vec2(.02,.71),
    vec2(.0,.48),vec2(.03,.27),vec2(.16,.09),vec2(.37,.01),vec2(.58,.0),vec2(.75,.07),vec2(.82,.01),
    // A 27..46
    vec2(.35,.0),vec2(.66,.0),vec2(.91,.85),vec2(1.0,.86),vec2(1.0,1.0),vec2(.55,1.0),vec2(.55,.86),vec2(.63,.85),vec2(.60,.74),vec2(.36,.74),vec2(.33,.85),
    vec2(.43,.86),vec2(.43,1.0),vec2(.0,1.0),vec2(.0,.86),vec2(.09,.85),
    vec2(.475,.20),vec2(.59,.60),vec2(.365,.60),
    // S 46..
    vec2(.90,.0),vec2(.90,.34),vec2(.76,.34),vec2(.66,.21),vec2(.50,.15),vec2(.39,.18),vec2(.36,.26),vec2(.43,.34),vec2(.73,.42),vec2(.93,.52),vec2(1.0,.68),
    vec2(.96,.85),vec2(.80,.97),vec2(.56,1.0),vec2(.35,.98),vec2(.22,.92),vec2(.18,1.0),vec2(.04,1.0),vec2(.04,.63),vec2(.19,.63),vec2(.30,.77),vec2(.46,.85),
    vec2(.60,.83),vec2(.65,.76),vec2(.58,.68),vec2(.30,.59),vec2(.10,.49),vec2(.02,.33),vec2(.06,.15),vec2(.22,.03),vec2(.46,.0),vec2(.64,.03),vec2(.76,.09),vec2(.79,.0),
    // D 80..
    vec2(.0,.0),vec2(.62,.0),vec2(.84,.08),vec2(.98,.28),vec2(1.0,.52),vec2(.97,.74),vec2(.83,.92),vec2(.60,1.0),vec2(.0,1.0),vec2(.0,.87),vec2(.10,.86),vec2(.10,.14),vec2(.0,.13),
    vec2(.43,.16),vec2(.54,.17),vec2(.64,.28),vec2(.67,.50),vec2(.64,.72),vec2(.54,.83),vec2(.43,.84),
    // E 100..
    vec2(.0,.0),vec2(.95,.0),vec2(.95,.30),vec2(.80,.30),vec2(.76,.17),vec2(.44,.16),vec2(.44,.42),vec2(.53,.42),vec2(.53,.33),vec2(.67,.33),vec2(.67,.67),vec2(.53,.67),
    vec2(.53,.57),vec2(.44,.57),vec2(.44,.83),vec2(.78,.83),vec2(.83,.65),vec2(.99,.65),vec2(.96,1.0),vec2(.0,1.0),vec2(.0,.87),vec2(.10,.86),vec2(.10,.14),vec2(.0,.13),
    // P 124..
    vec2(.0,.0),vec2(.64,.0),vec2(.86,.06),vec2(.98,.20),vec2(.98,.43),vec2(.86,.58),vec2(.66,.64),vec2(.44,.64),vec2(.44,.87),vec2(.56,.87),vec2(.56,1.),vec2(.0,1.),vec2(.0,.87),vec2(.10,.87),vec2(.10,.13),vec2(.0,.13),
    vec2(.44,.15),vec2(.56,.16),vec2(.65,.24),vec2(.65,.40),vec2(.56,.48),vec2(.44,.49),
    // T 146..
    vec2(.0,.0),vec2(1.,.0),vec2(1.,.34),vec2(.87,.34),vec2(.80,.16),vec2(.67,.15),vec2(.67,.87),vec2(.80,.87),vec2(.80,1.),vec2(.20,1.),vec2(.20,.87),vec2(.33,.87),vec2(.33,.15),vec2(.20,.16),vec2(.13,.34),vec2(.0,.34),
    // H 162..
    vec2(.0,.0),vec2(.46,.0),vec2(.46,.13),vec2(.38,.13),vec2(.38,.42),vec2(.62,.42),vec2(.62,.13),vec2(.54,.13),vec2(.54,.0),vec2(1.,.0),vec2(1.,.13),vec2(.92,.13),vec2(.92,.87),vec2(1.,.87),vec2(1.,1.),vec2(.54,1.),vec2(.54,.87),
    vec2(.62,.87),vec2(.62,.58),vec2(.38,.58),vec2(.38,.87),vec2(.46,.87),vec2(.46,1.),vec2(.0,1.),vec2(.0,.87),vec2(.08,.87),vec2(.08,.13),vec2(.0,.13),
    vec2(0),vec2(0),vec2(0),vec2(0),vec2(0),vec2(0));
bool cutIn(vec2 p,int a,int b){            // even-odd
    bool in_=false;
    for(int i=a,j=b-1;i<b;j=i++){vec2 u=TYPE[i],v=TYPE[j];if((u.y>p.y)!=(v.y>p.y)&&p.x<(v.x-u.x)*(p.y-u.y)/(v.y-u.y)+u.x)in_=!in_;}
    return in_;
}
const int gC=0,gA=1,gS=2,gD=3,gE=4,gP=5,gT=6,gH=7;
bool block(int g,vec2 p){
    if(p.x<0.||p.x>1.||p.y<0.||p.y>1.)return false;
    if(g==gC)return cutIn(p,0,27);
    if(g==gA)return cutIn(p,27,43)&&!cutIn(p,43,46);
    if(g==gS)return cutIn(p,46,80);
    if(g==gD)return cutIn(p,80,93)&&!cutIn(p,93,100);
    if(g==gE)return cutIn(p,100,124);
    if(g==gP)return cutIn(p,124,140)&&!cutIn(p,140,146);
    if(g==gT)return cutIn(p,146,162);
    return cutIn(p,162,190);
}
float arc(float x,float r){x-=SUN.x;return SUN.y-sqrt(max(r*r-x*x,0.));}
// where each block sits: left edge and width in pixels
const vec2 TOPLINE[7]=vec2[7](vec2(2.,17.),vec2(19.6,18.),vec2(39.,15.5),vec2(56.,16.),vec2(72.8,18.),vec2(92.,17.),vec2(110.5,15.5));
const int  TOPWORD[7]=int[7](gC,gA,gS,gC,gA,gD,gE);
bool cascade(vec2 p){
    for(int i=0;i<7;i++){
        vec2 k=TOPLINE[i];float u=(p.x-k.x)/k.y;if(u<0.||u>1.)continue;
        float mid=k.x+k.y*.5;                                  // the block leans to the curve, but only half way
        float top=2.-float(i&1),bot=min(mix(arc(mid,SR+2.6),arc(p.x,SR+2.6),.55),19.2)+.3*sin(float(i)*5.1);
        if(block(TOPWORD[i],vec2(u,(p.y-top)/(bot-top))))return true;
    }
    return false;
}
const vec2 LOWLINE[4]=vec2[4](vec2(38.5,13.),vec2(50.8,16.),vec2(66.6,13.6),vec2(81.4,14.));
const int  LOWWORD[4]=int[4](gP,gA,gT,gH);
bool path(vec2 p){
    for(int i=0;i<4;i++){
        vec2 k=LOWLINE[i];float u=(p.x-k.x)/k.y;if(u<0.||u>1.)continue;
        float mid=k.x+k.y*.5;
        float top=mix(arc(mid,SR-3.),arc(p.x,SR-3.),.45),bot=31.3+.3*sin(float(i)*4.);
        if(block(LOWWORD[i],vec2(u,(p.y-top)/(bot-top))))return true;
    }
    return false;
}

const vec2 FX_[22]=vec2[22](               // F and X, cut from the offcuts
    vec2(.0,.0),vec2(8.,.1),vec2(7.9,2.5),vec2(3.9,2.4),vec2(3.9,4.4),vec2(6.7,4.4),vec2(6.7,6.6),vec2(3.9,6.6),vec2(4.,10.),vec2(.3,10.),
    vec2(9.4,.0),vec2(13.,.0),vec2(14.9,3.1),vec2(16.9,.0),vec2(20.,.0),vec2(16.7,4.9),vec2(20.2,10.),vec2(16.6,10.),vec2(14.7,7.),vec2(12.6,10.),vec2(9.2,10.),vec2(12.9,4.9));
bool effects(vec2 p){
    vec2 q=(p-vec2(107.9,23.))/.90;if(q.y<0.||q.y>10.1||q.x<0.||q.x>21.)return false;
    int a=q.x<8.6?0:10,b=q.x<8.6?10:22;bool in_=false;
    for(int i=a,j=b-1;i<b;j=i++){vec2 u=FX_[i],v=FX_[j];if((u.y>q.y)!=(v.y>q.y)&&q.x<(v.x-u.x)*(q.y-u.y)/(v.y-u.y)+u.x)in_=!in_;}
    return in_;
}

// ---- the mountain they are walking to ------------------------------------
// It stands in front of the edge of the sun: a white west face, a black east face, and one
// straight edge between them from the summit to the timber. The sun burns a line down its back.
const vec2 PEAK=vec2(10.4,22.2);
const int MASSIF_A=0,MASSIF_B=15,FACE_A=15,FACE_B=31;
const vec2 HOOD_[31]=vec2[31](
    PEAK,vec2(12.4,24.4),vec2(14.6,29.0),vec2(16.6,32.0),vec2(19.4,38.4),vec2(21.4,43.4),vec2(23.2,48.6),vec2(25.6,54.5),vec2(-3.,60.),vec2(-3.,40.5),vec2(.8,36.4),vec2(3.4,31.8),vec2(6.0,28.8),vec2(8.0,24.8),vec2(9.2,23.),
    PEAK,vec2(11.9,31.5),vec2(10.7,32.6),vec2(13.2,41.0),vec2(12.0,42.2),vec2(13.6,50.),vec2(9.6,46.2),vec2(8.0,49.4),vec2(4.6,44.6),vec2(3.0,48.2),vec2(-3.,43.),vec2(-3.,40.5),vec2(.8,36.4),vec2(3.4,31.8),vec2(6.0,28.8),vec2(8.0,24.8));
bool insideOf(vec2 p,int a,int b){
    bool in_=false;
    for(int i=a,j=b-1;i<b;j=i++){vec2 u=HOOD_[i],v=HOOD_[j];if((u.y>p.y)!=(v.y>p.y)&&p.x<(v.x-u.x)*(p.y-u.y)/(v.y-u.y)+u.x)in_=!in_;}
    return in_;
}

// ---- the outfit --------------------------------------------------------
// The oxen come from the library. Everybody else is cut in panel pixels, x right, y down, walking
// left. They stay where they are and the ridge goes by, FAR pixels in a loop, so a foot on the
// ground travels right at exactly that speed.
void scene(vec3 p){
    vec3 q=p;q.x=-q.x;                      // west is left
    put(sdLimb(q,vec3(2.2,.95,0),vec3(6.6,1.0+.05*sin(TAU*U*8.),0),.11,.10),YOKE,q);       // tongue and chain
    for(int i=0;i<2;i++){
        float X=U*WAY,sd=i==0?.35:1.60,w=TAU*(X/OXSTRIDE+sd*.37);
        vec3 o=(q-vec3(3.75+3.35*float(i),0,0))/1.08;
        ox(o,X,OX_WALK,1.,sd);
        put(sdBez(o,vec3(1.02,1.50,0),vec3(1.60,1.38,0),vec3(1.78,2.12,0)+vec3(.02,.05*sin(2.*w),0),.17,.09),HORN,o);
    }
}
bool team(vec2 p,vec2 uv){
    if(p.y<37.||p.y>56.||p.x<33.||p.x>74.)return false;
    Cam c=lens(vec3(-2.6,.3,-60.),vec3(-2.6,1.0,0),1.);
    c.foc=K*PIX*60.;FOC=c.foc;bsPx=footprint(60.);
    return march(c.ro,ray(c,uv-vec2((SUN.x+1.-64.)*PIX,-(LAND-1.-32.)*PIX+K*PIX*1.)),40.,90.)>0.;
}
// Stencils for the company, one row of pixels to a number.
const int JONAH=0,JONAH_H=11,JONAH_W=11,ADA=11,ADA_H=15,ADA_W=10,IDA=26,IDA_H=10,IDA_W=10;
const int STENCIL[36]=int[36](
    0x70,   // ....###.... JONAH
    0x78,   // ....####...
    0x3fe,  // .#########.
    0x78,   // ....####...
    0xf0,   // ...####....
    0x78,   // ....####...
    0xfc,   // ...######..
    0x1fc,  // ..#######..
    0x1bc,  // ..##.####..
    0x13c,  // ..#..####..
    0x7c,   // ....#####..
    0x3e0,  // #####..... ADA
    0x3f8,  // #######...
    0x3fc,  // ########..
    0x3fc,  // ########..
    0x1f8,  // .######...
    0x70,   // ...###....
    0x60,   // ...##.....
    0xf8,   // ..#####...
    0x1f8,  // .######...
    0x178,  // .#.####...
    0x278,  // #..####...
    0x7c,   // ...#####..
    0xfe,   // ..#######.
    0xfe,   // ..#######.
    0x1fe,  // .########.
    0x78,   // ...####... IDA
    0xfc,   // ..######..
    0xfe,   // ..#######.
    0x7a,   // ...####.#.
    0x32,   // ....##..#.
    0x178,  // .#.####...
    0xf8,   // ..#####...
    0x78,   // ...####...
    0x78,   // ...####...
    0xfc    // ..######..
);
bool stamp(int a,int h,int w,vec2 p,vec2 at){
    ivec2 i=ivec2(floor(p-at+.001));
    return i.x>=0&&i.x<w&&i.y>=0&&i.y<h&&(STENCIL[a+i.y]>>(w-1-i.x)&1)==1;
}
// A foot, n steps with the same leg in a loop: down and carried back by the ground, then lifted through.
vec2 foot(float n,float ph,float lift){
    float a=FAR/(4.*n),f=fract(n*U+ph),s=f*2.-1.;
    return f<.5?vec2(mix(-a,a,f*2.),0.):vec2(mix(a,-a,ease(s)),-lift*sin(PI*s));
}
float leg(vec2 p,vec2 hip,vec2 at,float r){return min(sdLimb(p,hip,at,r+.15,r),sdLimb(p,at,at+vec2(-1.1,.1),r,r-.2));}
float beat(float n,float ph){return step(0.,sin(TAU*(U*n+ph)));}      // 0 or 1: the panel moves by whole pixels
// A wheel is a black ring, white inside, and two spokes that cross. A spoke has exactly one pixel
// in every row or column, so however it stands the ring and the amount of white stay the same.
void rim(vec2 p,vec2 at,float r,float quarters){
    vec2 q=floor(p)+.5-at;float l=length(q);if(l>r+.55)return;
    // Only stands that draw clean lines: upright and diagonal, and on the big wheel two between.
    int n=int(floor(U*quarters*(r>4.5?4.:2.)+(r>4.5?0.:.5)))&3;if(r<4.5)n=(n&1)*2;
    float k=n==0?0.:n==1?-.5:n==2?1.:.5;
    INK=l>r-.55||abs(q.y-round(k*q.x))<.5||abs(q.x+round(k*q.y))<.5?0.:1.;
}
void wagonHere(vec2 P){
    float rock=.55*sin(TAU*U*3.)+.25*sin(TAU*U*8.+1.);
    vec2 p=P;p.y+=.035*rock*(p.x-80.);p.x+=.03*rock*(p.y-45.);
    // the cloth: high at the front, sagging in the middle, the light coming through between the bows
    float u=(p.x-80.)/11.,top=37.6-2.7*pow(max(-u,0.),1.8)-1.6*pow(max(u,0.),1.8),v=(44.-p.y)/9.;
    float L=mix(71.2,69.4,v),R=mix(89.,90.8,v);
    if(p.x>L&&p.x<R&&p.y>top&&p.y<44.5){
        float k=(p.x-L)/(R-L)*3.;
        INK=p.x<L+1.1||p.x>R-1.1||p.y<top+1.3||abs(k-round(k))*(R-L)/3.<.5?0.:1.;
    }
    if(p.x>70.6+.25*(p.y-44.)&&p.x<90.-.25*(p.y-44.)&&p.y>=43.7&&p.y<47.2)INK=0.;         // the bed
    rim(P,vec2(74.5,49.5),4.,7.);
    rim(P,vec2(85.5,48.5),5.,6.);
}
bool jonahWalks(vec2 p){
    float d=min(leg(p,vec2(30.6,49.),vec2(30.4,LAND-.9)+foot(6.,.0,1.3),.8),leg(p,vec2(30.6,49.),vec2(30.4,LAND-.9)+foot(6.,.5,1.3),.8));
    return d<0.||stamp(JONAH,JONAH_H,JONAH_W,p,vec2(24.,40.-beat(12.,.12)));
}
bool adaWalks(vec2 p){                                         // she does not bob. Only the skirt swings
    vec2 at=vec2(93.,LAND-15.);
    return stamp(ADA,ADA_H,ADA_W,p-vec2(p.y>LAND-3.?beat(7.,0.):0.,0.),at);
}
vec2 idaAt(){return vec2(104.,LAND-12.-beat(18.,.1));}
bool idaWalks(vec2 p){
    vec2 at=idaAt();
    float d=min(leg(p,vec2(108.6,51.),vec2(108.8,LAND-.8)+foot(9.,.2,1.1),.72),leg(p,vec2(109.4,51.),vec2(108.8,LAND-.8)+foot(9.,.7,1.1),.72));
    if(p.x>=at.x&&p.x<at.x+1.&&p.y>=at.y-1.&&p.y<at.y+6.)return true;                         // the stem
    return d<0.||stamp(IDA,IDA_H,IDA_W,p,at);
}
// The wildflower, held up so nobody can miss it. Eight petals and an eye, always the same pixels.
bool daisy(vec2 p,vec2 at){
    vec2 q=abs(floor(p)-floor(at));
    return max(q.x,q.y)==1.||q.x+q.y==2.&&min(q.x,q.y)==0.||q==vec2(2.);
}
// The road goes by under their feet: two low hummocks, one tuft of three blades bent by the wind.
bool tufts(vec2 p){
    float per=FAR,x=mod(p.x-U*FAR,per)-per*.5;
    if(p.y>LAND-1.9*exp(-(x+14.)*(x+14.)/20.)-1.2*exp(-(x-1.)*(x-1.)/9.))return true;
    float s=.5*sin(TAU*U*3.);
    return min(min(sdLimb(vec2(x,p.y),vec2(10.,54.),vec2(8.+s,50.6),.9,.35),sdLimb(vec2(x,p.y),vec2(10.6,54.),vec2(10.8+s,49.4),.9,.35)),sdLimb(vec2(x,p.y),vec2(11.2,54.),vec2(13.6+s,51.2),.9,.35))<0.;
}
void shoot(vec2 uv){
    vec2 P=vec2(uv.x/PIX+64.,32.-uv.y/PIX);
    INK=length(P-SUN)<SR?1.:0.;                              // one true arc, and it meets the ridge alike on both sides
    if(insideOf(P,MASSIF_A,MASSIF_B)){
        INK=insideOf(P,FACE_A,FACE_B)?1.:0.;
        if(length(P-SUN)>SR+1.5&&P.y>PEAK.y&&!insideOf(P+vec2(1.25,-.3),MASSIF_A,MASSIF_B))INK=1.;
    }
    if(P.y>LAND||tufts(P)||team(P,uv))INK=0.;                // the grass passes on the far side of the wheels
    wagonHere(P);
    if(jonahWalks(P)||adaWalks(P)||idaWalks(P))INK=0.;
    if(daisy(P,idaAt()+vec2(.5,-2.5)))INK=0.;
    if(path(P))INK=0.;
    if(cascade(P)||effects(P))INK=1.;
}
#include "head.glsl"
