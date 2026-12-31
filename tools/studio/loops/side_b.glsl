//@ loop side-09-roll frames=512 size=128,48 arg=9 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-09-rest frames=128 size=128,48 arg=109 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-10-roll frames=512 size=128,48 arg=10 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-10-rest frames=128 size=128,48 arg=110 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-11-roll frames=512 size=128,48 arg=11 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-11-rest frames=128 size=128,48 arg=111 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-12-roll frames=512 size=128,48 arg=12 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-12-rest frames=128 size=128,48 arg=112 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-13-roll frames=512 size=128,48 arg=13 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-13-rest frames=128 size=128,48 arg=113 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-14-roll frames=512 size=128,48 arg=14 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-14-rest frames=128 size=128,48 arg=114 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-15-roll frames=512 size=128,48 arg=15 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-15-rest frames=128 size=128,48 arg=115 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-16-roll frames=512 size=128,48 arg=16 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-16-rest frames=128 size=128,48 arg=116 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-17-roll frames=512 size=128,48 arg=17 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-17-rest frames=128 size=128,48 arg=117 fps=31.25 sharp=.8 hold=.05 key=-.4,1
//@ loop side-desert frames=512 size=128,48 arg=211 fps=31.25 sharp=.8 hold=.05 key=-.4,1
// SIDE B. The road from the side, landmarks 9 to 17. ARG is the landmark, plus
// 100 when the wagon has stopped there.
//
// The outfit stands still at the right of the picture and the country slides
// past. P is in OLED pixels: x from the left edge, y up from the wheels (row
// 40). Everything repeats after one loop: the road is LAP metres long, each
// painted depth scrolls by a whole number of its own periods. Nothing counts
// frames: all motion hangs on U. A roll is 512 pictures, so a layer that travels
// 64, 128, 256 or 512 px steps exactly every 8th, 4th, 2nd or single one, and a
// landmark (176 px) about every third.
#ifdef ONLY                // define it to compile one landmark while working
#define ON(n) (ONLY==n)
#else
#define ON(n) 1
#endif
#include "core.glsl"
float TT;            // every prop gets a clock of its own that comes round again
#define T TT
#include "march.glsl"
#include "sky.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "build.glsl"
#include "land.glsl"
#include "fire.glsl"
#include "nature.glsl"
const float PXM=9.,DIST=16.;      // pixels in a metre at the wagon, metres to the lens
const float LAP=19.84;            // metres of road in one loop
const float CX=64.,WX=90.;        // the lens axis and the wagon, in pixels
bool ROLL;int SITE;float X,SECS,HIGH;vec2 P;
int SET=0;                        // which set the marcher sees. 0 the outfit, else a landmark

// ---- things that come round again ---------------------------------------
float pn(vec2 p,float n){
    vec2 i=floor(p),f=p-i;f=f*f*(3.-2.*f);float a=mod(i.x,n),b=mod(i.x+1.,n);
    return mix(mix(hash(vec2(a,i.y)),hash(vec2(b,i.y)),f.x),mix(hash(vec2(a,i.y+1.)),hash(vec2(b,i.y+1.)),f.x),f.y);
}
float pn(float x,float n,float seed){return pn(vec2(x,seed+.5),n);}
float pn3(vec3 p,float n,float m){
    float i=floor(p.z),f=p.z-i;f=f*f*(3.-2.*f);
    return mix(pn(vec2(p.x,p.y+37.*mod(i,m)),n),pn(vec2(p.x,p.y+37.*mod(i+1.,m)),n),f);
}
float go(float px){return ROLL?px*U:0.;}                       // scroll of a layer, px to the loop
float tick(float px){return ROLL?floor(px*U+.5):0.;}             // the same in whole pixels: small hard shapes keep their shape
float wrapx(float x,float per){return mod(x+per*.5,per)-per*.5;} // nearest repeat of something at 0
float beat(float n){return sin(TAU*n*U);}
bool in_(vec2 p,vec2 c,vec2 h){p=abs(p-c)-h;return max(p.x,p.y)<0.;}

float t_(){return U*SECS;}
float flagT(){return ROLL?14.58+17.0625*U:33.61+4.0435*U;}   // the one stretch of flagpole()'s clock that ends as it began
// ---- the wagon, drawn ------------------------------------------------------------
// At forty pixels a model of a prairie schooner prints as a box with pillows on it, so
// the wagon is drawn straight on the picture: one long swayed line over the top, highest
// at the ends, and both ends leaning out over a boat of a bed. The same words stand in
// side_a and side_b. q is in pixels from the road under its middle, x towards the tail.
float SWAY=0.,GALE=0.,CLEAR=1.35;                   // rock in px at the ridge, wind in the cloth, black cut round it
const float HUB2=-11.4,HUB1=11.0,WR2=5.3,WR1=7.1;   // where the axles are, and how big the wheels
int PART;                                           // what the last call drew: 0 nothing, 1 cloth, 2 box, 3 wheel, 4 the dark cut round it
float rise(float x){return x*x*(x<0.?.0118:.0100);} // how the ridge sweeps up to the ends
float keel(float x){return x*x*.0062;}              // and the bed with it
float bowAt(float s,float v){                       // bow s of the hood at height v, -1 the front hoop, 1 the last
    v=sat(v);return s*(s<0.?mix(14.0,20.4,v):mix(14.6,19.0,v))+s*1.3*v*(1.-v)*4.;
}
float cloth(vec2 q,out float v){                    // distance to the hood, less than 0 inside
    float t=fract((q.x+.6)/8.+.5),hem=13.6+keel(q.x)+1.1*(1.-pow(abs(2.*t-1.),2.));
    float top=26.05+rise(q.x)+GALE*.55*sin(q.x*.30+TAU*U*(GALE>0.?8.:1.));
    v=(q.y-hem)/(top-hem);q.x-=SWAY*sat(v);
    float a=(q.y-top)*.93,b=hem-q.y,c=(bowAt(-1.,v)-q.x)*.94,d=(q.x-bowAt(1.,v))*.95;
    return smax(max(a,b),max(c,d),2.);
}
float bows(vec2 q,float v){                         // the hoops under the cloth, and the shade that lies along each: broad at the tie, fine at the ridge
    float g=0.;q.x-=SWAY*sat(v);
    for(int i=0;i<3;i++){float s=-.50+.50*float(i),x=q.x-bowAt(s,v);g=max(g,step(-.5,x)*step(x,mix(1.9,.45,sat(v*1.25)))*step(v,.93));}
    float m=q.x-bowAt(-1.,v);                       // the mouth of it, in shade behind the front hoop
    return max(g,step(1.4,m)*step(m,1.4+3.0*sqrt(max(0.,1.-pow(2.2*v-1.18,2.)))));
}
float tyre(vec2 q,float r,float n,float turn){      // turn in radians, a ring, n spokes and the hub
    float l=length(q);if(l>r)return 0.;
    float k=TAU/n,b=(fract((atan(q.y,q.x)+turn)/k)-.5)*k;
    return max(step(r-1.25,l),max(step(l,1.5),step(abs(l*sin(b)),.52)));
}
// Lays it over the picture. lit 0 is ink on a white ground, 1 a white wagon in the dark.
void schooner(vec2 q,float a1,float a2,float lit){
    PART=0;if(abs(q.x)>27.||q.y<-.5||q.y>36.)return;
    float v,d=cloth(q,v);vec2 b=q-vec2(0,keel(q.x)),h1=q-vec2(HUB1,WR1),h2=q-vec2(HUB2,WR2);
    float box=max(abs(b.x-.6)-16.0-.30*(b.y-8.),max(8.6-b.y,b.y-14.0));
    if(d<CLEAR){INK=0.;PART=4;}
    if(box<0.&&d>(lit>.5?CLEAR:0.)){INK=lit;PART=2;}
    if(d<0.){INK=1.-bows(q,v);PART=1;}
    float gap=min(length(h1)-WR1,length(h2)-WR2);      // each wheel is whole: it takes its own piece of ground along, in front of the box
    if(gap<(lit>.5?1.1:0.)&&(gap<0.||PART==2)){INK=1.-lit;PART=3;}
    if(max(tyre(h1,WR1,6.,a1),tyre(h2,WR2,4.,a2))>.5)INK=lit;
    if(PART>0){SPECK=0.;RIM=0.;ID=2.;DEPTH=20.;}
}
// The air round the hood, in px from its edge, and all the sky that stands over it between
// the two ends. What slides by behind the wagon stays out of there, or it would lie on the
// ridge like a load on a roof.
float air(){
    vec2 q=P-vec2(WX,0.);float v,d=cloth(q,v),e=.4*max(q.y-29.,0.);
    return min(d,max(20.-q.y,max(-20.6-e-q.x,q.x-19.4-e)));
}
// ---- the outfit -----------------------------------------------------------
float GRAZE=0.;
// Two yoke, hitched further apart than the shop does it so each pair stands
// clear and a man can walk in the gap. The two of a pair keep step.
void team(vec3 p,float d,int act){
    if(sdBox(p-vec3(6.,1.05,0),vec3(3.6,1.2,1.3))>1.){put(sdBox(p-vec3(6.,1.05,0),vec3(3.6,1.2,1.3))+.0,OXHIDE,p);return;}
    vec3 last=vec3(4.40,.56,0);
    for(int i=0;i<2;i++){
        float x=3.35+3.95*float(i);vec3 nk[2];
        for(int s=0;s<2;s++){
            float sd=float(i)*1.35+float(s)*2.7027,z=s==0?-.46:.46,dx=s==0?0.:.16;
            bsHead=vec3(0,(s==0?-.10:.14)+GRAZE*(i==1&&s==0?-.35:0.)+.05*beat(ROLL?8.:1.+float(s)),0);
            ox(p-vec3(x+dx,0,z),d,act,1.,sd);oxPose(d,act,1.,sd);
            nk[s]=vec3(oxNeck()+vec2(x+dx,0),z);
        }
        bsHead=vec3(0);
        yoke(p,nk[0],nk[1]);
        vec3 ring=mix(nk[0],nk[1],.5)-vec3(0,.34,0);
        put(sdSeg(p,last,ring)-.055,CHAIN,p);last=ring;
    }
}
// Unhitched beasts at a halt. x in px, z metres, how far folded down, head pitch.
float AXE=-1.;vec4 OX[3];int OXN=0;bool PARKED=false,GOAD=true;
void herd(vec3 p){
    for(int i=0;i<OXN;i++){
        vec4 o=OX[i];float f=float(i),face=o.y<0.?1.:-1.;
        vec3 q=p-vec3((o.x-WX)/PXM,-o.z,abs(o.y)-1.);if(face>0.)q.x=-q.x;
        if(sdBox(q-vec3(.2,1.,0),vec3(1.6,1.3,.8))>.8){put(sdBox(q-vec3(.2,1.,0),vec3(1.6,1.3,.8))-.1,OXHIDE,q);continue;}
        bsHead=vec3(0,o.w+.05*beat(2.+mod(f,2.)),0);
        ox(q,.2+f*.5,OX_STAND,1.,f*2.7+.4);
    }
    bsHead=vec3(0);
}
void outfit(vec3 p){
    vec3 q=p;q.x=-q.x;
    TT=1.3*beat(1.);
    if(ROLL)team(q,X,OX_WALK);else herd(p);
    TT=0.;
    company(p);
    if(AXE>=0.){
        vec3 a=outof(CAST[0],handR(CAST[0])),u=vec3(-cos(mix(-.35,2.35,AXE)),sin(mix(-.35,2.35,AXE)),0.);
        put(sdSeg(p,a-u*.25,a+u*.75)-.055,PLEATHER,p);
        vec3 e=p-(a+u*.72),v=vec3(-u.y,u.x,0);put(sdBox(vec3(dot(e,u),dot(e,v),e.z),vec3(.10,.17,.05)),PLEATHER,p);
    }
    if(CASTN>0&&GOAD)goad(p,CAST[0],normalize(vec3(.62,.78,.0)));
}
void scene(vec3 p){
    if(SET==0)outfit(p);
#if ON(9)||ON(15)
    else if(SET==1)fort(p,.9,flagT());
#endif
}
// One walk that finds the surface, its normal and its shadow. The set is spelled out
// only once, so the shader compiles quickly.
bool SHADE=true;
struct Hit{float t;vec3 p,n;float sh;};
Hit shootRay(vec3 ro,vec3 rd,float t0,float t1,vec3 l,float e,float lift){
    Hit h;h.t=-1.;h.sh=1.;h.n=vec3(0,0,-1);
    float t=t0,eps=e*.12,r=1.;int ph=0,m=0;vec3 q=vec3(0),nn=vec3(0);
    for(int i=0;i<330;i++){
        vec3 k=vec3(0);
        if(ph>=1&&ph<=4){int j=ph-1;k=.5773*vec3(j==0||j==3?1.:-1.,j==1||j==3?1.:-1.,j==2||j==3?1.:-1.);}
        vec3 x=ph==0?ro+rd*t:ph<5?h.p+k*e:h.p+h.n*lift+l*t;
        float d=map(x);
        if(ph==0){
            if(d<eps){h.t=t;h.p=x;m=M;q=Q;ph=1;continue;}
            t+=d*.9;if(t>t1)break;
        }else if(ph<5){
            nn+=k*d;ph++;
            if(ph==5){h.n=normalize(nn);t=lift*1.5;if(!SHADE||dot(h.n,l)<-.1){h.sh=0.;break;}}
        }else{
            r=min(r,16.*d/t);t+=clamp(d,.01,1.5);
            if(r<.004||t>7.){h.sh=step(.5,r);break;}
        }
    }
    M=m;Q=q;return h;
}
vec3 RO;
vec3 look(vec2 p){                                 // level lens, horizon HIGH metres above the road
    RO=vec3((CX-WX)/PXM,HIGH,-DIST);FOC=DIST*PXM*PIX;
    return normalize(vec3((p.x-CX)*PIX,(p.y-HIGH*PXM)*PIX,FOC));
}
// The outfit is shot from further back, so that near and far wheels lie on each other.
const float FAR=70.;
vec3 lookLong(vec2 p){
    RO=vec3((CX-WX)/PXM,1.1,-FAR);FOC=FAR*PXM*PIX;
    return normalize(vec3((p.x-CX)*PIX,(p.y-1.1*PXM)*PIX,FOC));
}
// Where walkers stand, by pixel. z is towards us when negative.
vec3 at(float px,float z){return vec3((px-WX)/PXM,0,z);}
// Walks the whole loop in a whole number of strides, each as long as that needs.
Body goer(int who,float ph,float px,float z){
    float n=who==WHO_JONAH?17.:who==WHO_IDA?26.:who==WHO_EMMET?22.:20.,s=who==WHO_JONAH?1.03:who==WHO_IDA?.71:who==WHO_EMMET?.82:who==WHO_NELL?.93:.95;
    return stage(who,poseWalk(n*U+ph,.6*LAP/(n*s)),at(px,z),PI);
}
void actor(int i,int who,Pose a,float px,float z,float turn){CAST[i]=stage(who,a,at(px,z),turn);CASTN=max(CASTN,i+1);}
void ox_(int i,float px,float z,float sink,float pitch){OX[i]=vec4(px,z,sink,pitch);OXN=max(OXN,i+1);}
Pose idle(float seed){return poseStand(seed+1.1*beat(1.));}
float swell(float a,float b){return ease(a,a+.18,U)*(1.-ease(b-.18,b,U));}      // a gesture inside the loop
// Draws the outfit over the picture. ink 1 silhouettes against the light, 0 lit.
// FALL is where its shadow goes on the road: slant, and px of figure to a px of road.
vec2 FALL=vec2(0);
// A figure is ink against the light and lit against the dark. NIGHT says which, or -1
// to go by what is behind each pixel.
float NIGHT=-1.;
float LANTERN=0.;                    // 1 when the wagon is the light: white in the dark, box and wheels and all
bool rig(vec3 l,float ink,float amb){
    vec2 p=P;bool fall=FALL.y>0.&&P.y<-.6;if(fall)p=vec2(P.x+(P.y+.6)*FALL.x,-(P.y+.6)*FALL.y);
    PART=0;if(p.y>36.||p.y<-2.||p.x<2.)return false;
    float bg=INK;
    schooner(p-vec2(WX,0.),ROLL?-TAU*4.*U:.3,ROLL?-TAU*5.5*U:.5,LANTERN);
    if(fall){if(PART==1||PART==2)INK=0.;else INK=bg;}
    bool on=PART>0;if(p.y>32.)return on;
    SHADE=ink<1.;
    vec3 rd=lookLong(p);SET=0;CASTMASK=-1;
    Hit h=shootRay(RO,rd,FAR-3.,FAR+3.,l,.012,.04);if(h.t<0.)return on;
    if(fall){if(M==CHAIN||(SITE==17&&ROLL&&M>=10&&M<20))return on;INK=0.;SPECK=0.;ID=1.;return true;}
    vec3 n=h.n;float px=1./PXM,sh=h.sh,t=h.t;
    bool man=M>=10&&M<20;PART=0;
    INK=ink>0.?0.:man?paintPerson(n,rd,l,sh,px,amb):paintBeast(n,rd,l,sh,px,amb);
    ID=man?3.:4.;DEPTH=t;SPECK=0.;RIM=0.;
    vec3 l2=normalize(vec3(-.45,.8,-.5));
    if(NIGHT>=0.)bg=1.-NIGHT;
    if(bg<.5&&P.y>1.)INK=man?paintPerson(n,rd,l2,1.,px,0.):paintBeast(n,rd,l2,1.,px,0.);
    // whatever passes behind, the edge of a figure stays: light on black, black on light
    if(bg<.5&&P.y>4.)RIM=1.4;
    return true;
}
float bars(vec2 p,float n,float m,float tall){            // light on water, px. n cells across the period
    return .55*pn3(vec3(p.x,p.y/tall,U*m),n,m)+.45*pn3(vec3(p.x*2.+3.,p.y/tall*1.3+9.,U*m),n*2.,m);
}
// ---- a landmark modelled in the round, photographed from far away ---------------
// q in pixels from its foot, s pixels to the metre. Leaves INK and ID.
bool model(int set,vec2 q,float s,vec4 box,float turn,float tilt,vec3 l,float amb){
    if(q.x<box.x||q.x>box.z||q.y<box.y||q.y>box.w)return false;
    SET=set;bPx=1./s;
    vec3 f=vec3(0,-sin(tilt),cos(tilt)),u=vec3(0,cos(tilt),sin(tilt));
    vec3 ro=vec3(q.x/s,0,0)+u*q.y/s-f*90.,rd=f;
    ro.xz=rot(turn)*ro.xz;rd.xz=rot(turn)*rd.xz;l.xz=rot(turn)*l.xz;
    SHADE=true;Hit h=shootRay(ro,rd,50.,140.,l,.25/s,.4/s);float t=h.t;
    if(t<0.){SET=0;return false;}
    vec3 n=h.n;float sh=h.sh;
    INK=M>=70?paintRock(n,rd,l,sh,1./s,amb):paintBuild(n,rd,l,sh,1./s,amb);
    ID=100.+float(M);DEPTH=500.+t;SET=0;return true;
}
const float FACE=-PI/2.;
// ---- near the lens, black --------------------------------------------------------
// A clump of blades. q in px from its foot, h tall, leaning, stirred by the loop.
float tuft(vec2 q,float h,float seed,float lean){
    if(q.y<-2.||q.y>h*1.15||abs(q.x)>h*1.3)return 0.;
    float g=step(length(q*vec2(.7,1.2)),h*.17);
    for(int i=0;i<7;i++){
        float f=(float(i)-3.)/3.;vec2 r=hash2(vec2(float(i),seed));
        float top=h*(.55+.45*r.x)*(1.-.25*f*f),v=q.y/top;if(v<0.||v>1.)continue;
        float x=f*h*.16+(f*.42+lean+.06*sin(TAU*U*(ROLL?5.:1.)+seed+f*2.)+(r.y-.5)*.2)*top*v*v;
        g=max(g,step(abs(q.x-x),mix(1.45,.55,v)));
    }
    return g;
}
float rock(vec2 q,float w,float h,float seed){
    float u=q.x/w;if(abs(u)>1.||q.y<-9.)return 0.;
    return step(q.y,h*pow(1.-u*u,.45)*(.72+.42*noise(vec2(q.x*.16+seed,seed)))-.8);
}
float post(vec2 q,float h,float lean){return step(abs(q.x-lean*q.y),1.9)*step(q.y,h+.5*q.x)*step(-9.,q.y);}
void near_(float g){if(g>.5){INK=0.;SPECK=0.;RIM=0.;}}
float NX(float at,float per){return wrapx(P.x-go(per)-at-130.,per);}     // none of them in the picture when a loop starts
float verge(float per,float base,float amp,float seed){      // grass along the foot of the picture
    float x=P.x-go(per),n=per/6.4,i=floor(x/6.4),r=hash(vec2(mod(i,n),seed)),u=fract(x/6.4)-.5-.18*(r-.5);
    float h=-8.+base+amp*pn(x/32.,per/32.,seed)+(2.+4.5*r)*step(.35,r)*max(0.,1.-abs(u+.03*(P.y+6.))*3.2);
    return step(P.y,h);
}
void steam(vec2 q,float H,float r0,float r1,float wind,float seed){       // heaped white, each roll cut out by the shade under it
    if(q.y<-r0*1.5||q.y>H+r1||q.x<-r1*2.||q.x>wind+r1*2.5)return;
    const int N=8;float k=(ROLL?24.:6.)*U,fr=fract(k);
    for(int i=N-1;i>=0;i--){                                  // the lowest roll is nearest
        float f=(float(i)+fr)/float(N),id=mod(float(i)-floor(k)+240.,ROLL?24.:6.);
        vec2 h=hash2(vec2(id,seed));
        float r=mix(r0,r1,pow(f,.7))*(.75+.5*h.x)*(1.-ease(.86,1.,f));
        vec2 c=vec2(wind*pow(f,1.6)+(h.y-.5)*r1*1.1*f+1.2*sin(f*7.+seed),H*f),d=q-c;
        float a=atan(d.y,d.x),R=r*(1.+.08*sin(a*5.+id*2.)+.06*sin(a*3.+id)),l=length(d);
        if(l>R)continue;
        INK=1.;
        if(l>R-max(1.4,r*.30)&&cos(a+.6+.3*(h.x-.5))>.30&&f>.10&&f<.95)INK=0.;
    }
}
void bird(vec2 q,float phase){                               // gliding, two beats now and then. 11 px across
    float up=.75+.9*sin(TAU*phase)*step(.5,fract(phase*.25)),x=abs(q.x);
    if(x<5.6&&abs(q.y-up*(.78*x-.085*x*x))<.95-.05*x){INK=0.;SPECK=1.;}
}
// Gabled house in black, w half its width, h to the eaves, a lamp still lit in the window.
void house(vec2 q,float w,float h,float seed){
    if(q.y<-1.||abs(q.x)>w+1.5)return;
    float roof=h+w*.80-abs(q.x)*.80;
    if((abs(q.x)<w&&q.y<h)||(q.y>h-.6&&q.y<roof)||(abs(q.x-w*.45)<1.1&&q.y<h+w*.8+1.&&q.y>h))INK=0.;
    if(in_(q,vec2(-w*.35,h*.5),vec2(.95,1.2)))INK=1.;
}
void steeple(vec2 q){                                       // the church, 19 px to the tip
    if(abs(q.x)>22.||q.y<-1.)return;
    float a=abs(q.x);
    if(q.x>0.&&q.x<14.&&q.y<min(8.5,5.5+(14.4-q.x)*2.))INK=0.;  // nave, roof along the picture
    if(a<2.7&&q.y<10.)INK=0.;
    if(a<3.4&&abs(q.y-9.8)<.7)INK=0.;
    if(a<2.1&&q.y<12.5)INK=0.;
    if(q.y>=12.&&a<2.5*(1.-(q.y-12.)/7.5))INK=0.;
    for(int i=0;i<3;i++)if(in_(q,vec2(5.2+3.2*float(i),3.4),vec2(.75,1.4)))INK=1.;
}
void gleam(float per,float y,float n,float seed,float fat){    // low sun along a rut
    float x=P.x-go(per),k=pn(x/per*n,n,seed)-.46;
    if(k>0.&&abs(P.y-y-.7*sin(TAU*x/per*4.+seed))<min(k*7.,fat))INK=1.;
}
// Forts cut out of black card. q in px from the gate, y from the foot of the wall.
bool pales(vec2 q,float lo,float hi,float h,float deep){     // sharpened logs, four px to a log
    if(q.x<lo||q.x>hi||q.y<-1.)return false;
    q.x+=.5;return q.y<h+.7*step(.6,hash(floor(q.x/4.)+3.))-deep*abs(fract(q.x/4.)-.5)*2.;
}
bool keep(vec2 q){                                           // blockhouse, 15 px to the ridge, the upper floor hangs over
    float a=abs(q.x);
    return q.y>-1.&&((a<5.&&q.y<7.)||(a<7.4&&q.y>5.2&&q.y<9.6)||(q.y>=9.6&&q.y<15.2&&a<9.8-(q.y-9.6)*1.35));
}
// ---- 9. Fort Bridger. Nightfall, lodges lit from inside, a gate that pours out light
void lodge(vec2 q,float h,float seed){                       // px from the foot. ink against the dusk, a fire inside
    float w=h*.44,k=q.y/h;if(k>2.2||abs(q.x)>w*2.||q.y<-1.)return;
    vec2 a=vec2(q.x,q.y-h*.90);                              // crossed poles
    for(int i=0;i<4;i++){float s=(float(i)-1.5)*.24+.03*sin(seed+float(i)*3.);
        if(q.y>h*.8&&q.y<h*(1.16+.08*sin(seed*3.+float(i)*2.))&&abs(a.x-a.y*s*2.)<.62)INK=0.;}
    float sm=q.y-h*1.05,cx=.16*sm+(1.2+.10*sm)*sin(sm*.30-TAU*U*(ROLL?8.:2.)+seed);      // its smoke
    if(sm>0.&&abs(q.x-cx)<.8+.07*sm)INK=0.;
    if(q.y<0.||k>.95||abs(q.x)>w*(1.-k*.90))return;
    INK=0.;
    float d=abs(q.x-w*.10+q.y*.10);
    if(q.y<h*.44&&d<2.5*(1.-q.y/(h*.46))+.2)INK=1.;          // the door
}
bool stockade9(vec2 q){                                      // a wall, a gate that stands open, a blockhouse on the corner
    float a=abs(q.x);
    if(q.y<1.6&&q.y>-2.&&q.x>-41.&&q.x<41.-3.*q.y)return true;
    if(keep(q-vec2(-29.,0.)))return true;
    if(pales(q,-24.,-4.,9.6,3.4)||pales(q,4.,36.,9.6,3.4))return true;
    return q.y>-1.&&((a>3.6&&a<6.4&&q.y<13.6)||(a<8.6&&abs(q.y-11.8)<1.));
}
void bridger(){
    HIGH=.06;float per=176.,hz=ROLL?16.5:HIGH*PXM;               // on the road the evening mist lies between us and them
    // everything is a cut-out against the last of the light
    float lid=32.5+1.6*sin(P.x*.047+.6)+.8*sin(P.x*.13+(ROLL?0.:TAU*U))-.02*P.x;
    lid-=8.*smoothstep(56.,74.,P.x)*smoothstep(122.,106.,P.x);  // the night has come down as far as the wagon: the hood is the last white thing
    INK=step(P.y,lid);
    if(P.y>lid+1.5){INK=stars((P-vec2(64,16))*PIX,.014,4.);SPECK=INK;}
    float x=P.x-go(per)+(ROLL?0.:4.),g=wrapx(x-6.,per),fx=P.x-go(64.);
    if(ROLL){
        vec2 q=vec2(wrapx(P.x-tick(per)-6.,per),P.y-hz);
        if(P.y<hz+.8)INK=0.;                                     // the far bank they stand on
        if(stockade9(q)){INK=0.;SPECK=0.;}
        // up there the flag still has the sun
        vec2 k=q-vec2(9.,0.);
        if(abs(k.x)<.75&&k.y>0.&&k.y<22.6){INK=step(lid,P.y);SPECK=0.;}
        float wave=.9*sin(k.x*.62-TAU*U*14.)*sat(k.x/4.);
        if(k.x>0.&&k.x<10.5&&abs(k.y-19.8-wave)<2.6&&P.y>lid){INK=1.;SPECK=0.;}
    }else{
        if(model(1,vec2(g,P.y-hz+1.),2.3,vec4(-44.,-1.,46.,40.),FACE+.42,.03,normalize(vec3(-.45,.22,.8)),0.)){INK=step(lid,P.y);SPECK=0.;}
        if(abs(g-1.15)<4.6&&P.y<hz+9.66&&P.y>hz-1.)INK=1.;       // the gate stands open
    }
    for(int i=0;i<2;i++){
        float c=wrapx(x-(i==0?84.:ROLL?116.:127.),per);
        if(ROLL||i==1)lodge(vec2(c,P.y-hz+1.),ROLL?(i==0?15.5:12.5):27.,float(i));
        if(!ROLL&&i==1){float d=hz-P.y;if(d>0.&&abs(c+1.+d*.9)<1.5+d*1.3)INK=1.;}
    }
    if(ROLL){
        float mx=P.x-go(128.),mist=hz-1.2+.6*sin(TAU*mx/64.+1.2*sin(TAU*mx/128.));
        if(P.y<mist)INK=1.;
        if(P.y<-.6+1.2*pn((P.x-go(178.56))/11.16,16.,3.))INK=0.;
        gleam(256.,-4.6,12.,2.,1.5);
    }else{
        if(P.y<hz+.2+1.5*pn(P.x/18.,64.,4.)+.4*sin(P.x*.31)&&P.y>hz)INK=0.;
        if(P.y<=hz){float d=hz-P.y,c=wrapx(x-127.,per);INK=abs(g-1.2-d*.9)<4.6+d*1.7||abs(c+1.+d*.9)<1.5+d*1.3?1.:0.;}
        GOAD=false;ox_(0,59.,-1.,0.,0.);
        actor(0,WHO_JONAH,doHat(idle(0.),.36*swell(.1,.9)),31.,-.3,PI);
        actor(1,WHO_RIDER,idle(2.),18.,-.2,0.);
        actor(2,WHO_ADA,idle(4.),40.,-.2,PI);
        actor(3,WHO_IDA,doWave(idle(5.),.8*swell(.2,1.),0.),46.,-.4,PI);
        NIGHT=0.;
    }
    rig(normalize(vec3(-.2,.9,.35)),1.,0.);
    if(ROLL){near_(post(vec2(NX(60.,512.),P.y+8.),24.,.08));near_(tuft(vec2(NX(76.,512.),P.y+8.),13.,3.,.2));near_(tuft(vec2(NX(300.,512.),P.y+9.),17.,6.,.2));}
}
// ---- 10. Soda Springs. Steam ------------------------------------------------------
void soda(){
    HIGH=1.9;CLEAR=2.2;float hz=19.,per=176.;
    INK=0.;
    // Steam stands up out of a little cone of stone wherever there is a spring. A spring
    // that goes by behind the wagon holds its breath, or the hood would seem to burn.
    for(int i=0;i<3;i++){
        float f=float(i),c=wrapx(P.x-tick(per)-(ROLL?(i==0?20.:i==1?80.:140.):i==0?16.:i==1?119.:70.),per),cx=P.x-c;
        float up=smoothstep(66.,42.,cx)+smoothstep(108.,124.,cx);
        if(up>.1)steam(vec2(c,P.y-hz-1.),(i==1?26.:i==0?22.:20.)*up,2.2,(i==1?9.:i==0?8.:7.)*sqrt(up),(i==1?15.:11.)*up,f*3.+1.);
        float a=abs(c+.6*sin(P.y*1.3)),k=P.y-hz;
        if(k<3.6&&k>-2.&&a<9.-1.7*k){INK=1.;if(k>2.&&a<3.)INK=0.;}
    }
    float lx=P.x-go(128.),lay=hz-2.+2.4*abs(sin(TAU*lx/51.2+.3*sin(TAU*lx/128.)))+1.5*abs(sin(TAU*lx/25.6+1.+PI*U));
    if(P.y<lay)INK=1.;
    for(int i=0;i<2;i++){                                      // black pools, a ring widening in each
        float f=float(i),y=i==0?-3.8:-6.4,sp=i==0?256.:512.,w=i==0?30.:38.,h=i==0?2.5:3.1;
        float c=wrapx(P.x-go(sp)-(i==0?36.:ROLL?312.:250.),sp),e=length(vec2(c/w,(P.y-y)/h))+.07*sin(c*.23+f*2.);
        if(e<1.){
            float k=fract(U*(ROLL?9.:3.)+f*.37),o=length(vec2((c-w*.2)/w,(P.y-y)/h));
            INK=abs(o-k*.75)<.13*(1.-k)&&k>.12?1.:0.;
        }
    }
    if(!ROLL){
        GOAD=false;ox_(0,55.,-1.,0.,0.);
        actor(0,WHO_EMMET,idle(0.),29.,-.2,PI);
        Pose k=poseLayFlower(1.*beat(1.),.45+.4*swell(.05,.95));actor(1,WHO_IDA,k,19.,-.5,PI);
        actor(2,WHO_ADA,idle(4.),116.,-.4,PI);
        actor(3,WHO_JONAH,idle(7.),38.,-.1,PI);
    }
    rig(normalize(vec3(-.35,.35,1.)),1.,0.);
    if(ROLL){near_(rock(vec2(NX(90.,512.),P.y+8.),17.,9.,2.));near_(tuft(vec2(NX(110.,512.),P.y+8.),13.,4.,.15));near_(tuft(vec2(NX(340.,512.),P.y+9.),16.,8.,.15));}
}
// ---- 11. Fort Hall. Noon, and the shadow of one cloud --------------------------------
// A mud fort in the flat, 62 px wide. q px from the middle of the gate, y from the foot of
// the wall. Returns 0 nothing, 1 wall in the sun, 2 wall in shade, 3 the gate and loopholes.
int adobe(vec2 q,float tall){
    float a=abs(q.x);if(a>33.||q.y<0.||q.y>tall+9.)return 0;
    float b=a-25.,bw=6.6-.09*q.y,top=tall+4.6;                 // corner towers, battered, their tops broken by two notches
    if(abs(b)<bw&&q.y<top-(abs(abs(b)-2.2)<.9?2.1:0.)){
        float w=q.x-sign(q.x)*25.;
        if(w>bw-2.4)return 2;                                   // the side away from the sun
        return in_(vec2(w,q.y),vec2(-1.2,tall*.62),vec2(1.,1.5))?3:1;
    }
    float g=tall+2.6-.35*sin(q.x*.4);                           // the gatehouse, a beam along its top
    if(a<8.6&&q.y<g){
        if(a<3.7&&q.y<tall*.80-.10*q.x*q.x)return 3;
        return q.x>6.4?2:1;
    }
    return q.y<tall-.7+.45*sin(q.x*.31+1.)+.35*sin(q.x*.83)?1:0;
}
// Pole and colour. q px from the foot of the pole.
bool ensign(vec2 q,float h,float len,float deep){
    if(abs(q.x)<.72&&q.y>0.&&q.y<h)return true;
    float u=q.x/len;if(u<0.||u>1.)return false;
    float w=1.1*sin(u*5.2-TAU*U*(ROLL?14.:4.))*sat(u*2.2)-1.2*u;
    return abs(q.y-h+deep*.5+.3-w)<deep*.5;
}
void hall(){
    HIGH=1.9;CLEAR=2.;const float hz=19.,per=176.;float g=wrapx(P.x-tick(per)-(ROLL?30.:34.),per);
    INK=1.;
    bird(P-vec2(wrapx(go(-160.)+(ROLL?-14.:30.+3.*beat(1.)),160.)+64.,hz+18.+beat(1.)),U*(ROLL?20.:4.));
    // the Three Buttes, and the long dark mountain that the white walls stand against
    float b=hz+1.3;
    for(int i=0;i<3;i++){float f=float(i),c=wrapx(P.x-go(128.)-(i==0?8.:i==1?34.:62.),128.);b=max(b,hz+(i==1?11.:i==0?6.5:8.5)-abs(c+1.5*sin(c*.3))*(.50+.10*f)+.5*sin(c*1.1));}
    float k=smoothstep(66.,30.,abs(g+2.)),mount=hz+15.2*k+(.7*sin(g*.13+2.)+.4*sin(g*.31))*k;
    if(ARG>=200)mount=0.;                                     // no fort yet, and no hill behind it
    if(P.y<max(b,mount))INK=0.;
    // the ground between us and them stays in the sun, so that team and people are whole
    if(P.y<hz)INK=1.;
    vec2 q=vec2(g,P.y-hz-1.4);
    if(ARG<200&&ensign(q-vec2(-5.,8.),11.3,10.,4.6))INK=1.-INK;
    int w=ARG<200?adobe(q,7.):0;if(w>0)INK=w==1&&air()>0.?1.:0.;
    // the shadow of one cloud comes along the road at our feet
    float sc=wrapx(P.x-go(256.)-(ROLL?20.:96.)-P.y*.9-3.*beat(1.)*(ROLL?0.:1.),256.);
    if(abs(sc+1.5*sin(P.x*.11)*(ROLL?0.:1.))<46.-1.1*pow(max(P.y+8.,0.),1.6)&&P.y<-2.4)INK=0.;
    if(!ROLL){
        GOAD=false;ox_(0,55.,-1.,0.,0.);
        Pose a=idle(0.);float d=swell(.15,.9);a.hr=vec4(mix(a.hr.xyz,vec3(.17,.20,-.02),d),0);a.look.y+=.35*d;a.lean-=.12*d;
        actor(0,WHO_JONAH,a,28.,-.2,PI);
        actor(1,WHO_EMMET,doWave(idle(3.),swell(.0,.8),0.),17.,-.2,PI);
        actor(2,WHO_NELL,idle(4.),38.,-.4,PI);
    }
    FALL=vec2(-1.3,3.6);
    rig(normalize(vec3(-.35,.25,1.)),1.,0.);
    if(ROLL){near_(tuft(vec2(NX(60.,512.),P.y+8.),17.,3.,.05));near_(tuft(vec2(NX(84.,512.),P.y+9.),12.,5.,.05));near_(rock(vec2(NX(330.,512.),P.y+8.),20.,9.,5.));}
}
// ---- 12. Snake River. The sun goes down on three islands ---------------------
void snake(){
    HIGH=2.75;float hz=HIGH*PXM;                        // horizon in px over the wheels
    vec2 sun=vec2(ROLL?44.:22.,hz+2.);
    INK=step(length(P-sun),13.);
    float cy=hz+8.+1.2*sin(P.x*.05),ct=1.5*sin(PI*sat((P.x-sun.x+26.)/62.));      // one long cloud across it
    if(abs(P.y-cy)<ct)INK=0.;
    float fx=P.x-go(64.),bl=hz+.2+2.*pn(fx/16.,4.,3.)+1.*pn(fx/6.4,10.,5.);
    if(P.y<bl)INK=0.;
    // the river is the sun's road, solid in the middle, bars at the sides
    if(P.y<hz-1.2){
        float y=hz-P.y,wide=34.+y*9.,side=(P.x-sun.x)/wide;
        INK=step(abs(side)*.75-.18,bars(vec2((P.x-go(128.))/16.,y),8.,ROLL?16.:4.,2.4));
    }
    // three islands, each with its willows
    float per=176.,x=P.x-go(per)+(ROLL?0.:16.);
    for(int i=0;i<3;i++){
        float f=float(i),cx=wrapx(x-(i==0?24.:i==1?68.:122.),per);
        float w=i==1?21.:i==0?13.:17.,y0=i==1?17.:i==0?21.:19.5;
        float u=cx/w;if(abs(u)>1.)continue;
        float top=1.6*sqrt(1.-u*u)+(i==1?7.:4.5)*sqrt(max(0.,1.-u*u*1.25))*(.35+.75*noise(cx*.33+f*9.));
        if(P.y<y0+top&&P.y>y0-1.6*sqrt(1.-u*u))INK=0.;
    }
    float shore=-.8+1.3*pn(vec2((P.x-go(178.56))/11.16,3.),16.);
    if(P.y<shore)INK=0.;
    gleam(256.,-4.6,12.,5.,1.5);
    if(!ROLL){
        GOAD=false;ox_(0,55.,-1.,0.,-.1);
        Pose a=idle(0.);float d=swell(.05,.95);a.hr=vec4(mix(a.hr.xyz,vec3(.46,.12,-.08),d),0);
        actor(0,WHO_JONAH,a,33.,-.2,PI);
        actor(1,WHO_ADA,idle(3.),25.,-.2,PI);
        Pose c=poseSit(1.*beat(1.),1.);actor(2,WHO_IDA,c,13.,-.4,PI);
        actor(3,WHO_EMMET,idle(5.),117.,-.4,PI);
    }
    rig(normalize(vec3(-.35,.25,1.)),1.,0.);
    if(ROLL){for(int i=0;i<4;i++){float f=float(i);near_(tuft(vec2(NX(50.+17.*f+3.*sin(f*3.),512.),P.y+9.),19.+5.*sin(f*2.3),f+2.,.12));}
        near_(rock(vec2(NX(320.,512.),P.y+8.),22.,8.,3.));}
    else for(int i=0;i<3;i++){float f=float(i);near_(tuft(vec2(P.x-3.-8.*f,P.y+10.),16.-4.*f,f+2.,.12));}
}
// ---- 13. Fort Boise. Storm light --------------------------------------------------
void boise(){
    HIGH=1.9;CLEAR=1.8;float hz=19.,per=176.,fx=P.x-go(64.);
    float lid=hz+13.+3.6*pn(fx/12.8,5.,3.)+1.6*pn(fx/5.333,12.,5.);
    INK=step(P.y,lid);
    // Rain: thin straight threads hanging out of the cloud, all at one slant, a few pixels
    // apart, and running down. One curtain of it, torn off before the ground.
    float hr=P.y-hz,u=P.x-(ROLL?tick(128.)+100.:100.)-hr*.62;if(ROLL)u=wrapx(u,128.);
    float id=floor(u/5.+.5),r=hash(id+31.),s=fract(hr/21.+U*(ROLL?24.:7.)+r*7.);
    if(abs(id)<4.5&&abs(u-id*5.)<.62&&hr>1.5+5.*r+.5*abs(id)&&P.y<=lid&&s<.80&&air()>3.5)INK=0.;
    // the fort is a black cut-out with the storm light coming through its gate
    vec2 q=vec2(wrapx(P.x-tick(per)-(ROLL?20.:35.),per),hr);
    if(ensign(q-vec2(6.,8.),11.5,9.,4.4))INK=P.y>lid?1.:0.;
    int w=adobe(q,7.);if(w>0&&air()>0.)INK=w==3?1.:0.;
    if(P.y<hz+1.+1.2*pn(fx/8.,8.,2.))INK=0.;
    if(P.y<hz-.6&&P.y>0.)INK=1.;                               // the river gives the slot of sky back
    if(P.y<-.6+1.2*pn((P.x-go(178.56))/11.16,16.,3.))INK=0.;
    for(int i=0;i<4;i++){                                      // and so do the puddles
        float f=float(i),sp=i==3?512.:256.,c=wrapx(P.x-go(sp)-(i==0?30.:i==1?112.:i==2?196.:ROLL?325.:260.),sp),w=i==0?20.:i==1?11.:i==2?24.:34.,y=i==0?-4.2:i==1?-3.4:i==2?-4.8:-6.6;
        float e=length(vec2(c/w,(P.y-y)/(i==3?1.5:1.25)))+.22*sin(c*.27+f*2.)*sin(P.y*1.7+f);
        if(e<1.)INK=1.;
    }
    GALE=1.3;
    if(!ROLL){
        GOAD=false;ox_(0,55.,-1.,0.,-.15);
        Pose a=idle(0.);a.lean=.22+.05*beat(2.);a.hr=vec4(.16,.30,.05,0);a.lag=vec3(-.16+.05*beat(3.),0,0);a.elbow=.6;
        actor(0,WHO_JONAH,a,34.,-.2,PI);
        Pose c=idle(2.);c.lean=.25+.04*beat(2.);c.lag=vec3(-.20+.05*beat(3.),0,0);actor(1,WHO_ADA,c,24.,-.2,PI);
        Pose e=idle(5.);e.lag=vec3(-.14+.05*beat(3.),0,0);actor(2,WHO_EMMET,e,117.,-.4,PI);
    }
    rig(normalize(vec3(-.35,.25,1.)),1.,0.);
    if(ROLL){for(int i=0;i<3;i++){float f=float(i);near_(tuft(vec2(NX(60.+13.*f,512.),P.y+9.),17.-3.*f,f+4.,.75));}near_(post(vec2(NX(300.,512.),P.y+8.),27.,-.16));near_(tuft(vec2(NX(312.,512.),P.y+9.),13.,9.,.75));}
    else near_(max(tuft(vec2(P.x-4.,P.y+9.),15.,5.,.75),tuft(vec2(P.x-15.,P.y+10.),12.,7.,.75)));
}
// ---- 14. Blue Mountains. Black forest, white mist ----------------------------------
float firs(vec2 q,float per,float n,float h,float seed){     // px. n trees in the period
    float g=0.,c=per/n;
    for(int j=-2;j<=2;j++){
        float i=floor(q.x/c)+float(j);vec2 r=hash2(vec2(mod(i,n),seed));
        g=max(g,spruce((q-vec2((i+.5+(r.x-.5)*.8)*c,-h*.1*r.y))*PIX,h*(.6+.45*r.y)*PIX,mod(i,n)*.73+seed,0.));
    }
    return g;
}
float slope14(float x){                                       // one long climb and a sudden drop, 128 px round
    float u=fract(x/128.);
    float k=u<.70?pow(u/.70,1.25):1.-pow((u-.70)/.30,.75);
    return 15.+22.*k+3.*(pn(x/8.,16.,1.)-.5);
}
void blue(){
    INK=1.;
    if(!ROLL){
        GOAD=false;ox_(0,50.,-1.,0.,0.);ox_(1,54.,-1.7,0.,.2);
        float k=U<.62?ease(0.,.55,U):1.-pow((U-.62)/.12,2.)*step(U,.74)-step(.74,U);      // up slowly, down hard
        Pose a=idle(0.);a.lean=mix(.55,-.05,k);a.hr=vec4(mix(vec3(.50,-.30,-.02),vec3(-.02,.42,.02),k),0);a.hl=vec4(mix(vec3(.52,-.24,.05),vec3(.04,.36,.08),k),0);
        a.elbow=.4;a.fr=vec3(-.22,0,-.12);a.fl=vec3(.24,0,.1);AXE=k;
        actor(0,WHO_JONAH,a,24.,-.2,PI);
        actor(1,WHO_ADA,idle(3.),115.,-.4,PI);
        actor(2,WHO_IDA,doWave(idle(5.),swell(.1,.9)*.6,0.),123.,-.6,PI);
    }
    // the mountain goes up into the light, its feet in mist
    float fx=P.x-go(128.)+(ROLL?0.:46.),s1=slope14(fx);
    float mist=11.+.42*(s1-15.)+5.*pn(fx/16.,8.,2.)+1.2*sin(P.x*.21+TAU*U);
    // It stands high from the wagon on, so that no hill ever lies on the hood like a roof.
    // The tops go into it first, so nothing is left floating.
    float bank=66.-.42*(P.y-16.)-1.7*abs(sin(P.y*.40+.4))-.6*sin(P.y*.9),stand=P.x>bank?60.:0.;
    // Where the ridge is high on the road, the mist slopes away from the wagon and lies low beside it.
    // So the ridge always comes down again on that side and runs out to a point: a mountainside, never a log.
    float u=fract(fx/128.),high=ROLL?smoothstep(.12,.28,u)*smoothstep(.90,.80,u):0.;
    bank=mix(bank,66.4-25.*(1.-exp(.085*(17.-P.y)))-1.3*sin(P.y*.62+.5),high);
    mist=mix(mist,min(mist,18.),high*smoothstep(41.,62.,P.x));float under=P.x>41.&&high>.5?mist:0.;if(P.x>bank)mist=99.;
    if(s1>18.6&&(P.y<s1||firs(vec2(fx,P.y-s1+1.),128.,12.,11.5,1.)>.5)&&P.y>max(mist,16.+1.5*sin(fx*.2)))INK=0.;
    // great firs standing in it
    float per=176.,x=P.x-go(per)+(ROLL?0.:4.);
    for(int i=0;i<5;i++){
        float f=float(i),c=wrapx(x-(i==0?14.:i==1?29.:i==2?74.:i==3?128.:141.),per),h=i==0?34.:i==1?22.:i==2?30.:i==3?25.:36.;
        if(spruce(vec2(c,P.y-12.)*PIX,h*.86*PIX,f*2.1+1.,0.)>.5&&P.y>max(16.5+stand+1.8*sin(c*.5+f),under))INK=0.;      // no bough hangs out below the hill it stands on
    }
    rig(normalize(vec3(-.35,.25,1.)),1.,0.);
    // the bank on our side lies in its own shade
    float n=ROLL?20.:16.,n1=(P.x-go(512.))/(ROLL?25.6:24.);
    if(P.y<-7.2+5.*pn(n1,n,4.)*pn(n1*2.,n*2.,9.)+1.6*pn(n1*2.,n*2.,6.))INK=0.;
    if(ROLL){
        float c=NX(70.,512.);
        near_(step(abs(c-.02*P.y),4.6+.7*sin(P.y*.35)+3.*exp(-max(P.y+7.,0.)*.35)));
        near_(spruce(vec2(NX(330.,512.),P.y+9.)*PIX,30.*PIX,6.,0.));
    }else{
        float c=P.x-8.+.03*P.y,cut=P.y-7.;                       // the tree he is felling
        float r=5.4+.6*sin(P.y*.35)+3.*exp(-max(P.y+4.,0.)*.4);
        if(abs(c)<r&&c<r-max(0.,4.6-1.5*abs(cut)))INK=0.;
    }
}
// ---- 15. Fort Walla Walla. Moonrise -------------------------------------------------
// A blockhouse over the gate and a wall of logs either side of it, narrow enough to stand
// whole in the moon. q px from the gate. 0 nothing, 1 wood, 2 gate, windows and the shade under the overhang.
int fort15(vec2 q){
    float a=abs(q.x);if(a>18.||q.y>24.||q.y<0.)return 0;
    if(a<4.8&&q.y<6.2)return a<2.1&&q.y<4.8?2:1;
    if(a<7.&&q.y>=6.2&&q.y<11.2)return q.y<7.2||in_(vec2(a,q.y),vec2(3.6,9.2),vec2(1.,1.35))?2:1;
    if(q.y>=11.2&&q.y<15.4&&a<8.4-(q.y-11.2)*1.35)return 1;
    if(pales(q,-17.,-4.8,7.,1.8)||pales(q,4.8,17.,7.,1.8))return 1;
    return ensign(q-vec2(0.,14.),9.,9.,4.4)?1:0;
}
void walla(){
    HIGH=.1;float per=176.;
    INK=stars((P-vec2(64,16))*PIX,.012,7.);SPECK=INK;
    // it comes up behind the team, and they walk in it
    vec2 moon=vec2(ROLL?28.:33.,14.5);
    if(length(P-moon)<21.5){INK=1.;SPECK=0.;}
    float fx=P.x-go(64.),bl=.6+1.2*pn(fx/16.,4.,3.);if(P.y<bl){INK=0.;SPECK=0.;}
    // The fort stands on a ridge above the mist, high enough to leave the team whole.
    // It is black on the moon, and white where the night is behind it.
    float fc=wrapx(P.x-tick(per)-(ROLL?150.:119.),per),foot=ROLL?19.5:1.;bool dark=length(P-moon)>21.5;
    int fw=fort15(vec2(fc,P.y-foot));if(!ROLL&&fc<-8.)fw=0;
    if(ROLL&&P.y<=foot&&P.y>foot-2.6*sqrt(max(0.,1.-fc*fc/484.))){INK=0.;SPECK=0.;}
    if(fw>0){INK=(fw==1)==dark&&(!dark||air()>2.2)?1.:0.;SPECK=0.;}   // and it goes dark behind the hood
    // the lantern's round of light on the road
    vec2 lp=vec2(ROLL?66.:48.,-4.);float ang=atan((P.y-lp.y)*8.,P.x-lp.x);
    float pool=length(vec2((P.x-lp.x)/(ROLL?56.:44.),(P.y-lp.y)/3.9))+.05*sin(ang*5.)+.03*sin(ang*9.+1.);
    if(pool<1.){
        INK=1.;SPECK=0.;RIM=0.;
        if(abs(P.y+4.+.3*sin(P.x*.2))<.9&&pn((P.x-go(256.))/16.,16.,4.)>.5)INK=0.;       // a rut, broken by stones
    }
    if(!ROLL){
        GOAD=false;ox_(0,62.,-1.,0.,0.);
        actor(0,WHO_JONAH,doLantern(idle(0.),1.),43.,-.4,PI);
        actor(1,WHO_ADA,doCradle(idle(2.),1.*beat(1.),0.),31.,-.2,0.);
        CAST[2]=inArms(CAST[1],WHO_IDA,poseAsleep(1.*beat(1.),0.),0.);CASTN=3;
    }else CASTN=1;
    GOAD=ROLL;vec2 lamp=ROLL?vec2(69.,9.+.5*beat(10.)):vec2(0);
    if(!ROLL){vec3 lw=outof(CAST[0],handR(CAST[0]));lamp=vec2(lw.x*PXM+WX,lw.y*PXM-2.6);}
    LANTERN=1.;
    if(rig(normalize(vec3(-.45,.75,.5)),1.,0.)&&PART==1){
        // someone sits up inside with the child, and the lamp draws her on the cloth
        vec2 q=P-vec2(90.4+.5*beat(ROLL?5.:1.),19.6);
        float b=length(q)-1.9;b=min(b,length(q-vec2(1.7,.9))-1.1);
        b=min(b,max(abs(q.x-.4)-1.2+q.y*.62,max(q.y+1.,-q.y-9.)));
        b=min(b,length((q-vec2(-3.3,-3.6))*vec2(1.,1.1))-1.35);
        if(b<0.)INK=0.;
    }
    if(ROLL?in_(P,lamp,vec2(1.3,1.9)):false){INK=1.;RIM=0.;SPECK=1.;}
    if(!ROLL&&length((P-lamp)*vec2(1.,.75))<1.75){INK=0.;RIM=0.;}      // black against the moon, its light is on the road
}
// ---- 16. The Dalles. Mount Hood over the gorge ----------------------------------------
// Mount Hood, cut in four strokes. q px from under the summit, 20 px high.
bool hood(vec2 q,out bool lit){
    float a=abs(q.x),y=q.y,d=20.-y;lit=false;
    float top=q.x<0.?20.*pow(max(0.,1.-a/38.),1.30):20.*pow(max(0.,1.-a/33.),1.55)+1.1*exp(-pow((a-6.5)/1.6,2.));
    if(y>top)return false;
    float arete=.4+.16*d+1.1*sin(d*.62)*sat(d/5.);              // the ridge that parts light from shade
    lit=q.x<arete;
    float g=q.x+.95*d+1.;                                       // a gully in the lit face
    if(d>6.&&abs(g-2.)<.10*(d-6.))lit=false;
    if(top-y<1.9-.10*d&&d<17.)lit=true;                         // the far skyline keeps its snow
    if(y<3.6+2.6*abs(sin(q.x*.33+1.))+1.2*sin(q.x*.21))lit=false; // the forest stops the snow
    return true;
}
bool heap(vec2 p){                                           // a cloud stands up white in the right half of the sky
    const vec3 C[7]=vec3[7](vec3(55,16.5,5.),vec3(65,23.5,7.),vec3(70,35.5,7.),vec3(82,38,8.),vec3(92,36,8.5),vec3(47,15,4.),vec3(105,38,8.5));
    for(int i=0;i<7;i++)if(length(p-C[i].xy)<C[i].z)return true;
    return p.x>68.&&(p.y<34.||p.x>84.);
}
// A cliff of basalt that leans out over the river. q px from the foot of its prow.
bool basalt(vec2 q,out bool cut){
    cut=false;float y=max(q.y,0.),u=q.x+.0095*y*y*(1.-.5*sat(q.x/34.));   // undercut: the higher, the further out
    if(q.y<-1.2||u<-3.||u>50.)return false;
    float h=u<8.?20.6:u<17.?22.:u<27.?20.8:u<34.?14.:u<39.?8.:8.-(u-39.)*.8;                // broken columns, a stair on the far side
    h+=.10*(u-13.)*step(u,34.)*(u<17.?1.:-.6);
    if(u<0.)h=min(3.5,(u+3.)*1.6);                              // fallen blocks at the foot
    if(q.y>h)return false;
    for(int i=0;i<4;i++){                                       // the light gets in between them, less and less on the way down
        float t=i==0?17.8:i==1?19.6:i==2?17.:10.5,b=i==0?1.:i==1?4.:i==2?-.5:-1.,x=i==0?8.:i==1?17.:i==2?27.:34.,k=(q.y-b)/(t-b);
        if(k>0.&&k<1.&&abs(u-x)<(.25+.85*k)*min(1.,(1.-k)*6.))cut=true;
    }
    return true;
}
void dalles(){
    HIGH=1.9;float hz=HIGH*PXM,per=176.;
    INK=heap(P)?1.:0.;bool lit;
    if(hood(vec2(P.x-31.,P.y-hz-1.),lit))INK=lit?1.:0.;
    float fx=P.x-go(64.),low=hz+4.5+1.6*sin(TAU*fx/64.+.8*sin(TAU*fx/32.));     // mist along the far shore
    if(P.y<low)INK=1.;
    if(P.y<hz+.6+1.4*pn(fx/8.,8.,5.))INK=0.;
    if(P.y<hz-.8)INK=1.;                                       // the Columbia
    if(P.y<hz-2.&&P.y>13.){float b=bars(vec2((P.x-go(128.))/16.,hz-P.y),8.,ROLL?16.:4.,2.);if(b<.33)INK=0.;}
    vec2 q=vec2(wrapx(P.x-tick(per)-(ROLL?130.:114.),per),P.y-hz+1.5);bool cut,no;
    // It goes by behind the foot of that cloud, which lies round the wagon.
    float puff=air()-3.6-1.3*abs(sin(P.y*.42+.6))-1.2*sin(P.x*.27);
    if((!ROLL||puff>0.)&&basalt(q,cut)){float bg=INK;INK=cut||(bg<.5&&!basalt(q+vec2(-1.4,.2),no))?1.:0.;}
    if(P.y<-.6+1.2*pn((P.x-go(178.56))/11.16,16.,3.))INK=0.;
    gleam(256.,-4.4,12.,8.,1.5);
    CLEAR=2.;
    if(!ROLL){
        GOAD=false;ox_(0,57.,-1.,0.,0.);
        actor(0,WHO_JONAH,doHat(idle(0.),.36),39.,-.2,PI);
        actor(1,WHO_ADA,idle(3.),31.,-.2,PI);
        actor(2,WHO_IDA,idle(5.),25.,-.3,PI);
        actor(3,WHO_EMMET,poseSit(1.*beat(1.),1.),15.,-.3,PI);
    }
    rig(normalize(vec3(-.35,.25,1.)),1.,0.);
    if(ROLL){near_(spruce(vec2(NX(80.,512.),P.y+9.)*PIX,46.*PIX,4.,0.));near_(rock(vec2(NX(100.,512.),P.y+8.),16.,10.,3.));near_(tuft(vec2(NX(330.,512.),P.y+9.),16.,6.,.1));}
    else near_(max(spruce(vec2(P.x-2.,P.y+9.)*PIX,40.*PIX,4.,0.),tuft(vec2(P.x-10.,P.y+9.),11.,6.,.1)));
}
// ---- 17. Oregon City. Morning ------------------------------------------------------------
// On the road the town goes by one thing at a time. q px from its foot.
bool church17(vec2 q){                                       // 22 px to the tip of the steeple
    float a=abs(q.x);if(q.y<-1.||a>24.)return false;
    if(q.x>0.&&q.x<19.&&q.y<min(9.6,5.+(19.8-q.x)*1.7))return true;
    if(a<3.2&&q.y<12.)return true;
    if(a<4.3&&abs(q.y-11.8)<.8)return true;
    return q.y>=12.&&a<3.3*(1.-(q.y-12.)/10.4);
}
bool mill17(vec2 q){float a=abs(q.x-9.);return q.y>-1.&&((a<9.&&q.y<10.5)||(q.y>=10.5&&q.y<16.5&&a<10.4-(q.y-10.5)*1.25));}
bool rock17(vec2 q){float a=abs(q.x);return q.y>-1.&&q.y<min(18.6+1.1*sin(q.x*.35+1.)+.5*sin(q.x*.9),(23.-a)*2.8);}
void oregon(){
    HIGH=1.9;float hz=HIGH*PXM,per=176.;
    vec2 sun=vec2(ROLL?38.:27.,hz),d=P-sun;
    INK=step(length(d),18.5);
    float an=degrees(atan(d.y,d.x)),ln=length(d);               // the morning opens like a fan
    for(int i=0;i<8;i++){
        float f=float(i),a=11.+22.6*f+5.*(hash(f+3.)-.5)+(ROLL?0.:1.2*sin(TAU*U+f*2.)),w=(i==0?2.4:3.6+2.2*hash(f+9.))*(ROLL?1.:1.+.10*sin(TAU*U+f*4.));
        if(ln>21.&&abs(an-a)<w&&P.x<WX-23.-.4*max(P.y-29.,0.))INK=1.;       // the hood is white enough by itself
    }
    float x=P.x-go(per)+(ROLL?0.:-1.);
    if(P.y<hz+1.+1.8*pn(x/11.,16.,3.))INK=0.;
    if(ROLL){
        float bg=INK,tx=P.x-tick(per),y=P.y-hz;vec2 to=vec2(sign(sun.x-P.x)*.8,1.15);       // what stands on the dark burns along its roofs, towards the sun
        vec2 q=vec2(wrapx(tx,per),y);
        if(church17(q)){INK=bg<.5&&!church17(q+to)?1.:0.;if(in_(q,vec2(8.,4.4),vec2(1.,1.5))||in_(q,vec2(14.,4.4),vec2(1.,1.5)))INK=1.;}
        q.x=wrapx(tx-135.,per);
        if(mill17(q)){INK=bg<.5&&!mill17(q+to)?1.:0.;if(in_(q,vec2(7.5,5.4),vec2(1.5,1.5))||in_(q,vec2(13.5,5.4),vec2(1.5,1.5)))INK=1.;}
        vec2 v=q-vec2(-8.,8.9);float vr=length(v),va=atan(v.y,v.x)+TAU*U*2.;
        if(vr<10.4)INK=1.;                                       // the wheel, black on the white of its water
        if(abs(vr-7.7)<.95||(vr<7.7&&abs(sin(va*3.))*vr<2.3&&abs(sin(va*3.))<.8)||vr<1.9||(vr>8.&&vr<10.4&&abs(sin(va*6.))<.45))INK=0.;
        q.x=wrapx(tx-77.,per);
        if(rock17(q)){
            INK=0.;                                              // the falls: a bright curtain under a dark lip, and the foam it stands in
            float t=q.x<-5.?13.8:q.x<6.?15.6:14.4,d=t-y,w=14.6+.10*d;
            if(d>0.&&abs(q.x)<w-1.5*exp(-d*.9)){
                INK=1.;
                for(int i=0;i<4;i++){                            // threads of dark run down with the water
                    float f=float(i),c=i==0?-10.2:i==1?-5.:i==2?1.2:6.,len=i==0?10.5:i==1?14.:i==2?9.:13.;
                    if(d<len&&abs(q.x-c*(1.+.010*d)-.55*sin(d*.62-TAU*U*14.+f*2.)*sat(d/5.))<.35+.75*(1.-d/len))INK=0.;
                }
            }
            for(int i=0;i<5;i++){float f=float(i),r=2.7+.9*sin(f*2.6)+.35*sin(TAU*U*8.+f*2.);if(length(q-vec2(-15.6+7.8*f,2.4))<r)INK=1.;}
            if(q.y<1.3)INK=0.;
        }
        if(air()<3.)INK=0.;                                      // the hill behind the wagon is still in the night
    }else{
        float bk=wrapx(x-140.,per);if(abs(bk)<26.&&firs(vec2(x,P.y-hz),per,14.,14.,2.)>.5)INK=0.;
        steeple(vec2(wrapx(x-24.,per),P.y-hz));
        house(vec2(wrapx(x-10.,per),P.y-hz),4.,3.5,1.);
        house(vec2(wrapx(x-168.,per),P.y-hz),4.,4.5,2.);
        // the falls, long ropes of water broken as they drop, and a mill that lives by them
        float c=wrapx(x-64.,per),lip=hz+13.5+(c<-7.?-2.:c<6.?0.:-1.2)+.4*sin(c*.9);
        if(c>-24.&&c<26.&&P.y<lip-.4-max(0.,-c-18.)*1.2)INK=0.;
        if(c>-17.-.10*(lip-P.y)&&c<24.&&P.y<lip){
            INK=1.;
            float drop=lip-P.y;                                      // the rock that shows through, now more, now less
            for(int i=0;i<6;i++){
                float f=float(i),at_=i==0?-12.:i==1?-7.3:i==2?-1.:i==3?4.8:i==4?9.6:15.;
                if(drop>1.3&&drop<9.+2.5*hash(f+2.)+(ROLL?0.:2.2)*sin(TAU*U*3.+f*2.2)&&abs(c-at_-.05*drop*sign(at_))<.72)INK=0.;
            }
        }
        for(int i=0;i<4;i++){float f=float(i),u=c+13.-9.*f;if(u*u*.16+(P.y-hz)*(P.y-hz)<4.+1.5*sin(f*4.))INK=0.;}     // rocks at the foot
        if(air()<3.)INK=0.;                                      // they stop short of the hood, and the wheel turns in the clear on its other side
        vec2 m=vec2(wrapx(x-128.,per),P.y-hz);
        if(abs(m.x-4.)<9.&&m.y<11.+max(0.,7.-abs(m.x-4.)*.70)&&m.y>-1.)INK=0.;
        vec2 v=m-vec2(-9.,7.2);float vr=length(v),va=atan(v.y,v.x)+TAU*U*(ROLL?2.:1.);
        if(vr<9.2)INK=1.;
        if(abs(vr-6.6)<.85||(vr<6.6&&abs(sin(va*3.))*vr<2.&&abs(sin(va*3.))<.8)||vr<1.7||(vr>6.&&vr<9.&&abs(sin(va*6.))<.45))INK=0.;
        if(in_(m,vec2(4.,7.5),vec2(1.2,1.7))||in_(m,vec2(9.,7.5),vec2(1.2,1.7)))INK=1.;
    }
    if(P.y<hz)INK=1.;
    if(!ROLL){
        GOAD=false;ox_(0,58.,-1.,0.,0.);
        actor(0,WHO_JONAH,doHat(idle(0.),.36),40.,-.2,PI);
        actor(1,WHO_ADA,idle(3.),31.,-.2,PI);
        actor(2,WHO_IDA,doWave(idle(5.),swell(.0,1.),0.),23.,-.3,PI);
        actor(3,WHO_NELL,idle(6.),116.,-.3,PI);
        actor(4,WHO_EMMET,idle(8.),123.,-.3,PI);
    }
    FALL=vec2(1.1,3.1);                                         // the sun is behind them all
    rig(normalize(vec3(-.35,.25,1.)),1.,0.);
    if(ROLL){near_(post(vec2(NX(84.,512.),P.y+8.),21.,.07));near_(tuft(vec2(NX(94.,512.),P.y+9.),13.,3.,.1));near_(tuft(vec2(NX(330.,512.),P.y+9.),15.,6.,.1));}
}
void shoot(vec2 uv){
    SITE=ARG%100;ROLL=ARG<100||ARG>=200;SECS=ROLL?16.384:4.096;FXLOOP=SECS;
    X=ROLL?U*LAP:0.;P=vec2(uv.x/PIX+64.,uv.y/PIX+16.);
    HIGH=1.;bsCoat=0.;bsPx=PEOPLE_PX=1./PXM;
    SWAY=ROLL?.55*beat(5.)+.35*beat(11.):.2*beat(1.);
    CASTN=0;
    if(ROLL){
        CASTN=3;CAST[0]=goer(WHO_JONAH,0.,41.5,-.9);          // never the same two behind the wagon twice running
        int a=SITE==10||SITE==14?WHO_NELL:SITE==11||SITE==16?WHO_EMMET:WHO_ADA;
        int b=SITE==9||SITE==13?WHO_EMMET:SITE==16?WHO_NELL:WHO_IDA;
        CAST[1]=goer(a,.3,116.,-.3);
        CAST[2]=goer(b,.6,124.,-.5);
    }
#if ON(9)
    if(SITE==9)bridger();
#endif
#if ON(10)
    if(SITE==10)soda();
#endif
#if ON(11)
    if(SITE==11)hall();
#endif
#if ON(12)
    if(SITE==12)snake();
#endif
#if ON(13)
    if(SITE==13)boise();
#endif
#if ON(14)
    if(SITE==14)blue();
#endif
#if ON(15)
    if(SITE==15)walla();
#endif
#if ON(16)
    if(SITE==16)dalles();
#endif
#if ON(17)
    if(SITE==17)oregon();
#endif
}
#include "head.glsl"
