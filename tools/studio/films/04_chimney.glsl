//@ shot 5.0 sharp=.9 hold=.06
//@ shot 4.2 sharp=.9 hold=.06
// CHIMNEY ROCK. Somebody small points at something, and we find out how big it is.
//  a  Long lens. The family walks ahead of the lead oxen against pure white.
//     Ida points. The lens opens and the white is the sun, and the hill they
//     are walking towards is the Rock.
//  b  The top of it. An eagle looks down at them, crouches, opens both wings,
//     slides out past the lip and sails away over them, along the river, to the west.
//     There is always white between him and the rock, and his head is always clear.
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "wild.glsl"
const int GROUND=80;
float X;                                                  // metres the train has come
// ---- a. the ridge and the train -------------------------------------------
float ridge(float x){return 1.0*sin(x*.055+.4)+.5*sin(x*.13+2.)+.10*sin(x*.83+1.)-.35;}
float slope(float x){return (ridge(x+.5)-ridge(x-.5));}
bool ABOVE=false;                                        // up on the summit, where there is only the eagle
Bird EGL;mat3 EAIM;vec3 EAT;float CROWN=0.,CRANE=0.;void crown(vec3 p,Bird b,float k);                       // his pose, heading and place
void scene(vec3 p){
    if(ABOVE){bird((p-EAT)*EAIM,EGL);crown((p-EAT)*EAIM,EGL,CROWN);return;}
    float h=ridge(p.x);
    float tuft=.42*pow(noise(p.x*5.3+p.z*2.),3.)*smoothstep(.45,.7,noise(p.x*.61+3.));
    put((p.y-h+.012*p.z*p.z-tuft*(1.-smoothstep(1.,3.,abs(p.z+1.5))))*.6,GROUND,p);
    if(p.y>h+4.6)return;
    company(p);goad(p,CAST[1],normalize(vec3(.62,.78,.0)));
    float s=p.x+X;                                        // along the train, 0 is the lead team's nose
    float i=clamp(floor((s-2.1)/16.),0.,3.),x=-X+2.1+i*16.+8.2,a=atan(slope(x-3.));
    vec3 q=p-vec3(x,ridge(x-3.)+3.*slope(x-3.),0);q.xy=rot(a)*q.xy;q.x=-q.x;
    wagon(q,X+i*3.7,wagonSway(X+i*7.),1.);teamAndTongue(q,X+i*1.9,2);
}
// Ida, cut out by hand. Seventeen pixels are not enough to photograph a child. q in
// metres from the ground under her, facing left. walk metres gone, pt 0..1 the arm goes
// up, px one OLED pixel in metres. Negative inside.
float girl(vec2 q,float walk,float pt,float px){
    if(q.y<-.2||q.y>1.9||abs(q.x)>1.1)return 1.;
    float m=.62*px,ph=walk/1.24+.30,bob=.035*cos(TAU*2.*ph),d=1e3;
    q.y-=.02;
    for(int i=0;i<2;i++){                                 // two thin legs in boots too big for her
        float u=fract(ph+.5*float(i)),s=sat((u-.55)/.45),e=s*s*(3.-2.*s);
        vec2 foot=u<.55?vec2(mix(-.30,.34,u/.55),.05):vec2(mix(.34,-.30,e),.05+.13*sin(PI*s)),hip=vec2(.02,.52+bob);
        vec2 knee=mix(hip,foot,.5)-vec2(.05+.12*sin(PI*s),0);
        d=min(d,min(sdLimb(q,hip,knee,max(.05,m),max(.045,m)),sdLimb(q,knee,foot,max(.045,m),max(.045,m))));
        d=min(d,sdLimb(q,foot+vec2(.03,0),foot-vec2(.10,.015),max(.060,m),max(.045,m)));
    }
    q.y-=bob;
    float sway=.05*sin(TAU*ph-.8),hem=q.y-.44-.25*sway*q.x,k=sat((.98-q.y)/.54);
    d=min(d,max(max(abs(q.x-.02-sway*k*k)-mix(.075,.30,k),-hem),q.y-1.));    // the dress
    d=min(d,length(q-vec2(-.02,1.19))-.185);                                  // a round head
    vec2 a=vec2(.13,1.20),b=a+vec2(.17,-.16+.03*sin(TAU*2.*ph+1.)),c=b+vec2(.03+.07*sin(TAU*2.*ph),-.20);
    d=min(d,min(sdLimb(q,a,b,max(.055,m),max(.05,m)),sdLimb(q,b,c,max(.05,m),max(.065,m))));   // one braid, always behind her
    vec2 sh=vec2(-.02,.88),h=mix(sh+vec2(-.13+.22*sin(TAU*ph),-.38),vec2(-.56,1.25),pt);
    return min(d,sdLimb(q,sh,h,max(.055,m),max(.050,m)));                      // and the arm, well clear of her chin
}
// Chimney Rock against the light, in the picture plane. y=0 is the prairie, 1 the
// top of the spire. Negative inside.
float rock(vec2 p){
    float y=p.y,side=p.x>0.?1.:0.,x=p.x-.05*(y-.5)-.012*sin(y*5.);
    float spire=mix(.064,.050,smoothstep(.5,1.,y))+.012*step(.5,fract(y*6.1+side*.4))+.016*(noise(vec2(y*11.,3.+side*5.))-.5);
    float top=y-1.+.55*x+.045*step(.01,x);                     // broken off at a slant
    float u=sat(1.-y/.56),fan=.055+(.36-.04*side)*pow(u,2.3)+.10*u+.05*(noise(vec2(y*15.,1.+side*4.))-.5)*u+.022*step(.5,fract(y*7.+.3+side*.35))*step(.12,u);
    return min(max(abs(x)-spire,top),max(abs(x)-fan,y-.56));
}
const vec2 LEDGE=vec2(.37,-.235);                         // where he stands, on the screen
const float Z0=5.1;                                      // and how far away
// The country from up here. All of it in OLED pixels, c from the middle.
const float HZ=10.;                                       // the horizon, rows above the middle
// A butte: a hard cap standing on its own rubble. x from its middle.
float butte(float x,float half_,float cap_,float foot,float reach){
    float a=abs(x)-half_;
    return a<0.?cap_:foot*pow(sat(1.-a/reach),2.2);
}
// Rows of black land standing over the horizon.
float skyline(float x){
    float h=1.2+.9*sin(x*.071+1.)+.5*sin(x*.19);                                    // low hills that thin out to the right
    h=mix(h,.45+1.1*sin(x*.070+2.6),smoothstep(-34.,-14.,x));
    return max(h,butte(x+48.,10.5,11.-.07*(x+48.)+step(-46.,x),7.,14.));             // Courthouse Rock, where they are going
}
// The Platte. Out of the hills, one long bend, and away past us.
float river(vec2 c){
    vec3 g=vec3(c.x,c.y*2.6,0);
    float d=min(sdBez(g,vec3(-26.,HZ*2.6,0),vec3(6.,19.,0),vec3(-24.,13.,0),1.0,2.2),
                sdBez(g,vec3(-24.,13.,0),vec3(-40.,8.5,0),vec3(-80.,11.5,0),2.2,4.6));
    return d+1.1*(noise(vec2(c.x*.11,3.))-.5);
}
// The top of the Rock, in the picture plane, q from the spot where he stands.
// A hard cap that juts out over nothing, soft clay cut back under it.
float cap(vec2 q){
    float top=.004-.075*smoothstep(.19,.235,q.x)-.24*max(q.x-.22,0.)-.05*smoothstep(-.10,-.19,q.x)+.020*(noise(q.x*11.+2.)-.5);
    float left=-.19+.13*smoothstep(-.055,-.10,q.y)-.05*smoothstep(-.15,-.19,q.y)-.35*(q.y+.2)*step(q.y,-.19)+.022*(noise(q.y*21.)-.5);
    float d=min(top-q.y,q.x-left);                        // positive inside
    // The sun finds the crack that will bring it down one day
    d=min(d,sdBez(vec3(q,0),vec3(.150,-.050,0),vec3(.115,-.12,0),vec3(.150,-.22,0),.006,.020));
    return d;
}
// The train from up here, coming down out of the bend of the river, with the family
// walking in front. Nine to eighteen pixels to a wagon is too few for a lens, so these
// are cut by hand, a row to a number, feet first, bit 0 on the left. They move by whole
// pixels so that nothing crawls. The low sun is ahead and every shadow trails behind.
const int WAGON[13]=int[13](14360,31804,31804,32766,65535,32766,17442,17442,33825,33825,33825,24582,16376);
const int WAGON2[10]=int[10](910,910,2046,4095,2046,1058,2081,2081,1058,2044);
const int WAGON3[6]=int[6](198,254,254,146,146,124);
const int OX[8]=int[8](6240,6240,16359,32751,32766,32764,16286,18);
const int OXSTEP[8]=int[8](8208,12336,16359,32751,32766,32764,16286,18);
const int OX2[7]=int[7](272,272,1011,2039,2046,1007,9);
const int OX2STEP[7]=int[7](520,520,1011,2039,2046,1007,9);
const int OX3[4]=int[4](72,251,255,1);
const int HE[9]=int[9](18,22,12,30,30,30,12,62,12);
const int HESTEP[9]=int[9](20,12,12,30,30,30,12,62,12);
const int SHE[8]=int[8](31,30,14,14,14,6,7,6);
const int CHILD[6]=int[6](10,15,15,6,6,6);
#define CUT(A,x0,y0) {ivec2 q=c-ivec2(x0,y0);if(q.x>=0&&q.x<20&&q.y>=0&&q.y<A.length()&&(A[q.y]>>q.x&1)==1)return true;}
bool trail(ivec2 c,int x,int y,int long_,int thick){      // a shadow from (x,y) to the right, sinking and thinning
    ivec2 q=c-ivec2(x,y);if(q.x<0||q.x>=long_)return false;
    int drop=q.x*thick/long_;return q.y<=-drop&&q.y>-max(thick,drop+1);
}
bool train(ivec2 c){
    if(c.y>1||c.x>20)return false;
    float go=1.05*T;bool a=fract(go*1.3)<.5,b=fract(go*1.3+.4)<.5;
    int x=int(floor(-23.2-1.0*T)),y=-29;                  // the first wagon, rear left corner of the picture
    int j=noise(go*2.6)>.8?1:0;                           // a wheel finds a stone
    CUT(WAGON,x,y+j)
    if(a)CUT(OX,x-16,y)else CUT(OXSTEP,x-16,y)
    if(c.y==y+3&&c.x>=x-2&&c.x<x+1)return true;           // the tongue
    if(b)CUT(HE,x-23,y)else CUT(HESTEP,x-23,y)
    CUT(SHE,x-29,y+(a?0:0))
    CUT(CHILD,x-35,y)
    if(trail(c,x+2,y-1,25,3)||trail(c,x-12,y-1,12,1)||trail(c,x-22,y-1,7,1)||trail(c,x-28,y-1,6,1)||trail(c,x-34,y-1,6,1))return true;
    x=int(floor(-35.4-.7*T));y=-14;
    CUT(WAGON2,x,y)
    if(b)CUT(OX2,x-12,y)else CUT(OX2STEP,x-12,y)
    if(c.y==y+2&&c.x>=x-1&&c.x<x+1)return true;
    if(trail(c,x+2,y-1,15,1)||trail(c,x-9,y-1,8,1))return true;
    x=int(floor(-52.4-.5*T));y=-4;
    CUT(WAGON3,x,y)
    CUT(OX3,x-9,y)
    return trail(c,x+2,y-1,10,1);
}
// A head for him in the air. bird() has the joints, this has the size the panel needs:
// a skull clear of the wings and a hooked bill. k 0..1 grows it, CRANE stretches the neck.
void crown(vec3 p,Bird b,float k){
    if(k<=0.||length(p)>1.)return;
    p.y-=b.up;vec3 q=p;q.xy=wBack(q.xy,vec2(cos(b.pitch),sin(b.pitch)));
    float lvl=-b.pitch+b.nod;
    float fly=1.-smoothstep(.15,.7,b.pitch);                 // under way he pulls his neck in
    vec3 nk=vec3(.15,.02,0),hd=nk+vec3(.13+.05*k-.035*fly,.03+.06*sin(b.pitch)+.02*k+.075*CRANE,0);
    vec3 h=q-hd;h.xy=wBack(h.xy,vec2(cos(lvl),sin(lvl)));h.xz=wBack(h.xz,vec2(cos(b.turn),-sin(b.turn)));h/=1.+.45*k;
    float d=smin(sdLimb(q,nk-vec3(.05,0,0),hd,.085+.050*fly,.070+.012*fly),sdEll(h-vec3(.012,.004,0),vec3(.070,.056,.050)),.03);
    d=smin(d,min(sdLimb(h,vec3(.05,.004,0),vec3(.125,.0,0),.036,.026),sdLimb(h,vec3(.125,.0,0),vec3(.142,-.045,0),.024,.010)),.01);
    put(d,WDARK,h);
}
// Everything he does. at is his place on the screen, z how far off he is, aim his
// yaw and roll, over how steeply we look down on his back, bank his tilt in the picture.
void eagleActs(out vec2 at,out float z,out vec2 aim,out float over,out float bank){
    // He sits, he looks down at them, he looks where they are going.
    Bird b=birdPerch(EAGLE,.35,1.);
    float look=bump(.10,.24,.56,.72,T);
    b.turn=-.25*look;b.nod=-.62*look+.16*ease(.62,.78,T);b.gape=0.;b.pitch=.52+.02*sin(T*2.4)-.10*look;
    // He crouches,
    float cr=ease(.90,1.18,T);
    b.pitch-=.34*cr;b.up-=.085*cr;b.nod+=.06*cr;
    // springs, and opens both wings, wrists first and hands a beat behind.
    float op=ease(1.18,1.52,T),ha=ease(1.26,1.64,T),big=ease(1.20,1.58,T),ov=bump(1.50,1.68,1.68,1.95,T);
    b.fold=mix(1.,0.,ease(1.13,1.40,T));
    b.arm=mix(.16,.20,op)+.04*ov;b.hand=mix(-.60,.54,ha)+.10*ov;b.sweep=1.-ha;b.curl=.45*ha;
    b.fan=big;b.pitch=mix(b.pitch,.96,big);b.up=mix(b.up,.255,ease(1.10,1.28,T));b.nod=mix(b.nod,.05,big);b.turn=mix(b.turn,-1.45,big);
    // One stroke takes him off the ledge,
    float st=ease(2.02,2.30,T),sh=ease(2.08,2.42,T);
    b.arm=mix(b.arm,-.30,st);b.hand=mix(b.hand,-.46,sh);b.curl*=1.-sh;b.pitch=mix(b.pitch,.08,st);b.fan=mix(b.fan,.4,st);
    b.legs=1.-ease(2.06,2.30,T);b.nod*=1.-st;b.turn=mix(b.turn,0.,st);
    float hop=.27*ease(1.10,1.56,T)+.05*ease(1.26,1.46,T),gone=ease(2.05,2.34,T);b.up*=1.-gone;
    // he falls away to the left with his wings half shut and his neck out,
    float dr=ease(2.34,2.60,T),dh=ease(2.38,2.66,T);
    b.arm=mix(b.arm,.24,dr);b.hand=mix(b.hand,.02,dh);b.sweep=mix(b.sweep,.6,dr);b.pitch=mix(b.pitch,-.04,dr);b.nod+=.25*dr;b.fan=mix(b.fan,.2,dr);b.curl=mix(b.curl,.2,dh);
    // and the air takes him.
    float so=ease(2.74,3.10,T),sl=ease(2.80,3.24,T);Bird g=birdSoar(EAGLE,T,1.);
    b.arm=mix(b.arm,g.arm,so);b.hand=mix(b.hand,g.hand,sl);b.sweep=mix(b.sweep,g.sweep,sl);b.curl=mix(b.curl,g.curl,sl);b.fan=mix(b.fan,.62,so);b.pitch=mix(b.pitch,g.pitch,so);b.turn=mix(b.turn,-1.05,sh);
    EGL=b;CRANE=ease(2.22,2.44,T)*(1.-sl);
    float f=max(T-2.06,0.);
    at=LEDGE;z=Z0+.16*f*f;
    at.y+=(.28*gone+hop)*(3./Z0);                       // from his feet to his heart
    at.x-=.15*(1.-exp(-1.6*f))+.045*f;at.y+=-.13*ease(2.20,2.72,T)+.225*glide(2.55,4.3,T);
    at.x-=.105*ease(2.06,2.66,T)*(1.-.2*glide(2.6,4.1,T));                  // out past the lip before he sinks
    at.y+=.06*ease(2.20,2.60,T)*(1.-ease(2.70,3.70,T));                     // and never down onto it
    aim=vec2(.45+.88*ease(1.06,1.46,T)-.13*st-.12*dr,.07*big*(1.-st));bank=.17*st+.11*dr-.12*glide(2.9,4.2,T);over=.5*st+.25*dr;
}
// Does this point of the picture fall on him?
bool onEagle(Cam k,vec2 at,float bank,vec2 uv,out vec3 rd,out float t){
    t=-1.;if(length(uv-at)>.85)return false;
    rd=ray(k,at+rot(-bank)*(uv-at));t=march(vec3(0),rd,1.,30.);return t>0.;
}
void summit(vec2 uv){
    ABOVE=true;
    float lean=glide(2.0,3.9,T),z,over,bank,t;            // we lean out after him
    vec2 sk=shake(.002,1.5),at,aim;vec3 rd;
    eagleActs(at,z,aim,over,bank);CROWN=.35+.65*ease(1.16,1.40,T);
    vec2 off=vec2(.26,-.10)*lean+sk*2.;at+=off*(1.-ease(2.1,2.6,T));
    Cam k=lens(vec3(0),vec3(0,0,1),3.);
    EAT=vec3(at*z/3.,z);EAIM=mat3(1,0,0, 0,cos(over),-sin(over), 0,sin(over),cos(over))*wildAim(PI+aim.x,0.,aim.y);EGL.px=PIX*z/3.;
    // The world, white to the rim
    vec2 c=uv/PIX;
    INK=1.;
    if(c.y<HZ+skyline(floor(c.x)+.5)&&c.y>HZ-1.)INK=0.;
    if(c.y<HZ&&river(c)<0.)INK=0.;
    if(train(ivec2(floor(c))))INK=0.;
    // The summit, black against all that light
    if(cap(uv-LEDGE-off)>0.){INK=0.;DEPTH=2.;}
    // and him. We look down on his back once he is under way.
    if(onEagle(k,at,bank,uv,rd,t)){
        bool head=M==WPALE&&((rd*t-EAT)*EAIM).x>-.05&&CROWN<=.0;     // the tail stays black, it is half his outline
        INK=head?1.:0.;ID=5.;DEPTH=1.;RIM=head?-1.2:0.;
    }
}
void shoot(vec2 uv){
    if(SHOT==1){summit(uv);return;}
    X=T*1.05;
    // The lens: everything is laid out for the last frame, then we start eight times closer.
    const float F1=8.,D0=300.;
    float z=glide(.95,4.45,T);float mag=exp(mix(log(8.4),0.,z))*(1.+.03*(1.-U));
    vec2 w1=vec2(.075,-.225),w=mix(vec2(.06,-.17),w1,z)+shake(.002,1.7);
    vec2 e=w1+(uv-w)/mag;
    FOC=F1*mag;
    vec3 ro=vec3(-X,.9,-D0),rd=normalize(vec3(e-w1,F1));
    wgPx=bsPx=PEOPLE_PX=footprint(D0);
    // Sky
    vec2 sun=vec2(.04,.035);
    INK=disc(e,sun,.47);
    // Long clouds, black where they cross the sun and lit where they leave it.
    vec2 k=vec2(e.x-.53+.022*T,e.y-.185);
    float bar=.034*(1.-pow(abs(k.x)/.60,1.5))+.026*(noise(vec2(k.x*7.,1.))-.5)-abs(k.y+.06*k.x-.018*sin(k.x*6.));
    k=vec2(e.x+.72+.02*T,e.y-.02);
    bar=max(bar,.022*(1.-pow(abs(k.x)/.42,2.))+.02*(noise(vec2(k.x*9.,5.))-.5)-abs(k.y-.04*k.x));
    if(bar>0.)INK=1.-INK;
    vec2 r=e-vec2(-.252+.008*T,-.25);
    if(rock(r/.60)<0.)INK=0.;
    // Who is on the ridge
    CASTN=2;
    float xi=-X-1.7,xa=-X-.2,xj=-X+1.0;
    CAST[0]=stage(WHO_ADA,poseWalk(gait(WHO_ADA,X,.58)+.3,.58),vec3(xa,ridge(xa),0),PI);
    Pose a=poseWalk(gait(WHO_JONAH,X,.70),.70);a.hr=vec4(.34,-.20,.04,0);
    CAST[1]=stage(WHO_JONAH,a,vec3(xj,ridge(xj),0),PI);
    castFor(ro,rd);
    if(e.y<w1.y+.12){
        float t=march(ro,rd,D0-8.,D0+20.);
        if(t>0.){INK=0.;DEPTH=t;}
        // Ida, out in front of everybody, has seen it.
        vec2 g=vec2(-X,.9)+D0*(e-w1)/F1-vec2(xi,ridge(xi));
        if(girl(g,X,glide(.25,.85,T),PEOPLE_PX)<0.)INK=0.;
    }
    // The Platte, below us, holding the last of the light
    if(e.y<-.272){
        vec3 g=vec3(e.x,e.y*3.2,0);
        float d=min(sdBez(g,vec3(.12,-.89,0),vec3(.66,-.90,0),vec3(.40,-1.12,0),.012,.036),
                    sdBez(g,vec3(.40,-1.12,0),vec3(.05,-1.32,0),vec3(-.95,-1.44,0),.036,.140));
        d+=.022*(noise(vec2(e.x*6.+T*.15,e.y*30.))-.5);
        INK=step(d,0.);
    }
}
#include "head.glsl"
