//@ shot 3.2 sharp=.8 hold=.05
//@ shot 3.2 sharp=.7 hold=.05
//@ shot 3.0 sharp=.7 hold=.04
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "fire.glsl"
float SW;vec3 HOOK;
void testWheel(vec3 p,vec3 at,float r,float a,float n){
    vec3 q=p-at;float rr=length(q.xy);
    if(max(rr-r,abs(q.z)-.2)>.35){put(max(rr-r,abs(q.z)-.2),WOOD,q);return;}
    float rim=length(max(abs(vec2(rr-r+.045,q.z))-vec2(.032,.035),0.))-.014;
    vec2 e=rot(a)*q.xy;float k=TAU/n,b=(fract(atan(e.y,e.x)/k)-.5)*k;vec2 s=rr*vec2(cos(b),sin(b));
    float spoke=length(vec2(max(abs(s.x-r*.5)-r*.46,0.),length(vec2(s.y,q.z))))-.032;
    put(min(min(rim,spoke),max(rr-.105+.03*abs(q.z)*4.,abs(q.z)-.17)),WOOD,q);
}
void scene(vec3 p){
    if(SHOT==0){
        fxLantern(p,SW);
        put(-(p.z-.5+.02*sin(p.y*26.)+.03*noise(p.xy*vec2(2.,20.))),80,p);              // a plank wall behind it
        put(sdLimb(p,vec3(-1.5,.06,.0),vec3(1.5,.0,.0),.045,.055),81,p);
        return;
    }
    if(SHOT==1){
        put(p.y+.04*noise(p.xz*3.),80,p);
        fxLantern(p-HOOK-vec3(0,0,-.32),SW);
        // a man-shaped shadow carrying it
        vec3 q=p-HOOK-vec3(.42,-1.22,.05);
        meld(sdLimb(q,vec3(0,.2,0),vec3(.02,1.32,0),.26,.20),81,p,.01);
        meld(sdLimb(q,vec3(.0,1.32,0),vec3(-.40,1.25,-.05),.10,.055),81,p,.08);
        meld(sdSphere(q-vec3(-.02,1.68,0),.13),81,p,.04);
        put(sdCyl(q-vec3(-.02,1.76,0),.27,.014),81,p);put(sdEll(q-vec3(-.02,1.84,0),vec3(.13,.12,.13)),81,p);
        meld(sdLimb(q,vec3(-.1,.3,0),vec3(-.16+.16*sin(T*4.),-.75,0),.13,.07),81,p,.1);
        meld(sdLimb(q,vec3(.1,.3,0),vec3(.12-.16*sin(T*4.),-.75,0),.13,.07),81,p,.1);
        return;
    }
    put(p.y+.04*noise(p.xz*3.),80,p);
    // what is left of a wagon: bed, bows, wheels
    float b=sdBox(p-vec3(0,1.6,0),vec3(2.6,1.6,1.2));if(b>1.){put(b,81,p);return;}
    put(sdBox(p-vec3(0,1.12-.03*p.x*p.x,0),vec3(1.75,.26,.55))-.02+.03*noise(p.xy*5.),81,p);
    for(int i=0;i<4;i++){
        float x=-1.6+1.07*float(i);vec3 q=p-vec3(x+.10*sin(float(i)*2.3)*(p.y-1.2),1.35,0);
        float arch=length(vec2(q.x,length(vec2(q.z,max(q.y,0.)*.52))-.62))-.042;
        if(i==2)arch=max(arch,q.y-.75);                                            // one has burnt through
        put(max(arch,-q.y-.2)*.8,81,p);
    }
    testWheel(p,vec3(-1.25,.72,-.8),.74,.4,12.);testWheel(p,vec3(1.3,.55,-.78),.56,.1,10.);
    put(sdCap(p,vec3(1.7,.6,0),vec3(3.6,.12,-.2),.05),81,p);
}
void shoot(vec2 uv){
    if(SHOT==0){
        SW=fxSwing(T,.20,0.);
        Cam c=lens(vec3(.1,-.30,-1.75),vec3(.0,-.30,0),1.9);vec3 rd=ray(c,uv);
        vec3 at=fxLanternFlame(vec3(0),SW);float k=flicker(3.);
        float t=march(c.ro,rd,.3,6.);
        if(t>0.){
            vec3 p=c.ro+rd*t,n=normal(p,.002),l=normalize(at-p);float px=footprint(t);DEPTH=t;ID=float(M);
            if(M==80){INK=dry(fxLamp(p,n,at,.62,k)*1.25,strokes(p.xy,px,1.5,8.),.8);}
            else if(M==81)INK=fxLamp(p,n,at,.5,k)*1.2;
            else INK=paintFire(n,rd,normalize(vec3(-.5,.6,-.6)),1.,px,.1);
        }
        return;
    }
    if(SHOT==1){
        float x=1.6-T*.75;SW=fxSwing(T,.22,1.)+.05*sin(T*8.);HOOK=vec3(x,1.32+.03*abs(sin(T*4.)),0);
        Cam c=lens(vec3(.2,.8,-4.2),vec3(.2,.98,0),1.7);vec3 rd=ray(c,uv);
        vec3 at=fxLanternFlame(HOOK-vec3(0,0,.32),SW);float k=flicker(3.);
        vec3 s=toScreen(c,at);
        INK=fxGlow(uv,s.xy,.07,.16,k);
        float t=march(c.ro,rd,.3,20.);
        if(t>0.){
            vec3 p=c.ro+rd*t,n=normal(p,.003),l=normalize(at-p);float px=footprint(t);DEPTH=t;ID=float(M);
            if(M==80){INK=dry(fxLamp(p,n,at,1.35,k)*1.7*shadow(p+n*.02,l,.03,length(at-p)-.45,8.),strokes(p.xz,px,1.5,6.),.8);}
            else if(M==81){INK=fxLamp(p,n,at,.8,k)*1.1;}
            else INK=paintFire(n,rd,l,1.,px,.1);
        }
        return;
    }
    Cam c=lens(vec3(1.2-.1*T,.9,-7.4),vec3(.1,2.0,0),1.6);vec3 rd=ray(c,uv);
    float z,px;vec2 q=fxCard(c,vec3(0,1.2,0),uv,z,px);
    vec3 at=vec3(0,2.2,0);
    INK=.0;
    q=fxCard(c,vec3(.3,2.6,3.),uv,z,px);
    fxOver(fxPlume(q,px,T+4.,4.4,.9,1.6,3.6,vec3(-.6,-.8,-.55),0.,.9,4.),z);
    float t=march(c.ro,rd,.5,40.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.004);px=footprint(t);DEPTH=t;
        vec3 l=normalize(vec3(0,3.,2.2)-p);
        if(M==80){INK=dry(2.4*flicker(1.)/(1.+dot(p.xz,p.xz)/14.),strokes(p.xz,px,1.6,5.),.8);ID=1.;}
        else{INK=.0;ID=2.;}
    }
    q=fxCard(c,vec3(-.1,1.1,.0),uv,z,px);FXKEY=1.2;
    fxOver(fxBlaze(q,px,T,3.7,3.0,.26,3.),z+2.);          // behind the ribs
    q=fxCard(c,vec3(-.1,1.0,-.9),uv,z,px);FXKEY=0.;
    fxOver(fxFlame(q-vec2(1.1,-.6),px,T,.7,1.0,.3,8.),z);
    fxSpeck(fxSparks(q-vec2(0,.8),px,T,3.6,1.6,1.9,34,5.),z);
}
#include "head.glsl"
