//@ shot 3.84 sharp=.6
// Every effect that promises to loop, one per ARG, on a 3.84 s wheel. Frame 0
// and frame 120 of each must be the same picture. ARG 21 is motes in a beam, which
// do not loop, 22 a flash frame at 1 s. Both are here only to be looked at.
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "fire.glsl"
void scene(vec3 p){put(p.y,80,p);}
void shoot(vec2 uv){
    FXLOOP=3.84;INK=0.;vec2 q=uv+vec2(0,.42);vec3 l=vec3(-.7,.5,.3);
    if(ARG==0)fxOver(fxFlame(q,PIX,T,.6,.7,.1,1.),1.);
    if(ARG==1)fxOver(fxBlaze(q,PIX,T,1.2,.7,.2,1.),1.);
    if(ARG==2)fxSpeck(fxSparks(q,PIX,T,.9,.5,.2,30,1.),1.);
    if(ARG==3)fxOver(fxPlume(q/.2,PIX/.2,T,4.,.12,.5,.6,l,0.,1.,1.),1.);
    if(ARG==4)fxLight(fxWisp(q,PIX,T,.8,.03,.1,1.),1.);
    if(ARG==5)fxLight(fxBreath(uv+vec2(.3,0),PIX,T,1.92,vec2(.5,.05),1.),1.);
    if(ARG==6)fxOver(fxDust(q+vec2(.6,0),PIX,T,1.3,.4,l,0.,1.,1.),1.);
    if(ARG==7)fxScratch(fxRain(uv,T,.4,.9,1.));
    if(ARG==8)fxLight(fxRainHits(uv,T,-.45,-.1,.7,1.),1.);
    if(ARG==9)fxSpeck(fxDrips(uv,PIX,T,vec2(-.6,.3),vec2(.6,.3),.05,.6,1.5,12,1.),1.);
    if(ARG==10)fxSpeck(fxSnow(uv,T,-1.2,.6,1.),1.);
    if(ARG==11)fxLight(fxSpindrift(uv+vec2(.6,0),PIX,T,1.2,.3,1.),1.);
    if(ARG==12)fxOver(fxTornado(q,PIX,T,.8,.5,.2,.4,l,0.,1.,1.),1.);
    if(ARG==13)fxSpeck(fxSpray(q*1.5,PIX*1.5,T,vec2(-1.2,3.),.6,.04,40,1.),1.);
    if(ARG==14)fxLight(fxPour(uv*1.5-vec2(-1.,.5),PIX*1.5,T,2.,1.4,.7,30,1.),1.);
    if(ARG==15)fxLight(fxGodRays(uv,vec2(.2,.6),9.,1.3,T,1.),1.);
    if(ARG==16)fxLight(fxDeepLight(uv,.4,.3,.9,T,1.),1.);
    if(ARG==17)fxOver(fxRag(uv+vec2(.6,0),PIX,T,1.1,.3,.8,1.),1.);
    if(ARG==18)fxOver(fxTatters(uv-vec2(-.8,.3),PIX,T,1.2,.7,.6,1.),1.);
    if(ARG==19)INK=step(length(uv),.3*flicker(T,1.)+.1*fxSwing(T,1.,2.));
    if(ARG==21){float b=step(abs(uv.x-.5*uv.y),.35);fxSpeck(fxMotes(uv,T,.2,3.)*b,1.);}
    if(ARG==22){float d=length(uv)-.3;INK=d<0.?mix(.12,.9,step(.1,uv.x)):.0;INK=fxFlashFrame(INK,flash(T,1.));}      // the dark side of a ball burns out
    if(ARG==20)fxLight(fxGlare(uv,vec2(0),.5,T,1.),1.);
}
#include "head.glsl"
