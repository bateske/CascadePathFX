// The loading screen: the company in white on nothing, drawn the way the game draws it (see tools/studio),
// and a small misfortune the game does not have. Everybody has a layer of their own, road.py lays them over
// each other with one black pixel between, so nobody melts into a wagon as white as they are.
// SHOT 0 is the walk, a quarter of the game's own loop. SHOT 1 is the wheel, T seconds in.
// ARG: 0 the wagon and the team, 1 the one in the lead, 2 to 4 the ones behind, 5 the rear wheel.
#include "core.glsl"
float seconds(){return T;}
float TT;
#define T TT
#include "march.glsl"
#include "beasts.glsl"
#include "people.glsl"

// ---- as in side_a.glsl ----------------------------------------------------
const float PXM=9.,OXS=.92,LAP=4.*4.*OXSTRIDE*OXS,WAGX=95.;
const float HUB2=-11.4,HUB1=11.0,WR2=5.3,WR1=7.1;
vec2 P;vec3 RO,RD;
float cyc(float n,float ph){return sin(TAU*(U*n+ph));}
float SWAY=0.;
float rise(float x){return x*x*(x<0.?.0118:.0100);}
float keel(float x){return x*x*.0062;}
float bowAt(float s,float v){v=sat(v);return s*(s<0.?mix(14.0,20.4,v):mix(14.6,19.0,v))+s*1.3*v*(1.-v)*4.;}
float cloth(vec2 q,out float v){
    float t=fract((q.x+.6)/8.+.5),hem=13.6+keel(q.x)+1.1*(1.-pow(abs(2.*t-1.),2.)),top=26.05+rise(q.x);
    v=(q.y-hem)/(top-hem);q.x-=SWAY*sat(v);
    float a=(q.y-top)*.93,b=hem-q.y,c=(bowAt(-1.,v)-q.x)*.94,d=(q.x-bowAt(1.,v))*.95;
    return smax(max(a,b),max(c,d),2.);
}
float bows(vec2 q,float v){
    float g=0.;q.x-=SWAY*sat(v);
    for(int i=0;i<3;i++){float s=-.50+.50*float(i),x=q.x-bowAt(s,v);g=max(g,step(-.5,x)*step(x,mix(1.9,.45,sat(v*1.25)))*step(v,.93));}
    float m=q.x-bowAt(-1.,v);
    return max(g,step(1.4,m)*step(m,1.4+3.0*sqrt(max(0.,1.-pow(2.2*v-1.18,2.)))));
}
float tyre(vec2 q,float r,float n,float turn){
    float l=length(q);if(l>r)return 0.;
    float k=TAU/n,b=(fract((atan(q.y,q.x)+turn)/k)-.5)*k;
    return max(step(r-1.25,l),max(step(l,1.5),step(abs(l*sin(b)),.52)));
}

// ---- the misfortune -------------------------------------------------------
float SINK=0.;                                      // how far the tail has come down, in radians
vec2 WHEEL=vec2(WAGX+HUB1,WR1);float FLAT=1.,SPIN;  // the wheel: its middle, how upright it is, how it has turned
float tail(float t){                                // falls, knocks twice, is heaved up, and set down on its wheel
    float a=.225,f=sat(t/.24),d=a*f*f;
    if(t>.24){float s=t-.24;d=a*(1.-.30*abs(sin(s*12.))*exp(-s*6.));}
    d=mix(d,-.045,glide(4.05,4.60,t));
    return t<4.95?d:mix(-.045,0.,ease(4.95,5.06,t))+.030*sin((t-5.06)*26.)*exp(-(t-5.06)*7.)*step(5.06,t);
}
const float FAR=40.;                                // pixels it gets away, so that it stays inside the frame
void loose(float t){
    float u=sat(t/1.75),x=FAR*(1.-pow(1.-u,1.8)),hop=5.*abs(sin(min(t,1.05)*TAU/.70))*exp(-t*2.4)*step(t,1.05);
    float fall=glide(1.45,1.95,t),k=1.-.80*fall+.16*sin((t-1.95)*22.)*exp(-(t-1.95)*6.)*step(1.95,t);
    k=mix(k,1.,glide(2.62,3.10,t));
    float back=ease(3.05,4.80,t);x=mix(x,0.,back);
    WHEEL=vec2(WAGX+HUB1+x,WR1*k+hop+.9*(1.-k));FLAT=k;SPIN=x/WR1;
}

// ---- everybody ------------------------------------------------------------
Pose blend(Pose a,Pose b,float k){
    Pose c=a;c.hip=mix(a.hip,b.hip,k);c.low=mix(a.low,b.low,k);c.yaw=mix(a.yaw,b.yaw,k);c.roll=mix(a.roll,b.roll,k);c.lean=mix(a.lean,b.lean,k);c.side=mix(a.side,b.side,k);c.twist=mix(a.twist,b.twist,k);
    c.look=mix(a.look,b.look,k);c.hr=mix(a.hr,b.hr,k);c.hl=mix(a.hl,b.hl,k);c.fr=mix(a.fr,b.fr,k);c.fl=mix(a.fl,b.fl,k);c.toe=mix(a.toe,b.toe,k);c.kr=mix(a.kr,b.kr,k);c.kl=mix(a.kl,b.kl,k);
    c.elbow=mix(a.elbow,b.elbow,k);c.lag=mix(a.lag,b.lag,k);c.hat=mix(a.hat,b.hat,k);return c;
}
float size(int who){float s,h,b,w,k;ppBuild(who,s,h,b,w,k);return s;}
Pose stride(int who,float n,float ph){return poseWalk(U*n+ph,LAP*.6/(n*size(who)));}
const vec3 LEAD=vec3(-8.72,0,-1.1);const float BOY=3.84,ADA=2.88,IDA=4.76;
int WHO;vec3 GOAD;
Body lead(float t,bool roll){
    Pose w=stride(WHO_JONAH,16.,0.);GOAD=vec3(.62,.78,0);if(roll)return stage(WHO_JONAH,w,LEAD,PI);
    float on=glide(.05,.45,t)*(1.-glide(5.35,5.85,t)),turn=PI-PI*glide(.40,.85,t)+PI*glide(5.10,5.55,t);
    Pose a=poseStand(t*1.5);a.hr=vec4(.34,-.22,-.06,0);a.look=vec3(0,.02,0);
    Pose h=a;h.hl=vec4(.10,.36,.12,0);h.elbow=.7;h.look=vec3(0,-.16,.10);          // he has to think about it
    a=blend(a,h,glide(1.2,1.6,t)*(1.-glide(2.7,3.1,t)));a=doAkimbo(a);if(t>1.2&&t<3.1)a=blend(a,h,glide(1.2,1.6,t)*(1.-glide(2.7,3.1,t)));
    GOAD=normalize(mix(vec3(.62,.78,0),vec3(.42,.90,0),on));return stage(WHO_JONAH,blend(w,a,on),LEAD,turn);
}
Body boy(float t,bool roll){
    Pose w=stride(WHO_EMMET,20.,.2);vec3 at=vec3(BOY,0,-.9);if(roll)return stage(WHO_EMMET,w,at,PI);
    float there=(WHEEL.x-WAGX)/PXM+.98,end=(HUB1+FAR)/PXM+.98,run=ease(.62,2.20,t),push=step(3.12,t);
    float x=mix(BOY,end,run);if(t>3.0)x=max(there,3.50);x=mix(x,BOY,glide(5.25,5.70,t));at.x=x;
    float turn=PI-PI*glide(.32,.62,t)+PI*glide(2.12,2.42,t);
    Pose s=poseStand(t*2.);Pose r=poseRun((x-BOY)/1.40);Pose a=blend(w,s,glide(.02,.30,t));a=blend(a,r,glide(.50,.75,t)*(1.-glide(2.0,2.25,t)));
    Pose d=poseStand(0.);d.low=.20;d.lean=1.25;d.side=0.;d.look=vec3(0,-.35,0);d.hr=vec4(.62,.18,-.08,1.);d.hl=vec4(.62,.16,.08,1.);d.fr=vec3(-.22,0,-.12);d.fl=vec3(.16,0,.12);d.hip=vec3(-.18,0,0);d.elbow=.3;d.toe=vec2(.4,0);
    // hands to the ground, up with the rim, and then lean on it and run
    float down=glide(2.20,2.60,t);Pose p=poseRun(-(x-end)/1.40+.1);p.lean=.62;p.hr=vec4(.60,.78+.08*sin(x*4.),-.10,1.);p.hl=vec4(.60,.72+.08*sin(x*4.+2.),.10,1.);p.elbow=.35;p.look.y=.10;
    Pose q=p;q.fr=vec3(-.36,0,-.12);q.fl=vec3(.14,0,.12);q.toe=vec2(.6,0);q.hip=vec3(-.05,-.08,0);q.hr=vec4(.56,.80,-.10,1.);q.hl=vec4(.56,.74,.10,1.);
    if(t>2.15){Pose e=s;e.hr=vec4(.10,.50,-.14,1.);e.hl=vec4(.10,.50,.14,1.);a=blend(e,d,down);a=blend(a,q,glide(2.62,3.10,t));if(t>3.08)a=blend(q,p,glide(3.10,3.30,t));}
    if(t>4.15){Pose e=s;e.lean=.42;e.hr=vec4(.58,.06,-.10,0);e.hl=vec4(.58,-.04,.10,0);e.fr=vec3(-.34,0,-.12);e.fl=vec3(.18,0,.12);e.hip=vec3(-.02,-.05,0);e.elbow=.2;a=blend(blend(q,p,1.),e,glide(4.15,4.36,t));
        Pose f=s;f.hr=vec4(.06,.46,-.20,0);f.hl=vec4(.02,.46,.20,0);f.elbow=.5;f.look.y=.15;a=blend(a,f,glide(4.86,5.04,t));}
    if(t>5.25){Pose f=s;f.hr=vec4(.06,.46,-.20,0);f.hl=vec4(.02,.46,.20,0);f.elbow=.5;f.look.y=.15;a=blend(f,w,glide(5.30,5.85,t));}
    return stage(WHO_EMMET,a,at,turn);
}
Body mother(float t,bool roll){
    Pose w=stride(WHO_ADA,20.,.7);vec3 at=vec3(ADA,0,-.3);if(roll)return stage(WHO_ADA,w,at,PI);
    float near=glide(3.05,3.70,t)*(1.-glide(5.20,5.75,t)),turn=PI-PI*glide(.45,.85,t)+PI*glide(2.70,3.10,t);
    at.x=mix(ADA,2.50,near);Pose s=poseStand(t*1.5+3.);
    Pose o=s;o.hr=vec4(.12,.18,.02,0);o.hl=vec4(.12,.18,-.02,0);o.elbow=.6;o.look=vec3(0,-.05,.06);                          // oh no
    Pose a=blend(w,s,glide(.02,.35,t));a=blend(a,o,glide(.25,.50,t)*(1.-glide(1.7,2.1,t)));if(t>2.1&&t<3.0)a=blend(s,doAkimbo(s),glide(2.1,2.35,t)*(1.-glide(2.65,2.9,t)));
    Pose k=poseWalk((ADA-at.x)/1.20+.25,.55);a=blend(a,k,bump(3.05,3.2,3.5,3.7,t));
    float up=1.-(tail(t)+.045)/.27;Pose h=s;h.hr=vec4(.52,.62+.46*up,-.10,1.);h.hl=vec4(.52,.60+.46*up,.10,1.);h.lean=mix(.85,.10,up);h.low=mix(.22,0.,up);h.hip=vec3(-.16*(1.-up),0,0);h.look=vec3(0,.05+.1*up,0);h.fr=vec3(-.24,0,-.12);h.fl=vec3(.20,0,.12);h.elbow=.3;h.side=0.;
    Pose e=s;e.hr=vec4(.10,.50,-.14,1.);e.hl=vec4(.10,.50,.14,1.);
    if(t>3.55)a=blend(e,h,glide(3.6,3.95,t)*(1.-glide(5.0,5.25,t)));
    if(t>5.25)a=blend(s,w,glide(5.35,5.85,t));
    return stage(WHO_ADA,a,at,turn);
}
Body child(float t,bool roll){
    Pose w=stride(WHO_IDA,24.,.6);vec3 at=vec3(IDA,0,-.5);if(roll)return stage(WHO_IDA,w,at,PI);
    float turn=PI-PI*glide(.62,.95,t)+PI*glide(3.75,4.15,t);
    float scare=sin(PI*remap(.38,.72,t)),joy=abs(sin(PI*remap(4.92,5.52,t)*2.)),arms=max(bump(.30,.45,.75,1.1,t),bump(4.85,4.98,5.45,5.65,t));
    Pose s=poseStand(t*2.);s.hr=mix(s.hr,vec4(.10,.46,-.20,0),arms);s.hl=mix(s.hl,vec4(.04,.46,.20,0),arms);s.elbow=mix(s.elbow,.5,arms);
    float up=.34*scare+.36*joy;s.hip.y+=up;s.fr.y+=up;s.fl.y+=up;s.toe=vec2(.8*min(1.,up*5.));s.look=vec3(0,.05+.2*joy,0);
    Pose p=s;p.hr=vec4(.50,.06,-.05,0);s=blend(s,p,bump(1.5,1.75,2.4,2.8,t));                                                // there it goes
    return stage(WHO_IDA,blend(blend(w,s,glide(.02,.28,t)),w,glide(5.5,5.85,t)),at,turn);
}
float WALKED;Body B;
void scene(vec3 p){
    if(ARG>0){person(p,B);if(ARG==1)goad(p,B,GOAD);return;}
    vec3 q=p;q.x=-q.x;float b=sdBox(q-vec3(6.0,1.05,.2),vec3(4.9,1.2,1.6));if(b>1.){put(b,OXHIDE,q);return;}
    float t=TT;
    for(int i=0;i<4;i++){
        int y=i/2,s=i%2;float sd=oxSeed(y,s),x=3.45+3.02*float(y)+(s==1?.22:0.)+.06*sin(TAU*WALKED/LAP*4.+sd*2.);
        float graze=SHOT==1&&s==0?(y==1?-.62*glide(1.0,1.8,t)*(1.-glide(4.6,5.3,t))+.03*sin(t*9.)*bump(1.8,2.,4.4,4.6,t):.16*bump(.1,.3,.9,1.4,t)):0.;
        bsHead=vec3(0,(s==0?0.:.10)+graze,0);ox((q-vec3(x,0,s==0?-.45:.5))/OXS,WALKED/OXS,OX_WALK,1.,sd);
    }
    put(sdCap(q,vec3(1.6,.62,0),vec3(6.4,.80,0),.055),CHAIN,q);bsHead=vec3(0);
}
void shoot(vec2 uv){
    bool roll=SHOT==0;TT=roll?0.:seconds();float t=TT;WALKED=roll?U*LAP:0.;
    P=vec2(uv.x/PIX+RES.x/16.,uv.y/PIX+RES.y/16.-3.);
    float d=16.,h=.6;FOC=d*PXM*PIX;RO=vec3(-2.7,h,-d);RD=normalize(vec3((P.x-WAGX+2.7*PXM)*PIX,(P.y-h*PXM)*PIX,FOC));
    bsPx=PEOPLE_PX=1./PXM;bsCoat=0.;
    float still=roll?0.:glide(0.,.4,t)*(1.-glide(5.4,5.9,t));SWAY=mix(.55*cyc(8.,0.)+.30*cyc(12.,.3),0.,still);
    if(roll){SPIN=0.;}else{SINK=tail(t);loose(t);}
    if(ARG==5){                                      // the rear wheel, its own piece of dark along with it
        vec2 q=(P-WHEEL)/vec2(1.,max(FLAT,.15));float a=(roll?-TAU*4.*U:0.)+SPIN;
        if(length(q)<WR1){ID=3.;DEPTH=1.;INK=FLAT>.45?tyre(q,WR1,6.,a+.3):step(.38,length(q)/WR1);}
        return;
    }
    if(ARG==0){
        vec2 q=P-vec2(WAGX,0.),hub=vec2(HUB2,WR2);vec2 w=hub+rot(-SINK)*(q-hub);
        float v,c=cloth(w,v);vec2 b=w-vec2(0,keel(w.x));float box=max(abs(b.x-.6)-16.0-.30*(b.y-8.),max(8.6-b.y,b.y-14.0)),gap=length(q-hub)-WR2;
        if(c<1.35){INK=0.;ID=2.;}if(box<0.&&c>1.35){INK=1.;ID=2.;}if(c<0.){INK=1.-bows(w,v);ID=2.;}
        if(!roll&&length(w-vec2(HUB1,WR1))<1.7){INK=1.;ID=2.;}if(!roll&&length(w-vec2(HUB1,WR1))>=1.7&&length(w-vec2(HUB1,WR1))<2.8&&box<0.)INK=0.;   // the bare end of the axle
        if(gap<1.1&&(gap<0.||box<0.)){INK=0.;ID=2.;}if(tyre(q-hub,WR2,4.,roll?-TAU*5.*U:0.)>.5){INK=1.;ID=2.;}
        if(ID>0.)DEPTH=20.;
    }else B=ARG==1?lead(t,roll):ARG==2?boy(t,roll):ARG==3?mother(t,roll):child(t,roll);
    if(P.y<-1.)return;
    vec3 l=normalize(vec3(-.35,.62,-.70));float m=march(RO,RD,8.,26.);if(m<0.)return;
    vec3 p=RO+RD*m,n=normal(p,.01);float sh=shadow(p+n*.02,l,.04,5.,18.),px=footprint(m);
    if(M<20){INK=paintPerson(n,RD,l,sh,px,.28*sh);if(M>9)INK=max(INK,step(-.05,dot(n,normalize(vec3(-.45,.45,-.75)))));}
    else{INK=paintBeast(n,RD,l,sh,px,.03);if(p.z>.02)INK=0.;else if(M==HORN||M==BEASTEYE||(M==OXHIDE&&Q.x>10.&&Q.x<30.))INK=1.;else if(M==OXHIDE)INK=max(INK,step(.12,dot(n,normalize(vec3(-.35,.35,-.75)))));}
    ID=M<20?3.:4.;DEPTH=m;
}
#include "head.glsl"
