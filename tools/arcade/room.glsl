//@ picture room size=1920,1080 arg=0 ss=3 ink=1.7 quality=90
//@ picture room-tall size=1080,1920 arg=1 ss=3 ink=1.7 quality=90
// THE SALOON. A backdrop: it is warm in the doorway and says nothing behind the machine.
// ARG 0 is the wide view, ARG 1 the tall one. x right, y up, z away from us, metres.
// The bottles stand where the doorway shows them and the cabinet covers them later. So does
// the lamplight of the wide view. Left and right of that is wall, counter and floor, no more.
#include "core.glsl"
#include "march.glsl"
#include "lamp.glsl"
const int FLOOR=1,WALL=2,BEAM=3,SHELF=4,BAR=5,FOOT=6,TOP=7,BOTT=8;
const float BACKZ=7.5,BARZ=6.3,SHELFY=1.60;       // the wall, the front of the bar, the shelf
#define WIDE (ARG==0)
const vec3 KEY=vec3(-9,13,-7);                    // throws the shadows, down and to the right
float PX;                                         // a pixel, in metres

// Bottles in three groups. Foot at the origin, four plain shapes.
const float APART=.28;
void bottles(vec3 p){
    if(sdBox(p-vec3(0,.27,0),vec3(1.8,.30,.1))>D)return;
    float k=clamp(floor(p.x/APART+.5),-6.,6.);
    if(abs(k)==2.)return;                          // the gaps between the groups
    float s=mod(k*3.+40.,4.);
    float h=s<1.?.50:s<2.?.36:s<3.?.45:.33,r=s<1.?.060:s<2.?.078:s<3.?.054:.070;
    vec3 q=p-vec3(k*APART,0,0);float neck=h*(s<2.?.60:.54);
    float w=mix(r,.020,smoothstep(neck,neck+.09,q.y));
    put(max(length(q.xz)-w,abs(q.y-h*.5)-h*.5)*.75-.003,BOTT,vec3(q.x/r,q.y/h,s));
}
void scene(vec3 p){
    put(p.y,FLOOR,p);put(BACKZ-p.z,WALL,p);
    put(sdBox(p-vec3(0,WIDE?5.85:7.3,BACKZ),vec3(20,2,.20)),BEAM,p);
    put(sdBox(p-vec3(0,SHELFY-.03,BACKZ-.14),vec3(1.82,.03,.14)),SHELF,p);
    bottles(p-vec3(0,SHELFY,BACKZ-.15));
    put(sdBox(p-vec3(0,.53,BARZ+.35),vec3(20,.53,.35)),BAR,p);
    put(sdBox(p-vec3(0,.08,BARZ),vec3(20,.08,.03)),FOOT,p);
    put(sdBox(p-vec3(0,1.085,BARZ+.30),vec3(20,.045,.42)),TOP,p);
}
// ---- the ink -------------------------------------------------------------
const int HOUSE[5]=int[5](0x1f1209,0x35200f,0x4d2d15,0x6c411d,0x8c5526);
// A few long lines on a board, each running out to a point.
float strands(vec2 p,float seed){
    float w=p.y/.17+.5*(noise(vec2(p.x*.4,seed))-.5)+.2*(noise(vec2(p.x*1.3,seed+5.))-.5),i=floor(w);
    float wide=.05*smoothstep(.54,.80,noise(vec2(p.x*.4+i*5.7,seed+i*3.1)));
    return step(abs(fract(w)-.5),wide)*step(PX*.5,wide*.17);
}
// Boards, g.x along and g.y across, w wide, l long. Returns -1 on a seam, 1 on a line of grain.
float boards(vec2 g,float w,float l,float seed,float much){
    float k=floor(g.y/w),f=g.y-k*w,x=g.x/l+hash(k+seed)*7.,i=floor(x);x=fract(x);
    if(min(min(f,w-f),min(x,1.-x)*l)<max(.004,PX*.8))return -1.;
    return hash(vec2(k,i)+seed)<much?strands(vec2(g.x,f),k*7.+i*3.+seed):0.;
}
vec4 paint(vec2 at){
    vec2 uv=screen(at);
    vec3 rd=view(uv,WIDE?1.25:1.5,vec2(0,WIDE?-.0333:-.516)),ro=vec3(0,1.5,0);
    float t=walk(ro,rd,.2,20.);if(t<0.)return vec4(hex(HOUSE[0]),1);
    vec3 p=ro+rd*t;int m=M;vec3 q=Q;vec3 n=normal(p,.0007*t);
    PX=2.*t/(SIZE.x*FOC);
    float shade=max(dark(p+n*.004,KEY),step(dot(n,normalize(KEY-p)),0.));
    // The tall view is lit evenly, the floor more than the wall. In the wide one two lamps out of sight
    // make a pool on the floor inside the door and one round the shelf. The bar between them stays dark.
    vec2 a=m==FLOOR?(p.xz-vec2(0,4.1))/vec2(1.5,.95):vec2(p.x*BACKZ/p.z,max(p.y-1.7,0.))/vec2(2.04,1.75);
    bool lit=WIDE&&m!=BEAM&&m!=BAR&&m!=FOOT&&length(a)<1.;
    int k=!WIDE?m==FLOOR?3:2:lit?4:1;
    if(shade>0.)k=max(k-(lit?2:1),0);
    float b=m==FLOOR?boards(p.zx+vec2(.4,.13),.27,3.9,3.,.15):m==WALL?boards(p.xy+vec2(0,.14),.40,4.7,5.,.3):m==BAR?boards(p.yx+vec2(.3,.21),.62,90.,8.,.2):0.;
    vec3 c=under(HOUSE,b<0.?k-2:k-int(b));
    if((m==TOP||m==SHELF)&&shade==0.)c=lit?hex(OAK[3]):under(HOUSE,k+1);
    if(m==BOTT)c=q.z<1.||q.z>2.5?under(GREEN,q.x<-.2?2:1):under(OAK,q.x<-.2?3:2);
    outline(float(m)+(m==BOTT?0.:dot(floor(n*1.6+.5),vec3(.37,.61,.83))),t);
    return vec4(c,1);
}
