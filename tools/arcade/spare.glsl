// SPARE PARTS for the machine on a phone. Two pieces of deck for the hands when the phone
// lies on its side, and the posts the machine stands on when it is held upright.
// Cut-outs, pixels, y down, in the wood, ink and light of cabinet.glsl, and as plain.
//@ picture wing size=1000,880 cells=2,1 arg=0 clear=1 ss=3 ink=3.2
//@ picture post size=480,1600 cells=2,1 arg=1 clear=1 ss=3 ink=4.6
#include "core.glsl"
#include "march.glsl"
#include "lamp.glsl"
vec4 PIC;
const vec4 SHADOW=vec4(18./255.,10./255.,6./255.,.6);                       // on what is behind
const int PLANK[5]=int[5](0x2a150b,0x4e2b16,0x70411f,0x955b2b,0xbd8040);    // the deck of the machine
float lines(vec2 p,float seed,float gap,float much){     // x along the grain. A few long lines, each running out to a point
    p+=seed*vec2(3.7,1.3);float w=p.y/gap+1.3*(noise(vec2(p.x*1.2,p.y*7.))-.5),i=floor(w);
    float wide=(.05+.11*hash(i*1.7+3.))*smoothstep(1.-much,1.25-much,noise(vec2(p.x*1.1+i*5.7,i*3.1)));
    return step(abs(fract(w)-.5),wide)*step(.03,wide);
}
void lay(vec3 c,float id){PIC=vec4(c,1);EDGE=id*10.;}
void wing(vec2 p){
    float s=float(CELL)*7.+3.;
    if(sdBox(p-vec2(262,452),vec2(226,418))<0.)PIC=SHADOW;
    if(sdBox(p-vec2(243,436),vec2(228,420))>4.)return;
    // four boards
    float i=0.;
    for(int k=0;k<3;k++)i+=step(0.,p.x-129.-114.*float(k)-2.*sin(p.y*.007+float(k)*2.+s));
    lay(under(PLANK,3-int(lines(vec2(p.y,p.x)/470.,i+s,.055,.42))),10.+i);
    // the shadow of the ledge, the ledge, and the lip below
    if(p.y<70.)PIC.rgb=under(PLANK,0);
    if(p.y<52.)lay(under(OAK,p.y<24.?3:2),40.);
    if(p.y>786.)lay(under(PLANK,2-int(lines(p/470.,s+5.,.05,.42))),41.);
}
void post(vec2 p){                                       // 240 wide with its shadow, 1600 long
    float s=float(CELL)*5.+2.,x=p.x-100.,adze=3.*noise(vec2(p.y*.006,s));
    if(p.x>150.&&p.x<232.)PIC=SHADOW;
    if(abs(x)>91.+adze)return;
    float side=x<-62.+adze?0.:x>50.-adze?2.:1.;
    int k=side<.5?2:side>1.5?0:1;
    lay(under(OAK,k-int(k>0&&lines(vec2(p.y,p.x+side*40.)/330.,s+side*3.,.07,.42)>0.)),5.+side);
    if(p.y<118.+.22*x)lay(hex(OAK[0]),1.);               // the shadow of the machine
}
vec4 paint(vec2 at){PIC=vec4(0);EDGE=0.;if(ARG==0)wing(at);else post(at);return PIC;}
void scene(vec3 p){}
