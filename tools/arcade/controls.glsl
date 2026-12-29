// WHAT THE HANDS TOUCH. The stick, the two buttons and the bell on the cabinet's deck.
// Sprites without a deck: the wood they stand on is empty, their shadow is ink at half alpha.
// Plain turned wood, each on a round foot of dark oak. Colour and shape say what they are.
//@ picture stick    size=1440,1440 cells=3,3 arg=0 clear=1 ss=4 ink=3.4 step=.25 quality=92
//@ picture button-a size=720,360   cells=2,1 arg=1 clear=1 ss=4 ink=4.2 step=.25 quality=92
//@ picture button-b size=720,360   cells=2,1 arg=2 clear=1 ss=4 ink=4.2 step=.25 quality=92
//@ picture bell     size=520,260   cells=2,1 arg=3 clear=1 ss=4 ink=4.0 step=.25 quality=92
//@ sign 0 size=400,400 text=A margin=.02
//@ sign 1 size=400,400 text=B margin=.02
#include "core.glsl"
#include "march.glsl"
#include "lamp.glsl"
// The deck is the plane y=0, x right, z away from us. A pixel of a cell is a millimetre.
// The eye looks down so that a circle on the deck is .62 as high as wide.
// A sprite has several materials; EDGE takes their numbers, so every part gets its ink line.
const vec3 LOOK=vec3(0,-.62,.7846),UPP=vec3(0,.7846,.62);
const vec3 SUN=normalize(vec3(-.31,1.,.29));              // the lamp, for shadows: left, above, a little behind
const vec3 KEY=normalize(vec3(-.52,.92,-.30));            // the same lamp for tones, moved towards us so that faces are lit
const float FAR=1.5;
const int KNOBM=1,STICKM=2,BOOTM=3,CAPM=4,FOOTM=5,BELLM=6,PLUNGEM=7;
const int LEATHER[5]=int[5](0x1c0b07,0x3a1710,0x602a1a,0x8b472b,0xc27a4c);

// ---- the stick ---------------------------------------------------------
vec3 leaning(){
    vec2 d=vec2(CELL%3-1,1-CELL/3);if(dot(d,d)>1.)d*=.7071;
    float a=.49*length(d);return vec3(sin(a)*d.x/max(length(d),1e-4),cos(a),sin(a)*d.y/max(length(d),1e-4));
}
vec3 upright(vec3 p,vec3 d){vec3 k=-cross(vec3(0,1,0),d);return p+cross(k,p)+cross(k,cross(k,p))/(1.+d.y);}   // back to a standing stick
void stick(vec3 p){
    vec3 d=leaning(),q=upright(p,d);
    const float H=.211,R=.068;
    vec3 k=q-vec3(0,H,0);
    put((length(vec3(k.x,k.y*1.04,k.z))-R)*.9,KNOBM,k);
    put(max(length(q.xz)-mix(.0180,.0135,sat(q.y/.14)),abs(q.y-.07)-.075)*.8,STICKM,q);
    // leather boot round its foot, pulled along by the stick
    float h=sat((p.y-.012)/.050);vec2 c=d.xz*(.052*h/d.y)*smoothstep(0.,1.,h);
    put(max(length(p.xz-c)-mix(.078,.021,pow(h,.55)),abs(p.y-.036)-.026)*.55,BOOTM,p);
    put(sdCyl(p-vec3(0,.007,0),.112,.004)-.003,FOOTM,p);
}
// ---- the buttons: a turned cap in a collar ---------------------------------
void button(vec3 p){
    p/=.96;
    float up=CELL==0?.086:.022,r=length(p.xz);
    float y=p.y-up+.35*r*r;                                         // a slightly domed top
    vec2 e=vec2(r-.117-.010*sat((up-p.y)/.09),y);
    put((length(max(e+.010,0.))+min(max(e.x+.010,e.y+.010),0.)-.010)*.9,CAPM,vec3(p.xz,p.y-up));
    put(sdCyl(p-vec3(0,.007,0),.150,.004)-.003,FOOTM,p);
}
// ---- the bell ------------------------------------------------------------
void bell(vec3 p){
    p/=1.08;
    float r=length(p.xz),hit=float(CELL);
    float foot=sdCyl(p-vec3(0,.010,0),.098,.008)-.004;foot=min(foot,sdCyl(p-vec3(0,.024,0),.084,.004)-.003);
    put(foot,FOOTM,p);
    vec3 b=p-vec3(0,.036,0);b.xy=rot(-.07*hit)*b.xy;float br=length(b.xz);
    float dome=length(vec3(b.x,b.y*1.12,b.z))-.071;dome=max(abs(dome)-.002,-b.y);
    dome=smin(dome,length(vec2(br-.072,b.y-.001))-.004,.012);
    put(dome*.8,BELLM,b);
    float top=.0665+(hit>.5?.004:.019);
    put(sdCyl(b-vec3(0,.066,0),.008,.02*(1.-hit*.6)),PLUNGEM,b);
    put(sdEll(b-vec3(0,top,0),vec3(.019,.0095,.019)),PLUNGEM,b);
}
void scene(vec3 p){
    if(ARG==0)stick(p);
    else if(ARG==3)bell(p);
    else button(p);
}
// ---- light ---------------------------------------------------------------
float blocked(vec3 p){
    int m=M;vec3 q=Q;float t=.0015,hit=0.;
    for(int i=0;i<140;i++){vec3 s=p+SUN*t;float d=map(s);if(d<.00025){hit=1.;break;}t+=max(d*.9,.0006);if(s.y>.30)break;}
    M=m;Q=q;return hit;
}
// A struck bell: flat strokes over its shoulders.
float stroke(vec2 p){
    float d=1.;for(int i=-1;i<2;i++){vec2 q=rot(float(i)*.82)*p;d=min(d,sdLimb(q,vec2(0,.095),vec2(0,.119),.0040,.0098));}return d;
}
vec4 paint(vec2 at){
    vec2 socket=ARG==0?vec2(.5,.62):ARG==3?vec2(.5,.66):vec2(.5,.55);
    vec2 o=(at-SIZE*socket)*.001;o.y=-o.y;
    vec3 ro=-LOOK*FAR,rd=normalize(LOOK*FAR+vec3(1,0,0)*o.x+UPP*o.y);
    if(ARG==3&&CELL==1){float d=stroke(o-vec2(0,.032));if(d<0.){EDGE=200.;return vec4(FLAME,1);}}
    float ground=ro.y/-rd.y,t=FAR-.36;bool hit=false;
    for(int i=0;i<260;i++){float d=map(ro+rd*t);if(d<.00012){hit=true;break;}t+=d*.9;if(t>ground)break;}
    EDGE=0.;
    if(!hit||t>ground){                                              // the deck: only our shadow
        vec3 g=ro+rd*ground;return blocked(g+vec3(0,.0004,0))>.5?vec4(vec3(18,10,6)/255.,.5):vec4(0);
    }
    vec3 p=ro+rd*t;map(p);int m=M;vec3 q=Q,n=normal(p,.0005);
    float s=dot(n,SUN),L=.07+.85*sat(dot(n,KEY));if(s>0.)L=mix(L,min(L,.20),blocked(p+n*.0012));else L=min(L,.45);   // a shadow is dim, not black
    float part=0.;
    vec3 c=under(OAK,tone(L,.5,0.)-1);
    if(m==KNOBM)c=cel(BARN,L);
    if(m==STICKM)c=cel(PINE,L+.12);
    if(m==BOOTM)c=cel(LEATHER,L);
    if(m==BELLM||m==PLUNGEM)c=cel(BRASS,L*1.05);
    if(m==CAPM){
        bool letter=q.z>-.012&&carve(ARG-1,vec2(q.x/.128,-q.y/.170)+.5)<0.;int k=tone(L,.5,0.);
        c=letter?under(PAPER,k):ARG==1?under(BARN,k):under(GREEN,k);part=letter?.4:0.;
    }
    EDGE=float(m)*7.3+part+t*12.5;
    // two slots to let the sound out, which happen to say pause
    if(m==BELLM&&abs(abs(q.x)-.0135)<.0062&&abs(q.y-.030)<.017&&q.z<0.){c=under(BRASS,0);EDGE+=.6;}
    return vec4(c,1);
}
