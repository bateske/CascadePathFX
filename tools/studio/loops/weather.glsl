// WEATHER. Rain and snow, seen from behind the wagon and from the side.
//@ loop chase-storm frames=384 fps=31.25 size=128,48 arg=0 sharp=.8 hold=.05 key=.8,.6
//@ loop side-storm frames=512 fps=31.25 size=128,48 arg=1 sharp=.8 hold=.05 key=-.4,.9
//@ loop chase-snow frames=384 fps=31.25 size=128,48 arg=2 sharp=.8 hold=.05 key=.8,.6
//@ loop side-snow frames=512 fps=31.25 size=128,48 arg=3 sharp=.8 hold=.05 key=-.4,.9
#include "core.glsl"
float TT;
#define T TT
#include "march.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
#include "people.glsl"

bool SNOW,SIDE,FLASH=false;
int STRIKE;                     // the frame on which lightning comes down, once a loop
const float PXM=9.,WAGX=92.,FAR=70.;
const float OXS=.92,LAP=4.*4.*OXSTRIDE*OXS;
const float R1=LAP*7./(TAU*24.),R2=LAP*5./(TAU*24.);
float X;vec2 P;                 // pixels: x from the left, y up from the wheels
ivec2 I;                        // the panel pixel, y down from the top of the strip
float WIND=1.;

float cyc(float n,float ph){return sin(TAU*(U*n+ph));}
float pn1(float x,float n){float i=floor(x),f=x-i;f=f*f*(3.-2.*f);return mix(hash(mod(i,n)+.5),hash(mod(i+1.,n)+.5),f);}

// ---- the company from the side, as in side_a -------------------------------
void wheel(vec3 q,float r,float n,float a){
    float rr=length(q.xy),bd=max(rr-r,abs(q.z)-.12);
    if(bd>.3){put(bd,WG_SPOKE,q);return;}
    vec2 e=rot(a)*q.xy;float k=TAU/n,b=(fract(atan(e.y,e.x)/k)-.5)*k;
    vec2 s=rr*vec2(cos(b),sin(b));
    put(max(abs(rr-r+.070)-.070,abs(q.z)-.05)*.9,WG_SPOKE,vec3(e,q.z));
    put(max(max(abs(s.y)-.046,rr-r+.05),abs(q.z)-.04)*.9,WG_SPOKE,vec3(e,q.z));
    put(max(rr-.15,abs(q.z)-.12)*.9,WG_SPOKE,vec3(e,q.z));
}
void rig(vec3 p,float d,float sway,float wind){
    float bound=sdBox(p-vec3(.1,1.8,0),vec3(2.7,2.0,1.1));
    if(bound>.8){put(bound,WOOD,p);return;}
    wheel(p-vec3(-1.22,R1,-.82),R1,7.,-d/R1);
    wheel(p-vec3(1.30,R2,-.82),R2,5.,-d/R2+.3);
    vec3 b=p-vec3(0,.90,0);b.yz=rot(sway)*b.yz;b.xy=rot(sway*.35)*b.xy;
    vec3 q=b;q.y-=.045*b.x*b.x;
    put(sdBox(q-vec3(0,.27,0),vec3(1.84,.27,.62))*.9,WOOD,vec3(q.xy,.6));
    vec3 u=b-vec3(-2.02,.42,-.35);u.xy=rot(sway*5.)*u.xy;
    put(sdLimb(u,vec3(0),vec3(0,-.30,0),.05,.05),WG_DARK,u);
    put(sdCyl(u+vec3(0,.46,0),.17,.15),WG_DARK,u);
    vec3 c=b-vec3(0,.50,0);c.y/=1.16;
    float bb=sdBox(c-vec3(.08,.78,0),vec3(2.36,1.10,.92));
    if(bb>.2){put(bb,CANVAS,c);return;}
    float solid=wgCloth(c,wind),thick=.03;
    vec2 m=wgMouth(c);float t=fract(c.x/wgBow()+.5);
    float hem=-.10+.085*(1.-pow(abs(2.*t-1.),2.))+.034*c.x*c.x;
    float shell=max(max(abs(solid+thick)-thick,hem-c.y),-max(m.x,1.25-abs(c.x)));
    put(shell*.7,solid<-thick?HOLLOW:CANVAS,c);
}
// The near ox of each yoke. From the side his mate is only a tangle of legs behind him.
const int YOKES=2;
vec3 oxAt(int y){return vec3((SNOW?3.50+3.35*float(y):3.42+3.22*float(y))+.06*sin(TAU*X/LAP*4.+float(y)*4.),0,-.45);}
float oxTilt(int y){return y==0?-.10:-.04;}
void team(vec3 p,float dist){
    float b=sdBox(p-vec3(6.0,1.05,-.2),vec3(4.9,1.2,1.2));
    if(b>1.){put(b,OXHIDE,p);return;}
    for(int i=0;i<YOKES;i++){
        bsHead=vec3(0,oxTilt(i),0);
        ox((p-oxAt(i))/OXS,dist/OXS,OX_WALK,1.,oxSeed(i,0));
    }
    put(sdCap(p,vec3(1.6,.60,0),vec3(6.4,.60,0),.055),CHAIN,p);
    bsHead=vec3(0);
}
vec2 onto(vec3 q){return vec2(WAGX-q.x*PXM,q.y*PXM);}          // the wagon's space, to pixels
vec2 HEADAT[YOKES],NOSE[YOKES];
void posts(){                                                 // where polls and nostrils are, for horns and breath
    for(int i=0;i<YOKES;i++){
        bsHead=vec3(0,oxTilt(i),0);oxPose(X/OXS,OX_WALK,1.,oxSeed(i,0));
        HEADAT[i]=onto(oxAt(i)+vec3(bOut(bPoll),0)*OXS);NOSE[i]=onto(oxAt(i)+beastMuzzle(.56)*OXS);
    }
    bsHead=vec3(0);
}
// Horns are what says ox. A long pair, drawn with two strokes of the pen.
bool horns(vec2 p,float fat){
    for(int i=0;i<YOKES;i++){
        vec3 q=vec3(p-HEADAT[i]-vec2(0.,.8),0);
        float d=min(sdBez(q,vec3(-.4,0,0),vec3(-5.2,-.2,0),vec3(-4.6,5.4,0),1.15,.5),sdBez(q,vec3(.4,0,0),vec3(4.8,.2,0),vec3(3.6,5.8,0),1.15,.5));
        if(d<fat)return true;
    }
    return false;
}
Pose stepWalk(int who,float n,float ph){float s,h,b,w,k;ppBuild(who,s,h,b,w,k);return poseWalk(U*n+ph,LAP*.6/(n*s));}
void troupe(){
    CASTN=3;
    Pose j=stepWalk(WHO_JONAH,16.,0.);j.lean+=SNOW?.26:.40;j.look.y-=.05;j.lag.x-=SNOW?.16:.30;j.wind+=3.*cyc(12.,0.);
    j.hr=vec4(.16,.27,.02,0);j.elbow=.6;
    CAST[0]=stage(WHO_JONAH,j,vec3(-9.36,0,-1.1),PI);
    Pose a=stepWalk(WHO_ADA,20.,.3);a.lean+=.22;a.lag.x-=.12;
    CAST[1]=stage(WHO_ADA,a,vec3(2.62,0,-.3),PI);
    Pose d=stepWalk(WHO_IDA,24.,.6);d.hat=1.;d.lean+=.20;d.lag.x-=.12;
    CAST[2]=stage(WHO_IDA,d,vec3(3.42,0,-.5),PI);
}
// ---- the wagon from behind, as in chase.glsl ------------------------------------
float UQ,LT,TRAV,SWAY,HEAVE;                                  // clocks that close with the loop
const int CLOTH=80,HOLE=81,PLANK=82,RAIL=83,TYRE=84,SPOKE=85,KSKIN=86,KHAIR=87,LAMP=88,PAIL=89;
float GALE=1.,KID=1.,INKY=1.,GEAR=1.;
float HOLEW=0.;                 // 1 when light stands in the mouth and the child is a silhouette
float WZ=0.,WX=0.,WY=0.;              // where the wagon was hit
void tyre(vec3 q,float r,float a,float n){
    float rr=length(q.xy),b=max(rr-r,abs(q.z)-.2);
    if(b>.3){put(b,TYRE,q);return;}
    put(length(max(abs(vec2(rr-r+.05,q.z))-vec2(.042,.02),0.))-.008,TYRE,vec3(rr/r,0,0));
    float an=atan(q.y,q.x)+a,k=TAU/n,u=(fract(an/k)-.5)*k;
    vec2 s=rr*vec2(cos(u),sin(u));
    put(length(vec2(max(abs(s.x-r*.45)-r*.42,0.),length(vec2(s.y,q.z))))-.032,SPOKE,q);
    put(max(rr-.15,abs(q.z)-.07),TYRE,vec3(0));
}
float clEnd(float y,float s){return s>0.?2.02+.34*ease(0.,1.6,y):1.98+.30*ease(0.,1.6,y);}
vec2 clMouth(vec3 c){vec2 q=vec2(c.z,c.y-.88)/vec2(.48,.62);return vec2((length(q)-1.)*.54,atan(q.x,q.y));}
const float BOW=1.05;
float clLoaf(vec3 c){
    float x=c.x,y=max(c.y,0.),h=1.62+(x>0.?.10:.075)*x*x,w=.95+.02*x*x;
    float t=fract(x/BOW+.5),s=4.*t*(1.-t);
    vec2 a=vec2(abs(c.z)/w,y/h);
    float d=(pow(pow(a.x,2.8)+pow(a.y,2.4),.4)-1.)*.8+.055*s
        +GALE*(.012*s*sin(x*2.+LT*6.+y*2.)+.010*sin(x*4.+LT*9.+c.z*3.));
    vec2 m=clMouth(c);float in_=max(m.x,0.);
    float e=(abs(x)-clEnd(c.y,x)-GALE*.022*sin(LT*7.+y*3.+c.z*2.))*.9+(x<0.?.20*exp(-in_*5.):.05);
    return smax(d,e,x>0.?.12:.20);
}
void hero(vec3 p,float roll){
    float b=sdBox(p-vec3(0,1.7,0),vec3(2.7,1.8,1.2));
    if(b>.6){put(b,PLANK,p);return;}
    for(int s=-1;s<=1;s+=2){
        float f=float(s);vec3 q=p-vec3(-1.30,1.12,.95*f);q.z*=f;tyre(q,1.12,roll*TAU*18./5.+.3*f,5.);
        q=p-vec3(1.42,.82,.92*f);q.z*=f;tyre(q,.82,roll*TAU*20./4.+.5*f,4.);
    }
    put(sdBox(p-vec3(0,SNOW||FLASH?1.06:.66,0),vec3(1.95,SNOW||FLASH?.20:.60,.62)),PLANK,p);   // the dark under the box, for the wheels to turn against
    // The body rocks over the axles, the cloth a beat after it.
    vec3 q=p-vec3(0,.95+HEAVE,0);q.yz=rot(SWAY)*q.yz;q.xy=rot(.35*SWAY)*q.xy;
    float up=.05*q.x*q.x;vec3 r=q-vec3(0,up,0);
    put(sdBox(r-vec3(-.05,.24,0),vec3(1.86,.30,.58+.08*r.y))-.02,PLANK,r);
    put(sdBox(vec3(r.x+.05,r.y-.52,abs(r.z)-.66),vec3(1.92,.045,.04))-.015,RAIL,r);
    put(sdBox(r-vec3(-1.95,.52,0),vec3(.04,.045,.64))-.015,RAIL,r);
    put(sdBox(r-vec3(-2.04,.10,0),vec3(.12,.12,.46))-.02,PLANK,r);
    put(sdBox(r-vec3(-2.15,.22,0),vec3(.02,.035,.48))-.015,RAIL,r);
    // Pail under the tail.
    vec3 u=q-vec3(-1.95,-.08,-.34);u.xy=rot(.22*sin(TAU*9.*UQ)+.10*sin(TAU*4.*UQ))*u.xy;
    put(sdCap(u,vec3(0),vec3(0,-.2,0),.03),PLANK,u);
    put(max(length(u.xz)-.14-.15*(u.y+.35),abs(u.y+.36)-.14),PAIL,u);
    // Bonnet.
    vec3 c=q-vec3(0,.50,0);c.yz=rot(.012*sin(TAU*3.*UQ-.6))*c.yz;
    float so=clLoaf(c);vec2 m=clMouth(c);
    float t=fract(c.x/BOW+.5),hem=-.10+.09*(1.-pow(abs(2.*t-1.),2.))+.03*c.x*c.x;
    float sh=max(abs(so+.03)-.03,hem-c.y);
    sh=max(sh,-max(m.x,1.2+c.x));
    put(sh*.75,so<-.035?HOLE:CLOTH,c);
    // Whoever is looking back at us.
    if(KID>0.){
        vec3 h=c-vec3(-2.02,.86+.03*sin(TAU*5.*UQ),.04+.06*sin(TAU*2.*UQ));
        put(sdEll(h,vec3(.18,.23,.20)),KSKIN,h);
        put(sdEll(h-vec3(.07,.10,0),vec3(.20,.24,.29)),KHAIR,h);
        put(sdEll(h+vec3(-.02,.56,0),vec3(.16,.25,.36)),KSKIN,h);
        float w=smoothstep(.55,.62,UQ)*smoothstep(.93,.86,UQ);          // she waves once in a while
        if(w>0.){vec3 e=vec3(-.10,.12+.10*w,-.44-.10*sin(TAU*16.*UQ));put(sdLimb(h,vec3(0,-.45,-.26),e*w+vec3(0,-.45,-.26)*(1.-w),.08,.10),KSKIN,h);}
    }
}
float paintHero(vec3 n,vec3 rd,vec3 l,float sh,float px){
    float k=dot(n,l);
    if(M==KSKIN)return HOLEW>0.?0.:1.;
    if(M==KHAIR||M==PLANK)return 0.;
    if(M==LAMP)return 1.;
    if(M==HOLE)return HOLEW;
    if(M==RAIL)return step(.05,k)*sh*GEAR;
    if(M==PAIL)return step(.3,k)*GEAR;
    if(M==TYRE||M==SPOKE)return WZ>0.?GEAR:0.;
    float t=fract(Q.x/BOW+.5),db=min(t,1.-t)*BOW;
    vec2 m=clMouth(Q);
    float face=smoothstep(-.42,-.30,abs(Q.x)-clEnd(Q.y,Q.x));
    if(Q.x<0.&&face>.5&&m.x<.9){
        // Gathers run out from the drawstring.
        float g=m.y*1.35+.5,gi=floor(g),h=hash(gi+13.),reach=.20+.30*h;
        float ink=step(abs(g-gi-.5),.20*(1.-m.x/reach))*step(abs(gi),2.);
        return step(.0,k)*sh*(1.-ink);
    }
    float y=Q.y/1.7,sw=mix(1.,.35,smoothstep(.1,.5,y)*smoothstep(1.,.6,y));
    float side=sign(t-.5)*(l.x>0.?1.:-1.);
    float ink=step(db,(side>0.?.13:.05)*sw*INKY);
    return step(.12,k+.10*(1.-4.*t*(1.-t)))*sh*(1.-ink);
}

// An ox for the panel, as in chase.glsl. The horns sit on whole pixels and never shimmer.
// q in pixels from between the feet, heading +x.
float steer(vec2 q,float s,float ph){
    float w=TAU*ph,nod=step(.2,sin(2.*w+1.));vec2 p=q/s;
    float d=sdLimb(p,vec2(-4.3,7.6),vec2(1.8,7.7),2.2,2.5);              // barrel
    d=smin(d,length(p-vec2(1.6,8.9))-2.0,1.6);                           // hump
    d=smin(d,length(p-vec2(-4.7,8.4))-1.6,1.2);                          // hips
    vec2 h=vec2(6.2,8.4)-vec2(0.,nod/s);
    d=smin(d,sdLimb(p,vec2(2.6,8.4),h,1.9,1.4),1.);
    d=min(d,sdLimb(p,h,h+vec2(2.3,-2.6),1.4,.95));                       // the face hangs
    for(int l=0;l<4;l++){
        float hind=l<2?1.:0.,sd=(l&1)==0?1.:-1.,f=fract(ph+(hind>0.?0.:.25)+(sd>0.?0.:.5)),t=f<.6?.5-f/.6:-.5+(f-.6)/.4,up=f<.6?0.:sin((f-.6)/.4*PI)*1.2;
        vec2 a=vec2(hind>0.?-4.9:2.4,5.8),e=vec2(a.x+.6*sd+t*4.4,.6+up),m=mix(a,e,.5)+vec2((hind>0.?-.6:.5)+up*.4,0.);
        d=min(d,min(sdLimb(p,a,m,1.15,.8),sdLimb(p,m,e,.8,.7)));
    }
    d=min(d,sdLimb(p,vec2(-6.2,9.2),vec2(-7.2+.4*sin(w*.5),4.6),.5,.6))*s;
    vec2 c=floor(q-floor(vec2(6.6*s,9.2*s)+.5)+vec2(0.,nod));
    if(c.y==0.&&c.x>-3.&&c.x<2.||(c.x==-3.||c.x==2.)&&c.y>0.&&c.y<5.)d=-1.;
    return d;
}
void scene(vec3 p){
    if(!SIDE){hero(p,U);return;}
    vec3 q=p;q.x=-q.x;
    rig(q,X,.022*cyc(8.,0.)+.012*cyc(12.,.3),WIND);
    team(q,X);
    company(p);
}
// Jonah in the weather, facing left, 19 px tall at size 1. He leans on the wind with one
// hand on the crown of his hat and his coat blown out behind him. Returns a distance.
float bentMan(vec2 q,float s,float ph,float lean,float reach){
    q/=s;float w=TAU*ph;q.y+=.35*cos(2.*w);
    vec2 hip=vec2(.8,8.4),sh=hip+vec2(-6.*sin(lean),6.*cos(lean)),hd=sh+vec2(-1.5,2.6);
    float d=sdLimb(q,hip,sh+vec2(.3,-.6),1.9,1.75);
    d=min(d,min(length(q-hd)-1.35,sdLimb(q,sh,hd,.9,.9)));
    vec2 u=normalize(vec2(1.,.06));                                          // the hat, pulled down over his eyes
    d=min(d,sdLimb(q,hd+vec2(-.2,1.5)-u*4.0,hd+vec2(-.2,1.5)+u*3.8,.62,.62));
    d=min(d,sdLimb(q,hd+vec2(-.5,2.4),hd+vec2(.3,3.2),1.5,1.4));
    vec2 el=hd+vec2(6.4,-1.2),ha=hd+vec2(2.4,2.2);                           // elbow out behind: a window you can see the sky through
    d=min(d,min(sdLimb(q,sh+vec2(.8,-.1),el,.85,.62),sdLimb(q,el,ha,.62,.62)));
    float f=.8*sin(TAU*U*22.);
    d=min(d,sdLimb(q,hip+vec2(.2,.6),hip+vec2(4.0+.3*f,-2.6+f),1.9,.9));       // coat tails
    d=min(d,sdLimb(q,hip+vec2(.2,.0),hip+vec2(2.2,-3.6),1.9,1.3));
    for(int i=0;i<2;i++){
        float c=fract(ph+.5*float(i)),x=c<.6?-reach*(.5-c/.6):reach*(.5-ease((c-.6)/.4)),y=c<.6?0.:1.7*sin((c-.6)/.4*PI);
        vec2 e=vec2(.6+x,.7+y),m=mix(hip,e,.5)+vec2(-.8-.5*y,.2);
        d=min(d,min(sdLimb(q,hip,m,1.25,1.0),sdLimb(q,m,e,1.0,.8)));d=min(d,sdLimb(q,e,e+vec2(-1.3,-.1),.75,.6));
    }
    return d*s;
}
// ---- weather, on whole pixels -----------------------------------------------
bool flakes(int n,float falls,int size,float drift,float sway,float seed){
    for(int i=0;i<n;i++){
        float s=float(i),r=hash(s*3.1+seed),k=U*falls+(s+.7*r)/float(n),f=fract(k),pass=mod(floor(k),falls);
        float x0=fract(s*.61803+pass*.3819+.23*hash(s+pass*7.+seed))*(148.+drift)-10.-drift;
        vec2 at=vec2(x0+drift*f+sway*sin(TAU*(f*(1.1+.6*r)+r*5.)),-4.+56.*f);
        ivec2 d=I-ivec2(floor(at));
        if(size==1){if(d==ivec2(0))return true;}
        else if(size==2){if(d.x>=0&&d.x<2&&d.y>=0&&d.y<2)return true;}
        else if(max(abs(d.x),abs(d.y))<=1&&(r>.5?abs(d.x+d.y)<2:abs(d.x-d.y)<2))return true;
    }
    return false;
}
bool rain(int n,int v,int len,int period,float seed){
    int F=FRAME*v;float N=float((SIDE?512:384)*v/period);
    for(int i=0;i<n;i++){
        float s=float(i),r=hash(s*5.7+seed);
        int k=F+int((s+.6*r)/float(n)*float(period)),pass=k/period,h=k-pass*period;
        int u=int(fract(s*.61803+mod(float(pass),N)*.7549+.2*hash(s*2.+mod(float(pass),N)+seed))*19.)*8-28+int(seed)*4;   // lanes eight apart, the two rains four apart: no two ever touch
        if(I.y<=h&&I.y>h-len&&I.x-(I.y>>1)==u)return true;
    }
    return false;
}
// A loose corner of the cloth cracking in the wind. q runs along it from where it is tied.
bool pennant(vec2 q,float len,float wide,float seed){
    float u=q.x/len;if(u<0.||u>1.)return false;
    float y=len*(.24*u*sin(u*5.-TAU*U*24.+seed)+.10*u*u*sin(u*9.-TAU*U*40.))-.10*len*u;
    return abs(q.y-y)<wide*(1.-.75*u)+.5;
}
struct Hit{float t;int m;vec3 p,q,n;};
Hit look(vec2 p){
    vec3 ro=vec3((64.-WAGX)/PXM,1.1,-FAR);FOC=FAR*PXM*PIX;
    vec3 rd=normalize(vec3((p.x-64.)*PIX,(p.y-1.1*PXM)*PIX,FOC));
    Hit h;h.t=-1.;h.m=0;
    if(p.y<-1.||p.y>34.)return h;
    castFor(ro,rd);if(!SNOW)CASTMASK&=6;h.t=march(ro,rd,FAR-3.,FAR+3.);h.m=M;h.q=Q;h.p=ro+rd*h.t;if(h.t>0.)h.n=normal(h.p,.012);return h;
}

// Breath. Each ox lets go of three puffs, and then nothing for a while. It climbs
// close in front of the horns, small, and opens out above them where the sky is black.
bool breath(vec2 p){
    for(int i=0;i<YOKES;i++)for(int k=0;k<3;k++){
        float f=fract(U*8.+float(i)*.45-float(k)*.12)/.64;if(f>1.)continue;
        float r=(1.0+2.1*ease(.15,.8,f)-.25*float(k))*(1.-ease(.70,1.,f));
        vec2 c=vec2(HEADAT[i].x-7.+1.2*sin(f*5.+float(k)*1.7)*f+4.*f*f*f,NOSE[i].y+4.+18.*pow(f,.9)),q=p-c;
        float a=float(k)*2.1+f*2.5;vec2 e=vec2(cos(a),.6*sin(a));
        if(min(length(q+e*r*.35)-r*.80,length(q-e*r*.75)-r*.58)<0.)return true;
    }
    return false;
}
bool cap(int m,vec3 q){return m==CANVAS||m==PHAT||m==PLINEN||m==PCOAT||(m==OXHIDE&&q.x<9.);}
// The cloth from the side: white, with the bows drawn on it as long tapering strokes.
float paintCloth(vec3 n,vec3 q){
    float t=fract(q.x/wgBow()+.5),db=min(t,1.-t)*wgBow(),y=q.y/1.45;
    float side=t<.5?1.:.25;
    if(abs(q.x)<1.35&&db<(.17*smoothstep(-.1,.9,y)+.02)*side)return 0.;
    if(q.x>1.35&&q.x<1.62&&y>.25-.0*q.x)return 0.;                      // the shadow behind the hood
    return 1.;
}
// Three or four bent stalks, thin and long, with a seed head left on one of them.
float weed(vec2 q,float h,float seed){
    float d=9.;if(abs(q.x)>h||q.y>h*1.1||q.y<-1.)return d;
    for(int i=0;i<3;i++){
        float f=float(i),r=hash(f*3.7+seed*5.1),H=h*(.55+.45*r),v=q.y/H;if(v>1.)continue;
        float x=(f-1.)*3.+(.34+.22*(f-1.)+.05*sin(TAU*U*9.+f*2.+seed))*H*v*v;
        d=min(d,abs(q.x-x)-mix(.75,.5,v));
        vec2 e=vec2((f-1.)*3.+(.34+.22*(f-1.)+.05*sin(TAU*U*9.+f*2.+seed))*H,H);
        if(i==1)d=min(d,sdLimb(q,e-vec2(1.6,2.6),e+vec2(.4,.2),1.25,.7));
    }
    return d;
}
void sideSnow(){
    float base=10.;P.y-=base;
    WIND=1.;INK=0.;
    float hz=10.4+7.6*(1.-ease(5.,23.,P.x))+3.*pow(sat((P.x-84.)/44.),1.5);
    if(flakes(40,2.,1,20.,2.,1.)||flakes(24,3.,2,26.,3.,2.)){INK=1.;SPECK=1.;}
    if(P.y<hz){INK=1.;SPECK=0.;}
    // ruts
    float gx=P.x-U*LAP*PXM;
    float e1=.35*sin(gx*.31)+.3*sin(gx*.13),x1=P.x-80.,x2=P.x-76.;
    if(x1>0.&&abs(P.y+.7+.035*x1-e1*.5)<min(1.,x1*.2)+.012*x1)INK=0.;
    if(x2>0.&&abs(P.y+4.2+.06*x2-e1*.6)<min(1.2,x2*.12)+.012*x2)INK=0.;
    // two long edges the wind has cut in the snow, and once in a while dead grass close to the lens
    for(int i=0;i<2;i++){
        float f=float(i),x=mod(gx-(i==0?20.:104.)+82.,LAP*PXM)-82.,v=x/(i==0?15.:11.);
        if(P.x<74.&&abs(v)<1.&&abs(P.y+(i==0?5.6:3.2)-1.3*v*v+.6*v)<1.05*(1.-v*v))INK=0.;
    }
    float d=weed(vec2(mod(P.x-floor(512.*U+.5)-300.+256.,512.)-256.,P.y+11.),14.,0.);if(d<1.2)INK=1.;if(d<0.)INK=0.;
    Hit h;float th=2.3+.5*sin(P.x*.5)+.3*sin(P.x*.23),bg=INK;bool snow=false;
    for(int k=0;k<2;k++){
        h=look(P-vec2(0,k==0?0.:th));
        if(k==0&&h.t>0.)break;
        if(k==1){snow=h.t>0.&&cap(h.m,h.q)&&P.y>6.;h.t=-1.;}
    }
    if(snow){INK=1.;SPECK=0.;ID=5.;DEPTH=90.;}
    if(h.t>0.){
        M=h.m;Q=h.q;SPECK=0.;
        if(M==CANVAS){INK=paintCloth(h.n,Q);RIM=-1.;}else INK=0.;
        if(M==WG_SPOKE)INK=h.p.y>.98?1.:1.-bg;
        ID=2.+(M<10?0.:M<20?1.:2.);DEPTH=h.t;
    }
    float over=step(P.y,hz);
    if(breath(P)&&P.y>hz-.5&&(h.t<0.||h.m>9)){over=1.;INK=1.;SPECK=0.;RIM=0.;ID=7.;DEPTH=2.;}
    if(horns(P,0.)){INK=1.-over;RIM=0.;SPECK=0.;ID=6.;DEPTH=1.;}
    if(P.y>0.&&(h.t<0.||h.m>29)&&flakes(9,4.,3,30.,3.5,3.)){INK=1.;SPECK=1.;}
}
// The ceiling. High over the road ahead, down on the wagon like a lid, and all along it
// the wind tears rags out of the cloud and trails them off to the right.
float lid(float x){
    float y=21.5-10.5*ease(60.,78.,x)+7.5*ease(105.,117.,x);
    return y+.9*sin(x*.11+TAU*U)+.5*sin(x*.23+2.-TAU*U*2.);
}
bool ceilingRag(vec2 p){
    for(int i=0;i<7;i++){                                   // rags: hooked wedges, broad where they hang on
        float f=float(i),x=mod(f*25.+9.*hash(f+2.)+175.*U,175.)-24.,h=(2.5+2.5*hash(f+6.))*(x>60.&&x<112.?.6:1.),d=lid(x)-p.y;
        if(d<0.||d>h)continue;
        float v=d/h,c=x+9.*v*v;
        if(p.x>c-2.6*(1.-v)&&p.x<c+4.5*(1.-v)*(1.-v)+.5)return true;
    }
    return false;
}
bool ceiling(vec2 p){return p.y>lid(p.x)||ceilingRag(p);}
// Far off, a crooked thread from the top of the picture to the ground, and one branch.
float bolt(vec2 p){
    const vec2 K[8]=vec2[8](vec2(37,40),vec2(41,32),vec2(38,28),vec2(43,21),vec2(41,17),vec2(46,10),vec2(45,6),vec2(47,0));
    float d=9.;for(int i=0;i<7;i++)d=min(d,sdLimb(p,K[i],K[i+1],.9-.05*float(i),.85-.05*float(i)));
    return min(d,min(sdLimb(p,K[2],vec2(32,24),.7,.6),sdLimb(p,vec2(32,24),vec2(31,20.5),.6,.4)));
}
// Everything of the storm above the road: sky and company at p.
float stormy(vec2 p){
    bool dark=ceiling(p);float bg=dark?0.:1.,v=bg;
    if(FLASH)v=1.;
    ID=0.;DEPTH=1e4;RIM=0.;
    Hit h=look(p);
    if(h.t>0.){
        M=h.m;Q=h.q;v=0.;
        if(M==CANVAS){v=paintCloth(h.n,Q);RIM=-1.;}
        if(M==WG_SPOKE)v=h.p.y>.98?1.:1.-bg;
        if(FLASH)v=0.;
        ID=2.+(M<10?0.:M<20?1.:2.);DEPTH=h.t;
    }
    if(p.y>8.){
        vec2 q=p-vec2(WAGX+17.,27.);bool rag=pennant(q,16.,1.7,0.);
        if(!rag&&(pennant(q+vec2(0,1.2),16.,1.7,0.)||pennant(q-vec2(0,1.2),16.,1.7,0.))&&h.t<0.)v=0.;
        if(rag&&(h.t<0.||h.m==CANVAS)){v=FLASH?0.:1.;ID=2.;DEPTH=60.;RIM=0.;}
    }
    if(horns(p,0.)||bentMan(p-vec2(9.5,0.),1.,U*16.,.42,LAP*PXM*.6/16.)<0.){v=0.;ID=4.;DEPTH=1.;RIM=0.;}
    return v;
}
// What the wet road gives back: only what is solid, each thing in one piece. q.x is in
// pixels, q.y the height of the thing mirrored.
float glass(vec2 q){
    Hit h=look(q);float d=h.t>0.&&h.m>=30&&h.m!=CHAIN&&q.y>4.5&&q.y<11.4?-1.:9.;                // the oxen
    for(int i=0;i<YOKES;i++){                                                       // with a level back, on two stout pairs of legs
        float x=onto(oxAt(i)).x;d=min(d,max(abs(q.y-11.)-2.1,abs(q.x-x)-10.));
        d=min(d,min(sdLimb(q,vec2(x-5.6,1.4),vec2(x-5.6,6.5),1.7,2.6),sdLimb(q,vec2(x+6.5,1.4),vec2(x+6.5,6.5),1.7,2.6)));
    }
    d=min(d,max(abs(q.y-10.6)-2.5,abs(q.x-WAGX)-16.));                              // the bed of the wagon
    d=min(d,length(q-onto(vec3(1.30,R2,0)))-R2*PXM);                                // on two wheels, plain and dark
    d=min(d,length(q-onto(vec3(-1.22,R1,0)))-R1*PXM);
    d=max(d,q.y-13.1);
    vec2 m=q-vec2(9.5,0);                                                           // the man in his coat, his wife, the child
    d=min(d,min(sdLimb(m,vec2(.6,1.5),vec2(1.6,7.6),1.6,3.1),sdLimb(m,vec2(1.2,8.),vec2(-1.8,15.),2.7,1.8)));
    m=q-onto(vec3(-2.62,0,0));d=min(d,min(sdLimb(m,vec2(.3,1.5),vec2(0,8.),2.7,2.),sdLimb(m,vec2(0,8.),vec2(-1.,15.),2.,1.6)));
    m=q-onto(vec3(-3.42,0,0));d=min(d,min(sdLimb(m,vec2(0,1.5),vec2(0,6.),2.,1.6),sdLimb(m,vec2(0,6.),vec2(-.4,10.),1.6,1.5)));
    return d;
}
void sideStorm(){
    float base=11.;P.y-=base;WIND=3.2;
    if(P.y<0.){                                            // the road, all water. Two clear rows, then the reflections
        float gx=P.x-U*LAP*PXM,n=LAP*PXM,k=-P.y-2.;
        INK=1.;RIM=0.;ID=0.;
        if(k>0.&&glass(vec2(P.x+(P.x>19.&&P.x<111.?.75:.4)*sin(P.y*1.5+TAU*U*16.)*sat(k*.25),k*1.6))<0.)INK=0.;
        if(P.x>19.&&P.x<111.&&abs(P.y+8.5)<.5&&pn1(gx*9./n+3.,9.)>.57)INK=1.;   // level lines of light where the road breaks them, passing with it
        return;
    }
    INK=stormy(P);bool open=ID==0.;
    int f=FRAME-STRIKE;if(f>=0&&f<8&&open&&bolt(P)<(f>5?-.25:0.)){INK=1.-INK;open=false;SPECK=1.;}
    if(open&&(INK<.5&&rain(20,5,10,80,1.)||rain(8,8,22,128,2.))){INK=1.-INK;SPECK=1.;}
}
// ---- behind the wagon ---------------------------------------------------------
Cam C;vec3 RO,RD,K;vec2 UV,VP,G;    // G in pixels: x from the RIGHT edge, so the road runs towards +x; y down
float DRIFT;
const float ROADP=32.;
Cam stand(vec3 ro,vec2 vp,float foc){
    float b=-atan(vp.y/foc),a=atan(-vp.x*cos(b)/foc);
    return lens(ro,ro+vec3(cos(b)*cos(a),sin(b),-cos(b)*sin(a)),foc,0.);
}
vec3 spot(vec3 w){vec3 s=toScreen(C,w);return vec3(64.-s.x*64.,24.-s.y*64.,s.z);}
// The two yokes at g: 1 hide, 2 the snow on it, 0 neither.
const vec3 YK[2]=vec3[2](vec3(73.,31.,1.10),vec3(91.,29.6,1.02));
int yokes(vec2 g,float snow){
    int v=0;
    for(int i=1;i>=0;i--){
        vec3 w=YK[i];vec2 o=floor(vec2(w.x+DRIFT*(i==0?.8:.6),w.y)+.5),q=vec2(g.x-o.x,o.y-g.y);
        float ph=U*18.+.37*float(i);
        if(steer(q,w.z,ph)<0.)v=1;
        else if(snow>0.&&q.y>7.*w.z&&q.x<5.*w.z&&steer(q-vec2(0.,snow),w.z,ph)<0.)v=2;
    }
    vec3 s=spot(vec3(2.,.9,.3));
    if(v==0&&sdLimb(g,s.xy,vec2(YK[1].x-4.,YK[1].y-6.2),.6,.55)<0.)v=1;
    return v;
}
// March the wagon from o along e. Its paint, or -1 where it is not.
float wagonAt(vec3 o,vec3 e){
    float t=march(o,e,.05,30.);if(t<0.)return -1.;
    int m=M;vec3 q=Q,p=o+e*t,n=normal(p,.01);
    DEPTH=t;M=m;Q=q;WZ=p.z;WX=p.x;WY=p.y;
    if(FLASH)return 0.;
    return paintHero(n,RD,K,1.,.01);
}
void behind(){
    UQ=floor(U*96.+.01)/96.;LT=UQ*2.*TAU;TRAV=ROADP*U;
    SWAY=.030*sin(TAU*3.*UQ+.4)+.016*sin(TAU*8.*UQ+1.);HEAVE=.02*sin(TAU*7.*UQ)+.012*sin(TAU*13.*UQ+2.);
    vec3 ro=vec3(-5.5,1.5,5.95);VP=vec2(-.62,.04);float foc=.95;
    K=normalize(vec3(.40,.45,.6));
    Cam still=stand(ro,VP,foc);
    ro+=vec3(0.,.05*sin(TAU*UQ+1.),.16*sin(TAU*UQ));
    C=stand(ro,VP,foc);RO=ro;RD=ray(C,UV);FOC=foc;
    G=vec2(64.,24.)-UV/PIX;
    DRIFT=64.*(toScreen(still,vec3(0)).x-toScreen(C,vec3(0)).x);
}
void ground(out vec3 g,out float d,out vec2 w,out float pz){
    d=1e4;g=vec3(0);w=vec2(0);pz=1.;if(RD.y>-1e-4)return;
    float t=-RO.y/RD.y;g=RO+RD*t;d=min(t*dot(RD,C.f),400.);w=vec2(g.x+TRAV,g.z);pz=d*PIX/C.foc*d/RO.y;
}
// Things that lie on the ground and slide by with it: long lens shapes, thin at both
// ends. n of them between z0 and z1, L metres long either way. Pixels, inside below 0.
float drifts(int n,float z0,float z1,float L,float fat,float seed){
    float d=9.;
    for(int i=0;i<n;i++){
        float f=float(i),x=mod(ROADP/float(n)*(f+.6*hash(f+seed))-TRAV+5.,ROADP)-5.,z=mix(z0,z1,fract(f*.618+seed*.37));
        vec3 s=spot(vec3(x,0.,z));if(s.z<.8)continue;
        float k=64.*C.foc/s.z,u=(G.x-s.x)/(L*k);if(abs(u)>1.)continue;
        d=min(d,abs(G.y-s.y+.10*k*(u*u-.4)*L+.35*u)-fat*min(1.3,k*.11)*ease(32.,36.5,s.y)*(1.-u*u));
    }
    return d;
}
// A mother with a child by the hand, walking away from us in the ruts. q in pixels from
// her feet, forward is +x, y up. She is 18 px tall.
float mother(vec2 q){
    float w=TAU*U*20.,b=.4*cos(2.*w),d=9.;q.y+=b;
    vec2 hip=vec2(0.,8.2),sh=hip+vec2(1.3,4.6),hd=sh+vec2(1.1,3.5);
    d=sdLimb(q,hip,vec2(-.5+.6*sin(w),2.8),1.5,2.9);                      // skirt
    d=min(d,sdLimb(q,vec2(-1.2,3.4),vec2(-3.6-.5*sin(w*.5),2.2),1.6,.8));     // its hem blown back
    d=max(d,1.4+.4*sin(q.x*1.3+w)-q.y);
    d=min(d,sdLimb(q,hip+vec2(0.,.4),sh,1.7,1.75));                          // shawl
    d=min(d,sdLimb(q,sh,hd,.8,.8));
    d=min(d,sdLimb(q,hd-vec2(.7,.1),hd+vec2(1.5,-.2),1.9,1.35));             // bonnet
    for(int i=0;i<2;i++){float c=sin(w+PI*float(i));d=min(d,sdLimb(q,vec2(-.6+1.9*c,.7+b),vec2(.6+1.9*c,.6+b),.75,.6));}
    // the child, a step behind, leaning on the hand that pulls her
    vec2 o=q+vec2(10.6,b);float v=TAU*U*26.;o.y+=.4*cos(2.*v);
    vec2 h=vec2(0.,5.),t=vec2(1.8,8.2),e=t+vec2(.8,2.1);
    d=min(d,sdLimb(o,t,h+vec2(-.6,-1.2),1.2,2.1));
    d=min(d,sdLimb(o,e-vec2(.5,0.),e+vec2(.8,-.1),1.6,1.2));
    for(int i=0;i<2;i++){float c=sin(v+PI*float(i));d=min(d,sdLimb(o,h+vec2(-.2,-1.6),vec2(-.4+1.7*c,.8+.8*max(0.,cos(v+PI*float(i)))),.8,.75));}
    return min(d,sdLimb(q,sh+vec2(-.8,-1.2),vec2(-8.6,8.0),.75,.6));
}
const vec2 MAN=vec2(113.,31.);
float jonahAhead(vec2 g){return bentMan(vec2(MAN.x+floor(DRIFT*.5+.5)-g.x,MAN.y-g.y),.86,U*16.,.36,3.6);}
void chaseSnow(){
    GALE=.5;GEAR=0.;behind();INK=0.;
    float x=128.-G.x,y=G.y;
    float hz=21.4-9.4*(1.-ease(8.,36.,x))-1.2*(1.-ease(30.,64.,x))-1.6*pow(sat((x-98.)/30.),1.5);
    if(flakes(46,2.,1,20.,2.,1.)||flakes(28,3.,2,24.,3.,2.)){INK=1.;SPECK=1.;}
    bool land=y>hz;
    if(land){INK=1.;SPECK=0.;}
    vec3 g;float d,pz;vec2 w;ground(g,d,w,pz);
    if(d<12.&&g.x<-1.0){                                              // the wheels leave two dark cuts behind them
        float e=.05*sin(w.x*TAU/ROADP*5.)+.04*sin(w.x*TAU/ROADP*11.);
        for(int i=0;i<2;i++)if(abs(g.z-(i==0?.95:-.95)+e)<max(.24,pz*.70))INK=0.;
    }
    if(land&&g.x>-1.||g.z>2.2){if(drifts(3,3.,5.,1.5,1.1,1.)<0.||drifts(2,7.6,12.,1.8,1.1,4.)<0.)INK=0.;}
    if(land&&jonahAhead(G)<0.){INK=0.;ID=6.;DEPTH=30.;}
    for(int i=0;i<YOKES;i++){vec3 o=YK[i];HEADAT[i]=vec2(135.-o.x-8.6*o.z,0.);NOSE[i]=vec2(0.,48.-o.y+5.4*o.z);}
    if(!land&&breath(P)){INK=1.;SPECK=0.;}
    int k=yokes(G,1.9);
    if(k>0){INK=k==1?0.:1.;SPECK=0.;ID=4.;DEPTH=20.;}
    float th=(2.2+.4*sin(x*.45))/(64.*C.foc);
    float v=wagonAt(RO,RD);
    if(v>=0.){INK=v;SPECK=0.;ID=3.;RIM=M==CLOTH?-1.:0.;if(M==CLOTH&&INK<.5&&Q.y>1.3||(M==TYRE||M==SPOKE)&&WZ>0.&&WY>1.42)INK=1.;}
    else{
        vec3 e=normalize(RD-C.u*th*dot(RD,C.f));
        if(y<20.&&wagonAt(RO,e)>=0.&&M==CLOTH){INK=1.;SPECK=0.;ID=5.;DEPTH=40.;RIM=0.;}else DEPTH=1e4;
    }
    float q=mother(vec2(G.x-13.,40.-y));
    if(q<0.){INK=0.;SPECK=0.;RIM=0.;ID=7.;DEPTH=1.;}
    if(flakes(7,4.,3,28.,3.5,3.)&&!land){INK=1.;SPECK=1.;}
}
// The storm from behind. One slot of light far ahead under the ceiling, where the team and
// the man stand in ink. Over the wagon the cloud comes down to the ground. All of it lies
// a second time in the wet.
float slotEdge(float x){
    return 6.+18.5*ease(54.,70.,x)+.9*sin(x*.13+TAU*U)+.5*sin(x*.27+2.-TAU*U*2.);
}
bool overcast(vec2 p){                                        // p in screen pixels, y down
    if(p.y<slotEdge(p.x))return true;
    for(int i=0;i<6;i++){
        float f=float(i),x=mod(f*25.+9.*hash(f+2.)+150.*U,150.)-14.,h=2.5+3.*hash(f+6.),d=p.y-slotEdge(x);
        if(d<0.||d>h)continue;
        float v=d/h,c=x+9.*v*v;
        if(p.x>c-2.6*(1.-v)&&p.x<c+4.5*(1.-v)*(1.-v)+.5)return true;
    }
    return false;
}
const float HZ=21.;
void chaseStorm(){
    GALE=2.;GEAR=1.;behind();
    float x=128.-G.x,y=G.y;
    float shore=HZ+.7*sin(x*.09+1.)+.4*sin(x*.21);
    bool wet=y>shore;
    vec2 p=vec2(x,y),m=G;                                     // m: where a mirror image is looked up
    float wob=.8*sin(y*1.3-TAU*U*16.)*sat((y-shore)*.12);
    if(wet)p=vec2(x+wob,HZ-(y-HZ)/1.42);                     // the water draws the light out long
    bool dark=overcast(p),open=!wet;
    INK=FLASH||!dark?1.:0.;
    float ink=FLASH?1.:0.;
    if(wet){
        m=vec2(G.x-wob,G.y);
        if(m.y>35.5+.6*sin(m.x*.7+TAU*U*16.)&&(yokes(vec2(m.x,30.-(m.y-31.)*1.05),0.)>0||jonahAhead(vec2(m.x,31.-(m.y-31.)*1.1))<0.))INK=0.;   // a strip of light left under their feet
        vec3 g;float d,pz;vec2 w;ground(g,d,w,pz);
        if(d<60.){
            vec3 e=ray(C,UV+vec2(wob*PIX,0.));vec3 o=RO-e*RO.y/e.y;e.y=-e.y;
            float v=wagonAt(o,e);if(v>=0.&&(M==CLOTH||M==TYRE&&WX<0.||FLASH))INK=v;
            if(g.x<-1.2&&d<12.){                                      // the ruts are full of water
                float c=.05*sin(w.x*TAU/ROADP*5.)+.04*sin(w.x*TAU/ROADP*11.);
                for(int i=0;i<2;i++)if(abs(g.z-(i==0?.95:-.95)+c)<max(.15,pz*.55)&&pn1(w.x*.75+float(i)*7.,24.)>.34)INK=1.-ink;
            }
        }
        if(y>28.&&(drifts(3,7.6,9.5,2.2,1.5,1.)<0.||drifts(3,3.,5.,1.8,1.2,5.)<0.))INK=dark?1.-ink:INK;
    }
    if(yokes(G,0.)>0||jonahAhead(G)<0.){INK=0.;ID=4.;DEPTH=20.;open=false;}
    float v=wagonAt(RO,RD);
    if(v>=0.){INK=v;ID=3.;RIM=M==CLOTH&&!FLASH?1.:0.;open=false;}else DEPTH=1e4;
    vec2 q=vec2(29.-G.x+DRIFT,8.-y);
    if(pennant(q,17.,1.8,0.)){INK=FLASH?0.:1.;ID=8.;DEPTH=2.;RIM=0.;open=false;}
    int f=FRAME-STRIKE;
    if(open&&f>=0&&f<8&&bolt(vec2(x+18.,(HZ-y)*1.6))<(f>5?-.25:0.)){INK=1.-INK;SPECK=1.;open=false;}
    if(open&&(INK<.5&&rain(28,5,10,80,1.)||rain(10,8,22,128,2.))){INK=1.-INK;SPECK=1.;}
}
void shoot(vec2 uv){
    SNOW=ARG>=2;SIDE=(ARG&1)==1;
    vec2 g=vec2(uv.x/PIX+64.,24.-uv.y/PIX);I=ivec2(floor(g));
    P=vec2(g.x,48.-g.y);
    TT=.65*sin(TAU*U*4.);X=U*LAP;
    STRIKE=SIDE?301:215;FLASH=!SNOW&&FRAME>STRIKE&&FRAME<STRIKE+4;
    wgPx=PEOPLE_PX=1./PXM;bsPx=1.25/PXM;bsCoat=0.;wgThru=1.1;
    troupe();posts();
    if(SIDE){if(SNOW)sideSnow();else sideStorm();}
    else{UV=uv;if(SNOW)chaseSnow();else chaseStorm();}
}
#include "head.glsl"
