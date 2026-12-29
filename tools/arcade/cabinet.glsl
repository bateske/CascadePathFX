// THE MACHINE. An arcade cabinet of 1848: honest boards, a few pegs, two wedges, no electricity.
// It stands round a game that is black and white and busy, so it is quiet: the wood next to the
// screen is dark and even, the name on the crest is the only word, and nothing hangs on it.
//
// The upper part is the same model in both pictures, only the deck is longer on a phone.
// Everything above the deck is laid out in picture units: x -1..1 across the picture, y up
// from the middle of the screen, 1 is half the width. pic() gives them for any point, and
// flat3(p,z) gives the same units on a plane z metres before (-) the screen, so what is
// drawn at a place lands exactly there whatever the lens does.
//@ picture cabinet size=1500,1560 arg=0 clear=1 ss=3 ink=2.2 step=.25 quality=92
//@ picture cabinet-tall size=1200,1548 arg=1 clear=1 ss=3 ink=2 step=.25 quality=92
//@ sign 0 size=1900,184 text=CASCADE_PATH margin=.01
#include "core.glsl"
#include "march.glsl"
#include "lamp.glsl"
const int OAKB=1,WELL=2,BACK=3,NAME=4,SIDE=5,DECK=6,LIPB=7,PEG=8,WEDGE=9;
const int STAIN[5]=int[5](0x1d0b08,0x3a130d,0x5c1f15,0x7c2e1e,0xa04a2c);    // barn red, rubbed into the wood
const int DUSK [5]=int[5](0x20120a,0x341e11,0x462a17,0x573620,0x694428);    // oak next to the screen
const int PLANK[5]=int[5](0x2a150b,0x4e2b16,0x70411f,0x955b2b,0xbd8040);    // the deck: pine, long in use
const float TH=.3665,XP=.8926;       // slope of the deck, middle of a side panel
float DD,YY,SY,ZF,YB,LEN,LOW,LIP;    // lens: distance, height. screen middle. deck: front, back height, length. lip: foot, top
const float ZB=-.14;                 // back of the deck
vec2 pic(vec3 p){float s=DD/(DD+p.z);return vec2(p.x*s,YY+(p.y-YY)*s-SY);}
vec3 flat3(vec3 p,float z){float s=DD/(DD+z);return vec3(p.x*s,YY+(p.y-YY)*s-SY,p.z-z);}
float high(float y,float z){return YY+(y+SY-YY)*(DD+z)/DD;}                        // back from the picture to metres
float slope(float z){return YB-tan(TH)*(ZB-z);}                                  // height of the deck
void setup(){
    bool tall=ARG==1;
    DD=tall?23.1651:11.2054;YY=tall?5.8428:2.4768;SY=tall?.435:.17133;ZF=tall?-1.5425:-.814;YB=tall?-.1442:-.4004;
    LEN=(ZB-ZF)/cos(TH);LOW=(tall?-1.283:-1.034)-SY;LIP=pic(vec3(0,slope(ZF),ZF)).y+.002;
}
float arch(float x){x/=.86;return (ARG==1?.735:.745)+.070*(1.-x*x);}              // top of the name board

// Quieter grain than lamp.glsl has: a few long lines, each swelling and running out to a point.
float lines(vec2 p,float seed,float gap,float much){
    p+=seed*vec2(3.7,1.3);float w=p.y/gap+1.2*(noise(vec2(p.x*1.1,p.y*7.))-.5),i=floor(w);
    float wide=(.04+.07*hash(i*1.7+3.))*smoothstep(1.-much,1.25-much,noise(vec2(p.x*.8+i*5.7,i*3.1)));
    return step(abs(fract(w)-.5),wide)*step(.02,wide);
}
// A board from a to b, its face at z, th thick. Sawn by hand, so no edge is quite straight.
void plank(vec3 q,vec2 a,vec2 b,float z,float th,float seed,int m,bool up){
    vec3 c=vec3((a+b)*.5,z+th*.5),h=vec3((b-a)*.5,th*.5);q-=c;
    q.xy+=.0020*(vec2(noise(q.y*9.+seed*7.),noise(q.x*9.+seed*5.))-.5);
    put(sdBox(q,h-.004)-.004,m,vec3(up?q.yx+c.yx:q.xy+c.xy,seed));
}
void peg(vec3 q,vec2 a,float z){put(sdCyl((q-vec3(a,z)).xzy,.0075,.003)-.001,PEG,q);}

void crest(vec3 p){
    vec3 q=flat3(p,-.36);float b=sdBox(q-vec3(0,.64,.12),vec3(.97,.23,.42));if(b>.10){put(b*.9,0,q);return;}
    float ax=abs(q.x),sx=sign(q.x);vec3 e=vec3(ax,q.yz);
    // A headboard: one wide board under a steamed hoop, between two posts.
    put(max(max(ax-.875,.47-q.y),max(q.y-arch(q.x),abs(q.z-.02)-.02))*.8,NAME,vec3(q.xy,0));
    float ah=(q.y-arch(q.x)-.010)/sqrt(1.+.036*ax*ax);
    put(max(max(abs(ah)-.019,ax-.87),abs(q.z+.004)-.034)-.002,OAKB,vec3(q.x,ah,51.));
    plank(e,vec2(.858,.47),vec2(.940,.785),-.046,.10,52.+sx,OAKB,true);
    plank(e,vec2(.848,.780),vec2(.950,.806),-.060,.12,57.+sx,OAKB,false);
    put(sdBox(q-vec3(0,.585,.24),vec3(.922,.112,.215))-.002,BACK,vec3(q.x,q.z,56.));
    // The moulding under it: a ledge and a smaller step.
    plank(q,vec2(-.956,.448),vec2(.956,.486),-.066,.10,61.,OAKB,false);
    plank(q,vec2(-.944,.430),vec2(.944,.450),-.046,.08,62.,OAKB,false);
}
void frame(vec3 p){
    vec3 q=flat3(p,-.10);vec2 u=pic(p);float k=sat(-p.z/.10);
    // Heavy frame, mitred. The hole follows the line of sight, so its inner edge is the exact rectangle.
    float hole=max(abs(u.x)-.78-.022*k,max(u.y-.39-.030*k,-u.y-.39-.016*k));
    float box=sdBox(q-vec3(0,.02,.06),vec3(.886,.445,.06));
    bool side=abs(u.x)-.78-.022*k>max(u.y-.39-.03*k,-u.y-.39-.016*k);
    put(max(box,-hole*.96),WELL,side?vec3(q.yx,71.+sign(q.x)):vec3(q.xy,81.+sign(q.y)));
    vec3 e=vec3(abs(q.x),q.yz);peg(e,vec2(.838,.330),0.);peg(e,vec2(.838,-.330),0.);
}
void panels(vec3 p){
    float y=p.y-SY,z=p.z,x=abs(p.x);
    float d1=-z-.155,d2=max((p.y-slope(z)-.050)*cos(TH),ZF-z-.01),d=smin(d1,d2,.30);
    d=smax(d,max(p.y-high(.735,-.335),z-.08),.05);d=max(d,LOW+.04-pic(p).y);
    put((max(abs(x-XP)-.0205,d)-.002)*.85,SIDE,vec3(y+z*1.1,x-XP,91.+sign(p.x)));
}
void strip(vec3 p){
    vec3 q=flat3(p,ZB);float b=sdBox(q-vec3(0,-.52,0),vec3(.90,.13,.05));if(b>.10){put(b*.9,0,q);return;}
    plank(q,vec2(-.886,-.640),vec2(.886,-.420),.000,.05,31.,BACK,false);
    plank(q,vec2(-.886,-.4275),vec2(.886,-.4075),-.026,.07,35.,OAKB,false);
}
void deck(vec3 p){
    vec3 o=p-vec3(0,YB,ZB);float l=-o.y*sin(TH)-o.z*cos(TH),h=o.y*cos(TH)-o.z*sin(TH);
    float b=max(h-.02,abs(p.x)-1.);if(b>.25){put(b,0,p);return;}
    const float seam[5]=float[5](-.585,-.287,.004,.296,.582);
    float i=0.,g=9.;for(int k=0;k<5;k++){float x=p.x-seam[k]-.002*sin(l*5.+float(k)*2.);i+=step(0.,x);g=min(g,abs(x));}
    float top=h+.004*exp(-g*g/.000006);
    put(max(max(top,-h-.05),max(abs(p.x)-XP+.02,max(-l-.03,l-LEN)))*.9,DECK,vec3(l,p.x,i));
    // The lip in front. The sides of the machine come through it and are wedged.
    vec3 q=flat3(p,ZF-.03);
    put((sdBox(q-vec3(0,(LIP+LOW)*.5,.04),vec3(.992,(LIP-LOW)*.5,.04)-.012)-.012)*.9,LIPB,vec3(q.xy,25.));
    vec3 e=vec3(abs(q.x)-.930,q.y-(LIP+LOW)*.5,q.z);put(sdBox(e,vec3(.017,.036,.006))-.001,WEDGE,e);
}
void scene(vec3 p){crest(p);frame(p);panels(p);strip(p);deck(p);}

vec4 paint(vec2 at){
    setup();vec2 uv=screen(at),u=uv-vec2(0,SY);
    if(abs(u.x)<.78&&abs(u.y)<.39){EDGE=-400.;return vec4(hex(0x050403),1);}
    vec3 ro=vec3(0,YY,-DD),rd=view(uv,DD,vec2(0,-YY));float t=walk(ro,rd,DD-2.,DD+1.2);
    if(t<0.){EDGE=-800.;return vec4(0);}
    vec3 p=ro+rd*t;int m=M;vec3 q=Q,n=normal(p,.0008);
    vec3 K=vec3(-3.3,SY+3.3,-2.6);bool lit=lamp(p,n,K,4.2)>.03;
    EDGE=float(m)*10.+p.z*7.+fract(q.z*.37)*4.;
    int k=lit?n.y>.4||n.x<-.6?3:2:1;                                 // a board has one tone in the light, a paler one on top, one in the shade
    int gr=int(k==2&&lines(q.xy,q.z,.026,m==NAME?.40:.50)>0.);       // grain shows on lit faces only
    vec3 c=under(OAK,k-gr);
    if(m==LIPB)c=under(PLANK,k-gr);
    if(m==BACK)c=under(OAK,min(k,2)-1-gr);
    if(m==WELL)c=under(DUSK,int(n.z<-.6));                             // round the game all is even
    if(m==SIDE)c=under(STAIN,n.z<-.5||lit?2-gr:1);                      // its edge is even from top to bottom
    if(m==NAME){
        c=under(STAIN,lit?2-gr:0);
        float lo=.553,hi=arch(q.x)-.078;vec2 size=vec2(1.16,hi-lo),w=vec2(q.x/size.x+.5,(hi-q.y)/size.y),cut=vec2(.0075,.0075)/size;
        float rim=min(min(.858-abs(q.x),arch(q.x)-.009-q.y),q.y-.486);
        if(abs(rim-.020)<.0024)c=under(PAPER,int(lit));
        if(carve(0,w)<0.)c=carve(0,w-cut)>0.?under(STAIN,0):under(PAPER,int(lit));
    }
    if(m==PEG)c=under(OAK,k-1);
    if(m==WEDGE)c=under(OAK,abs(q.x+.12*q.y)<.0032?0:3);
    if(m==DECK)c=under(PLANK,lit?3-int(lines(q.xy*vec2(.8,1.),q.z+3.,.034,.42)):0);
    return vec4(c,1);
}
