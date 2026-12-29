// The trail map. The sheet folded in the front of the book: white ink on black.
// One sun, low in the west. Relief is solid light and solid shade, water is a
// thin line that swells, and the road is the only thing on the sheet with dots.
// FRAME is the stop the flag stands on. Everything sits on the pixel grid:
// px counts from the top left, and pixel (3,4) has its middle at (3.5,4.5).
//@ loop charts frames=18 size=128,48 loop=0 fps=1 sharp=.6 hold=0 crumb=3
#include "core.glsl"

vec2 px;
void ink(float d){INK=mix(INK,0.,step(d,0.));}        // cut black
void paper(float d){INK=mix(INK,1.,step(d,0.));}      // cut white
float seg(vec2 a,vec2 b,float ra,float rb){return sdLimb(px,a,b,ra,rb);}
float dot_(vec2 a,float r){return length(px-a)-r;}
float bez(vec2 a,vec2 b,vec2 c,float ra,float rc){return sdBez(vec3(px,0),vec3(a,0),vec3(b+vec2(.013,.017),0),vec3(c,0),ra,rc);}
float tri(vec2 a,vec2 b,vec2 c){
    vec2 p=px,e0=b-a,e1=c-b,e2=a-c,v0=p-a,v1=p-b,v2=p-c;
    vec2 q0=v0-e0*sat(dot(v0,e0)/dot(e0,e0)),q1=v1-e1*sat(dot(v1,e1)/dot(e1,e1)),q2=v2-e2*sat(dot(v2,e2)/dot(e2,e2));
    float s=sign(e0.x*e2.y-e0.y*e2.x);
    vec2 d=min(min(vec2(dot(q0,q0),s*(v0.x*e0.y-v0.y*e0.x)),vec2(dot(q1,q1),s*(v1.x*e1.y-v1.y*e1.x))),vec2(dot(q2,q2),s*(v2.x*e2.y-v2.y*e2.x)));
    return -sqrt(d.x)*sign(d.y);
}
#define P2 vec2

// ---- mountains --------------------------------------------------------------
// One peak, as an engraver cuts it. s summit, h height, l and r how far the feet
// run either side, seed the hand. The west face is one solid light and the ridge
// comes down towards us in a dog-leg. A gully is cut up into the light, and two
// tapering strokes, the shoulder and a spur, die away into the shade. Hills
// under ten pixels are given the light and the shoulder and nothing else.
void peak(vec2 s,float h,float l,float r,float seed){
    vec2 q=px-s;float v=q.y/h,u=max(v,0.);bool big=h>9.5;
    if(v<-.2||v>1.12||q.x<-l*1.3-3.||q.x>r*1.3+3.)return;
    float xl=-l*pow(u,1.10)-.5,xr=r*pow(u,1.06)+.5;
    float z=big?l*(u<.32?u*.55:u<.66?mix(.176,-.12,(u-.32)/.34):mix(-.12,.22,(u-.66)/.34))+l*.06:.4-l*.10*u;
    if(q.x>xl-1.6&&q.x<xr+1.&&v>-.12&&v<1.)INK=0.;
    if(v<0.||v>1.)return;
    float foot=.90+.10*abs(fract(q.x*.21+seed*.37)*2.-1.);
    if(q.x>xl&&q.x<z+.4&&v<foot)INK=1.;
    if(big&&v>.46&&abs(q.x-mix(xl,z,.52))<sat((v-.42)*2.6))INK=0.;                                   // gully
    if(u<(big?.62:.92)&&q.x>z&&q.x>xr-(big?1.5*(1.-u*.9):1.35-.5*u)&&q.x<xr)INK=1.;                     // shoulder
    float k=(v-.36)/.58;
    if(big&&k>0.&&k<1.&&q.x>z-.5&&abs(q.x-mix(l*.12,r*.52,k))<1.-k*.7)INK=1.;                        // spur
}

// ---- water --------------------------------------------------------------------
// A river runs through the middles of its bends, so it never kinks.
float RV;
void bend(vec2 a,vec2 b,vec2 c,float w0,float w1){RV=min(RV,bez((a+b)*.5,b,(b+c)*.5,w0,w1));}
void rivers(){
    // Missouri
    RV=99.;
    bend(P2(97,-8),P2(100,2),P2(101,11),.6,.7);bend(P2(100,2),P2(101,11),P2(108,19),.7,.85);bend(P2(101,11),P2(108,19),P2(118,27),.85,.95);bend(P2(108,19),P2(118,27),P2(138,32),.95,1.2);
    paper(RV);
    // Platte
    RV=99.;
    bend(P2(76,12),P2(81,19),P2(88,18),.3,.5);bend(P2(81,19),P2(88,18),P2(95,22),.5,.6);bend(P2(88,18),P2(95,22),P2(102,18.5),.6,.7);bend(P2(95,22),P2(102,18.5),P2(112,24.5),.7,.8);
    paper(RV);
    // Snake
    RV=99.;
    bend(P2(56,32),P2(52,35.),P2(47.5,38.5),.3,.5);bend(P2(52,35.),P2(47.5,38.5),P2(40.5,36.5),.5,.5);bend(P2(47.5,38.5),P2(40.5,36.5),P2(37.8,29),.5,.6);
    bend(P2(40.5,36.5),P2(37.8,29),P2(39.4,20.5),.6,.5);bend(P2(37.8,29),P2(39.4,20.5),P2(41.4,8),.5,.5);
    paper(RV);
    // Columbia
    RV=99.;
    bend(P2(42,-7),P2(33,-1),P2(24,3),.6,.75);bend(P2(33,-1),P2(24,3),P2(16,7),.75,.85);bend(P2(24,3),P2(16,7),P2(0,10),.85,1.4);
    paper(RV);
}
float shore(float y){return 7.2+1.3*sin(y*.15+.5);}
void sea(){
    float x=px.x-shore(px.y),y=px.y,mouth=abs(y-8.6);
    if(mouth>1.9){ink(abs(x)-2.);paper(abs(x)-.80);}
    // water lines, each one lighter and more broken than the last
    paper(max(abs(x+3.3)-.5,min(abs(y-2.)-5.,min(abs(y-21.)-8.,abs(y-42.)-8.))));
    paper(max(abs(x+6.2)-.5,min(abs(y-10.)-5.,abs(y-31.)-6.)));
}

// ---- the road --------------------------------------------------------------------
// Stops, by pixel, never more than three from where the old map had them. Between
// two stops there is one bold mark, a square dot on a short leg and a stroke on a
// long one, with a pixel of black at either end so no bead ever runs into the road.
const ivec2 STOP[18]=ivec2[18](ivec2(122,44),ivec2(116,35),ivec2(107,32),ivec2(98,30),ivec2(89,28),ivec2(80,25),ivec2(71,22),ivec2(64,15),ivec2(55,14),
    ivec2(60,29),ivec2(51,23),ivec2(45,15),ivec2(43,30),ivec2(33,26),ivec2(32,16),ivec2(27,7),ivec2(17,12),ivec2(11,23));
const ivec2 STEP[14]=ivec2[14](ivec2(119,39),ivec2(111,33),ivec2(102,31),ivec2(93,29),ivec2(84,26),ivec2(75,23),ivec2(67,18),ivec2(59,14),
    ivec2(52,18),ivec2(55,25),ivec2(48,19),ivec2(33,20),ivec2(30,11),ivec2(22,9));
float strokes_(){
    float d=bez(P2(63.4,20.),P2(61.6,21.6),P2(61.3,24.),1.,1.);                 // South Pass down to Fort Bridger
    d=min(d,bez(P2(45.6,20.),P2(45.4,23.),P2(43.8,26.),1.,1.));                 // Fort Hall to the crossing
    d=min(d,sdBox(px-P2(39.,29.),vec2(1.)));                 // over the Snake
    d=min(d,bez(P2(28.,16.),P2(25.,15.8),P2(21.8,14.2),1.,1.));                // the short way to The Dalles
    return min(d,bez(P2(15.4,16.6),P2(13.6,17.4),P2(12.8,19.2),1.,1.));         // over the last hill
}
const int FORT[6]=int[6](21,31,31,27,27,31);
bool fort(int i){return i==3||i==5||i==9||i==11||i==13||i==15;}
float HIDE;            // the flag's halo. Dots give way to it, beads never do
void road(){
    float d=strokes_();
    for(int i=0;i<14;i++){
        vec2 c=vec2(STEP[i])+1.;
        if(length(c-vec2(STOP[FRAME])-.5)>5.3)d=min(d,sdBox(px-c,vec2(1.)));     // the ring round the flag takes the place of a dot
    }
    ink(d-1.4);paper(d);
    ink(HIDE);
    for(int i=0;i<18;i++){
        if(i==FRAME)continue;
        vec2 a=vec2(STOP[i])+.5;
        if(fort(i)){
            ink(sdBox(px-a+vec2(0,.5),vec2(3.5,4.)));
            ivec2 c=ivec2(floor(px))-STOP[i]+ivec2(2,3);
            if(c.x>=0&&c.x<5&&c.y>=0&&c.y<6){INK=float((FORT[c.y]>>(4-c.x))&1);SPECK=1.;}
        }else{ink(dot_(a,3.5));paper(dot_(a,2.3));}
    }
}

// ---- the flag ---------------------------------------------------------------------
// How it stands at each stop: height of the pole, how it leans, and the length of
// the cloth, minus when it flies left. Chosen so it never lies on another stop.
const vec3 FLY[18]=vec3[18](vec3(20,-.5,-9),vec3(12,.5,9),vec3(12,.5,9),vec3(13,.5,9),vec3(13,.5,9),vec3(13,.5,9),vec3(13,.5,9),vec3(12,-2.4,-9),vec3(12,-.5,-8),
    vec3(10,.5,7),vec3(21,-.5,9),vec3(12,1.5,9),vec3(11.4,-1.3,-5.6),vec3(9,3.2,6.3),vec3(16.4,.5,8),vec3(7,-.5,-9),vec3(11,-.5,-9),vec3(12,-.5,-9));
// Over the Blue Mountains it is cut a pixel shallower, to clear their tops.
float POLE,CLOTH;
void rig(){
    vec2 a=vec2(STOP[FRAME])+.5;vec3 f=FLY[FRAME];vec2 top=a+vec2(f.y,-f.x);
    float w=abs(f.z),h=FRAME==14?5.:6.,x=(px.x-top.x)*sign(f.z),y=px.y-top.y+.2-(h-4.9)*ease(1.,w-2.,x);
    CLOTH=max(max(-y,y-h),max(-x,x-w+2.6*(1.-sat(abs(y-h*.5)/(h*.5)))));       // swallow-tailed
    POLE=seg(a,top,.62,.62);
    HIDE=min(min(POLE-1.5,max(max(-y,y-h)-(FRAME==14?1.1:1.7),max(-x-1.6,x-w-1.7))),dot_(a,4.7));
}
void flag(){
    vec2 a=vec2(STOP[FRAME])+.5;
    paper(min(CLOTH,POLE));paper(dot_(a,3.4));ink(dot_(a,1.3));
}

// ---- furniture ---------------------------------------------------------------------
const int ROSE[19]=int[19](0x200,0x200,0x200,0x8208,0x6730,0x7770,0x3760,0x700,0x78f0,0x7faff,0x78f0,0x700,0x3760,0x7770,0x6730,0x8208,0x200,0x200,0x200);
void rose(ivec2 b){
    ivec2 c=ivec2(floor(px))-b;
    if(c.x>=0&&c.x<19&&c.y>=0&&c.y<19&&((ROSE[c.y]>>(18-c.x))&1)==1){INK=1.;SPECK=1.;}
}
// Chimney Rock, because everybody asks about it.
const int SPIRE[10]=int[10](0x10,0x10,0x10,0x30,0x30,0x30,0x38,0x78,0xfa,0x1fb);
void chimney(ivec2 b){
    ivec2 c=ivec2(floor(px))-b;
    if(c.x>=0&&c.x<9&&c.y>=0&&c.y<10&&((SPIRE[c.y]>>(8-c.x))&1)==1){INK=1.;SPECK=1.;}
}
// Us. Not to scale.
const int OUTFIT[10]=int[10](0x6ec,0xeee,0xeee,0x50506ec,0x3f3f000,0x7f7f7ff,0x5f5f306,0x1f1f489,0x1111489,0x1111306);
void outfit(ivec2 b){
    ivec2 c=ivec2(floor(px))-b;
    if(c.x>=0&&c.x<27&&c.y>=0&&c.y<10){SPECK=1.;if(((OUTFIT[c.y]>>(26-c.x))&1)==1)INK=1.;}
}

void shoot(vec2 uv){
    px=vec2(64.,24.)+vec2(uv.x,-uv.y)/PIX;
    rig();
    rivers();
    sea();
    // Rockies, north of the pass
    peak(P2(93.5,4.2),8.5,6.,5.5,1.);peak(P2(67.5,2.8),9.6,5.5,6.,3.);peak(P2(85.5,1.5),13.,9.,8.5,2.);peak(P2(76.5,.5),14.,9.5,9.,4.);
    // and south of it
    peak(P2(66.5,31.5),12.,8.,7.5,2.);peak(P2(57.5,35.5),11.5,8.,7.5,4.);
    // Blue Mountains, lower and rounder
    peak(P2(42.5,5.2),6.8,4.5,4.5,9.);peak(P2(36.5,4.8),8.2,5.,5.5,8.);
    // Cascades, and Mount Hood
    peak(P2(32.5,41.),6.6,5.,6.,14.);peak(P2(24.5,39.2),8.3,6.,6.,13.);peak(P2(16.5,40.5),7.,5.5,5.5,14.);
    peak(P2(20.5,18.5),18.,11.,11.,16.);
    rose(ivec2(108,1));
    chimney(ivec2(74,33));
    outfit(ivec2(85,37));
    road();
    flag();
}
#include "head.glsl"
