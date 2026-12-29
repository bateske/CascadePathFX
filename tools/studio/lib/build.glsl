// BUILD. Things people made. Needs core.glsl and march.glsl. Materials 50 to 59.
//
// Every prop stands on y=0, metres, front along +x unless it says otherwise.
// The camera looks along +z, so turn the front to the lens with bTurn(p,-PI/2.).
// Local +z then runs to screen right. Add .4 or so for a three-quarter view.
// Set bPx=footprint(distance to the prop) once a shot, AFTER lens(). It sets
// how fat and how many the logs, planks and letters are. Never per pixel.
//
//   vec3  bTurn(vec3 p,float a)
//         p turned about y. World to prop: fort(bTurn(p-at,-PI/2.+.4),..).
//   void  fort(vec3 p,float open,float t)
//         Palisade 26 m wide and 21 deep, gate at the origin facing +x, two
//         blockhouses, flag. open 0..1 swings both leaves out. t runs the flag.
//   void  fortGate(vec3 p,float open)   posts, lintel and leaves on their own
//   void  blockhouse(vec3 p)            6 m or so, upper storey overhangs
//   void  bPales(vec3 p,float lo,float hi,float h,float pitch,float seed)
//         A run of pointed logs along z from lo to hi, h tall, pitch apart.
//   void  flagpole(vec3 p,float h,float heading,float t)
//   float gateLight(vec3 p,float open,vec3 lamp)
//         0..1 on the ground outside, the wedge out of the gateway. p, lamp in
//         fort space. lamp (-6.5,2.2,.5) is a fire in the yard.
//   void  cabin(vec3 p,float open,float jar,float t)
//         4.2 by 5.8 m. Door and window look along +x, ridge along z, chimney at
//         -z. open swings the door in. jar 0 none, 0..1 sets the flower on the
//         sill. Curtain and jar are there only when bPx<.07.
//   float cabinLight(vec3 p,float open,vec3 lamp)
//         Same for the cabin, door and window. Hand it CABIN_LAMP.
//   void  flowerJar(vec3 p,float t)     .2 m jar, wildflower, faces -z
//   void  bFlower(vec3 p,float h,float droop,float t)
//         Bloom on a stem h tall, faces -z and a little up. droop 0..1.
//   void  town(vec3 p)
//         Church, four houses, barn, fence along x, 70 m, seen from -z.
//         TOWN_SMOKE[3] are its chimney pots, for smoke drawn with toScreen().
//   void  church(vec3 p) void barn(vec3 p)
//   void  bHouse(vec3 p,vec3 h,float ridge,int wall,float seed)
//         h (half depth, eaves, half width), wall B_LIME or B_LOG. Gable +x.
//   void  railFence(vec3 p,float lo,float hi,float seed)       along x
//   void  mill(vec3 p,float a)
//         14 m with its flume. Wheel on the -z side, a its angle in radians,
//         T*.5 is about right. Pool at y=0. Uses T for the water.
//   void  millFoam(vec3 p)              white water under the fall, same p
//   void  millWheel(vec3 p,float R,float a)                    xy plane
//   void  grave(vec3 p,int hung,float flower,float t)
//         Cross 1.25 m at the origin facing +x, mound running to +x. hung 0
//         bare, 1 the hat, 2 a strip of cloth. flower 0 or 1. bName is what it
//         says, four letters out of O R E G N S T A L D I M J B H.
//   void  bHat(vec3 p,float s)          felt hat on y=0, brim .33*s
//   void  raft(vec3 p,float sweep,float dip,float t)
//         5.4 m, bow +x, waterline y=0. sweep -1..1 swings the steering oar,
//         dip 0..1 lifts the blade out. raftGrip(sweep,dip) is where the
//         steersman's hands go. bPx>.12 gives the game sprite: five fat logs,
//         load forward, ink under poles and sweep.
//   void  campKettle(vec3 p,float swing)  tripod 1.75 m, pot at KETTLE, fire at the origin
//   void  coffeePot(vec3 p)             .3 m, spout +x
//   void  bedroll(vec3 p)               .95 m along z
//   void  barrel(vec3 p)                .88 m
//   void  crate(vec3 p,vec3 s,float seed)   s is half its size
//   void  signpost(vec3 p)              2.7 m, boards face -z. OREGON points to -x
//   void  brokenWheel(vec3 p)           xy plane, hub at the origin, radius .74
//   void  looseSpoke(vec3 p)            .74 m along x
//   void  bonnetInside(vec3 p,float sway,float wind,float t)
//         The wagon from inside, same frame as wagon(). Camera about (.9,1.78,0)
//         looking to -x, foc 1. The oval at BONNET_HOLE is a real hole, so draw
//         the world first. sway radians, wind 0..1.
//   float paintBuild(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb)
//         Tone for all of it. n normal, l towards the light, sh its shadow,
//         px=footprint(t). Keep amb 0. At .25 to .5 wood in shadow takes white
//         scratches.
//
// Light that works. k is the direction to it.
//   Gate     Fire in the yard through paintBuild with shadow(), gateLight() on
//            the ground, a lantern a metre outside for the leaves, sky white
//            to just over the points. k (-.90,.42,-.12) at sh*.62 for the rest.
//   Cabin    k (-.62,.80,.02). Roof white, walls black, so door and window own
//            the frame. Ground is cabinLight() and nothing else.
//   Window   From outside k (-.55,.80,-.35), sh .75, and 0 for B_PETAL: the
//            flower is cut out of the lamplight.
//   Town     k (-.72,.46,-.52) on black ground. bLamp lights windows on the
//            dark side only; on the lit side they are ink.
//   Mill     k (-.35,.50,-.80), black ground, camera off the +x corner.
//   Grave    k (.55,.42,-.62). With the hat keep the light low, (.58,.16,-.70),
//            or the brim's shadow eats the name. Far off, black against the sun.
//   Raft     Light from behind the camera's shoulder and high, (-.36,.84,-.42),
//            so the gaps between the logs stay black.
//   Kettle   Flame behind it and B_IRON set to 0. Lit iron is a white blob.
//   Bonnet   l=normalize(BONNET_HOLE-vec3(.1,0,0)-p), sh 1.
// RIM=-1. on white ground (raft, fort). On black ground leave RIM alone: these
// shapes are drawn by their own light, and a keyline eats poles and rails.
// ID 2 for a whole building is enough. ID=float(M) for a table of small things.
const int B_LOG=50,B_SHAKE=51,B_STONE=52,B_CLOTH=53,B_IRON=54,B_LIME=55,B_GLOW=56,B_PETAL=57,B_SPILL=58,B_SOD=59;
float bPx=0.;       // world size of one OLED pixel where the prop stands
float bLamp=1.;     // how brightly lit rooms and windows burn, 0..1

vec3  bTurn(vec3 p,float a){p.xz=rot(a)*p.xz;return p;}
float bThick(float r){return max(r,bPx*.8);}
float bj(float i,float s){return hash(vec2(i*1.37+3.1,s*5.91+1.7))*2.-1.;}   // -1..1

// Round timber from a to b, sawn flat at both ends.
float bPoleD(vec3 p,vec3 a,vec3 b,float ra,float rb,out vec3 q){
    vec3 d=b-a;float L=length(d);d/=L;p-=a;float h=dot(p,d);
    vec3 r=p-d*h,u=normalize(cross(d,abs(d.y)<.9?vec3(0,1,0):vec3(1,0,0)));
    vec2 w=vec2(length(r)-mix(ra,rb,sat(h/L)),abs(h-L*.5)-L*.5);
    q=vec3(h+a.x*3.1+a.z*1.7,dot(r,u),dot(r,cross(d,u)));
    return min(max(w.x,w.y),0.)+length(max(w,0.));
}
void bPole(vec3 p,vec3 a,vec3 b,float ra,float rb){vec3 q;float d=bPoleD(p,a,b,ra,rb,q);put(d,B_LOG,vec3(q.xy,max(ra,rb)<bPx*2.5?60.:q.z));}
// A hewn board, h.x along the grain. Warped, and split at the ends.
float bBoardD(vec3 p,vec3 h,float seed){
    p.y+=.10*h.y*sin(p.x*2.1/h.x+seed*3.)+.12*h.y*(noise(p.x*4./h.x+seed*7.)-.5);
    float chew=h.y*.45*(noise(vec2(p.y/h.y*2.6+seed*3.1,sign(p.x)*5.+seed))-.5);
    return sdBox(p,vec3(h.x+chew-.01,h.y-.008,h.z-.004))-.008;
}
void bBoard(vec3 p,vec3 h,float seed){put(bBoardD(p,h,seed)*.9,B_LOG,vec3(p.x+seed*3.,p.yz));}
// Coursed rubble. s runs along the wall, y up. Returns how far the stones stand proud.
float bRubble(float s,float y,float size){
    float r=floor(y/size+.35*noise(s*1.3/size));
    float u=fract(s/(size*1.6)+hash(r*1.7)*7.+.12*noise(y*3./size))-.5;
    float v=fract(y/size+.35*noise(s*1.3/size))-.5;
    u*=2.;v*=2.;u*=u;v*=v;
    return size*.22*sat(1.-u*u)*sat(1.-v*v);
}

// ---- 1. the fort -------------------------------------------------------
// A run of pointed logs. p.x across, p.y up, p.z along.
void bPales(vec3 p,float lo,float hi,float h,float pitch,float seed){
    float b=sdBox(p-vec3(0,h*.5,(lo+hi)*.5),vec3(pitch*.7,h*.62,(hi-lo)*.5+pitch*.3));
    if(b>.8){put(b,B_LOG,p);return;}
    float c=floor(p.z/pitch),i0=floor(lo/pitch+.5),i1=floor(hi/pitch-.5);
    for(int j=-1;j<=1;j++){
        float i=clamp(c+float(j),i0,i1);
        vec2 r=hash2(vec2(i,seed)),s=hash2(vec2(i,seed+9.));
        float R=pitch*(.46+.08*r.y),tip=pitch*(1.2+.9*s.y);
        float top=h*(.90+.17*r.x)+.05*h*sin(i*pitch*.9+seed);
        vec2 a=vec2(p.x-(s.x-.5)*.25*pitch,p.z-(i+.5)*pitch-(r.x-.5)*.14*pitch-(s.y-.5)*.05*p.y);
        a.y-=(s.x-.5)*1.3*R*sat((p.y-top+tip)/tip);        // the axe never takes both sides alike
        float rr=length(a);
        float e=max(rr-R,(p.y-top+tip*rr/R)*R/length(vec2(R,tip)));
        put(e*.9,B_LOG,vec3(p.y+i*3.7,a.yx));
    }
}
// Log walls laid on their side. Returns the pinch between the courses.
float bCourse(float y,float h){float u=fract(y/h)*2.-1.;return h*.5*(1.-sqrt(max(0.,1.-u*u*.96)));}
void blockhouse(vec3 p){
    float b=sdBox(p-vec3(0,4.2,0),vec3(3.4,4.4,3.4));
    if(b>.8){put(b,B_LOG,p);return;}
    float h=max(.36,bPx*5.);
    vec3 q=p;q.xz=rot(.012*p.y)*q.xz;
    float lo=sdBox(q-vec3(0,1.7,0),vec3(2.05,1.75,2.05))+bCourse(q.y,h);
    put(lo*.8,B_LOG,vec3(q.x+q.z,q.y,0));
    vec3 u=q-vec3(.05,4.45,0);u.xy=rot(.02)*u.xy;
    float up=sdBox(u,vec3(2.85,1.15,2.85))+bCourse(u.y,h);
    put(up*.8,B_LOG,vec3(u.x+u.z,u.y,0));
    for(int i=-1;i<=1;i++){                                      // joists under the overhang
        put(sdBox(q-vec3(1.6*float(i),3.2,0),vec3(.13,.15,3.05)),B_LOG,q.zxy);
    }
    vec3 s=abs(vec3(u.x,u.y,u.z));                              // loopholes
    float a=max(s.x,s.z),c=min(s.x,s.z);
    put(max(max(abs(a-2.83)-.10,abs(c-1.15)-bThick(.12)),abs(u.y-.1)-bThick(.22)),B_GLOW,vec3(0,0,0));
    // Hipped roof, swaybacked, heavy at the eaves.
    vec3 r=u-vec3(0,1.05,0);float m=max(abs(r.x),abs(r.z));
    float k=smax(abs(r.x),abs(r.z),.3);
    float slope=r.y-(2.55-.86*k+.09*k*k);
    float step1=.07*fract(k*2.2+.12*noise(vec2(r.x+r.z,r.x-r.z)*2.3));
    float roof=max(max(slope+step1,-(slope+.34))*.72,k-3.38+.10*noise((r.x+r.z)*4.));
    put(roof*.9,B_SHAKE,vec3(k,abs(r.x)>abs(r.z)?r.z:r.x,0));
}
// A flag on a leaning pole of height h. `heading` turns the way it streams, 0 is +z.
void flagpole(vec3 p,float h,float heading,float t){
    float b=sdBox(p-vec3(0,h*.5,0),vec3(4.4,h*.56,4.4));
    if(b>1.){put(b,B_LOG,p);return;}
    vec3 top=vec3(.02*h,h,.03*h);
    bPole(p,vec3(0,-.3,0),top,bThick(.13),bThick(.07));
    put(sdSphere(p-top-vec3(0,.12,0),bThick(.15)),B_IRON,p);
    vec3 q=p-top*.985;q.xz=rot(heading)*q.xz;
    const float L=4.4,H=2.6;
    float u=q.z,gust=noise(t*1.3);
    float v=-q.y-.05-(.05+.07*(1.-gust))*u*u*.6-.10*u*sin(u*1.9-t*6.3);
    float w=q.x-(.10+.15*u)*sin(u*2.1-t*7.7+v*.9)-.06*u*sin(u*4.3-t*11.);
    float torn=.30*noise(vec2(v*4.5,3.))+.25*step(.62,noise(vec2(v*2.2,9.)));
    float e=max(max(abs(w)-bThick(.035),abs(v-H*.5)-H*.5),max(u-L+torn+.25*sin(u*2.1-t*7.7),-u));
    put(e*.55,B_CLOTH,vec3(v,u,9.));
}
const vec3 FORT_LAMP=vec3(.62,3.25,2.55);      // where the gate lantern hangs
const float FORT_GATE=2.15;                    // half the width of the gateway
// One leaf of the gate. u along from the hinge, y up, w thick.
void bLeaf(vec3 q,float seed){
    float b=sdBox(q-vec3(1.05,2.,0),vec3(1.2,2.2,.25));
    if(b>.5){put(b,B_LOG,q);return;}
    q.y+=.035*q.x;                                              // it droops on its hinges
    float cnt=clamp(floor(2.1/max(.30,bPx*4.6)),3.,7.),W=2.1/cnt;
    float i=clamp(floor(q.x/W),0.,cnt-1.),u=q.x-(i+.5)*W;
    float top=3.86+.16*bj(i,seed)+.05*sin(q.x*3.),g=max(.014,bPx*.55);
    float d=max(sdBox(vec3(q.x-1.05,q.y-1.98,q.z),vec3(1.05,2.6,.06)),max(q.y-top,.10-q.y));
    d=max(d,-max(W*.5-abs(u)-g,.030-abs(q.z)));              // seams between the planks
    put(d*.9,B_LOG,vec3(q.y+i*5.3,u,q.z));
    vec3 z=vec3(q.xy,abs(q.z)-.10);
    float bw=max(.15,bPx*1.15),o=max(.02,bPx*.8);              // braces, and the dark line that draws them
    for(int k=0;k<2;k++){
        float y=k==0?.75:3.1;
        put(sdBox(z-vec3(1.03,y,0),vec3(1.02,bw,.055)),B_LOG,vec3(z.xy,60.));
        put(sdBox(z-vec3(1.03,y,-.03),vec3(1.03,bw+o,.050)),B_GLOW,vec3(0));
    }
    vec2 e=normalize(vec2(1.86,2.05));vec2 c=z.xy-vec2(1.03,1.92);
    vec3 y=vec3(dot(c,e),dot(c,vec2(-e.y,e.x)),z.z);
    put(sdBox(y,vec3(1.28,bw,.050)),B_LOG,vec3(y.xy,60.));
    put(sdBox(y+vec3(0,0,.03),vec3(1.28,bw+o,.046)),B_GLOW,vec3(0));
}
float bGateAngle(float open){return open*1.95;}
// Posts, lintel and both leaves. open 0..1 swings them out towards +x.
void fortGate(vec3 p,float open){
    float b=sdBox(p-vec3(1.,2.9,0),vec3(1.7,3.,3.3));
    if(b>.8){put(b,B_LOG,p);return;}
    float a=bGateAngle(open);
    for(int s=-1;s<=1;s+=2){
        float f=float(s),y=5.5+.35*f;
        bPole(p,vec3(-.05,-.4,(FORT_GATE+.32)*f),vec3(.04*f,y,(FORT_GATE+.28)*f+.06),.34,.27);
        vec3 q=p-vec3(.16,0,FORT_GATE*f);
        float w=a*(f>0.?1.:.93);                                // they never swing quite together
        vec2 e=vec2(sin(w),-f*cos(w));
        bLeaf(vec3(dot(q.xz,e),q.y,dot(q.xz,vec2(-e.y,e.x))),f);
    }
    bPole(p,vec3(.05,4.62,-3.1),vec3(.02,4.42,3.05),.25,.21);  // lintel
    bPole(p,vec3(.0,5.05,-2.9),vec3(-.05,5.0,2.9),.13,.13);
    // Lantern on an iron hook.
    vec3 q=p-FORT_LAMP;
    put(sdCap(q,vec3(-.35,.42,-.05),vec3(.05,.42,0),.03),B_IRON,q);
    put(sdCap(q,vec3(0,.42,0),vec3(0,.2,0),.02),B_IRON,q);
    put(sdCyl(q,.12,.15),B_GLOW,vec3(q.xy,1.));
    put(sdCyl(q-vec3(0,.2,0),.15,.03),B_IRON,q);
    put(sdCyl(q+vec3(0,.18,0),.15,.03),B_IRON,q);
}
// The whole post. Gateway at the origin facing +x, yard behind it, 26 m wide.
void fort(vec3 p,float open,float t){
    float b=sdBox(p-vec3(-10.,5.5,0),vec3(14.5,6.5,16.5));
    if(b>3.){put(b,B_LOG,p);return;}
    float w=max(.40,bPx*4.4);
    bPales(p,-13.,-FORT_GATE-.35,4.3,w,1.);
    bPales(p,FORT_GATE+.35,13.,4.2,w,2.);
    bPales(vec3(p.z+13.,p.y,p.x),-21.,0.,4.2,w,3.);
    bPales(vec3(p.z-13.,p.y,p.x),-21.,0.,4.1,w,4.);
    bPales(vec3(p.x+21.,p.yz),-13.,13.,4.4,w,5.);
    blockhouse(bTurn(p-vec3(-.6,0,-12.2),.05));
    blockhouse(bTurn(p-vec3(-20.,.1,12.),-.06));
    fortGate(p,open);
    flagpole(p-vec3(-2.2,0,9.2),14.5,0.,t);
}
// How much of a lamp at `lamp` a point outside sees through a slot between
// a and b, all in plan. 0..1 with a soft edge that widens with distance.
float bSlot(vec2 p,vec2 lamp,vec2 a,vec2 b,float soft){
    vec2 d=p-lamp,x=a-lamp,y=b-lamp;
    float s=sign(x.x*y.y-x.y*y.x);
    float u=(x.x*d.y-x.y*d.x)/length(x)*s,v=(d.x*y.y-d.y*y.x)/length(y)*s,w=soft*max(length(d),.5);
    return smoothstep(-w,w,u)*smoothstep(-w,w,v)*step(0.,dot(d,a+b-2.*lamp));
}
// Light through the opening gate, for ground and dust. p in fort space.
float gateLight(vec3 p,float open,vec3 lamp){
    float a=bGateAngle(open);
    vec2 h1=vec2(.16,FORT_GATE),h2=vec2(.16,-FORT_GATE);
    vec2 t1=h1+2.1*vec2(sin(a),-cos(a)),t2=h2+2.1*vec2(sin(a*.93),cos(a*.93));
    if(t1.y-t2.y<.012)return 0.;
    float g=bSlot(p.xz,lamp.xz,t1,t2,.012);
    if(p.x>-.1)g*=bSlot(p.xz,lamp.xz,h1,h2,.012);
    float top=lamp.y+(4.4-lamp.y)*(p.x-lamp.x)/(.1-lamp.x);     // under the lintel
    return g*smoothstep(.1,-.1,p.y-top)*step(lamp.x,p.x);
}

// ---- 2. the cabin ------------------------------------------------------
const vec3 CABIN_LAMP=vec3(-.7,1.55,.25);      // hang the light here
const vec3 CABIN_DOOR=vec3(2.1,1.0,.95);       // middle of the doorway
const vec3 CABIN_WINDOW=vec3(2.1,1.40,-1.15);  // middle of the window
// The wildflower: six long petals on a bent stem. Root at the origin, h tall,
// face turned to -z and a little up. droop 0..1 hangs the head.
void bFlower(vec3 p,float h,float droop,float t){
    float b=length(p-vec3(0,h*.62,0))-h*.95;
    if(b>.12){put(b,B_PETAL,vec3(0));return;}
    float sway=.05*h*sin(t*1.7)+.03*h*sin(t*2.9+1.);
    vec3 k=vec3(.12*h+sway,h*(1.-.20*droop),-.07*h),m=vec3(-.10*h,h*.70,.0);
    float R=h*.36;
    put(sdBez(p,vec3(0),m,k,max(h*.024,bPx*.85),max(h*.020,bPx*.8)),B_PETAL,vec3(0,0,-1.));
    put(sdLimb(p,vec3(-.01*h,.16*h,0),vec3(-.17*h,.36*h,-.02*h),h*.030,h*.055),B_PETAL,vec3(0,0,-1.));   // one leaf up, one folded
    put(sdLimb(p,vec3(-.17*h,.36*h,-.02*h),vec3(-.33*h,.38*h,-.03*h),h*.055,h*.006),B_PETAL,vec3(0,0,-1.));
    put(sdLimb(p,vec3(-.03*h,.34*h,0),vec3(.20*h,.42*h,-.03*h),h*.050,h*.006),B_PETAL,vec3(0,0,-1.));
    vec3 q=p-k;q.xy=rot(-.22-.8*droop)*q.xy;q.yz=rot(-1.05)*q.yz;
    float r=length(q.xz),a=atan(q.z,q.x);
    float k6=TAU/6.,i6=floor(a/k6+.5),da=(a/k6-i6)*k6+.10*bj(i6,4.),len=R*(.86+.14*bj(i6,1.7));
    vec2 v=r*vec2(cos(da),sin(da));
    float bowl=q.y-.22*r*r/R+.10*R*bj(i6,2.);
    float leaf=sdLimb(v,vec2(R*.26,0),vec2(len-R*.20,0),R*.10,R*.235);
    put(max(abs(bowl)-h*.012,leaf)*.55,B_PETAL,vec3(r/R,a,1.));
    put(sdEll(q-vec3(0,h*.012,0),vec3(.25,.18,.25)*R),B_PETAL,vec3(0,0,2.));
}
// Preserving jar with an inch of water and a wildflower. About .2 m of glass.
void flowerJar(vec3 p,float t){
    float b=length(p-vec3(0,.36,0))-.46;
    if(b>.15){put(b,B_IRON,p);return;}
    float r=length(p.xz);
    float w=.092-.022*smoothstep(.15,.19,p.y);
    put(max(r-w,abs(p.y-.11)-.11)-.006,B_GLOW,vec3(p.xy,2.));
    put(sdTorus(p-vec3(0,.21,0),.074,bThick(.010)),B_IRON,p);
    bFlower(bTurn(p-vec3(0,.17,-.01),PI/2.),.37,.12,t);
}
// Log cabin. Door and window face +x, ridge along z, chimney at -z.
// open 0..1 swings the door in. jar 0 none, 0..1 sets it down on the sill.
void cabin(vec3 p,float open,float jar,float t){
    float b=sdBox(p-vec3(.1,2.7,-.3),vec3(3.2,2.9,4.1));
    if(b>.8){put(b,B_LOG,p);return;}
    const float X=2.1,Z=2.9,E=2.62,S=.80;                       // half depth, half length, eaves, pitch
    float C=E/floor(E/max(.27,bPx*4.6)),fat=C*.5/.140;            // course, and how much taller than deep a log is
    float sag=.16*(1.-(p.z*p.z)/9.)+.03*sin(p.z*2.3);
    float ridge=E+X*S-sag;
    float under=(p.y-(ridge-S*abs(p.x)))*.781;                   // distance to the underside of the roof
    // Walls. Two sets of round logs crossing at the corners, courses offset by half.
    float i=floor(p.y/C),k=floor(p.y/C+.5);
    vec2 f=vec2((abs(p.x)-X+.03*sin(p.z*1.3+i*2.7))*fat,(fract(p.y/C)-.5)*C),g=vec2((abs(p.z)-Z)*fat,(fract(p.y/C+.5)-.5)*C);
    float r1=C*(.52+.04*bj(i,sign(p.x))),r2=C*(.52+.04*bj(k,sign(p.z)+4.));
    float front=max((length(f)-r1)/fat,abs(p.z)-Z-.30-.10*bj(i,sign(p.z)));
    float side=max((length(g)-r2)/fat,abs(p.x)-X-.30-.10*bj(k,sign(p.x)+2.));
    front=max(front,max(p.y-E,under+.03));side=max(side,under+.02);
    float fill1=max(abs(sdBox(p.xz,vec2(X,Z)))-.085,max(under+.05,-p.y-.4));
    // Openings.
    vec3 d=p-CABIN_DOOR,w=p-CABIN_WINDOW;
    float hole=min(sdBox(d,vec3(.5,.99,.46)),sdBox(w,vec3(.5,.52,.46)));
    front=max(front,-hole);fill1=max(fill1,-hole);
    put(front*.9,B_LOG,vec3(p.z+i*2.3,p.y,i<1.?99.:0.));           // the sill log is rotten and black
    put(side*.9,B_LOG,vec3(p.x+k*3.1,p.y,0));
    put(fill1*.9,B_LOG,vec3(p.z+p.x,p.y*.2,9.));
    // The room. Lime-washed boards, so it burns when the lamp is lit.
    float room=max(sdBox(p-vec3(0,1.67,0),vec3(X-.20,1.69,Z-.20)),under+.25);
    put(max(abs(room)-.02,p.x-X+.42),B_GLOW,vec3(p.z,p.y,1.));
    float gap=.44*smoothstep(0.,.6,open);
    if(gap>.02)put(sdBox(p-vec3(X-.10,-.06,CABIN_DOOR.z-.44+gap),vec3(.42,.08,gap)),B_GLOW,vec3(0,0,1.));   // the sill takes the lamp
    // Door frame and leaf.
    vec3 q=vec3(p.x-X-.02,d.y,abs(d.z));
    put(max(sdBox(q,vec3(.19,1.08,.55)),-sdBox(q,vec3(1.,.98,.445))),B_LOG,vec3(p.y,p.z,60.));
    float a=open*1.75;vec3 h=p-vec3(X-.02,0,CABIN_DOOR.z+.44);
    vec2 e=vec2(-sin(a),-cos(a));
    vec3 u=vec3(dot(h.xz,e),p.y,dot(h.xz,vec2(-e.y,e.x)));
    float pl=(fract(u.x/.22)-.5)*.22;
    float leaf=max(sdBox(u-vec3(.43,1.,0),vec3(.42,.95,.04)),-max(.11-abs(pl)-bThick(.010),.018-abs(u.z)));
    put(leaf,B_LOG,vec3(u.y+floor(u.x/.22)*3.,pl,0));
    put(sdBox(vec3(u.x-.43,abs(u.y-1.)-.6,abs(u.z)-.055),vec3(.40,.07,.02)),B_LOG,u);
    put(sdSphere(u-vec3(.76,1.0,.08),.04),B_IRON,u);
    // Window frame, cross bars, a sill that has started to split.
    q=vec3(p.x-X-.04,w.y,w.z);
    put(max(sdBox(q,vec3(.17,.60,.54)),-sdBox(q,vec3(1.,.50,.44))),B_LOG,vec3(q.z,q.y,60.));
    float bx=bPx>.07?.19:-.02;
    put(sdBox(q-vec3(bx,(bPx>.07?.03:.23)+.02*q.z,0),vec3(.03,max(.020,bPx*.5),bPx>.07?.56:.45)),B_LOG,vec3(q.zy,60.));
    put(sdBox(q-vec3(bx,0,-.05),vec3(.03,bPx>.07?.58:.52,max(.018,bPx*.5))),B_LOG,vec3(q.yz,60.));
    if(bPx>.07)put(sdBox(q-vec3(.16,0,0),vec3(.02,.56,.54)),B_GLOW,vec3(0,0,1));   // far off, the pane itself burns
    bBoard((q-vec3(.12,-.57,0)).zyx,vec3(.66,.055,.18),2.);
    if(bPx<.07){
    vec3 cu=p-CABIN_WINDOW-vec3(-.14,0,-.47);                   // a scrap of curtain, tied back
    put((max(max(abs(cu.x+.02*sin(cu.z*45.))-.012,abs(cu.y)-.56),cu.z-.10-.26*smoothstep(-.26,.50,cu.y)-.05*sin(cu.y*9.+.2*sin(t)))),B_CLOTH,vec3(cu.y,cu.z,9.));
    if(jar>0.)flowerJar(p-CABIN_WINDOW-vec3(.09,-.50+.35*(1.-ease(jar)),.19),t);
    }
    // Roof of split shakes. Each course overhangs the next, no two the same length.
    float s1=length(vec2(p.x,ridge-p.y));                        // down the slope from the ridge
    float n1=floor(p.z/.24+.5*bj(floor(s1/.42),1.));
    float s2=s1+.10*bj(n1,floor(s1/.42));
    float lap=.075*(1.-fract(s2/.42))+.012*bj(n1,floor(s2/.42)+3.);
    float roof=max(max(under-.10+lap,-under-.02),max(abs(p.z)-Z-.52+.10*bj(floor(s1/.30),sign(p.z)),abs(p.x)-X-.52+.06*bj(n1,7.)));
    put(roof*.8,B_SHAKE,vec3(s1,p.z,p.x));
    // Chimney, wide at the hearth, drawn in at the shoulder, leaning away.
    vec3 c=p-vec3(.0,0,-Z-.45);c.z+=.03*p.y;c.x+=.02*p.y;
    float neck=smoothstep(1.7,2.7,p.y);
    vec3 cw=vec3(mix(.82,.46,neck),5.15,mix(.42,.40,neck));
    float st=sdBox(c.xz,cw.xz);
    if(st<.5&&p.y<5.6&&bPx<.07)st-=bRubble(c.x+c.z,p.y,.27);
    st=max(st,p.y-5.35-.12*noise(c.x*5.+c.z*3.));
    put(st*.7,B_STONE,vec3(c.x+c.z,p.y,1.));
    put(sdBox(c-vec3(0,5.4,0),vec3(.56,.08,.50))-.03,B_STONE,vec3(c.x+c.z,p.y,1.));
}
// Lamp light falling out of the cabin on to the ground or into mist. Cabin space.
float cabinLight(vec3 p,float open,vec3 lamp){
    if(p.x<2.1)return 0.;
    float a=open*1.75;vec2 H=vec2(2.08,CABIN_DOOR.z+.44),tip=H+.86*vec2(-sin(a),-cos(a));
    float lo=min(CABIN_DOOR.z+.44,max(CABIN_DOOR.z-.44,lamp.z+(tip.y-lamp.z)*(2.1-lamp.x)/max(tip.x-lamp.x,.05)));
    if(tip.x<lamp.x+.1)lo=CABIN_DOOR.z+.44;
    float z0=CABIN_DOOR.z-.44,z1=a<.02?z0:open<.6?mix(z0,z0+.88,smoothstep(0.,.6,open)):z0+.88;
    float g=z1-z0<.01?0.:bSlot(p.xz,lamp.xz,vec2(2.1,z1),vec2(2.1,z0),.012);
    float at=lamp.y+(1.95-lamp.y)*(p.x-lamp.x)/(2.1-lamp.x);
    g*=smoothstep(.06,-.06,p.y-at);
    float w=bSlot(p.xz,lamp.xz,vec2(2.1,CABIN_WINDOW.z+.42),vec2(2.1,CABIN_WINDOW.z-.42),.014);
    float k=(2.1-lamp.x)/(p.x-lamp.x),y=lamp.y+(p.y-lamp.y)*k,z=lamp.z+(p.z-lamp.z)*k;
    w*=smoothstep(.88,.92,y)*smoothstep(1.92,1.88,y)*step(.04,abs(z-CABIN_WINDOW.z+.05))*step(.04,abs(y-1.63));
    return max(g,w);
}

// ---- 3. the town -------------------------------------------------------
// Gabled frame house. Gable faces +x. h: half depth, eaves height, half width.
void bHouse(vec3 p,vec3 h,float ridge,int wall,float seed){
    float b=sdBox(p-vec3(0,ridge*.55,0),vec3(h.x+.6,ridge*.7,h.z+.6));
    if(b>2.){put(b,wall,p);return;}
    p.xy=rot(.012*bj(seed,1.))*p.xy;
    float S=(ridge-h.y)/h.z,c=1./sqrt(1.+S*S),sag=.10*(1.-p.x*p.x/(h.x*h.x));
    float under=(p.y-(ridge-sag-S*abs(p.z)))*c;
    put(max(sdBox(p-vec3(0,ridge*.5-1.,0),vec3(h.x,ridge*.5+1.,h.z)),under)*.9,wall,vec3(p.x+p.z,p.y,seed));
    float th=max(.14,bPx*.7),o=max(.35,bPx*.5);
    put(max(max(abs(under-th*.5)-th*.5,abs(p.x)-h.x-o),abs(p.z)-h.z-o)*.9,B_SHAKE,vec3(length(vec2(p.z,ridge-p.y)),p.x,0));
    vec3 a=vec3(abs(p.x)-h.x,p.y,abs(p.z)-h.z);
    float w=max(.42,bPx*.95),hh=max(.62,bPx*1.25);
    float win=min(max(abs(a.z)-.06,max(abs(abs(p.x+.2)-h.x*.5)-w,abs(p.y-h.y*.55)-hh)),
                  max(abs(a.x)-.06,max(abs(p.z-.1)-w,abs(p.y-h.y-.1)-hh)));
    if(bPx<.3)win=min(win,max(abs(a.x)-.07,max(abs(p.z+h.z*.35)-w*1.1,abs(p.y-1.05)-1.05)));   // a door as well, if there is room
    put(win,B_GLOW,vec3(p.xy,3.));
    float side=seed>4.?-1.:1.;
    put(sdBox(p-vec3(-h.x*.55*side,ridge,h.z*.22),vec3(max(.38,bPx*.7),1.1,max(.34,bPx*.6))),B_STONE,vec3(p.x+p.z,p.y,1.));
}
// White clapboard church. Steeple and door at the +x end, nave behind it. 20 m to the cross.
void church(vec3 p){
    float b=sdBox(p-vec3(-5.,9.,0),vec3(8.5,11.,4.6));
    if(b>2.){put(b,B_LIME,p);return;}
    vec3 q=p-vec3(-6.4,0,0);
    const float E=4.8,R=9.2,W=3.7;float S=(R-E)/W,c=1./sqrt(1.+S*S);
    float under=(q.y-(R-S*abs(q.z)-.10*(1.-q.x*q.x/36.)))*c;
    put(max(sdBox(q-vec3(0,3.6,0),vec3(6.,5.6,W)),under)*.9,B_LIME,vec3(q.x+q.z,q.y,9.));
    float th=max(.18,bPx*.6);
    put(max(max(abs(under-th*.5)-th*.5,abs(q.x)-6.3),abs(q.z)-W-.45)*.9,B_SHAKE,vec3(length(vec2(q.z,R-q.y)),q.x,0));
    float n=clamp(floor(q.x/3.+.5),-1.,1.);                     // three tall windows a side
    vec3 w=vec3(q.x-n*3.,q.y-2.9,abs(q.z)-W);
    float ww=max(.42,bPx*.95);
    put(max(max(abs(w.x)-ww,abs(w.z)-.07),max(-w.y-1.4,length(vec2(w.x,max(w.y-1.,0.)))-ww)),B_GLOW,vec3(w.xy,3.));
    // Tower, drawn in twice on the way up. It has settled a finger to the south.
    vec3 t=p-vec3(-.2,0,0);t.xz=rot(.03)*t.xz;t.z+=.012*t.y;t.x-=.006*t.y;
    put(sdBox(t-vec3(0,5.,0),vec3(1.75,6.,1.75)),B_LIME,vec3(t.x+t.z,t.y,0));
    put(sdBox(t-vec3(0,11.15,0),vec3(2.05,.22,2.05)),B_LIME,t);
    put(sdBox(t-vec3(0,12.4,0),vec3(1.35,1.4,1.35)),B_LIME,vec3(t.x+t.z,t.y,0));
    float bw=max(.55,bPx*.55),m=min(abs(t.x),abs(t.z)),a=max(abs(t.x),abs(t.z));
    put(max(max(abs(a-1.35)-.08,m-bw),abs(t.y-12.4)-.95),B_GLOW,vec3(0));
    put(sdBox(t-vec3(0,13.85,0),vec3(1.6,.16,1.6)),B_LIME,t);
    // Eight-sided spire with a slight swell at the foot.
    vec2 e=abs(t.xz);float o=max(max(e.x,e.y),(e.x+e.y)*.7071);
    float y=t.y-14.,rr=mix(1.4,.10,sat(y/6.2))+.22*exp(-y*1.6);
    put(max(max(o-rr,-y),y-6.2)*.85,B_LIME,vec3(o,t.y,0));
    float bt=max(.07,bPx*.45);
    put(sdBox(t-vec3(0,20.9,0),vec3(bt,1.0,bt)),B_IRON,t);
    put(sdBox(t-vec3(0,21.15,.0),vec3(.5,bt,bt)),B_IRON,t);
    put(sdBox(t-vec3(0,21.15,.0),vec3(bt,bt,.5)),B_IRON,t);
    put(max(sdBox(t-vec3(1.72,1.3,0),vec3(.1,1.5,max(.75,bPx*.8))),-1e3),B_GLOW,vec3(t.xy,3.));
}
// Gambrel barn, doors in the +x gable.
void barn(vec3 p){
    float b=sdBox(p-vec3(0,4.2,0),vec3(7.6,5.,5.4));
    if(b>2.){put(b,B_LOG,p);return;}
    float z=abs(p.z),sag=.28*(1.-p.x*p.x/49.);
    float lowS=(p.y-(7.05-sag-1.55*(z-2.7)))*.542,topS=(p.y-(8.7-sag-.61*z))*.853;
    float under=max(lowS,topS);
    put(max(sdBox(p-vec3(0,3.6,0),vec3(6.8,5.6,4.4)),under)*.9,B_LOG,vec3(p.y,p.x+p.z,99.));
    float th=max(.16,bPx*.6);
    put(max(max(abs(under-th*.5)-th*.5,abs(p.x)-7.3),z-4.95)*.9,B_SHAKE,vec3(z,p.x,0));
    float w=max(.1,bPx*.4),f=abs(p.x-6.8)-.12;vec2 d=vec2(z,p.y-1.9);     // white cross on the doors
    float frame=max(max(d.x-1.9,abs(d.y)-1.9),-max(d.x-1.9+2.*w,abs(d.y)-1.9+2.*w));
    float cross2=max(abs(abs(p.z)-abs(d.y))*.707-w,max(d.x-1.9,abs(d.y)-1.9));
    if(bPx<.3)put(max(min(frame,cross2),f),B_LIME,p);
    else put(max(max(d.x-1.5,d.y-1.2),f),B_GLOW,vec3(0));
    put(max(max(z-max(.8,bPx*.8),abs(p.y-6.1)-.75),f),B_GLOW,vec3(0));
}
// Split-rail worm fence along x, from lo to hi.
void railFence(vec3 p,float lo,float hi,float seed){
    float b=sdBox(p-vec3((lo+hi)*.5,.6,0),vec3((hi-lo)*.5+.4,.8,.8));
    if(b>.8){put(b,B_LOG,p);return;}
    float L=max(2.6,bPx*9.),c=floor(p.x/L);
    int n=bPx>.12?2:4;float dy=1.12/float(n),R=bThick(.062);
    for(int j=-1;j<=1;j++){
        float i=clamp(c+float(j),floor(lo/L+.5),floor(hi/L-.5));
        float s=mod(i,2.)<.5?1.:-1.,off=mod(i,2.)*.5*dy;
        float r=clamp(floor((p.y-.16-off)/dy+.5),0.,float(n-1)),y=.16+off+r*dy;
        vec3 q=p-vec3(i*L,y,0);vec2 h=hash2(vec2(i+r*7.,seed));
        put(sdLimb(q,vec3(-.28*h.x,-.03,-.42*s),vec3(L+.32*h.y,.05*(h.x-.5),.42*s),R*1.1,R*.8),B_LOG,vec3(q.x+i*3.+r,q.y,60.));
        // Crossed stakes hold each corner down.
        put(sdLimb(p-vec3(i*L,0,-.42*s),vec3(-.05,-.1,-.42),vec3(.08,1.55+.2*h.x,.26),R,R*.8),B_LOG,p.yzx);
        put(sdLimb(p-vec3(i*L,0,-.42*s),vec3(.05,-.1,.42),vec3(-.05,1.45+.2*h.y,-.26),R,R*.8),B_LOG,p.yzx);
    }
}
const vec3 TOWN_SMOKE[3]=vec3[3](vec3(-15.2,8.1,4.6),vec3(19.7,7.9,-6.4),vec3(-4.6,7.4,-7.8));   // chimney pots
// Church, four houses, a barn and their fences, strung along x and seen from
// -z. About 70 m wide. Drop it on level ground, or offset p.y by the ground.
void town(vec3 p){
    float b=sdBox(p-vec3(0,8.,4.),vec3(40.,15.,20.));
    if(b>6.){put(b,B_LIME,p);return;}
    church(bTurn(p-vec3(8.5,0,3.),-.82));
    bHouse(bTurn(p-vec3(-17.,0,3.),-2.05),vec3(4.4,3.6,3.5),7.2,B_LIME,1.);
    bHouse(bTurn(p-vec3(-6.5,0,-9.),-2.25),vec3(3.8,3.3,3.1),6.5,B_LIME,2.);
    bHouse(bTurn(p-vec3(18.,0,-8.),-1.95),vec3(4.4,3.5,3.4),7.0,B_LIME,3.);
    bHouse(bTurn(p-vec3(30.5,0,9.),-.72),vec3(4.4,3.2,3.2),6.4,B_LIME,5.);
    barn(bTurn(p-vec3(-30.,0,11.),-2.25));
    railFence(bTurn(p-vec3(-36.,0,-14.),.05),0.,24.,1.);
}

// ---- 4. the mill -------------------------------------------------------
// Water wheel in the xy plane, centred, turned by `a`. Two rims with boards
// between them, carried on clasp arms: pairs of beams crossed round the shaft.
void millWheel(vec3 p,float R,float a){
    const float H=.85;                                          // half its width
    float r=length(p.xy);
    if(max(r-R,abs(p.z)-H)>.6){put(max(r-R-.1,abs(p.z)-H-.1),B_LOG,p);return;}
    r+=.014*R*sin(atan(p.y,p.x)*2.-a*2.+.6);                    // out of true
    vec2 e=rot(a)*p.xy;float an=atan(e.y,e.x),z=abs(p.z);
    float rim=length(max(abs(vec2(r-R*.86,z-H+.06))-vec2(max(.19,bPx*1.4),.06),0.))-.02;
    const float N=16.;float k=TAU/N,i=floor(an/k+.5),d=(an/k-i)*k;
    vec2 v=r*vec2(cos(d+.25*(1.-r/R)),sin(d+.25*(1.-r/R)));     // boards rake forward to hold the water
    float pad=max(sdBox(v-vec2(R*.90,0),vec2(R*.12,max(.05,bPx*.5))),z-H+.05);
    e=abs(e);vec2 u=e.x>e.y?e:e.yx;float th=max(.12,bPx*1.05);
    float arm=max(min(max(abs(e.y-R*.17)-th,e.x-R*.84),max(abs(e.x-R*.17)-th,e.y-R*.84)),abs(p.z+H-.10)-.09);
    put(min(min(rim,pad),min(arm,max(r-R*.075,z-H-.25)))*.88,B_LOG,vec3(r,an*2.,60.));
}
const vec3 MILL_HUB=vec3(1.2,2.55,-4.5);
const float MILL_R=2.75;
// Grist mill. Wheel on the -z side, flume in from -x, water falls on the +x
// side of the wheel. `a` turns the wheel (rising a turns it with the water).
void mill(vec3 p,float a){
    float b=sdBox(p-vec3(-.5,4.2,-1.4),vec3(9.,5.6,5.6));
    if(b>2.){put(b,B_LOG,p);return;}
    // Rubble footing, boarded walls, steep shake roof with the ridge along x.
    float base=sdBox(p-vec3(-1.,.2,0),vec3(4.4,1.9,3.1));
    if(base<.4)base-=bRubble(p.x+p.z,p.y,max(.42,bPx*4.));
    put(base*.75,B_STONE,vec3(p.x+p.z,p.y,99.));
    vec3 q=p-vec3(-1.,0,0);q.xy=rot(.012)*q.xy;
    const float E=5.7,R=8.9,W=3.0;float S=(R-E)/W,c=1./sqrt(1.+S*S);
    float under=(q.y-(R-.22*(1.-q.x*q.x/18.)-S*abs(q.z)))*c;
    put(max(sdBox(q-vec3(0,4.9,0),vec3(4.2,3.9,W)),under)*.9,B_LOG,vec3(q.y,q.x+q.z,99.));
    float n1=floor(q.x/.4);
    put(max(max(abs(under-.12)-.12,abs(q.x)-4.75-.08*bj(floor(q.z*2.5),2.)),abs(q.z)-W-.55+.08*bj(n1,3.))*.9,B_SHAKE,vec3(length(vec2(q.z,R-q.y)),q.x,0));
    // A window in each gable and two at the back, hoist beam and a sack of flour.
    vec2 w=vec2(q.z,q.y-6.1);float at=abs(abs(q.x)-4.2);
    if(q.z>1.){w=vec2(abs(q.x)-1.6,q.y-3.9);at=abs(q.z-W);}
    float gl=max(at-.07,sdBox(w,vec2(.50,.66)));
    put(max(gl,.0-min(abs(w.x),abs(w.y+.05))+bPx*.45+.03),B_GLOW,vec3(w,1.));
    put(max(at-.12,abs(sdBox(w,vec2(.56,.72)))-.07),B_LOG,q);
    float sw=6.75+.14*sin(T*1.1);
    bPole(q,vec3(3.6,8.2,0),vec3(7.1,8.25,0),bThick(.14),bThick(.12));
    bPole(q,vec3(4.1,6.9,0),vec3(5.6,8.2,0),bThick(.11),bThick(.10));
    put(sdCap(q,vec3(6.7,8.2,0),vec3(sw,5.9,.05),bThick(.05)),B_CLOTH,q);
    vec3 sk=q-vec3(sw,5.15,.05);
    put(smin(sdEll(sk,vec3(.50,.66,.42)),sdEll(sk-vec3(0,.72,0),vec3(.24,.16,.2)),.12),B_CLOTH,sk);
    // Flume on crooked trestles.
    vec3 f=p-vec3(0,MILL_HUB.y+MILL_R+.42,MILL_HUB.z);f.y+=.03*(f.x+1.);
    float tr=max(sdBox(f-vec3(-4.1,0,0),vec3(5.0,.30,.72)),-sdBox(f-vec3(-4.1,.2,0),vec3(6.,.30,.60)));
    put(tr,B_LOG,vec3(f.xy,60.));
    put(sdBox(f-vec3(-4.05,-.02,0),vec3(5.05,.10,.58)),B_SPILL,vec3(f.x*1.2-T*1.,f.z,0));
    for(int i=0;i<3;i++){
        float x=-2.6-2.7*float(i);
        bPole(p,vec3(x-.1,-1.,-5.35),vec3(x+.05,5.4,-5.0),max(.15,bPx*1.2),max(.13,bPx*1.1));
        vec3 q1;float d1=bPoleD(p,vec3(x+.1,-1.,-3.65),vec3(x-.05,5.4,-4.0),bThick(.13),bThick(.11),q1);put(d1,B_LOG,vec3(q1.xy,99.));
    }
    // Hub, wheel, and the sheet of water that rides its falling side.
    vec3 h=p-MILL_HUB;
    millWheel(h,MILL_R,a);
    put(sdBox(h-vec3(0,0,1.),vec3(.18,.18,1.)),B_LOG,h);
    float r=length(h.xy),th=atan(h.x,h.y);                      // 0 at the top, rising towards +x
    float Rw=MILL_R+.20,sheet;
    if(th>-.12&&th<1.75)sheet=abs(r-Rw-.06*noise(vec2(th*5.-T*6.,h.z*2.)))-bThick(.10);
    else sheet=max(length(h.xy-Rw*vec2(sin(clamp(th,-.12,1.75)),cos(clamp(th,-.12,1.75))))-.10,0.);
    sheet=max(sheet,abs(h.z)-.62-.07*noise(vec2(th*4.-T*4.,2.)));
    put(sheet*.7,B_SPILL,vec3(th*Rw,h.z*1.7+h.x*.4,0));
    vec3 g=h-vec3(Rw-.10,0,0);                                   // then drops clear to the pool
    float fall=max(sdBox(g-vec3(.10+.05*g.y,-1.9,0),vec3(.20+.14*noise(vec2(g.y*1.4+T*5.,g.z*2.)),1.75,.64)),0.);
    put(fall*.7,B_SPILL,vec3(-g.y,g.z*1.7+g.x,0));
}
// White water where the fall lands. Q for paint is ready; y=0 is the pool.
void millFoam(vec3 p){
    vec3 q=p-vec3(MILL_HUB.x+MILL_R+.2,-.1,MILL_HUB.z);
    float d=sdEll(q,vec3(1.5,.55,1.1));
    if(d<.6)d-=.35*noise(q*2.3+vec3(-T*1.6,-T*2.4,0))-.12;
    put(d*.6,B_SPILL,vec3(-q.y*2.+T*3.,q.x*1.3+q.z,0));
}

// ---- 5. the grave ------------------------------------------------------
// A felt hat, brim .36 across, crown up. Weathered, dented, brim gone soft.
void bHat(vec3 p,float s){
    p/=s;
    float r=length(p.xz),a=atan(p.z,p.x);
    float b=length(p)-.36;if(b>.2){put(b*s,B_CLOTH,vec3(0));return;}
    float dip=-.10*cos(a*2.)*r*r/.09*.5-.25*r*r+.02*sin(a*3.+1.);
    float brim=max(abs(p.y-dip)-max(.014,bPx/s*.75),r-.33-.015*sin(a*2.+.7));
    vec3 q=p-vec3(0,.09,0);
    float crown=sdEll(q,vec3(.165,.17,.145));
    crown=smax(crown,-sdEll(q-vec3(0,.19,0),vec3(.13,.10,.06)),.04);      // the crease
    float d=smin(brim,crown,.05);
    put(d*.8*s,B_CLOTH,vec3(p.xz,p.y<.075&&p.y>.02&&r<.19?20.:0.));
}
// Capital letters as knife strokes in a 0..1 by 0..1.4 cell. Only the ones we cut.
float bGlyph(vec2 p,int c){
    float d=9.;
#define S(a,b,c,d2) d=min(d,sdSeg(p,vec2(a,b),vec2(c,d2)))
    if(c==79){S(.5,1.4,.95,.75);S(.95,.75,.45,.0);S(.45,.0,.05,.65);S(.05,.65,.5,1.4);}           // O
    else if(c==82){S(.05,0.,.05,1.4);S(.05,1.4,.85,1.08);S(.85,1.08,.05,.70);S(.05,.70,.9,0.);}     // R
    else if(c==69){S(.05,0.,.05,1.4);S(.05,1.4,.9,1.4);S(.05,.72,.7,.72);S(.05,0.,.9,0.);}          // E
    else if(c==71){S(.9,1.2,.35,1.4);S(.35,1.4,.05,.6);S(.05,.6,.5,0.);S(.5,0.,.92,.35);S(.92,.35,.92,.65);S(.92,.65,.55,.65);} // G
    else if(c==78){S(.05,0.,.05,1.4);S(.05,1.4,.92,0.);S(.92,0.,.92,1.4);}                          // N
    else if(c==83){S(.9,1.25,.35,1.4);S(.35,1.4,.1,1.);S(.1,1.,.9,.45);S(.9,.45,.55,0.);S(.55,0.,.05,.15);} // S
    else if(c==84){S(0.,1.4,1.,1.4);S(.5,1.4,.5,0.);}                                              // T
    else if(c==65){S(0.,0.,.5,1.4);S(.5,1.4,1.,0.);S(.22,.5,.78,.5);}                              // A
    else if(c==76){S(.1,1.4,.1,0.);S(.1,0.,.9,0.);}                                                // L
    else if(c==68){S(.05,0.,.05,1.4);S(.05,1.4,.6,1.25);S(.6,1.25,.92,.7);S(.92,.7,.6,.12);S(.6,.12,.05,0.);} // D
    else if(c==73){S(.5,0.,.5,1.4);}                                                               // I
    else if(c==77){S(.0,0.,.05,1.4);S(.05,1.4,.5,.5);S(.5,.5,.95,1.4);S(.95,1.4,1.,0.);}            // M
    else if(c==74){S(.8,1.4,.8,.3);S(.8,.3,.45,0.);S(.45,0.,.08,.3);}                               // J
    else if(c==66){S(.05,0.,.05,1.4);S(.05,1.4,.8,1.08);S(.8,1.08,.05,.74);S(.05,.74,.9,.35);S(.9,.35,.05,0.);} // B
    else if(c==72){S(.05,0.,.05,1.4);S(.95,0.,.95,1.4);S(.05,.72,.95,.72);}                         // H
    else if(c==49){S(.2,1.1,.5,1.4);S(.5,1.4,.5,0.);}                                              // 1
    else if(c==52){S(.7,0.,.7,1.4);S(.7,1.4,.05,.45);S(.05,.45,1.,.45);}                           // 4
    else if(c==56){S(.5,1.4,.9,1.05);S(.9,1.05,.1,.40);S(.1,.40,.5,0.);S(.5,0.,.9,.40);S(.9,.40,.1,1.05);S(.1,1.05,.5,1.4);} // 8
#undef S
    return d;
}
// One wooden cross on a stony mound. The cross stands at the origin and its
// face looks along +x, down the length of the grave. hung: 0 nothing, 1 the
// hat, 2 a strip of worn cloth. flower: 0 absent, 1 lying at the foot.
int bName[4]=int[4](82,69,83,84);              // four letters on the cross, ASCII capitals. Set your own.
void grave(vec3 p,int hung,float flower,float t){
    float b=sdBox(p-vec3(.75,.55,0),vec3(1.35,.85,.8));
    if(b>.5){put(b,B_LOG,p);return;}
    vec3 m=p-vec3(.85,-.16,0);
    float sod=sdEll(m,vec3(1.25,.44,.60));
    if(sod<.3)sod+=.10*(noise(p*3.1)-.5)+.03*(noise(p*9.)-.5);
    put(sod*.8,B_SOD,p);
    // Field stones round the edge, no two alike, one rolled away.
    for(int i=0;i<11;i++){
        float f=float(i),a=f*.571+.25*bj(f,3.),s=.10+.055*hash(f*5.1);
        vec3 c=vec3(.85+1.22*cos(a),.05,.60*sin(a))+vec3(i==4?.3:0.,0,.05*bj(f,6.));
        vec3 q=p-c;q.xz=rot(f*1.7)*q.xz;
        float d=sdEll(q,vec3(s*1.35,s*.85,s));
        if(d<.15)d+=.05*(noise(q*9.+f*7.)-.5);
        put(d*.85,B_STONE,q+f);
    }
    // The cross. Two boards off a wagon, one nailed crooked over the other.
    vec3 c=p;c.yz=rot(.085)*c.yz;c.xy=rot(-.07)*c.xy;
    float w=max(.072,bPx*.95);
    bBoard((c-vec3(0,.52,0)).yzx,vec3(.72,w*1.08,.030),1.);
    vec3 a=c-vec3(.055,.86,.02);a.yz=rot(-.13)*a.yz;
    put(bBoardD(a.zyx,vec3(.50,max(.114,w*1.1),.026),4.)*.9,B_LOG,vec3(a.zy,60.));
    // Rawhide round the joint, pulled tight.
    if(bPx<.04){
        float r=max(.014,bPx*.55);
        for(int i=-1;i<=1;i+=2){                                 // wound twice above the arm and twice below
            float g=float(i);vec3 y=c-vec3(.0,.86+g*(.098+r*1.6),0);y.yz=rot(-.16*g)*y.yz;
            vec2 e=abs(y.xz)-vec2(.040,w+.004);
            put(length(vec2(length(max(e,0.))+min(max(e.x,e.y),0.),y.y))-r,B_CLOTH,vec3(y.y,y.z,9.));
        }
        put(sdBez(c,vec3(.045,.74,-w),vec3(.07,.62,-w*1.5),vec3(.05,.58,-w*1.2),r,r*.8),B_CLOTH,vec3(c.y,c.z,0));
        // What it says, cut with a pocket knife by someone who could hardly see.
        vec2 q=vec2(a.z,a.y);float cut=9.;
        for(int i=0;i<4;i++){
            float f=float(i),x=(i<2?-.385:.10)+.155*mod(f,2.);
            vec2 g=(q-vec2(x,-.060+.010*bj(f,4.)))/vec2(.122,.086);
            cut=min(cut,bGlyph(g+.07*bj(f,2.)*g.yx*vec2(1.,-1.),bName[i])*.105);
        }
        put(max(cut-max(.008,bPx*.5),abs(a.x-.03)-.006),B_GLOW,vec3(0));
    }
    if(hung==1){
        vec3 h=c-vec3(.02,1.235,.03);h.yz=rot(.30)*h.yz;h.xy=rot(-.12)*h.xy;  // tipped towards us
        bHat(h,1.15);
    }else if(hung==2){
        // A strip of somebody's dress knotted round the post. The wind has been at it.
        vec3 q=c-vec3(.0,.60,.0);
        put(length(max(abs(q)-vec3(.045,.045,w+.02),0.))-.022,B_CLOTH,vec3(q.y,q.z,0));
        q.z-=w;float u=q.z,L=.66;
        float v=q.y+.02+.30*u*u+.07*sin(u*8.-t*5.)*sat(u*4.),x=q.x-.03-.12*u*sin(u*8.-t*6.3);
        float d=max(max(abs(x)-.012,abs(v)-.050-.07*u),max(-u,u-L+.14*noise(v*34.)));
        put(d*.55,B_CLOTH,vec3(u,v,0));
    }
    if(flower>0.){
        // Laid against the cross, head towards us.
        vec3 f=p-vec3(.62,.27,-.16);f=bTurn(f,PI/2.);
        f.xy=rot(1.22)*f.xy;f.yz=rot(.12)*f.yz;
        bFlower(f,max(.46,bPx*7.)*flower,.1,t*.6);
    }
}

// ---- 6. the raft -------------------------------------------------------
const vec3 RAFT_PIVOT=vec3(-2.25,.98,0);       // crutch the sweep rides in
// Where the steersman's hands belong. sweep -1..1 swings the blade to -z..+z, dip 0..1 lifts it out.
vec3 raftGrip(float sweep,float dip){
    float a=sweep*.55,e=.20-.30*dip;
    return RAFT_PIVOT+1.75*vec3(cos(a)*cos(e),sin(e),-sin(a)*cos(e));
}
// Log raft, bow at +x, 5.4 m long, deck about .2 above the waterline y=0.
void raft(vec3 p,float sweep,float dip,float t){
    float b=sdBox(p-vec3(-.7,1.2,0),vec3(4.6,1.7,2.3));
    if(b>.8){put(b,B_LOG,p);return;}
    // Trunks as they fell: butts and tips alternate, nothing cut to length.
    float W=1.62,n=floor(2.*W/max(.40,bPx*3.6)),g=2.*W/n,c=floor((p.z+W)/g);
    for(int j=-1;j<=1;j++){
        float i=clamp(c+float(j),0.,n-1.),z=p.z+W-(i+.5)*g,R=g*(.41+.04*bj(i,2.));
        float x0=-2.55+.34*bj(i,3.),x1=2.62+.42*bj(i,5.)+.25*(1.-abs(i/(n-1.)*2.-1.));
        float y=p.y-.03*bj(i,7.)-.02*sin(p.x*1.7+i*2.);
        vec2 w=vec2(length(vec2(z,y))-R*(1.+.03*p.x*bj(i,9.)),max(p.x-x1,x0-p.x));
        put((min(max(w.x,w.y),0.)+length(max(w,0.)))*.95,B_LOG,vec3(p.x+i*4.1,z,y));
    }
    float top=g*.5;
    for(int s=-1;s<=1;s+=2){
        float x=1.72*float(s)+.05;
        bPole(p,vec3(x-.07,top+.07,-W-.16),vec3(x+.08,top+.10,W+.2),bThick(.095),bThick(.08));
        if(bPx>.12)put(sdBox(p-vec3(x,top-.02,0),vec3(.10+bPx*.9,.06,W+.05)),B_GLOW,vec3(0));   // sprite: ink under the pole
        // Lashings: a fat hitch over every other log.
        float i=clamp(floor((p.z+W)/(g*2.)),0.,floor(n*.5)-1.);
        vec3 q=p-vec3(x,top+.08,-W+(i*2.+1.)*g);
        if(bPx<.12)put(sdEll(q,vec3(max(.17,bPx),.13,max(.10,bPx*.7))),B_CLOTH,q);
    }
    // The load. Trunks, sacks and a barrel under a wagon cover roped down hard.
    vec3 q=p-vec3(.35,top,.05);
    bool toy=bPx>.12;                                            // sprite size: fewer, fatter shapes, load well forward
    if(toy){
        q.x-=.42;q/=.80;
        put(max(sdEll(q-vec3(-.05,0,0),vec3(1.12+bPx,.5,.84+bPx)),abs(q.y)-.06)*.8,B_GLOW,vec3(0));   // ink round it
    }
    float d=sdBox(q-vec3(.25,.36,-.1),vec3(.62,.30,.62))-.10;
    d=smin(d,sdEll(q-vec3(-.55,.38,.15),vec3(.55,.52,.72)),.25);
    d=smin(d,sdEll(q-vec3(.35,.80,-.25),vec3(.48,.36,.42)),.22);
    if(d<.5){
        d+=.035*sin(q.x*7.+2.*sin(q.z*3.))*smoothstep(.7,.0,q.y)+.05*(noise(q*2.6)-.5);
        float r1=abs(q.x-.42-.10*q.y),r2=abs(q.x+.50+.08*q.y),r3=abs(q.z+.1-.12*q.x);
        float rp=min(min(r1,r2),r3+.02);
        float bite=max(.045,bPx*.75);
        if(toy)rp=r1;
        d+=.07*smoothstep(bite*2.4,0.,rp);
        put(max(d,-q.y-.02)*(toy?.6:.75),B_CLOTH,vec3(q.y,q.x+q.z,0));
        put(max(max(rp-bite*.55,d-.035),-q.y)*(toy?.6:.75),B_CLOTH,vec3(q.y,q.x,9.));
    }else put(d*(toy?.64:.8),B_CLOTH,q);
    // A post with a lantern, stepped forward. It gives the eye something to hold when she pitches.
    vec3 mt=vec3(1.52,2.35,.62);
    bPole(p,vec3(1.45,0.,.55),mt,max(.075,bPx),max(.055,bPx*.8));
    put(sdCap(p,mt-vec3(0,.12,0),mt+vec3(.36,-.05,0),bThick(.03)),B_LOG,p);
    vec3 l=p-mt-vec3(.36,-.34-.0,.04*sin(t*2.1));
    put(sdCyl(l,max(.10,bPx*.8),max(.14,bPx)),B_GLOW,vec3(l.xy,1.));
    put(sdCyl(l-vec3(0,.18,0),max(.13,bPx),.04),B_IRON,l);
    // Crutch and sweep.
    bPole(p,vec3(-2.25,0,-.34),vec3(-2.25,1.12,.10),bThick(.07),bThick(.06));
    bPole(p,vec3(-2.25,0,.34),vec3(-2.25,1.12,-.10),bThick(.07),bThick(.06));
    vec3 h=raftGrip(sweep,dip),o=normalize(RAFT_PIVOT-h),e=RAFT_PIVOT+o*2.15;
    put(sdLimb(p,h,e,bThick(.050),bThick(.070)),B_LOG,vec3(dot(p-h,o),p.y,60.));
    if(toy)put(max(sdCap(vec3(p.x,0,p.z),vec3(h.x,0,h.z),vec3(e.x,0,e.z),.05+bPx),max(abs(p.y-top)-.05,-2.6-p.x)),B_GLOW,vec3(0));   // and under the sweep
    vec3 k=p-e;vec3 sd=normalize(cross(o,vec3(0,1,0))),up=cross(sd,o);
    vec3 bl=vec3(dot(k,o)-.45,dot(k,up),dot(k,sd));
    put(sdBox(bl,vec3(.62,.21+.05*bl.x,.03))-.02,B_LOG,vec3(bl.xy,60.));
}

// ---- 7. camp gear ------------------------------------------------------
// Iron kettle hung from three lashed poles, 1.75 m tall. Fire goes at the
// origin. swing rocks the pot on its chain.
const vec3 KETTLE=vec3(0,.80,0);
void campKettle(vec3 p,float swing){
    float b=sdBox(p-vec3(0,.95,0),vec3(1.05,1.05,1.05));
    if(b>.4){put(b,B_IRON,p);return;}
    vec3 k=vec3(.03,1.62,0);
    bPole(p,vec3(-.86,-.05,-.28),k+vec3(.15,.26,.05),max(.045,bPx*1.35),max(.034,bPx*1.15));
    bPole(p,vec3(.80,-.05,-.36),k+vec3(-.15,.32,.05),max(.045,bPx*1.35),max(.034,bPx*1.15));
    bPole(p,vec3(.10,-.05,.90),k+vec3(-.02,.20,-.12),max(.045,bPx*1.35),max(.034,bPx*1.15));
    put(sdEll(p-k,vec3(.075,.06,.075)),B_CLOTH,p);
    vec3 q=p-k;q.xy=rot(swing)*q.xy;
    put(sdCap(q,vec3(0),vec3(0,-.42,0),bThick(.014))-.006*sin(q.y*90.),B_IRON,q);
    q.y+=k.y-KETTLE.y;q/=1.3;                                   // pot space
    float r=length(q.xz);
    float pot=smax(sdEll(q,vec3(.27,.235,.27)),q.y-.13,.03);
    pot=smin(pot,max(abs(r-.225)-.030,abs(q.y-.135)-.022),.03);
    pot=min(pot,sdEll(q-vec3(0,.150,0),vec3(.21,.060,.21)));
    pot=min(pot,sdSphere(q-vec3(0,.225,0),.035));
    float bail=length(vec2(length(q.xy-vec2(0,.12))-.25,q.z))-bThick(.016);
    pot=min(pot,max(bail,.12-q.y));
    for(int i=0;i<3;i++){float a=float(i)*2.09+.4;pot=min(pot,sdCap(q,vec3(.15*cos(a),-.16,.15*sin(a)),vec3(.19*cos(a),-.28,.19*sin(a)),.03));}
    put(pot*1.3,B_IRON,q);
}
// Enamel coffee pot, .3 m, spout towards +x.
void coffeePot(vec3 p){
    float b=length(p-vec3(0,.17,0))-.30;if(b>.2){put(b,B_IRON,p);return;}
    float r=length(p.xz),y=p.y;
    float d=max((r-mix(.130,.080,sat(y/.26)))*.95,abs(y-.13)-.13)-.006;
    d=smin(d,sdLimb(p,vec3(.09,.09,0),vec3(.235,.235,0),.045,.018),.03);
    d=min(d,length(vec2(length((p.xy-vec2(-.115,.15))*vec2(1.,.75))-.075,p.z))-.013);
    d=min(d,sdEll(p-vec3(0,.265,0),vec3(.085,.04,.085)));
    d=min(d,sdSphere(p-vec3(0,.315,0),.02));
    put(d*.9,B_IRON,p);
}
// Blanket roll along z, .95 long, two straps, its loose end coming undone.
void bedroll(vec3 p){
    float b=sdBox(p-vec3(0,.18,0),vec3(.30,.22,.56));if(b>.2){put(b,B_CLOTH,p);return;}
    vec3 q=p-vec3(0,.165,0);q.x+=.02*sin(q.z*5.);
    float strap=min(abs(q.z-.26),abs(q.z+.24)),r=length(q.xy*vec2(1.,1.06));
    float a=atan(q.y,q.x);
    float R=.175-.022*smoothstep(.07,.0,strap)+.010*sin(q.z*17.+3.*a);
    put(max(r-R,abs(q.z)-.47)*.7,B_CLOTH,vec3(q.z,a*.17,0));
    float w=max(.085,bPx*4.2),turn=abs(fract(r/w-a/TAU)-.5)*w;                 // the coil, inked on both ends
    put(max(max(turn-max(.010,bPx*.45),r-R+.012),abs(abs(q.z)-.47)-.006),B_GLOW,vec3(0));
    put(sdBox(q-vec3(.15,-.145,0),vec3(.16,.012,.46))-.012,B_CLOTH,vec3(q.z,q.x,0));
    put(max(abs(r-R-.004)-.010,strap-max(.022,bPx*.7)),B_CLOTH,vec3(q.xy,20.));
}
// Water barrel, .88 tall, bulged staves and three hoops.
void barrel(vec3 p){
    float b=sdBox(p-vec3(0,.44,0),vec3(.36,.46,.36));if(b>.2){put(b,B_LOG,p);return;}
    float y=p.y-.44,r=length(p.xz),a=atan(p.z,p.x);
    float R=.335-.36*y*y;
    float d=max(r-R,abs(y)-.44);d=max(d,-max(r-R+.035,.40-y));
    float n=bPx>.02?9.:14.,s=abs(fract(a/TAU*n)-.5)*TAU/n*R;
    put(max(d,-max(TAU/n*R*.5-s-max(.006,bPx*.35),.012-(r-R+.012)))*.8,B_LOG,vec3(y+floor(a/TAU*n)*2.3,s,0));
    float h=min(min(abs(y-.30),abs(y+.30)),abs(y+.04));
    put(max(abs(r-R-.004)-.009,h-max(.022,bPx*.75)),B_IRON,vec3(p.xy,99.));
}
// Slatted crate, s half its size. One slat is missing.
void crate(vec3 p,vec3 s,float seed){
    vec3 q=p-vec3(0,s.y,0);float b=sdBox(q,s+.05);if(b>.2){put(b,B_LOG,q);return;}
    q.xz=rot(.03*bj(seed,1.))*q.xz;
    put(sdBox(q,s-.035),B_GLOW,vec3(0));
    float n=max(2.,floor(2.*s.y/max(.15,bPx*4.5))),g=2.*s.y/n,i=clamp(floor((q.y+s.y)/g),0.,n-1.);
    float y=q.y+s.y-(i+.5)*g;
    put(max(abs(sdBox(q.xz,s.xz-.012))-.014,abs(y)-g*.5+max(.012,bPx*.45)+.012*bj(i,seed)),B_LOG,vec3(q.x+q.z+i,y,0));
    vec3 a=abs(q)-s;
    put(length(max(abs(a.xz)-vec2(.035),0.))-.006>0.?max(length(max(abs(a.xz)-vec2(.03),0.))-.008,a.y):max(max(abs(a.x),abs(a.z))-.035,a.y),B_LOG,q.yxz);
}

// ---- 8. the signpost ---------------------------------------------------
// Three hacked boards on a leaning post, 2.7 m. Boards point along +-x and
// their faces look to -z. The big one says OREGON and points -x, west.
void signpost(vec3 p){
    float b=sdBox(p-vec3(-.1,1.4,0),vec3(1.45,1.5,.4));if(b>.5){put(b,B_LOG,p);return;}
    vec3 q=p;q.xy=rot(.055)*q.xy;
    float r=length(vec2(q.x-.02*sin(q.y*3.),q.z))-mix(.085,.062,q.y/2.7)-.012*noise(vec3(q.xz*9.,q.y*2.));
    put(max(max(r,q.y-2.62-.35*q.x),-q.y-.3)*.9,B_LOG,q.yxz);
    for(int i=0;i<16;i++){                                       // a cairn holds it up
        if(i>6)break;float f=float(i),a=f*.95;vec3 c=q-vec3(.24*cos(a),.04,.22*sin(a));
        put((sdEll(c,vec3(.15,.11,.13)+.04*hash(f))+.03*noise(c*9.+f))*.85,B_STONE,c+f);
    }
    for(int i=0;i<3;i++){
        float f=float(i),dir=i==1?1.:-1.;
        vec3 c=q-vec3(i==0?-.16:i==1?.18:-.06,i==0?2.22:i==1?1.72:1.36,-.10);
        c.xy=rot(i==0?.05:i==1?-.10:.16)*c.xy;c.x*=dir;
        vec2 h=i==0?vec2(1.20,.225):i==1?vec2(.66,.15):vec2(.48,.115);
        float point=(c.x+abs(c.y)*.9-h.x)*.74;                    // sawn to an arrow at one end
        float notch=-(c.x+h.x)+.05*sin(c.y*31.+f*2.);
        float d=max(max(abs(c.y+.02*sin(c.x*4.+f))-h.y,abs(c.z)-.024),max(point,notch));
        float split=max(abs(c.y-.35*h.y-.1*c.x)-.012,c.x+h.x*.45); // the grain has opened
        if(i==1)d=max(d,-split);
        put(d*.85,B_LOG,vec3(c.x+f*3.,c.y,60.));
        if(i==0){
            const int W[6]=int[6](79,82,69,71,79,78);
            float s=1e3;vec2 g=vec2(c.x*dir+.84,c.y+.135);
            int j=int(clamp(floor(g.x/.325),0.,5.));
            s=bGlyph((g-vec2(float(j)*.325+.03,.012*bj(float(j),1.)))/vec2(.262,.200),W[j])*.225;
            put(max(s-max(.022,bPx*.48),abs(c.z+.024)-.008),B_GLOW,vec3(0));
        }
    }
}

// ---- 9. the broken wheel -----------------------------------------------
// Spoked wheel in the xy plane, hub at the origin, radius .74. A bite of rim
// is gone at the top right, three spokes are snapped and one hangs.
void brokenWheel(vec3 p){
    float r=length(p.xy);
    if(max(r-.80,abs(p.z)-.25)>.35){put(max(r-.80,abs(p.z)-.25),B_LOG,p);return;}
    p.z+=.05*sin(atan(p.y,p.x)*2.+.4)*r;                         // sprung out of flat
    float a=atan(p.y,p.x),th=bThick(.036);
    float gap=abs(mod(a-.62+PI,TAU)-PI)-.46+.05*sin(r*90.);      // the missing piece
    float rim=length(max(abs(vec2(r-.69,p.z))-vec2(max(.036,bPx*.7),.030),0.))-.012;
    put(max(rim,-gap*.69)*.9,B_LOG,vec3(a*.7,r,60.));
    float tyre=length(max(abs(vec2(r-.745,p.z))-vec2(.008,.040),0.))-.008;
    put(max(tyre,-(gap+.22)*.72)*.9,B_IRON,p);                   // the iron outlasts the wood
    const float n=10.;float k=TAU/n,i=floor(a/k),d=(a/k-i-.5)*k;
    vec2 v=r*vec2(cos(d),sin(d));
    float L=i==0.?.30:i==1.?.40:i==-1.?.52:.68;                  // stumps where the bite is
    float sp=max(length(vec2(v.y,p.z))-th*(1.-.25*v.x),v.x-L+(L<.6?.12*noise(v.y*120.+i*3.):0.));
    put(sp*.9,B_LOG,vec3(v.x+i*2.,v.y,60.));
    // One spoke has let go of the hub and swings from the rim.
    put(sdLimb(p,vec3(.30,.60,.0),vec3(.40,.16,-.06),th*.9,th*.5),B_LOG,p.yxz);
    put(max(r-.125+.03*abs(p.z)*4.,abs(p.z)-.17)*.9,B_LOG,p.zxy);
    put(max(abs(r-.128)-.012,abs(abs(p.z)-.10)-.02),B_IRON,p);
    put(max(r-.05,abs(p.z)-.176),B_GLOW,vec3(0));
}
// A spoke on its own, .74 long along x, tenon at -x, torn to splinters at +x.
void looseSpoke(vec3 p){
    float b=sdBox(p,vec3(.45,.09,.09));if(b>.2){put(b,B_LOG,p);return;}
    float r=length(p.yz),R=mix(.024,.036,smoothstep(-.4,.1,p.x))-.012*smoothstep(-.28,-.36,p.x);
    R=bThick(R);
    float tear=p.x-.37+.22*noise(vec2(p.y*70.,3.))+.10*noise(vec2(p.z*80.,p.y*60.));
    put(max(max(r-R,tear),-p.x-.40)*.7,B_LOG,p);
}

// ---- 10. inside the wagon ----------------------------------------------
// Same frame as wagon(): stands on y=0, tail at -x, floor at y=1.0. Put the
// camera at about (.9,1.75,0) looking to -x. The tail is a hole, so march()
// passes through it to whatever is outside.
const vec3 BONNET_HOLE=vec3(-1.98,1.86,.02);   // middle of the oval
const vec2 BONNET_OVAL=vec2(.56,.70);          // its half width and half height
void bonnetInside(vec3 p,float sway,float wind,float t){
    if(p.x<-2.6){put(length(vec2(p.x+2.6,0.))+.05,B_CLOTH,p);return;}
    vec3 b=p-vec3(0,1.0,0);b.yz=rot(sway)*b.yz;
    // Cover, seen from within.
    vec3 c=b-vec3(0,.42,0);
    vec2 a=vec2(abs(c.z)/.78,max(c.y,0.)/1.50);
    float e=pow(pow(a.x,2.6)+pow(a.y,2.3),.41);
    float sag=.045*(.5-.5*cos(TAU*(c.x+1.7)/.85));
    float skin=(1.-e)*.70-sag-wind*.02*sin(c.x*5.-t*5.+c.y*4.);
    put(skin*.75,B_CLOTH,vec3(c.x,atan(c.y,c.z)*1.1,8.5));
    // Bows overhead.
    float i=clamp(floor((c.x+1.6)/.8+.5),0.,4.),x=c.x+1.6-.8*i;
    put((length(vec2(skin-.035,x))-max(.036,bPx*.9))*.75,B_LOG,vec3(atan(c.y,c.z),x,0));
    // Tail curtain, drawn up on a cord. Deep pleats run into the hole.
    vec3 h=p-BONNET_HOLE;h.yz=rot(sway)*h.yz;
    float an=atan(h.y/BONNET_OVAL.y,h.z/BONNET_OVAL.x),r=length(h.zy/BONNET_OVAL);
    float pl=an*11.+1.4*sin(an*2.+.7)+.5*sin(an*3.);
    float near=smoothstep(2.1,1.,r);
    float fold=sin(pl)*near;
    float edge=1.+.075*sin(pl+.6)+.05*sin(an*3.+1.)+.015*sin(t*2.3+an*2.)*wind;
    float X=.16*fold*(.35+.65*near)-.24*near;                    // the cord pulls it outwards
    float sheet=max(abs(h.x-X)-.018,(edge-r)*.45);
    put(sheet*.5,B_CLOTH,vec3(r*.6,pl,7.));
    // What they brought. Sacks and a trunk in the dark, a pan swinging from a bow.
    put(p.y-1.0,B_LOG,vec3(p.x,p.z,0));
    vec3 s=p-vec3(-1.25,1.0,-.55);
    float d=sdEll(s-vec3(0,.24,0),vec3(.34,.30,.24));
    d=smin(d,sdEll(s-vec3(.05,.56,.02),vec3(.11,.12,.10)),.07);d=smin(d,sdEll(s-vec3(.05,.68,.02),vec3(.16,.05,.13)),.04);
    put(d*.9,B_CLOTH,vec3(s.xy,0));
    s=p-vec3(-1.05,1.0,.58);
    put((sdBox(s-vec3(0,.20,0),vec3(.42,.20,.24))-.02),B_LOG,s);
    put(max(length(vec2(s.y-.40,s.z))-.25,abs(s.x)-.43),B_LOG,s);
    s=p-vec3(-.35,1.0,-.62);d=sdEll(s-vec3(0,.28,0),vec3(.40,.34,.28));put(d,B_CLOTH,vec3(s.xy,0));
    s=p-vec3(-.80,2.72,.34);s.yz=rot(.16*sin(t*2.6)+sway)*s.yz;
    put(sdCap(s,vec3(0),vec3(0,-.26,0),bThick(.012)),B_IRON,s);
    s.y+=.40;put(max(abs(length(s.xy*vec2(1.,1.))-.0)-.15,abs(s.z)-.03)-.01,B_IRON,s);
}

// ---- paint -------------------------------------------------------------
// Carved lines: long tapering cuts that swell, wander and vanish. p.x runs
// along the cut, `gap`, `len` and `wide` in OLED pixels, `often` 0..1. 1 inside a cut.
float bCuts(vec2 p,float px,float gap,float len,float wide,float often){
    float u=bPx>0.?bPx:px;u=exp2(floor(log2(u)*2.+.5)*.5);
    float g=u*gap,i=floor(p.y/g);
    float y=(fract(p.y/g)-.5-.5*(hash(i*3.7+1.)-.5))*g+u*1.2*(noise(p.x/(u*len*.6)+i*9.)-.5);
    float w=u*wide*(2.4*noise(p.x/(u*len)+i*17.3+.7)-mix(1.6,.3,often));
    return abs(y)<w*.5?1.:0.;                                    // not step(): the driver folds it to nothing here
}
// Turns light into ink. n normal, rd view, l towards the light, sh shadow 0..1,
// px footprint, amb lifts everything. See the header for lights that work.
float paintBuild(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    float k=sat(dot(n,l)),v=amb+1.45*k*sh,b;                     // the cut falls at about 70 degrees from the light
    if(M==B_GLOW){
        if(Q.z<.5)return 0.;
        if(Q.z>2.5)return k*sh>.3?0.:bLamp;                      // house window: ink in the light, lamp in the dark
        if(Q.z>1.5){                                             // glass: black walls, light through the middle, stem and waterline
            float f=sat(-dot(n,normalize(vec3(rd.x,0,rd.z)))),e=max(px*1.3,.010);
            float stem=abs(Q.x+.012+.2*(Q.y-.1));
            return bLamp*step(.62,f)*step(e*.6,stem)*step(e*.5,abs(Q.y-.125));
        }
        return bLamp;
    }
    if(M==B_PETAL){
        if(Q.z<0.)return v*.8;
        if(Q.z>1.5)return 0.;
        return amb+1.8*sat(dot(n,l)*.6+.4)*sh;                   // petals are thin, they fill with light
    }
    if(M==B_CLOTH){
        if(Q.z>15.)return 0.;                                    // hat band
        if(Q.z>8.)return amb+.75*sat(k*1.6-.7)*sh;               // dark cloth: flag, curtain
        if(Q.z>6.){                                              // tail curtain: day glows down the pleats and dies away
            float u=Q.x/.6-1.;
            return sin(Q.y+.5+.35*u)>-.25+1.25*pow(sat(u*1.05),.75)+.35*(hash(floor((Q.y-1.07)/TAU+.5))-.5)?1.:0.;
        }
        return v+sat(-dot(n,l))*.35*sh;
    }
    if(M==B_STONE){
        if(Q.z>90.)return v*.30;                                 // wet footings stay black
        return bPx>.07&&Q.z>.5?v*1.4*(1.-bCuts(Q.xy,px,4.5,4.,1.5,.8)):v*1.8;   // pale stone, joints inked when small
    }
    if(M==B_SHAKE){
        if(bPx>.2)return v;
        float c=bCuts(vec2(Q.y,Q.x),px,7.,13.,1.7,.65);              // the butts of the shakes, course by course
        return v*(1.-c);
    }
    if(M==B_LIME)return amb+1.6*k*sh;
    if(M==B_IRON&&Q.z>90.)return .7*pow(sat(dot(reflect(rd,n),l)),6.)*sh;   // hoops: black, one hot glint
    if(M==B_IRON)return amb*.4+1.2*k*sh+.9*pow(sat(dot(reflect(rd,n),l)),4.)*sh;
    if(M==B_SPILL){                                              // falling water, Q.x down the fall
        return 1.-bCuts(vec2(Q.x-T*3.6,Q.y),px,6.,8.,2.6,.45);
    }
    if(M==B_SOD)return amb+1.05*k*sh-.12+.35*(noise(Q.xz*5.)-.5);
    if(bPx>.2)return Q.z>90.?v*.6:v;
    // Lit wood takes black cuts along the grain. In shadow, amb .25 to .5 scratches white ones.
    // Slim timbers are put with Q.z=60 and stay clean.
    float c=Q.z>50.&&Q.z<90.?0.:bCuts(vec2(Q.x,Q.y+Q.z),px,7.,18.,1.5,.45);
    v=1.45*k*sh*(Q.z>90.?.0:1.);                                 // tarred boards stay black
    return v>.5?v*(1.-c):v+2.2*amb*c;
}
