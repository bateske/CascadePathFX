//@ shot 3.0 sharp=.7 hold=.05
//@ shot 3.0 sharp=.7 hold=.05
//@ shot 3.4 sharp=.3 hold=.04
//@ shot 2.0 sharp=.5 hold=.04
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "fire.glsl"
const int GROUND=80,DUMMY=81;
float hill(vec2 p){return .05*noise(p*1.3)+.02*noise(p*4.7);}
// Two people with their backs to us, as black as the night behind them.
float hatman(vec2 p,float s){
    p.x*=s;float d=sdLimb(p,vec2(0,-.10),vec2(-.02,-.42),.13,.25);
    d=smin(d,sdLimb(p,vec2(.02,.0),vec2(.13,-.12),.09,.07),.05);
    d=min(d,sdLimb(p,vec2(.03,.02),vec2(.04,.12),.055,.075));
    vec2 b=rot(.16)*(p-vec2(.04,.155));b.y+=.5*b.x*b.x;d=min(d,sdBox(b,vec2(.165,.004))-.009);
    return min(d,max(sdLimb(b,vec2(0,.03),vec2(.0,.10),.085,.07),b.y-.125+.02*cos(b.x*30.)));
}
float bonnet(vec2 p){
    float d=sdLimb(p,vec2(0,-.10),vec2(.0,-.42),.12,.27);
    d=smin(d,sdLimb(p,vec2(-.02,.03),vec2(-.03,.10),.05,.085),.03);
    return min(d,sdLimb(p,vec2(-.04,.09),vec2(-.11,.07),.095,.085));
}
void scene(vec3 p){
    put(p.y-hill(p.xz)+.03,GROUND,p);
    fxHearth(p,.62,1.);
}
void shoot(vec2 uv){
    if(SHOT==2){
        float tilt=glide(.0,.75,U);
        INK=fxGlow(uv,vec2(0,-.55-1.2*tilt),.1,.2,flicker(1.));
        fxOver(fxFlame(uv-vec2(0,-.52-1.3*tilt),PIX,T,.7,.55,0.,1.),1.);
        fxSpeck(fxEmberStars(uv,vec2(0,-.6),remap(-.22,.86,U),T,70,3.),0.);
        return;
    }
    if(SHOT==3){
        fxOver(fxFlame(uv-vec2(-.8,-.4),PIX,T,.10,.13,0.,2.),1.);
        fxOver(fxFlame(uv-vec2(-.5,-.4),PIX,T,.16,.26,0.,3.),1.);
        fxOver(fxFlame(uv-vec2(.3,-.4),PIX,T,.9,.6,.25,4.),1.);
        return;
    }
    Cam c=SHOT==0?lens(vec3(.2,.42,-2.1),vec3(0,.42,0),1.75):lens(vec3(-.1+.1*T,.75,-4.2),vec3(.1,.70,0),1.7);
    vec3 rd=ray(c,uv);
    vec3 at=vec3(0,.45,0);
    float ft,fpx;vec2 fp=fxCard(c,vec3(0,.3,0),uv,ft,fpx);
    float t=march(c.ro,rd,.3,30.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.003),l=normalize(at+fxFireSway(T,1.)*.06-p);
        float px=footprint(t),dl=length(at-p);
        float sh=M==FX_LOG||M==FX_COALS?1.:shadow(p+n*.02,l,.02,dl-.35,10.);
        float f=fxFirelight(p,n,at,SHOT==0?.8:1.5,T,1.)*sh;
        if(M==GROUND){float w=sat(1.9*exp(-length(p.xz)/(SHOT==0?1.1:1.6)))*sh*flicker(1.);INK=dry(w,strokes(p.xz,px,1.6,4.),.8);ID=1.;}
        else {INK=paintFire(n,rd,l,sh*flicker(1.)*(M==FX_STONE?1.1:.9),px,.05);ID=3.;}
        DEPTH=t;
    }
    fxHearthFire(c,uv,vec3(0),.62,.95,.04,T,1.);
    fxSpeck(fxSparks(fp,fpx,T,2.2,.5,0.,26,1.),ft);
    if(SHOT==1){
        vec2 q=uv-vec2(-.62-.02*T,.0+.004*sin(T*1.6)),e=uv-vec2(.58-.02*T,-.05+.004*sin(T*1.4+1.));
        float d=min(hatman(q,1.),bonnet(e)),k=min(hatman(q-PIX*vec2(-1.2,.1),1.),1.);
        float rim=max(fxIn(hatman(q,1.),PIX)*fxIn(-hatman(q+PIX*vec2(1.3,-.2),1.),PIX),fxIn(bonnet(e),PIX)*fxIn(-bonnet(e+PIX*vec2(-1.3,-.2)),PIX));
        INK=mix(INK,0.,fxIn(d,PIX));INK=max(INK,rim*smoothstep(.45,.75,flicker(1.)));
    }
}
#include "head.glsl"
