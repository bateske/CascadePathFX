// What Jonah hunts, and what comes for the wagon at night. Ten strips of sixteen:
// a gallop 0-5, hit 6, down 7, facing left, then the same facing right.
//
// At this size a sprite is a silhouette and two or three cuts of light, so the
// animals are puppets of their own, posed frame by frame in units of one pixel of
// the near size. The far ones are the same puppets further off, with shins,
// antlers and ears thickened until the panel can hold them.
//@ sprite rabbit-far frames=16 size=24,24 anchor=12,21 edge=1 crumb=5 sharp=.6 arg=0
//@ sprite rabbit-near frames=16 size=32,24 anchor=16,21 edge=1 crumb=5 sharp=.6 arg=1
//@ sprite deer-far frames=16 size=32,32 anchor=16,29 edge=1 crumb=5 sharp=.6 arg=2
//@ sprite deer-near frames=16 size=48,40 anchor=24,37 edge=1 crumb=5 sharp=.6 arg=3
//@ sprite bison-far frames=16 size=40,24 anchor=20,21 edge=1 crumb=5 sharp=.6 arg=4
//@ sprite bison-near frames=16 size=52,32 anchor=26,29 edge=1 crumb=5 sharp=.6 arg=5
//@ sprite bear-far frames=16 size=36,24 anchor=18,21 edge=1 crumb=5 sharp=.6 arg=6
//@ sprite bear-near frames=16 size=52,32 anchor=26,29 edge=1 crumb=5 sharp=.6 arg=7
//@ sprite rider-far frames=16 size=40,32 anchor=20,29 edge=1 crumb=5 sharp=.6 arg=8
//@ sprite rider-near frames=16 size=52,40 anchor=26,37 edge=1 crumb=5 sharp=.6 arg=9
#include "core.glsl"
#include "march.glsl"
const int HIDE=80,PALE=81,INKY=82,BONE=83,CLOTH=84;  // and 85, its other half
const int RABBIT=0,DEER=1,BISON=2,BEAR=3,RIDER=4;
int KIND,F;float SIDE,K,THIN;bool FAR;                       // FAR is the smaller of the two sizes

// ---- the puppet --------------------------------------------------------
struct Leg{vec2 a,b,c,d;float z;};             // hip, knee, hock, toe
Leg L[4];vec2 HIP,SHO,NECK,HEAD;float PITCH,NOD;
vec2 turn(vec2 v,float a){float c=cos(a),s=sin(a);return vec2(c*v.x-s*v.y,s*v.x+c*v.y);}
float R(float r){return max(r,THIN);}          // never thinner than the panel can hold
float limb(vec3 p,vec2 a,vec2 b,float z,float ra,float rb){return sdLimb(p,vec3(a,z),vec3(b,z),ra,rb);}
float bow(vec3 p,vec2 a,vec2 b,vec2 c,float z,float ra,float rb){return sdBez(p,vec3(a,z),vec3(b,z),vec3(c,z),ra,rb);}
// Foreleg. bend +1 is a deer's knee, -1 a bear's elbow. foot is absolute.
Leg fore(vec2 sh,vec2 foot,float z,float l1,float l2,float bend){
    Leg l;l.a=sh;l.z=z;vec2 d=foot-sh;float n=length(d);if(n>l1+l2-.05)foot=sh+d/n*(l1+l2-.05);
    l.b=l.c=joint(vec3(sh,0),vec3(foot,0),l1,l2,vec3(bend,.15,0)).xy;l.d=foot;return l;
}
// Hind leg: the stifle forward, the hock back. f.z leans the cannon, + puts the hock behind the toe.
Leg hind(vec2 hip,vec3 f,float z,float l1,float l2,float l3){
    Leg l;l.a=hip;l.z=z;l.c=f.xy+l3*vec2(-sin(f.z),cos(f.z));
    vec2 d=l.c-hip;float n=length(d);if(n>l1+l2-.05){vec2 o=d-d/n*(l1+l2-.05);l.c-=o;f.xy-=o;}
    l.b=joint(vec3(hip,0),vec3(l.c,0),l1,l2,vec3(1,.1,0)).xy;l.d=f.xy;return l;
}
float legD(vec3 p,Leg l,vec4 r,float k){
    return smin(smin(limb(p,l.a,l.b,l.z,r.x,r.y),limb(p,l.b,l.c,l.z,r.y,R(r.z)),k),limb(p,l.c,l.d,l.z,R(r.z),R(r.w)),k*.4);
}

// ---- jackrabbit --------------------------------------------------------
float EAR;
void rabbitPose(){
    const vec2 hip[8]=vec2[8](vec2(-3,4.6),vec2(-4,6),vec2(-4.5,8),vec2(-5,9.5),vec2(-4.5,9),vec2(-3.5,7),vec2(-3,6),vec2(-3.5,2.6));
    const vec2 sho[8]=vec2[8](vec2(2,5.4),vec2(2.6,8.5),vec2(3.4,10.2),vec2(3.8,9.6),vec2(3.4,7),vec2(2.4,5),vec2(-1.,9.5),vec2(3,2.2));
    const vec3 hf[8]=vec3[8](vec3(2.6,0,1.3),vec3(-5,0,.6),vec3(-11,2.5,-.6),vec3(-13,8,-1.2),vec3(-10.5,11,-1.6),vec3(0,2.5,.2),vec3(.5,0,1.3),vec3(-11,1,-1.4));
    const vec2 ff[8]=vec2[8](vec2(4,1.),vec2(6.5,5),vec2(9.5,8),vec2(11.5,6),vec2(7,0),vec2(1.,0),vec2(5,12),vec2(9.5,.5));
    const float er[8]=float[8](1.62,1.85,2.05,2.12,2.05,1.8,1.7,2.0);
    HIP=hip[F];SHO=sho[F];PITCH=atan(SHO.y-HIP.y,SHO.x-HIP.x);EAR=er[F];
    float far2=step(.6,ff[F].y),far3=step(.6,hf[F].y);
    L[0]=fore(SHO,ff[F],-.8,3.4,3.6,1.);L[1]=fore(SHO,ff[F]+vec2(-2.4,.9)*far2,.8,3.4,3.6,1.);
    L[2]=hind(HIP,hf[F],-1.,3.8,4.2,4.4);L[3]=hind(HIP,hf[F]+vec3(2.2,1.,0)*far3,1.,3.8,4.2,4.4);
    HEAD=SHO+vec2(3.6,3.2);NOD=-.2+.3*PITCH;
    if(F==7){HEAD=SHO+vec2(4.4,.1);NOD=0.;}
}
void rabbit(vec3 p){
    vec2 m=(HIP+SHO)*.5+turn(vec2(0,F==0||F==5?2.4:.6),PITCH);
    float d=bow(p,HIP,m,SHO,0.,3.0,2.1);
    d=smin(d,limb(p,HIP,mix(HIP,L[2].b,.6),0.,3.1,2.2),1.);
    d=smin(d,limb(p,SHO,HEAD,0.,1.9,1.7),.8);
    for(int i=0;i<4;i++)d=smin(d,legD(p,L[i],i<2?vec4(1.3,.95,.8,.8):vec4(2.2,1.3,.85,.85),1.),.4);
    vec2 f=vec2(cos(NOD),sin(NOD));
    d=smin(d,limb(p,HEAD,HEAD+f*2.4-vec2(0,.6),0.,2.3,1.4),.4);
    put(d,HIDE,p);
    for(int i=0;i<2;i++){
        float a=EAR+float(i)*.52-.1;vec2 e=HEAD+vec2(-.2-1.2*float(i),1.5);
        put(bow(p,e,e+3.8*vec2(cos(a-.12),sin(a-.12)),e+7.4*vec2(cos(a+.08),sin(a+.08)),float(i)*.8,R(.75),R(.95)),BONE,p);
    }
    put(length(p-vec3(HIP+turn(vec2(-3.4,1.2),PITCH),-1.))-1.9,PALE,p);
}

// ---- the buck ----------------------------------------------------------
void deerPose(){
    const vec3 body[8]=vec3[8](vec3(0,15,.0),vec3(0,14.5,.10),vec3(0,16,.24),vec3(0,18.5,.10),vec3(0,16.5,-.10),vec3(0,14,-.08),vec3(-3,14.6,.56),vec3(1,4.6,.0));
    const vec2 fn[8]=vec2[8](vec2(-3,6),vec2(2,8.5),vec2(9,11),vec2(12,10),vec2(6,0),vec2(-5,0),vec2(6,13),vec2(0,0));
    const vec2 ff[8]=vec2[8](vec2(0,4),vec2(5,7),vec2(6,8),vec2(9,7),vec2(2,0),vec2(-8,2),vec2(8,17),vec2(3,.5));
    const vec3 hn[8]=vec3[8](vec3(5,3,0),vec3(6,0,.4),vec3(-3,0,-.1),vec3(-12,8,-1.),vec3(-10,9,-1.4),vec3(-1,7,-.9),vec3(3,0,.5),vec3(-11,3.6,-1.3));
    const vec3 hf[8]=vec3[8](vec3(1,1.5,-.2),vec3(2,0,.3),vec3(-7,.5,-.4),vec3(-14,11.5,-1.),vec3(-7,7,-1.4),vec3(3,5,-.4),vec3(-2,0,.4),vec3(-12,.8,-1.5));
    const vec3 nk[8]=vec3[8](vec3(4.2,6.2,-.42),vec3(4,6.4,-.40),vec3(4.2,6.6,-.30),vec3(4.8,6,-.30),vec3(5.2,5.6,-.42),vec3(4.8,5.8,-.46),vec3(1,7,.35),vec3(6.5,-1.6,-.12));
    vec3 b=body[F];PITCH=b.z;
    SHO=b.xy+turn(vec2(6,-.3),b.z);HIP=b.xy+turn(vec2(-7,0),b.z);
    L[0]=fore(SHO+vec2(0,-1),vec2(SHO.x+fn[F].x,fn[F].y),-1.4,6.5,7.2,1.);
    L[1]=fore(SHO+vec2(0,-1),vec2(SHO.x+ff[F].x,ff[F].y),1.4,6.5,7.2,1.);
    L[2]=hind(HIP,vec3(HIP.x+hn[F].x,hn[F].yz),-1.5,5.6,6.2,5.8);
    L[3]=hind(HIP,vec3(HIP.x+hf[F].x,hf[F].yz),1.5,5.6,6.2,5.8);
    NECK=SHO+turn(vec2(1.5,2.),b.z);HEAD=NECK+nk[F].xy;NOD=nk[F].z;
}
void deer(vec3 p){
    vec3 q=vec3(p.xy,abs(p.z));
    float d=limb(p,SHO+vec2(-.5,-.3),HIP+vec2(2,.4),0.,3.6,2.5);
    d=smin(d,limb(p,HIP+vec2(.5,.2),HIP+vec2(-1.,-.3),0.,3.2,2.9),2.);
    d=smin(d,limb(p,SHO+vec2(1,.8),HEAD,0.,2.9,1.5),2.);
    for(int i=0;i<4;i++)d=smin(d,legD(p,L[i],i<2?vec4(1.9,1.2,.9,.8):vec4(2.6,1.5,.9,.8),1.),.6);
    vec2 f=vec2(cos(NOD),sin(NOD)),u=vec2(-f.y,f.x);
    d=smin(d,limb(p,HEAD+u*.3,HEAD+f*4.6-u*.4,0.,1.8,R(1.)),.8);
    put(d,HIDE,p);
    put(limb(q,HEAD+u*.8-f*.6,HEAD+u*.9-f*4.4,1.2,R(.7),R(.7)),BONE,p);       // ears, laid back
    // The flag.
    vec2 t=HIP+turn(vec2(-3.4,1.2),PITCH);
    if(F!=7)put(limb(p,t,t+turn(vec2(-2.4,4.2),PITCH*.5),0.,2.3,R(1.)),PALE,p);
    // Antlers: one beam leaning back, one forward, each with a tine inside.
    vec2 c=HEAD+u*1.5;float a=R(.75);
    #define TINE(x0,y0,x1,y1) put(limb(p,c+f*(x0)+u*(y0),c+f*(x1)+u*(y1),0.,a,a*.9),BONE,p)
    #define BEAM(x0,y0,x1,y1,x2,y2) put(bow(p,c+f*(x0)+u*(y0),c+f*(x1)+u*(y1),c+f*(x2)+u*(y2),0.,a,a*.9),BONE,p)
    BEAM(-.4,0.,-5.8,3.2,-5.,9.);TINE(-3.8,3.6,-1.6,8.);
    BEAM(.6,0.,5.2,2.2,5.6,7.6);TINE(3.4,2.4,2.2,6.8);
}

// ---- bison -------------------------------------------------------------
void bisonPose(){
    const vec3 body[8]=vec3[8](vec3(0,14.8,.0),vec3(0,14.3,.06),vec3(0,15.3,.12),vec3(0,16.5,.04),vec3(0,15.6,-.07),vec3(0,14.3,-.08),vec3(-1,14.6,-.29),vec3(-1,7.9,0));
    const vec2 fn[8]=vec2[8](vec2(-4,4),vec2(0,4.5),vec2(6,5),vec2(8,4),vec2(4,0),vec2(-3,0),vec2(-4,1),vec2(3,0));
    const vec2 ff[8]=vec2[8](vec2(1,1.),vec2(4,2),vec2(2,3),vec2(4,1.5),vec2(-1,0),vec2(-8,2.5),vec2(-8,2),vec2(7,1));
    const vec3 hn[8]=vec3[8](vec3(5,1.5,.1),vec3(5,0,.3),vec3(-3,0,-.2),vec3(-9,4.5,-1.),vec3(-7,6,-1.3),vec3(-1,4,-.8),vec3(-6,1,-.6),vec3(5,0,1.));
    const vec3 hf[8]=vec3[8](vec3(1,.5,0.),vec3(1,0,.2),vec3(-6,1,-.5),vec3(-11,7,-1.),vec3(-4,4,-1.3),vec3(3,2.5,-.3),vec3(-1,0,0.),vec3(9,1,1.2));
    vec3 b=body[F];PITCH=b.z;
    SHO=b.xy+turn(vec2(5.5,.5),b.z);HIP=b.xy+turn(vec2(-13,.5),b.z);
    L[0]=fore(SHO+vec2(0,-3),vec2(SHO.x+fn[F].x,fn[F].y),-2.6,5.6,6.2,1.);
    L[1]=fore(SHO+vec2(0,-3),vec2(SHO.x+ff[F].x,ff[F].y),2.6,5.6,6.2,1.);
    L[2]=hind(HIP+vec2(0,-1),vec3(HIP.x+hn[F].x,hn[F].yz),-2.4,4.8,5.,4.8);
    L[3]=hind(HIP+vec2(0,-1),vec3(HIP.x+hf[F].x,hf[F].yz),2.4,4.8,5.,4.8);
    HEAD=SHO+turn(vec2(12.,-3.),b.z*.8);NOD=-1.0+b.z*.6;
    if(F==7){HEAD=SHO+vec2(12.5,-2.6);NOD=-.45;}
}
void bison(vec3 p){
    vec3 c=p-vec3(SHO,0);c.xy=turn(c.xy,-PITCH);
    float d=sdEll(c-vec3(-1.,4.4,0),vec3(7.4,7.8,4.6));                      // the hump
    d=smin(d,sdEll(c-vec3(.3,-.2,0),vec3(6.8,6.2,5.)),3.);
    d=smin(d,limb(p,SHO+turn(vec2(-5,-1.),PITCH),HIP,0.,5.6,3.4),4.);
    d=smin(d,limb(p,SHO+turn(vec2(4,.5),PITCH),HEAD+vec2(-1.5,.5),0.,5.2,3.8),1.5);
    for(int i=0;i<4;i++)d=smin(d,legD(p,L[i],i<2?vec4(2.8,1.9,1.15,1.05):vec4(3.1,1.8,1.05,1.),1.4),1.);
    vec2 f=vec2(cos(NOD),sin(NOD)),u=vec2(-f.y,f.x);
    d=smin(d,limb(p,HEAD,HEAD+f*5.6,0.,3.9,2.1),.8);
    d=smin(d,limb(p,HEAD+f*2.-u*2.5,HEAD+f*3.-u*2.5+vec2(-2.4,-5.6),0.,2.4,R(.5)),.6);     // beard
    put(d,HIDE,p);
    vec2 h=HEAD+vec2(-1.2,1.8);
    put(bow(p,h,h+vec2(4.4,2.2),h+vec2(2.2,6.6),-4.,1.9,R(.9)),PALE,p);        // horn
    vec2 t=HIP+turn(vec2(-2.8,1.6),PITCH);                                   // tail, up like a whip
    if(F==7)put(bow(p,t,t+vec2(-3,0),t+vec2(-5,-4),0.,R(.8),R(1.1)),HIDE,p);
    else{put(bow(p,t,t+vec2(-4,.5),t+vec2(-4.5,4.5),0.,R(.75),R(.75)),HIDE,p);put(limb(p,t+vec2(-4.5,4.5),t+vec2(-5.5,6.5),0.,R(1.2),R(.9)),HIDE,p);}
}

// ---- grizzly -----------------------------------------------------------
void bearPose(){
    const vec3 body[8]=vec3[8](vec3(-4.5,13.5,.0),vec3(-4.5,13,.10),vec3(-4.5,14.5,.17),vec3(-4,15,.02),vec3(-4,14,-.15),vec3(-4.5,13,-.12),vec3(-5,13.5,.84),vec3(-4.2,7.2,0));
    const vec2 fn[8]=vec2[8](vec2(-1,4),vec2(4,4),vec2(9,6),vec2(10,3.5),vec2(5,0),vec2(-4,0),vec2(9.5,13),vec2(8,0));
    const vec2 ff[8]=vec2[8](vec2(3,1),vec2(8,6),vec2(5,3),vec2(6,.5),vec2(0,0),vec2(-8,3),vec2(9,19),vec2(12,1));
    const vec3 hn[8]=vec3[8](vec3(6,1,1.2),vec3(6,0,1.3),vec3(-2,0,.6),vec3(-8,4,-.6),vec3(-8,6,-1.),vec3(0,3,.2),vec3(4.5,0,1.35),vec3(-7,.5,-1.35));
    const vec3 hf[8]=vec3[8](vec3(0,0,1.1),vec3(0,0,1.2),vec3(-7,1,.0),vec3(-11,7,-1.),vec3(-3,3,-.6),vec3(5,1.5,.9),vec3(-1,0,1.35),vec3(-9,2,-1.4));
    vec3 b=body[F];PITCH=b.z;if(FAR)b.xy-=vec2(F==3?2.5:1.,F==6?2.:F==7?-1.6:0.);
    SHO=b.xy+turn(vec2(7.5,.5),b.z);HIP=b.xy+turn(FAR?vec2(-6.5,-1.):vec2(-7.5,-.3),b.z);
    L[0]=fore(SHO+turn(vec2(1,-2),b.z),vec2(SHO.x+fn[F].x,fn[F].y+1.2),-3.,6.2,6.6,-1.);
    L[1]=fore(SHO+turn(vec2(1,-2),b.z),vec2(SHO.x+ff[F].x,ff[F].y+1.2),3.,6.2,6.6,-1.);
    float far2=FAR&&F!=6?.72:1.;                       // drawn up under him, or he runs out of the frame
    L[2]=hind(HIP+vec2(0,-1),vec3(HIP.x+hn[F].x*far2,hn[F].y+1.,hn[F].z),-3.,5.4,5.8,3.4);
    L[3]=hind(HIP+vec2(0,-1),vec3(HIP.x+hf[F].x*far2,hf[F].y+1.,hf[F].z),3.,5.4,5.8,3.4);
    HEAD=SHO+turn(vec2(FAR?10.8:11.5,-.2),b.z*.7);NOD=(FAR?-.2:-.32)+b.z*.5;
    if(F==6){HEAD=SHO+vec2(4.6,4.);NOD=.25;}
    if(F==7){HEAD=SHO+vec2(FAR?9.8:11.5,-.8);NOD=-.1;}
}
// Far off, a bear is his outline: two round ears, a long snout with a pale side, the
// hump standing over a sloping back, and flat feet. All of it a size larger than life.
void bearFar(vec3 p){
    float d=limb(p,SHO,HIP,0.,5.2,5.);
    d=smin(d,limb(p,SHO+turn(vec2(-3.6,3.6),PITCH),SHO+turn(vec2(-.6,4.2),PITCH),0.,5.2,5.4),3.5);
    d=smin(d,limb(p,SHO+turn(vec2(3,-.6),PITCH),HEAD+vec2(-1,-.4),0.,4.6,3.8),1.2);
    for(int i=0;i<4;i++){
        Leg l=L[i];
        d=smin(d,legD(p,l,i<2?vec4(2.9,2.3,2.,1.7):vec4(3.6,2.5,1.8,1.6),1.4),.6);
        d=smin(d,limb(p,l.d,l.d+vec2(3.,F==6?.8:0.),l.z,1.7,1.4),.4);
    }
    vec2 f=vec2(cos(NOD),sin(NOD)),u=vec2(-f.y,f.x);
    d=min(d,length(p-vec3(HEAD,-.8))-4.7);
    d=smin(d,limb(p,HEAD+f*3.-u*1.2,HEAD+f*8.6-u*1.8,-1.,3.7,3.2),.8);
    if(F==6)d=min(d,limb(p,HEAD+f*1.6-u*3.4,HEAD+f*6.-u*6.4,-1.,1.8,1.3));
    d=min(d,length(p-vec3(HEAD+u*5.2-f*3.2,-2.))-2.2);
    d=min(d,length(p-vec3(HEAD+u*5.3+f*2.2,1.))-1.9);
    put(d,HIDE,p);
    put(limb(p,HEAD+f*4.2-u*.8,HEAD+f*7.2-u*1.,-4.,1.35,1.3),PALE,p);
}
void bear(vec3 p){
    if(FAR){bearFar(p);return;}
    float d=limb(p,SHO,HIP,0.,5.3,5.7);
    d=smin(d,length(p-vec3(SHO+turn(vec2(-1.,4.),PITCH),0))-4.5,3.);        // the hump of muscle
    d=smin(d,limb(p,SHO+turn(vec2(3,0),PITCH),HEAD+vec2(-1,0),0.,5.,4.),1.5);
    for(int i=0;i<4;i++){
        Leg l=L[i];
        d=smin(d,legD(p,l,i<2?vec4(2.9,2.2,1.9,1.5):vec4(3.6,2.4,1.6,1.4),1.4),.7);
        if(i<2)d=smin(d,limb(p,l.d,l.d+vec2(2.6,F==6?.8:-.1),l.z,1.5,1.2),.5);
    }
    put(d,HIDE,p);
    vec2 f=vec2(cos(NOD),sin(NOD)),u=vec2(-f.y,f.x);
    put(length(p-vec3(HEAD,-.8))-4.5,BONE,p);
    put(limb(p,HEAD+f*3.4-u*1.2,HEAD+f*6.4-u*1.8,-1.5,2.7,2.),PALE,p);        // the pale snout
    put(length(p-vec3(HEAD+f*7.9-u*1.1,-1.8))-R(1.3),INKY,p);
    if(F==6)put(limb(p,HEAD+f*2.-u*3.,HEAD+f*5.6-u*5.2,-1.,1.6,R(.9)),INKY,p);        // jaw, open
    put(length(p-vec3(HEAD+u*4.5-f*2.6,-2.))-R(1.5),BONE,p);
    put(length(p-vec3(HEAD+u*4.7+f*1.3,1.))-R(1.2),BONE,p);
}

// ---- night rider -------------------------------------------------------
vec2 ROOT,CHEST,FACE;
void riderPose(){
    const vec3 body[8]=vec3[8](vec3(0,15.5,.0),vec3(0,15,.08),vec3(0,16,.13),vec3(0,17,.04),vec3(0,16,-.08),vec3(0,15,-.08),vec3(6,16.5,.72),vec3(0,60,0));
    const vec2 fn[8]=vec2[8](vec2(-4,6),vec2(1,9),vec2(9,11),vec2(13,9),vec2(8,0),vec2(-4,0),vec2(7,16),vec2(4,0));
    const vec2 ff[8]=vec2[8](vec2(0,4),vec2(5,7),vec2(6,8),vec2(10,6),vec2(3,0),vec2(-8,2),vec2(10,21),vec2(8,1));
    const vec3 hn[8]=vec3[8](vec3(6,2,0),vec3(6,0,.4),vec3(-4,0,-.2),vec3(-13,7,-1.),vec3(-11,8,-1.4),vec3(-1,6,-.9),vec3(4,0,.4),vec3(5,0,1.2));
    const vec3 hf[8]=vec3[8](vec3(1,.5,-.2),vec3(1,0,.3),vec3(-9,1,-.6),vec3(-16,10,-1.),vec3(-7,6,-1.3),vec3(4,4,-.4),vec3(-2,0,.4),vec3(9,1,1.2));
    vec3 b=body[F];PITCH=b.z;
    SHO=b.xy+turn(vec2(7.5,0),b.z);HIP=b.xy+turn(vec2(-8,.5),b.z);
    L[0]=fore(SHO+vec2(0,-1.5),vec2(SHO.x+fn[F].x,fn[F].y),-1.8,7.,8.,1.);
    L[1]=fore(SHO+vec2(0,-1.5),vec2(SHO.x+ff[F].x,ff[F].y),1.8,7.,8.,1.);
    L[2]=hind(HIP,vec3(HIP.x+hn[F].x,hn[F].yz),-1.9,6.2,6.8,6.2);
    L[3]=hind(HIP,vec3(HIP.x+hf[F].x,hf[F].yz),1.9,6.2,6.8,6.2);
    NECK=SHO+turn(vec2(2,2.),b.z);HEAD=NECK+turn(vec2(8.6,2.6),b.z*.5);NOD=-.50+b.z*.4;
    if(F==6)HEAD=NECK+vec2(4.5,6);
    ROOT=b.xy+turn(vec2(-1.5,6),b.z);CHEST=ROOT+vec2(4.6,4.6);FACE=CHEST+vec2(3.2,3.);
    if(F==6){ROOT=vec2(-11,17);CHEST=vec2(-16.5,13.5);FACE=vec2(-20.5,11.5);}
    if(F==7){ROOT=vec2(-2,3.2);CHEST=vec2(5.5,3.6);FACE=vec2(10.6,3.);}
}
void hat(vec3 p,vec2 h,float a){
    p.xy=turn(p.xy-h,-a);
    put(bow(p,vec2(-4.6,.3),vec2(0,-1.),vec2(4.8,.1),-.5,R(.8),R(.8)),INKY,p);
    put(limb(p,vec2(-.2,.8),vec2(-.6,2.8),-.5,2.5,1.9),INKY,p);
}
void gun(vec3 p,vec2 a,vec2 b,float z){
    put(limb(p,a,b,z,R(.8),R(.75)),INKY,p);put(limb(p,a,mix(a,b,.25),z,R(1.1),R(.8)),INKY,p);
}
// Far off he lies as if chalked on the ground: arms flung wide, legs apart, the face to
// the sky and the hat rolled away from him. Measured in pixels of the panel.
void bone(inout float d,vec3 p,vec2 a,vec2 b,float ra,float rb){d=min(d,limb(p,a/K,b/K,0.,ra/K,rb/K));}
void fallen(vec3 p){
    float d=1e4;vec2 h=vec2(14.4,4.6);
    bone(d,p,vec2(-6.4,6.4),vec2(1.,7.6),2.5,3.);bone(d,p,vec2(1.4,9.6),vec2(1.8,5.4),1.5,1.5);bone(d,p,vec2(1.,7.8),vec2(5.,8.2),1.3,1.3);
    bone(d,p,vec2(-6.4,7.6),vec2(-12.,10.),1.7,1.4);bone(d,p,vec2(-12.,10.),vec2(-15.8,10.5),1.4,1.2);bone(d,p,vec2(-16.,10.7),vec2(-16.6,12.9),1.2,1.);
    bone(d,p,vec2(-6.4,5.2),vec2(-11.,2.6),1.7,1.4);bone(d,p,vec2(-11.,2.6),vec2(-15.2,1.7),1.4,1.2);bone(d,p,vec2(-15.4,1.7),vec2(-16.6,3.7),1.2,1.);
    bone(d,p,vec2(1.4,10.),vec2(2.2,13.4),1.4,1.2);bone(d,p,vec2(2.2,13.4),vec2(.4,16.6),1.2,1.);
    bone(d,p,vec2(1.8,5.4),vec2(3.2,2.2),1.4,1.2);bone(d,p,vec2(3.2,2.2),vec2(6.6,.6),1.2,1.);
    bone(d,p,h+vec2(-3.3,-.2),h+vec2(0,-.8),.9,1.);bone(d,p,h+vec2(0,-.8),h+vec2(3.2,.2),1.,.9);bone(d,p,h+vec2(-.1,.6),h+vec2(-.3,2.2),2.1,1.7);
    put(d,INKY,p);
    put(length(p-vec3(vec2(6.6,8.9)/K,0.))-2.7/K,INKY,p);put(length(p-vec3(vec2(6.5,8.9)/K,-3.))-1.5/K,PALE,p);
}
void rider(vec3 p){
    if(FAR&&F==7){fallen(p);return;}
    float w=float(F)*TAU/6.,d;
    if(F<7){
        d=limb(p,SHO,HIP,0.,4.4,4.);
        d=smin(d,limb(p,SHO+vec2(1,1),HEAD,0.,3.8,1.9),2.);
        for(int i=0;i<4;i++)d=smin(d,legD(p,L[i],i<2?vec4(2.4,1.4,1.,.9):vec4(3.4,1.8,1.05,.9),1.2),.8);
        vec2 f=vec2(cos(NOD),sin(NOD)),u=vec2(-f.y,f.x);
        d=smin(d,limb(p,HEAD,HEAD+f*6.4,0.,2.1,1.4),.8);
        d=min(d,limb(p,HEAD+u*1.,HEAD+u*3.2-f*1.4,0.,R(.9),R(.7)));
        put(d,HIDE,p);
        // Mane and tail, torn backwards by the speed.
        if(F<6)for(int i=0;i<3;i++){                        // grown into the crest, so no light gets between
            vec2 r=mix(HEAD+u*.8-f*.6,NECK+vec2(.5,2.6),float(i)/2.2);
            put(limb(p,r,r+vec2(-3.2,1.5+.5*sin(w+float(i)*1.3)),0.,2.5,R(.6)),BONE,p);
        }else for(int i=0;i<3;i++){vec2 r=mix(HEAD+u*1.2,NECK+vec2(-1,2.),float(i)/2.5);
            put(bow(p,r,r+vec2(-1.8,1.2),r+vec2(-3.8,.9+.6*sin(w+float(i))),0.,R(1.2),R(.7)),BONE,p);}
        vec2 t=HIP+turn(vec2(-3.6,1.8),PITCH);
        vec2 t2=t+vec2(-9.,-.5+1.2*sin(w)),t3=t+vec2(-13.,-1.5+1.8*sin(w-.8));if(F==6){t2=t+vec2(-4.5,-6);t3=t+vec2(-4,-10);}
        put(smin(bow(p,t,t+vec2(-4,2.5),t2,0.,1.2,1.9),limb(p,t2,t3,0.,1.8,R(.6)),.5),BONE,p);
    }
    d=limb(p,ROOT,CHEST,0.,2.6,2.6);
    if(F<6){
        // Horse and man are one piece of night. He lies along the neck, the cape is down
        // on the horse's back, and only his hat and the rifle in his fist stand free.
        d=smin(d,limb(p,CHEST,NECK+vec2(-1.5,2.4),0.,2.6,2.6),1.5);
        d=min(d,limb(p,ROOT+vec2(.5,-.5),ROOT+vec2(4.2,-3.6),-3.4,2.,1.6));
        vec2 s=CHEST+vec2(-1.,-.2);float a=1.0*sin(w+1.),b=1.5*sin(w-.4);
        d=smin(d,limb(p,s+vec2(-.5,-1.),HIP+vec2(2.,2.6),0.,2.6,3.2),1.2);
        d=smin(d,bow(p,s+vec2(-3.,-2.),s+vec2(-7.,-3.2+a*.6),s+vec2(-12.5,-4.6+b*.7),0.,2.6,R(.7)),2.);
        put(d,CLOTH,p);
        vec2 h=FACE+vec2(-.9,.5);put(limb(p,CHEST+vec2(.6,1.),h,0.,2.2,1.8),INKY,p);
        hat(p,h+vec2(-.2,1.9),.06);
        vec2 g=CHEST+vec2(FAR?9.6:8.8,-1.4),v=vec2(.60,.80);         // butt on the saddle bow, muzzle at the sky
        put(limb(p,CHEST+vec2(.5,-.6),g,-2.6,1.6,1.3),INKY,p);
        put(limb(p,g-v*2.,g+v*2.,-3.,1.3,R(.9)),INKY,p);put(limb(p,g,g+v*13.,-3.,R(.7),R(.62)),INKY,p);
    }else if(F==6){                                          // shot out of the saddle, the horse goes on
        d=min(d,limb(p,ROOT,vec2(-7.5,21.5),-3.,1.9,1.4));d=min(d,limb(p,vec2(-7.5,21.5),vec2(-9.,26.5),-3.,1.4,R(1.)));
        d=min(d,limb(p,ROOT,vec2(-13,22.5),2.,1.9,1.4));d=min(d,limb(p,vec2(-13,22.5),vec2(-15.5,27.),2.,1.4,R(1.)));
        d=min(d,limb(p,CHEST,vec2(-13.5,8.),-2.6,1.4,R(1.)));d=min(d,limb(p,CHEST,vec2(-22.5,17.),2.6,1.4,R(1.)));
        put(d,INKY,p);put(length(p-vec3(FACE,-1.))-2.1,INKY,p);
        hat(p,vec2(-20.,4.6),2.7);
    }else{                                                   // on his back in the grass
        d=min(d,limb(p,ROOT,vec2(-7,9.),-1.6,2.1,1.6));d=min(d,limb(p,vec2(-7,9.),vec2(-10.5,1.4),-1.6,1.6,1.2));
        d=min(d,limb(p,ROOT,vec2(-13,1.4),1.4,1.9,1.1));d=min(d,limb(p,vec2(-13,1.4),vec2(-14,3.6),1.4,1.1,R(.9)));
        d=min(d,limb(p,CHEST,vec2(9.5,7.5),-1.5,1.4,1.));
        put(d,INKY,p);put(length(p-vec3(FACE,-2.))-2.4,PALE,p);
        put(limb(p,ROOT+vec2(1,-1.2),CHEST+vec2(3,-1.4),2.,1.6,2.),CLOTH,p);
        hat(p,vec2(18.,1.6),-.12);
        gun(p,vec2(-20,1.),vec2(-4,.8),-5.);
    }
}

void scene(vec3 p){
    p.x*=SIDE;p/=K;
    if(KIND==RABBIT)rabbit(p);else if(KIND==DEER)deer(p);else if(KIND==BISON)bison(p);else if(KIND==BEAR)bear(p);else rider(p);
    D*=K;
}
void shoot(vec2 uv){
    KIND=ARG/2;FAR=(ARG&1)==0;F=FRAME%8;SIDE=FRAME<8?-1.:1.;
    const float far[5]=float[5](.66,.65,.72,.68,.74);
    K=(ARG&1)==1?(KIND==RABBIT?.9:KIND==DEER?.95:1.):far[KIND];THIN=.78/K;
    if(KIND==RABBIT)rabbitPose();else if(KIND==DEER)deerPose();else if(KIND==BISON)bisonPose();else if(KIND==BEAR)bearPose();else riderPose();
    FOC=1e3;float e=radians(18.);
    vec3 f=vec3(0,-sin(e),cos(e)),u=vec3(0,cos(e),sin(e)),r=vec3(1,0,0);
    vec2 s=uv/PIX+vec2(0,RES.y/16.-3.);                  // soles on the anchor
    if(F==7&&KIND!=DEER&&KIND!=RIDER)s.y-=1.+float(ARG&1);            // room for the outline under a carcass
    vec3 ro=r*s.x+u*s.y-f*60.;
    float t=march(ro,f,10.,110.);
    if(t>0.){
        vec3 p=ro+f*t,n=normal(p,.05),l=normalize(vec3(-.36,.74,-.60));
        l.xy=turn(l.xy,PITCH*SIDE*(KIND==DEER?1.:.7));                  // the cut of light rides with the back
        float k=dot(n,l);
        // One lamp, narrowed to the part that says what the beast is: the hump and the back behind it.
        if(KIND==BEAR){vec2 q=turn(Q.xy-SHO-vec2(0,3),-PITCH);k-=q.x>0.?.004*q.x*q.x:.003*q.x*q.x;}
        // The far bear takes no light on his flank, where a white cut looks like an eye.
        INK=M==PALE?1.:M==BONE||M==INKY?0.:M>=CLOTH?(F<6?0.:step(.45,k)):KIND==RIDER||KIND==RABBIT||(KIND==BEAR&&FAR)?0.:step(KIND==BISON?.84:.80,k);
        ID=float(M-79);DEPTH=t;RIM=FAR&&M==PALE&&(KIND==BEAR||KIND==RIDER)?0.:-1.;
    }
}
#include "head.glsl"
