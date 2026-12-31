// Places the game plays on, and two pictures that sit behind lists.
//@ loop field-hunt frames=256 size=128,48 fps=31.25 sharp=.8
//@ loop field-raid frames=256 size=128,48 fps=31.25 sharp=.8 key=.2,1
//@ loop field-ferry frames=240 size=128,48 fps=31.25 loop=0 sharp=.8 hold=.06 key=0,1 arg=0
//@ loop field-swamped frames=240 size=128,48 fps=31.25 loop=0 sharp=.8 hold=.06 key=0,1 arg=0
//@ loop fire frames=192 size=128,40 fps=31.25 sharp=.85 hold=.05 key=-.7,.7
//@ loop book frames=128 size=128,40 fps=31.25 sharp=.85 hold=.05 key=0,1
//@ loop field-ford frames=240 size=128,48 fps=31.25 loop=0 sharp=.8 hold=.06 key=0,1 arg=1
//@ loop field-ford-lost frames=240 size=128,48 fps=31.25 loop=0 sharp=.8 hold=.06 key=0,1 arg=1
//@ loop field-float frames=240 size=128,48 fps=31.25 loop=0 sharp=.8 hold=.06 key=0,1 arg=2
//@ loop field-float-lost frames=240 size=128,48 fps=31.25 loop=0 sharp=.8 hold=.06 key=0,1 arg=2
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "build.glsl"
#include "land.glsl"
#include "faces.glsl"
#include "fire.glsl"
const int HUNT=0,RAID=1,HEARTH=4,DAWN=5;                 // strips 2, 3 and 6 on are crossings, even ones get there dry
#define OVER (SHOT==2||SHOT==3||SHOT>5)
#define LOSING (OVER&&SHOT%2==1)
const int FERRYBOAT=0,WADING=1,AFLOAT=2;                  // ARG: how they go over

// ---- drawing on the panel ----------------------------------------------
// The meadow is drawn in OLED pixels: x 0..128 from the left, y 0..48 down.
vec2 panel(vec2 uv){return vec2((uv.x+1.)*64.,24.-uv.y*64.);}
// Noise that comes round again after `per` cells across.
float turnNoise(vec2 p,float per){
    vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);float a=mod(i.x,per),b=mod(i.x+1.,per);
    return mix(mix(hash(vec2(a,i.y)),hash(vec2(b,i.y)),f.x),mix(hash(vec2(a,i.y+1.)),hash(vec2(b,i.y+1.)),f.x),f.y);
}
// One horn of rock and snow, lit from the left. left and right are pixels across
// for each pixel down. Returns 0 outside, 1 shade, 2 lit.
int horn(vec2 p,vec2 top,float left,float right,float seed){
    float y=p.y-top.y,u=p.x-top.x;if(y<0.)return 0;
    float rough=min(y,3.)*.5;
    if(u<-y*left-rough*(noise(y*.6+seed)*2.-1.)||u>y*right+rough*(noise(y*.6+seed+9.)*2.-1.))return 0;
    float arete=.22*y+1.6*sin(y*.62+seed)*smoothstep(0.,4.,y);
    if(u<arete){                                         // a spur throws a wedge of shade down the snow
        float v=y-3.2,x0=-left*3.2*.30;
        return v>0.&&u>x0-v*left*.46&&u<x0-v*left*.06?1:2;
    }
    float v=y-3.4,x0=right*3.4*.62;
    return v>0.&&u>x0+v*right*.42&&u<x0+v*right*.66?2:1;
}
// A spruce a few pixels tall. y up from the root.
float fir(vec2 p,float h,float seed){
    float y=p.y/h;if(y<-.1||y>1.)return 0.;
    float n=max(2.,floor(h/3.)),k=fract(y*n+(p.x>0.?.4:.0));
    float w=h*.25*(1.-y)*(1.25-.75*k)+.50;
    return step(abs(p.x),w);
}
float treeline(float x){return 15.3+.6*sin(x*.05+1.)+.4*sin(x*.13);}
float valley(float x){return smoothstep(10.,40.,x)*smoothstep(108.,80.,x);}   // 1 where it lies open
float glade(float x){return smoothstep(24.,37.,x)*smoothstep(104.,91.,x);}     // where the hunter's head comes: nothing but mist
// The wood that shuts the meadow in. Tall at both ends, low where the valley opens.
float wood(vec2 p){
    float g=0.;const float s=5.2;
    for(int j=-1;j<=1;j++){
        float i=floor(p.x/s)+float(j);vec2 r=hash2(vec2(i,3.));
        float x=floor((i+.5+.7*(r.x-.5))*s)+.5,h=mix(mix(7.+6.*r.y,2.6+1.6*r.y,valley(x)),.5,glade(x));
        g=max(g,fir(vec2(p.x-x,treeline(x)-p.y),h,i));
    }
    return max(g,step(treeline(p.x)-1.4,p.y)*step(p.y,treeline(p.x)));
}
// A bank of cloud with a flat foot at the origin, w long and h high, lit from the left.
int bank(vec2 p,float w,float h,float seed){
    float x=p.x/w,y=-p.y;if(abs(x)>.5||y<-1.)return 0;
    float lobe=0.;
    for(int i=0;i<4;i++){float c=(float(i)+.5+.5*(hash(float(i)+seed)-.5))/4.-.5,r=.17+.09*hash(float(i)+seed+7.);lobe=max(lobe,(1.-2.4*c*c*2.)*sqrt(max(0.,1.-(x-c)*(x-c)/(r*r))));}
    if(y>h*lobe)return 0;
    return 2;
}
int weather(vec2 p){
    int c=0;
    for(int i=0;i<3;i++){                                // each is born in the lee of the peak, drifts, and goes
        float f=fract(U+float(i)/3.),s=sin(PI*f);s=sqrt(s);
        int k=bank(p-vec2(66.+52.*f,8.+1.*float(i&1)),36.*s,7.*s,float(i)*3.+1.);c=max(c,k);
    }
    return c;
}
// The shadow of a spruce lying over the snow from its foot to its tip.
float fallen(vec2 p,vec2 foot,vec2 tip,float w){
    vec2 d=tip-foot;float l=length(d);d/=l;p-=foot;
    float t=dot(p,d)/l,n=dot(p,vec2(-d.y,d.x))-1.2*sin(t*5.);if(t<0.||t>1.)return 0.;
    float k=fract(t*5.+(n>0.?.45:0.));
    return step(abs(n),w*(1.-t)*(.62+.55*k)*smoothstep(-.1,.10,t)+.45);
}
// A clump of dead grass at our feet. Blades sag and stir, h pixels tall.
float clump(vec2 p,vec2 at,float h,float wide,float seed){
    vec2 q=vec2(p.x-at.x,at.y-p.y);if(q.y<-2.||q.y>h*1.3||abs(q.x)>wide+h)return 0.;
    float g=0.;
    for(int i=0;i<7;i++){
        vec2 r=hash2(vec2(float(i),seed));float f=float(i)/6.*2.-1.;
        float top=h*(.55+.6*r.x)*(1.-.35*f*f),v=q.y/top;if(v>1.)continue;
        float lean=f*.75+.35*(r.y-.5)+.10*sin(TAU*(U*3.+r.x*.4)+f)+.05*sin(TAU*(U*7.+r.y));
        g=max(g,step(abs(q.x-f*wide-lean*top*v*v),(1.-v)*1.1+.48));
    }
    return max(g,step(abs(q.x),wide+1.)*step(q.y,1.5));
}
// Three birds going over, each on its own beat.
float birds(vec2 p,vec2 at){
    float g=0.;
    for(int i=0;i<3;i++){
        float k=float(i),w=sin(TAU*(U*(12.+k)+k*.4));
        vec2 q=p-at-vec2(-11.*k-3.*step(1.5,k),(i==1?-1.9:i==2?1.6:0.)+.5*sin(TAU*(U*2.+k*.3)));
        w=2.2*sign(w)*pow(abs(w),.5);                         // quick through the middle, so a wing is always up or down
        float x=abs(q.x)/3.3;if(x<1.)g=max(g,step(abs(q.y+w*x*(1.5-.5*x)-.3*w),.62));
    }
    return g;
}
void meadow(vec2 uv){
    vec2 p=panel(uv);
    float v=weather(p)==2?1.:0.;
    int m=horn(p,vec2(54.,.6),2.1,2.5,2.);
    if(m>0)v=m==2?1.:0.;
    // Mist along the foot of it, high among the trees and low in the valley.
    float top=mix(6.5,11.8,valley(p.x))-1.8*glade(p.x)-1.6*turnNoise(vec2(p.x/12.-U*4.,1.),12.);
    if(p.y>top)v=1.;
    if(birds(p,vec2(-6.+164.*U,3.2-.8*sin(U*TAU)))>.5){v=1.-v;SPECK=1.;}
    if(wood(p)>.5){v=0.;SPECK=0.;}
    if(p.y>treeline(p.x)){
        v=1.;SPECK=0.;
        float s=max(fallen(p,vec2(-14.,20.),vec2(33.,41.),7.),fallen(p,vec2(-6.,37.),vec2(24.,52.),5.));
        s=max(s,fallen(p,vec2(103.,15.),vec2(141.,36.),2.8));
        if(s>.5)v=0.;
    }
    if(clump(p,vec2(118.,49.),17.,4.,4.)>.5)v=0.;
    INK=v;
}
// ---- the night watch ----------------------------------------------------
// Everything happens in the top sixteen rows. The grass below belongs to the
// riders, and the moon has bleached it, so they come at us as solid ink with
// their shadows running ahead of them. Three wagons drawn up in a ring, hub deep in the grass and each turned
// its own way, the moon on their left and one small fire in the open side. At
// twenty pixels a wagon there is no room to be nearly right, so these are inked
// by hand, a row to a line, the way a type cutter would: # is moonlight.
const uint NEAR[15]=uint[15](
    0x00ff80u, // .......#########.....
    0x03fff0u, // ....##############...
    0x07fe38u, // ...###...##########..
    0x0efc0cu, // ..##......######.###.
    0x0ef80cu, // ..##.......#####.###.
    0x0df80cu, // ..##.......######.##.
    0x0df80cu, // ..##.......######.##.
    0x0df80cu, // ..##.......######.##.
    0x0dfc0cu, // ..##......#######.##.
    0x0ffe0cu, // ..##.....###########.
    0x000000u, // .....................
    0x01c0e0u, // .....###......###....
    0x022110u, // ....#...#....#...#...
    0x041208u, // ...#.....#..#.....#..
    0x041208u); // ...#.....#..#.....#..
const uint FAR[15]=uint[15](
    0x000000u, // .....................
    0x000000u, // .....................
    0x007fe0u, // .....##########......
    0x01fffcu, // ..###############....
    0x03dffeu, // .############.####...
    0x03bffeu, // .#############.###...
    0x03bffeu, // .#############.###...
    0x03bffeu, // .#############.###...
    0x01bffeu, // .#############.##....
    0x01fffeu, // .################....
    0x000000u, // .....................
    0x000000u, // .....................
    0x00e038u, // ...###.......###.....
    0x011044u, // ..#...#.....#...#....
    0x011044u); // ..#...#.....#...#....
const uint MOUTH[15]=uint[15](
    0x007ff0u, // ....###########......
    0x07fbfcu, // ..########.########..
    0x0fef7eu, // .######.####.#######.
    0x0fee3eu, // .#####...###.#######.
    0x0fdc1eu, // .####.....###.######.
    0x07dc1eu, // .####.....###.#####..
    0x07dc1eu, // .####.....###.#####..
    0x07dc1eu, // .####.....###.#####..
    0x03de3eu, // .#####...####.####...
    0x03dffeu, // .############.####...
    0x000000u, // .....................
    0x00e038u, // ...###.......###.....
    0x011044u, // ..#...#.....#...#....
    0x020882u, // .#.....#...#.....#...
    0x020882u); // .#.....#...#.....#...
const uint WATCH[10]=uint[10](
    0x000038u, // ...###.....
    0x0001feu, // .########..
    0x000038u, // ...###.....
    0x0001f8u, // ...######..
    0x0003efu, // ####.#####.
    0x0007e8u, // ...#.######
    0x00079cu, // ..###..####
    0x0007a6u, // .##..#.####
    0x0001e6u, // .##..####..
    0x0003e7u); // ###..#####.
// One stroke of the pen: is this pixel of a drawing lit? q counts from its top left corner.
#define INKED(art,q,w) ((q).x>=0&&(q).x<(w)&&(q).y>=0&&(q).y<art.length()&&(art[(q).y]>>uint((q).x)&1u)==1u)
// The shadow of something at x with the low moon on its left: a sliver laid along the
// skyline, w to the left of it, thinning away over l to the right. It stays inside the
// first two rows of the grass, because the riders need the rest of it white.
float thrown(vec2 p,float x,float w,float l){
    float u=p.x-x,y=p.y-16.;if(u<-w||u>l||y<0.)return 0.;
    return step(y,2.6*(u<0.?sqrt(1.+u/w):1.-u/l));
}
void raid(vec2 uv){
    vec2 p=panel(uv),moon=vec2(18.,8.);ivec2 c=ivec2(floor(p));
    float v=step(length(p-moon),8.);
    for(int i=0;i<2;i++){                                     // long torn bars of cloud go over it
        float f=fract(U+.1+.52*float(i)),x=(p.x-(-24.+82.*f))/(i==0?18.:12.),y=p.y-(i==0?9.4:4.9)+.8*sin(x*4.+float(i));
        if(abs(x)<1.&&abs(y)<(i==0?1.7:1.1)*sqrt(1.-x*x)+.1)v=0.;
    }
    if(p.y>15.)v=0.;
    INK=v;
    if(INKED(FAR,c-ivec2(51,0),21))INK=1.;
    ivec2 a=c-ivec2(34,0);                                    // the near one stands before it, and ink parts the two
    if(INKED(NEAR,a+ivec2(-1,0),21)||INKED(NEAR,a+ivec2(-1,1),21)||INKED(NEAR,a+ivec2(0,1),21))INK=0.;
    if(INKED(NEAR,a,21))INK=1.;
    if(INKED(MOUTH,c-ivec2(103,0),21))INK=1.;
    // Somebody has the watch. He sits on his heels and feeds the fire, and his head nods.
    ivec2 m=c-ivec2(89,6);if(m.y<3&&sin(TAU*U*2.)>.55)m.x+=1;
    if(INKED(WATCH,m,11))INK=1.;
    float glow=flicker(U*8.192,2.);
    vec2 q=uv-vec2((81.5-64.)/64.,(24.-15.6)/64.);
    FXLOOP=8.192;FXKEY=1.;fxOver(fxFlame(q,PIX,T,.12,.14,.05,3.),0.);FXKEY=0.;
    if(sdBox(p-vec2(81.,15.4),vec2(3.5+2.*glow,.2))<.3)INK=1.;
    if(fxSparks(q,PIX,T,.22,.10,.05,7,2.)>.5){INK=1.;SPECK=1.;}
    // From here down the riders have the ground to themselves.
    if(p.y<16.)return;
    SPECK=0.;INK=step(16.9+.5*sin(p.x*.21)+.4*sin(p.x*.53+1.),p.y);
    float s=max(thrown(p,46.,11.,12.),max(thrown(p,63.,8.,17.),thrown(p,113.,10.,15.)));
    s=max(s,thrown(p,93.,3.,9.));                                 // the man on watch
    s=max(s,max(fallen(p,vec2(-14.,24.),vec2(30.,43.),7.),fallen(p,vec2(-10.,40.),vec2(20.,52.),5.)));
    s=max(s,clump(p,vec2(119.,49.),15.,4.,4.));
    if(s>.5)INK=0.;
}
// ---- the crossing -------------------------------------------------------
// The river runs across the picture's depth. The ferry goes over it from right
// to left on a rope, bow towards -x. Metres, still water at y=0. The moon is
// behind it all, so everything aboard is ink on silver and the canvas glows.
const int DECK=81,BANK=83,SURGE=84,BOX=85,CASK=86;
const float LEFTBANK=-9.8,RIGHTBANK=11.2,LOST=130./31.25;
#define DECKY (ARG==WADING?-.52:ARG==AFLOAT?-.98:.55)      // what the wheels stand on, or how deep she floats
float AT,YAW,ROLL,PITCH,HEAVE;                           // where she is and how she lies
float TIP,REAR,SINK,GONE;                                // the wagon going over. GONE is seconds since the jolt
vec3 SWIM;float SWAM;                                    // the near ox, once he is off the deck
vec3 aboard(vec3 p){                                     // world to ferry
    p-=vec3(AT,HEAVE,0);p.xz=rot(YAW)*p.xz;p.xy=rot(PITCH)*p.xy;p.yz=rot(ROLL)*p.yz;return p;
}
vec3 ashore(vec3 q){                                     // and back
    q.yz=rot(-ROLL)*q.yz;q.xy=rot(-PITCH)*q.xy;q.xz=rot(-YAW)*q.xz;return q+vec3(AT,HEAVE,0);
}
Body JO;
const vec3 NEAROX=vec3(-1.45,0,-.62);                    // where he stands on the deck
void ferry(vec3 p){
    vec3 q=aboard(p);
    float b=sdBox(q-vec3(-.4,.2,0),vec3(5.3,.9,2.1));
    if(ARG!=FERRYBOAT){}
    else if(b>.6)put(b,DECK,q);
    else{
        float up=.40*smoothstep(3.4,5.1,abs(q.x+.4));     // the ends sweep up to the landing
        put((sdBox(q-vec3(-.4,.17+up,0),vec3(5.1,.33,1.75))-.04)*.9,DECK,q);
        put(sdLimb(q,vec3(4.1,.5,-1.35),vec3(4.15,1.75,-1.35),.13,.11),DECK,vec3(0));
    }
    q.y-=DECKY;
    vec3 w=q;w.z-=1.0;w.yz=rot(TIP)*w.yz;w.z+=1.0;        // she heels to the upstream side
    w-=vec3(2.2+.5*SINK,-.15*SINK,.2*SINK);w.x=-w.x;
    w.xy=rot(REAR)*(w.xy+vec2(1.3,0))-vec2(1.3,0);        // tail first, her front wheels in the air
    wgTongue=GONE>.12?0.:1.;wagon(w,ARG==WADING&&GONE<=0.?-AT:GONE*2.5,0.,.6+1.5*TIP);
    float fear=ease(.05,.4,GONE);
    vec3 o=q-vec3(-2.05+.75*fear,0,.62);o.x=-o.x;
    bool wet=ARG!=FERRYBOAT;                               // no deck: they walk the bed of the river, or swim it
    if(ARG==AFLOAT)o.y+=.12+.05*sin(T*4.+1.);
    bsHead.y=GONE>0.?mix(.38,.22,fear):.38;ox(o,wet?-AT+.4:0.,GONE>0.?OX_STRAIN:wet?OX_WADE:OX_STAND,GONE>0.?fear:1.,1.);bsHead.y=.38;
    if(SWAM>0.){o=p-SWIM;o.xz=rot(-.55*ease(.1,.5,GONE))*o.xz;o.x=-o.x;}
    else{o=q-NEAROX;o.x=-o.x;if(ARG==AFLOAT)o.y+=.12+.05*sin(T*4.);}
    ox(o,GONE>0.?GONE*2.:wet?-AT:0.,GONE>.1||wet?OX_WADE:OX_STAND,GONE>.1?ease(.1,.3,GONE):GONE>0.?1.-GONE*10.:1.,0.);
    person(q,JO);
}
// What was in the wagon. Thrown over the near side, then afloat. Ink on
// the broken water, a brace and two hoops picked out so they read as what they are.
void cargo(vec3 p){
    if(GONE<.10)return;
    for(int i=0;i<3;i++){
        float f=float(i),a=GONE-.10-.09*f;if(a<0.)continue;
        vec3 from=vec3(AT-.1,2.0,-1.2),to=vec3(AT+1.8+2.0*f+.3*a,.16+.06*sin(T*7.+f*2.),-3.5+.1*f);
        float k=sat(a/(.60+.05*f)),spin=1.-k;
        vec3 q=p-mix(from,to,k)-vec3(0,(i==1?3.6:4.6-f)*k*(1.-k),0);
        if(length(q)>1.3){put(length(q)-.8,BOX,q);continue;}
        q.xy=rot((i==1?1.25:i==0?.30:-.35)+.07*sin(T*5.+f)+spin*(i==1?-6.:5.))*q.xy;q.xz=rot(.35)*q.xz;
        if(i==1)put(sdCyl(q,.34-.30*q.y*q.y,.50)*.8,CASK,q);
        else put(sdBox(q,vec3(.42)),BOX,q);
    }
}
void banks3(vec3 p){
    float l=p.x-LEFTBANK+.35*sin(p.z*.7)+.1*sin(p.z*2.3),r=RIGHTBANK-p.x+.3*sin(p.z*.8+1.);
    float d=max(min(l,r),p.z-1.2-.5*sin(p.x*1.7));        // a spit of land, so the river stays open behind it
    put((p.y+.5-1.15*smoothstep(.5,-.5,d)-.05*sin(p.x*3.+p.z*2.))*.6,BANK,p);
    put(sdLimb(p,vec3(LEFTBANK-.6,0,-1.),vec3(LEFTBANK-.5,2.1,-1.),.17,.14),BANK,p);
    put(sdLimb(p,vec3(RIGHTBANK+.6,0,-1.),vec3(RIGHTBANK+.5,2.1,-1.),.17,.14),BANK,p);
}
// The river getting up behind her, on the upstream side, and coming in over the
// rail. Black in the face, with a carved white lip against the night.
float surge(vec2 p){
    float a=GONE;if(a<=0.)return -.6;
    float zc=mix(8.,2.6,ease(-.1,.62,a)),h=4.3*ease(.0,.42,a)*(1.+.05*ease(.4,1.15,a));
    float x=p.x-AT-3.9+.5*a;
    float along=exp(-x*x/(x<0.?9.:14.));
    float u=(p.y-zc)/(p.y<zc?1.0:2.4);
    return h*along*exp(-u*u)-.03;
}
float claws(float x,float y){                            // how far the foam reaches down from the crest
    float f=x*1.25-GONE*1.6,k=floor(f);f=fract(f)-.5;
    return .42+(.35+.75*hash(k+7.))*pow(max(0.,1.-abs(f)*2.),1.4);
}
Pose hauling(float t){                                   // hand over hand along the rope
    Pose a=poseStand(t);float c=t*1.35,s=sin(TAU*c),e=ease(0.,.35,GONE);
    a.lean=-.04+.16*sin(TAU*c*2.)-.38*e;a.hip=vec3(-.10-.04*sin(TAU*c*2.)-.16*e,-.10-.22*e,0);a.roll=0.;a.yaw=.12*s;a.twist=.16*s;
    a.fr=vec3(-.34+.30*e,0,-.14);a.fl=vec3(.30+.25*e,0,.14);a.toe=vec2(.3,0);a.look=vec3(0,-.02,0);a.elbow=.5;
    for(int i=0;i<2;i++){
        float f=fract(c+.5*float(i)),x=f<.5?mix(.62,.20,ease(f*2.)):mix(.20,.62,ease(f*2.-1.)),y=1.18+(f<.5?0.:.16*sin(PI*(f*2.-1.)));
        x=mix(x,.50+.12*float(i),e);y=mix(y,1.25,e);
        if(i==0)a.hr=vec4(x,y,-.05,2.);else a.hl=vec4(x,y,.05,2.);
    }
    a.lag=vec3(.06*sin(TAU*c*2.-1.),0,0);return a;
}
float passage(float t){float u=t/SEC;return 6.2-10.4*(ease(-.05,1.04,u)-ease(-.05,1.04,0.))/(1.-ease(-.05,1.04,0.));}
// A wet rope: ink on the silver, with drops letting go of the lowest part.
void line2(vec2 uv,vec2 a,vec2 b,float sag){
    vec2 m=(a+b)*.5-vec2(0,sag*2.);
    float d=sdBez(vec3(uv,0),vec3(a,0),vec3(m,0),vec3(b,0),.0,.0);
    if(d<PIX*.80){INK=0.;SPECK=0.;}
}
void crossing(vec2 uv){
    GONE=LOSING?max(T-LOST,0.):0.;float g=GONE;
    AT=passage(min(T,LOST));if(!LOSING)AT=passage(T);else AT-=.45*(1.-exp(-g*5.))-1.0*ease(.2,1.1,g);
    float tt=LOSING?min(T,LOST)+.12*g:T,pan=.72*passage(tt)+.4-1.3*tt/SEC+.12*ease(.05,.8,g);     // the lens goes along with her
    float jolt=g>0.?exp(-g*5.)*sin(g*38.):0.;
    YAW=.10+.10*ease(0.,.9,g);
    ROLL=.008*sin(T*3.)+.05*ease(0.,.4,g);
    PITCH=.010*sin(T*2.3+1.)-.23*ease(.04,.6,g)+.03*sin(g*7.)*ease(.4,.7,g);
    HEAVE=.05*sin(T*2.7)-.10*ease(.1,.9,g);
    float f=remap(.10,.60,g),fall=f*f*(3.-2.*f);TIP=.06*fall;REAR=.24*fall+.03*sin(g*9.)*fall;SINK=ease(.2,1.1,g);
    SWAM=step(.0001,g);
    vec3 off=ashore(NEAROX+vec3(0,DECKY,0)),sea=vec3(AT-3.6-.6*g,-.95+.05*sin(T*6.),-3.1);
    SWIM=mix(off,sea,ease(.08,.55,g));SWIM.y+=.5*sin(PI*remap(.08,.55,g));
    if(ARG!=FERRYBOAT)HEAVE=(ARG==AFLOAT?.10*sin(T*2.7):.035*sin(T*5.3)+.03*sin(T*8.1+1.))-.10*ease(.1,.9,g);
    if(ARG==AFLOAT){PITCH+=.035*sin(T*1.9);ROLL+=.03*sin(T*2.4+.6);}
    JO=stage(WHO_JONAH,hauling(T),vec3(-4.45,.12,-.35),PI);JO.hk*=1.14;
    vec2 j=vec2(.010,.022)*jolt;
    Cam c=lens(vec3(pan,3.25,-17.),vec3(pan,1.60,0),2.25);uv+=j;vec3 rd=ray(c,uv);
    wgPx=bsPx=PEOPLE_PX=bPx=footprint(17.);
    vec3 l=normalize(vec3(-.16,.35,1.));wgThru=1.15;wgGear=0.;bsHead=vec3(0,.38,0);
    vec2 moon=vec2(-.36,.285);
    INK=step(length(uv-moon),.080);
    float hz=skyScreen(c,normalize(vec3(rd.x,0.,rd.z))).y;
    float t=march(c.ro,rd,6.,60.),w=reachWater(c.ro,rd,0.);
    if(w>0.&&(t<0.||w<t)){
        vec3 p=c.ro+rd*w;DEPTH=w;ID=1.;
        INK=w>95.+60.*noise(p.x*.05)?0.:step(.5,lightroad(c.ro,rd,p,l,.95,.22));
        if(length((p.xz-vec2(AT-6.,-.8))/vec2(5.5,3.2))<1.)INK=1.;   // clear water ahead of her, so the bow keeps its shape
        // Broken water is white: round the swimmer, and wherever things go in.
        if(g>.2){vec2 a=(p.xz-SWIM.xz)/vec2(2.6,1.5),b=(p.xz-vec2(AT+3.,-3.4))/vec2(5.2,1.5);
            float w1=.18*sin(p.x*3.1+T*6.);if(min(length(a),length(b))<ease(.2,.6,g)+w1*.6)INK=1.;}
    }else if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.01);DEPTH=t;ID=2.;
        if(M<10){INK=paintWagon(n,rd,l,1.,footprint(t),0.);if(M==CANVAS){ID=3.;RIM=-1.;}}
        else if(M==DECK)INK=step(.7,n.y);
        else if(M==SURGE){
            float top=surge(p.xz);
            INK=p.y<.12?step(.5,lightroad(c.ro,rd,p,l,.95,.22)):step(4.3*ease(0.,.42,g)*(1.+.05*ease(.4,1.15,g))*exp(-pow(p.x-AT-3.9+.5*g,2.)/(p.x-AT-3.9+.5*g<0.?9.:14.))-claws(p.x,p.y),p.y);
            ID=4.;
        }
        else if(M==BOX){vec3 a=abs(Q);INK=a.y<max(a.x,a.z)&&max(min(a.x,a.z),a.y)<.33?1.-step(.06,abs((a.x>a.z?Q.z:Q.x)-Q.y)):0.;}
        else if(M==CASK){INK=1.-step(.05,abs(abs(Q.y)-.22));}
        else INK=0.;
        if(M!=BOX&&M!=CASK&&M!=CANVAS&&M!=SURGE&&(uv.y>hz-PIX||(g>.30&&M!=DECK&&abs(p.x-AT-3.6+.5*g)<2.9)))RIM=1.;       // against the night the moon finds their edges
    }
    // The rope he hauls on, and the tail of it running back to the bank they left.
    vec3 h=toScreen(c,ashore(vec3(-5.0,DECKY+1.42,-.35))),e=toScreen(c,vec3(LEFTBANK-.5,2.0,-1.));
    float slack=.012+.045*sat((h.x-e.x)*.7);
    line2(uv,e.xy,h.xy,slack*(1.-.8*ease(0.,.1,g))+.01*jolt);
    if(g<=0.&&h.x-e.x>.12&&fxDrips(uv,PIX,T*1.6,mix(e.xy,h.xy,.15),mix(e.xy,h.xy,.8),slack*.8,.16,.95,6,3.)>.5){INK=0.;SPECK=1.;}
    vec3 s=toScreen(c,ashore(vec3(4.15,1.6,-1.35))),r=toScreen(c,vec3(RIGHTBANK+.5,2.0,-1.));
    line2(uv,s.xy,r.xy,.02+.06*sat((r.x-s.x)*.7));
}
// ---- the songbook -------------------------------------------------------
// Jonah plays, close, with the fire the only light there is. The units are the
// face's: ten centimetres, the middle of his head at the origin.
const float VS=.80;                                       // the size of his fiddle
const int VIOLIN=88,FIST=90,CUFF=91;
Face JF;float FACING;
vec3 VA,VE,VN,VW,BX,BB;float DRAW;                       // fiddle: end, along, up out of the top, across. Bow: where it crosses, along, how far drawn
void strung(){
    float w=TAU*U;
    VA=vec3(-.35,-1.45,-.70)+.04*vec3(0,sin(w*2.),0);VE=normalize(vec3(-.92,-.03,-.34)+.03*vec3(0,sin(w),0));
    VN=vec3(-.10,.52,-.84);VN=normalize(VN-VE*dot(VN,VE));VW=cross(VE,VN);if(VW.y<0.)VW=-VW;
    BX=VA+(VE*2.0+VN*.42)*VS;BB=normalize(VW+VE*.42);DRAW=2.4+1.2*sin(w*5.+.8*sin(w));
}
// His coat and collar, from the shoulders down. The head is drawn on the panel.
void coat(vec3 p,Face f){
    vec3 c=p;c.y-=.05*f.breath;
    float w=sdEll(c-vec3(-.35,-2.75,0),vec3(1.05,1.0,2.1));
    w=smin(w,sdLimb(c,vec3(-.3,-1.6,0),vec3(-.35,-2.4,0),.62,.9),.3);
    w+=.03*sin(c.x*4.+c.z*3.+3.*c.y);
    fcPut(w*.8,FCLOTH,c);
    float col=abs(length((c.xz-vec2(-.28,0))/vec2(1.,1.05))-(.66+.32*(c.y+1.35)*.6))-.05;
    col=smax(col,abs(c.y+1.45+.18*c.x)-.32,.05);col=max(col,(c.x-.25)-abs(c.z)*1.1);
    fcPut(col*.7,FSCARF,c);
}
// His head, drawn on the panel so that every shape in it is one the panel can hold.
// h is in pixels, x to the right, y up, the middle of the face at the origin. He
// looks down the strings to the left. Returns -1 clear, 0 ink, 1 lit, 2 ink that
// lies over the fiddle too.
float blob(vec2 p,vec2 c,vec2 r){p=(p-c)/r;return (length(p)-1.)*min(r.x,r.y);}
float bent(vec2 p,vec2 a,vec2 b,vec2 c,float ra,float rc){return sdBez(vec3(p,0),vec3(a,0),vec3(b,0),vec3(c,0),ra,rc);}
int fiddlersHead(vec2 h){
    int v=-1;
    if(length(h-vec2(0,2))>19.)return v;
    // the lit side of him: brow to cheek, one long nose, a beard that comes to a point
    float face=blob(h,vec2(-.6,.6),vec2(6.3,6.6));
    face=smin(face,sdLimb(h,vec2(-5.4,3.6),vec2(-8.6,-1.0),.9,1.35),1.5);
    face=smin(face,bent(h,vec2(-.6,-3.6),vec2(-1.2,-7.6),vec2(-5.8,-10.2),4.9,1.4),1.);
    face=max(face,-blob(h,vec2(8.6,-6.8),vec2(6.4,7.8)));                    // the hollow of the cheek and his whiskers
    if(blob(h,vec2(2.6,1.5),vec2(8.6,7.5))<0.)v=0;
    if(face<1.7)v=2;                                                        // ink round it, so beard and fiddle stay two whites
    if(face<0.)v=1;
    // moustache
    if(bent(h,vec2(-8.6,-3.9),vec2(-4.8,-6.9),vec2(-1.2,-4.1),1.05,.70)<0.)v=2;
    // the ear
    if(blob(h,vec2(8.0,.8),vec2(1.45,2.5))<0.)v=1;
    // an eye closed over the music
    if(bent(h,vec2(-5.8,1.7),vec2(-3.4,-1.3),vec2(-.6,1.9),.62,.58)<0.)v=0;
    // under the brim it is dark
    if(v==1&&h.y>5.2+.10*h.x)v=0;
    // the hat: brim and crown are one piece of felt
    float brim=bent(h,vec2(-14.5,5.0),vec2(-2.,9.3),vec2(12.6,8.6),1.0,1.05);
    brim=min(brim,bent(h,vec2(-9.,7.2),vec2(-1.,9.),vec2(9.,8.8),1.3,1.2));
    float side=max(-(h.x+6.9-.22*(h.y-7.)),h.x-6.9+.20*(h.y-7.)),top=14.8-1.7*exp(-(h.x-.6)*(h.x-.6)*.22)-.045*h.x*h.x-.05*h.x;
    if(min(brim,max(max(side,h.y-top),7.8-h.y))<0.)v=1;
    return v;
}
void fiddler(vec3 p){
    coat(faceTurn(p,FACING),JF);
    vec3 a=(p-VA)/VS,q=vec3(dot(a,VE),dot(a,VW),dot(a,VN));
    float far=sdBox(q-vec3(3.,0,0),vec3(3.6,1.2,.6));
    if(far>.5)put((far-.2)*VS,VIOLIN,q);
    else{
        float x=q.x,y=abs(q.y),up=length(vec2(x-1.05,y))-1.10,lo=length(vec2(x-2.95,y))-.88,mid=max(abs(x-2.)-.80,y-.58);
        float b=min(min(up,lo),mid);put(max(b,abs(q.z)-.20)*.8*VS,VIOLIN,q);
        put(sdBox(q-vec3(4.2,0,.10),vec3(.70,.21,.12))*VS,VIOLIN,vec3(8,q.yz));
        put((length((q-vec3(5.05,0,.0))*vec3(.8,1,1))-.33)*VS,VIOLIN,vec3(8,q.yz));
    }
    vec3 h=BX-BB*DRAW;put(sdEll(p-h-vec3(.16,-.10,-.05),vec3(.46,.40,.40)),FIST,p-h);
    put(sdLimb(p,h+vec3(.45,-.25,0),h+vec3(3.4,-1.6,-.2),.42,.75),CUFF,p-h);
    vec3 g=VA+(VE*4.35-VW*.52-VN*.25)*VS;put(sdEll(p-g,vec3(.30,.34,.30)),FIST,vec3(9));
    put(sdLimb(p,g+vec3(.15,-.45,.1),g+vec3(1.4,-2.8,1.2),.38,.62),CUFF,p-g);
}
void songbook(vec2 uv){
    float w=TAU*U;FXLOOP=SEC;strung();
    JF=face();FACING=.50+.05*sin(w);JF.breath=.5+.5*sin(w*2.);
    Cam c=lens(vec3(-1.75,-.47,-20.),vec3(-1.75,-.47,0),3.45);vec3 rd=ray(c,uv);
    vec3 l=normalize(vec3(-.80,-.28,-.52)+fxFireSway(T,2.)*.06);
    vec2 k=vec2((uv.x+1.)*64.,20.-uv.y*64.)-vec2(110.,20.);float a=length(k);   // the wheel he leans on, twelve spokes and a tyre
    float sp=abs(mod(atan(k.y,k.x)+.12,TAU/12.)-TAU/24.)*a;
    INK=abs(a-17.2)<1.3||(a<17.&&TAU/24.*a-sp<.80)||a<3.6?1.:0.;if(a<1.5)INK=0.;
    float t=march(c.ro,rd,8.,60.);
    if(t>0.){
        vec3 p=c.ro+rd*t;DEPTH=t;ID=1.;
        if(M>=20&&M<30){                                 // his coat
            vec3 n=normal(p,.07);
            INK=M==FCLOTH?step(.52,dot(n,l)*faceShadow(p,n,l,14.)):0.;
        }
        else{
            vec3 n=normal(p,.01);float sh=faceShadow(p,n,l,14.);
            if(M==VIOLIN){
                ID=2.;INK=dot(n,VN)>.5?1.:0.;
                if(Q.x>7.)INK=Q.x>8.5?0.:1.;
                else if(abs(abs(Q.y)-.47-.10*(Q.x-1.75))<.085&&abs(Q.x-1.75)<.42)INK=0.;     // f holes
                else if(abs(Q.y)<.17&&(Q.x>2.3||(Q.x>.3&&Q.x<1.15)))INK=0.;                  // fingerboard, tailpiece
            }
            else if(M==FIST){INK=step(.30,dot(n,l));if(Q.x<8.){ID=4.;RIM=-1.;}else ID=2.;}
            else if(M==CUFF){INK=step(.72,dot(n,l));ID=5.;}
        }
    }
    // His head keeps time: it rides on the bow arm and leans into the long notes.
    vec2 h=vec2((uv.x+1.)*64.,uv.y*64.+20.)-vec2(81.,12.);
    h=rot(.13+.04*sin(w)+.03*sin(w*5.+.8*sin(w)))*(h-vec2(0,.5*sin(w*2.)))+vec2(1.5,-13.4);
    int v=fiddlersHead(h);if(v==2||(v>=0&&ID!=2.&&ID!=4.)){INK=v==1?1.:0.;RIM=0.;ID=6.;}
    vec2 b0=toScreen(c,BX-BB*(DRAW-.35)).xy,b1=toScreen(c,BX+BB*(6.0-DRAW)).xy;   // the bow, white with ink either side
    float b=sdSeg(uv,b0,b1);if(b<PIX*1.9){INK=b<PIX*.85?1.:0.;RIM=0.;}
    vec2 q=uv-vec2(-.79,-.36);
    fxOver(fxFlame(q,PIX,T,.36,.60,.10,2.),1.);fxOver(fxFlame(q-vec2(.02,-.01),PIX,T,.28,.30,.06,7.),1.);
    fxSpeck(fxSparks(q,PIX,T,.80,.34,.30,12,4.),1.);
}
// ---- the party ----------------------------------------------------------
// The five of them, cut from black paper in pixels: feet on y=0, x to the right.
// Everything hangs, leans and breathes, and comes round again after one turn of U.
float limb(vec2 p,vec2 a,vec2 b,float ra,float rb){return sdLimb(p,a,b,ra,rb);}
float arm(vec2 p,vec2 s,vec2 e,vec2 h,float r){return min(sdLimb(p,s,e,r*1.1,r),sdLimb(p,e,h,r,r*.9));}
// Cloth from the waist a to a hem at height b. The breeze carries the hem along
// and runs a slow wave through it.
float skirt(vec2 p,vec2 a,float b,float r0,float r1,float full,float blow,float ph){
    float k=sat((a.y-p.y)/(a.y-b)),wv=sin(TAU*(U*2.-.35*k)+ph);
    float x=p.x-a.x-(blow+.8*wv)*k*k,w=mix(r0,r1,pow(k,full))+.35*sin(p.y*.9+ph)*k*(1.-k);
    float hem=b+.4*sin(p.x*.8+ph+TAU*U)-p.y;
    return max(max((abs(x)-w)*.9,hem),p.y-a.y-1.);
}
// The wildflower. It is the one thing in the picture that has to be perfect, so
// it sits square on the panel: c is the middle of a pixel, p counts pixels.
float wild5(vec2 p,vec2 c){
    p-=c;float d=9.;
    for(int i=0;i<5;i++){float a=PI*.5+TAU*float(i)/5.;d=min(d,length(p-2.15*vec2(cos(a),sin(a)))-1.30);}
    return max(d,.80-length(p));
}
float jonahCut(vec2 p){
    float b=sin(TAU*U),n=sin(TAU*U+.8);
    float d=min(limb(p,vec2(-2.0,11.),vec2(-2.7,1.4),2.0,1.5),limb(p,vec2(2.0,11.),vec2(2.8,1.4),2.0,1.5));
    d=min(d,min(limb(p,vec2(-2.7,1.),vec2(-4.5,.8),1.2,1.),limb(p,vec2(2.8,1.),vec2(4.6,.8),1.2,1.)));
    d=min(d,skirt(p,vec2(0.,17.5),7.6,3.7,5.3,.9,.5,0.));
    p.y-=.18*b;
    d=smin(d,limb(p,vec2(0.,17.),vec2(0.,21.5),3.6,4.0),.8);
    d=smin(d,limb(p,vec2(-3.1,22.),vec2(3.1,22.),1.9,1.9),1.);
    d=min(d,arm(p,vec2(-3.9,21.8),vec2(-6.6,18.),vec2(-8.6,15.4),1.3));    // round his boy's shoulder
    d=min(d,arm(p,vec2(4.0,21.8),vec2(6.3,16.6),vec2(6.5,11.2),1.2));       // and down to the little one's hand
    vec2 h=p-vec2(.2+n*.45,26.4);h=rot(-.07-.05*n)*h;
    d=min(d,limb(h,vec2(0.,-3.),vec2(0.),1.5,2.1));
    d=min(d,blob(h,vec2(0.,.2),vec2(2.5,2.7)));
    d=min(d,limb(h,vec2(.9,-1.2),vec2(2.5,-3.4),1.6,.6));                   // the beard
    d=min(d,bent(h,vec2(-6.6,1.7),vec2(0.,2.9),vec2(6.8,1.7),.95,.95));
    d=min(d,max(max(abs(h.x+.1)-3.3+.16*(h.y-2.),2.-h.y),h.y-6.6-.16*h.x+.05*h.x*h.x+.5*exp(-(h.x-.3)*(h.x-.3)*1.2)));
    return d;
}
float adaCut(vec2 p){
    float b=sin(TAU*U+2.),n=sin(TAU*U+1.2);
    float d=skirt(p,vec2(.6,15.5),.3,2.3,6.9,.62,1.3,1.);
    p.y-=.15*b;
    d=smin(d,limb(p,vec2(.5,15.),vec2(.3,19.),2.3,2.6),1.);
    d=min(d,skirt(p,vec2(.7,20.),13.2,2.1,3.6,.8,1.4,2.2));                 // the shawl
    d=min(d,arm(p,vec2(-.6,18.6),vec2(-3.4,13.8),vec2(-7.6,13.0),1.1));
    vec2 h=rot(.10+.05*n)*(p-vec2(-.2,22.)-vec2(-.4,-.2)*bump(.14,.32,.5,.7,U));
    d=min(d,limb(h,vec2(.2,-2.),vec2(0.,2.),1.3,2.));
    float bon=smax(limb(h,vec2(1.,2.6),vec2(-3.2,3.3),2.8,3.6),-h.x-4.0-.42*(h.y-3.),.4);
    d=min(d,bon);
    d=min(d,skirt(h,vec2(1.6,1.),-2.2,1.6,2.4,.7,.7,.6));                    // its curtain on her neck
    return d;
}
float idaCut(vec2 p,out vec2 bloom){
    float s=sin(TAU*U),up=bump(.10,.24,.44,.56,U),sh=sin(TAU*U*2.+.6);
    // She cannot stand still. One heel goes up, then the other, then both.
    float l=2.*up+max(0.,-1.7*sh)*(1.-up),r=2.*up+max(0.,1.7*sh)*(1.-up);
    vec2 hip=vec2(.7*sh*(1.-up),5.2+1.9*up);
    float d=min(limb(p,hip+vec2(-1.7,.8),vec2(-2.3,1.5+l),.85,.8),limb(p,hip+vec2(1.7,.8),vec2(2.3,1.5+r),.85,.8));
    d=min(d,min(limb(p,vec2(-2.2,1.1+l),vec2(-3.9,.9),1.15,.95),limb(p,vec2(2.2,1.1+r),vec2(3.9,.9),1.15,.95)));
    p-=vec2(hip.x*.8,1.9*up);
    d=min(d,skirt(p,vec2(0.,10.5),4.2,1.7,4.5,.85,.5,.5));
    d=min(d,limb(p,vec2(-1.2,10.7),vec2(1.2,10.7),1.2,1.2));
    d=min(d,arm(p,vec2(-1.6,10.4),vec2(-4.,9.6),vec2(-7.2,11.2),.85));
    vec2 hand=vec2(8.3,12.6+1.4*up);
    d=min(d,arm(p,vec2(1.6,10.4),vec2(4.6,9.2),hand,.85));
    bloom=hand+vec2(-.6+.7*s,6.4);
    d=min(d,bent(p,hand-vec2(.2,1.),hand+vec2(0.,2.5),bloom-vec2(0.,2.),.55,.5));bloom+=vec2(hip.x*.8,1.9*up);
    vec2 h=rot(-.05-.10*up)*(p-vec2(.1,14.6));
    d=min(d,limb(h,vec2(0.,-3.),vec2(0.),1.,1.6));d=min(d,blob(h,vec2(0.,.4),vec2(2.8,3.1)));
    float sw=.5*sin(TAU*U*2.);
    d=min(d,bent(h,vec2(-2.2,1.),vec2(-4.2,2.4),vec2(-5.2,.1+sw),.8,1.0));
    d=min(d,bent(h,vec2(2.2,1.),vec2(4.2,2.4),vec2(5.2,.3-sw),.8,1.0));
    return d;
}
float nellCut(vec2 p){
    float b=sin(TAU*U+4.),n=sin(TAU*U+3.);
    float d=skirt(p,vec2(0.,14.2),.3,2.0,5.1,.6,1.2,3.);
    p.y-=.15*b;
    d=smin(d,limb(p,vec2(0.,14.),vec2(-.1,17.6),1.8,2.3),.8);
    d=min(d,limb(p,vec2(-2.,18.2),vec2(2.,18.2),1.3,1.3));
    d=min(d,arm(p,vec2(-2.4,18.),vec2(-5.4,16.),vec2(-8.2,17.4),1.05));     // a hand on her mother's shoulder
    d=min(d,arm(p,vec2(2.5,18.),vec2(6.4,14.8),vec2(2.2,12.6),.95));         // the other on her hip
    vec2 h=rot(.06*n)*(p-vec2(-.1,22.));
    d=min(d,limb(h,vec2(0.,-3.),vec2(0.),1.05,1.6));
    d=min(d,blob(h,vec2(0.,.3),vec2(2.3,2.6)));d=min(d,limb(h,vec2(-1.8,-.2),vec2(-2.7,-.5),.7,.4));
    d=min(d,blob(h,vec2(1.8,1.8),vec2(1.6,1.6)));                           // her hair is up
    return d;
}
float emmetCut(vec2 p){
    float b=sin(TAU*U+5.),n=sin(TAU*U+4.4);
    float d=min(limb(p,vec2(-1.2,9.5),vec2(-2.6,1.4),1.6,1.2),limb(p,vec2(1.2,9.5),vec2(2.6,1.4),1.6,1.2));
    d=min(d,min(limb(p,vec2(-2.6,1.),vec2(-4.2,.8),1.2,1.),limb(p,vec2(2.6,1.),vec2(4.1,.8),1.2,1.)));
    p.y-=.15*b;
    d=min(d,limb(p,vec2(.2,9.6),vec2(.2,13.8),2.0,2.3));d=min(d,limb(p,vec2(-2.1,14.4),vec2(2.1,14.4),1.4,1.4));
    d=min(d,arm(p,vec2(-2.4,14.3),vec2(-5.4,11.2),vec2(-1.9,8.6),.95));     // hands in his pockets
    d=min(d,arm(p,vec2(2.5,14.2),vec2(3.5,10.9),vec2(2.6,8.4),1.0));
    vec2 h=rot(.05+.06*n)*(p-vec2(0.,18.2));
    d=min(d,limb(h,vec2(0.,-3.),vec2(0.),1.1,1.6));d=min(d,blob(h,vec2(0.,.1),vec2(2.5,2.6)));
    d=min(d,blob(h,vec2(.3,2.4),vec2(3.6,1.8)));d=min(d,limb(h,vec2(-2.4,1.7),vec2(-4.8,.9),.8,.6));
    return d;
}
// First light. The names are printed over the left 56 pixels, so nothing is lit
// there. The sun stands up behind them all like the painted cloth in a
// photographer's tent, and the family holds still for it. All but one.
float tuft(vec2 p,float at,float h,float seed){                 // grass at their feet, bent by the same breeze
    p.x-=at;if(abs(p.x)>8.)return 9.;
    float d=9.;
    for(int i=0;i<4;i++){
        float f=float(i)-1.5,r=hash(float(i)+seed),top=h*(.6+.5*r),lean=f*.7+.9+.6*sin(TAU*(U*2.+r*.3)+f);
        d=min(d,bent(p,vec2(f*1.1,-.5),vec2(f*1.1,top*.6),vec2(f*1.1+lean,top),.75,.35));
    }
    return d;
}
void portrait(vec2 uv){
    vec2 p=vec2((uv.x+1.)*64.,uv.y*64.+20.-2.6);              // y=0 is the ground they stand on
    INK=step(length((p-vec2(92.,10.))/vec2(35.2,26.6)),1.);
    vec2 bloom;float d=min(min(jonahCut(p-vec2(75.8,0)),emmetCut(p-vec2(64.8,0))),min(adaCut(p-vec2(106.,0)),nellCut(p-vec2(116.7,0))));
    d=min(d,idaCut(p-vec2(89.8,0),bloom));
    bloom=floor(bloom+vec2(89.8,2.6))+vec2(.5,-2.1);d=min(d,wild5(p,bloom));
    d=min(d,p.y-.9-.4*sin(p.x*.21+1.)-.3*sin(p.x*.47));
    d=min(d,min(tuft(p,98.3,4.,2.),min(tuft(p,59.,3.6,5.),tuft(p,125.,4.6,9.))));
    if(d<0.||p.x<56.)INK=0.;
    if(length(p-bloom)<.8)SPECK=1.;                          // the eye of the flower is one lit pixel, and it stays
}
void scene(vec3 p){
    if(OVER){
        ferry(p);banks3(p);
        if(GONE>0.){cargo(p);put((p.y-surge(p.xz))*.5,SURGE,p);}
    }else if(SHOT==HEARTH)fiddler(p);
}
void shoot(vec2 uv){
    if(SHOT==HUNT){meadow(uv);return;}
    if(SHOT==RAID){raid(uv);return;}
    if(OVER){crossing(uv);return;}
    if(SHOT==HEARTH){songbook(uv);return;}
    if(SHOT==DAWN){portrait(uv);return;}
}
#include "head.glsl"
