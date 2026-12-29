//@ shot 2.6 sharp=.6 hold=.04
//@ shot 2.6 sharp=.6 hold=.04
//@ shot 2.4 sharp=.7 hold=.04
//@ shot 4.0 sharp=.7 hold=.05
//@ shot 4.0 sharp=.7 hold=.05
//@ shot 3.0 sharp=.7 hold=.05
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "fire.glsl"
void scene(vec3 p){put(p.y,80,p);}
float hatted(vec2 q){                                   // profile, looking right
    float d=sdLimb(q,vec2(.00,.0),vec2(.02,-.11),.155,.125);                                       // skull, jaw
    d=min(d,sdLimb(q,vec2(.13,-.04),vec2(.205,-.100),.028,.024));                                  // nose
    d=smin(d,sdLimb(q,vec2(.09,-.18),vec2(.15,-.27),.070,.035),.04);                               // beard
    d=min(d,sdLimb(q,vec2(-.05,-.1),vec2(-.09,-.34),.10,.13));
    d=smin(d,sdLimb(q,vec2(-.16,-.40),vec2(-.58,-.66),.12,.28),.08);d=smin(d,sdLimb(q,vec2(.0,-.44),vec2(.30,-.70),.10,.22),.08);
    vec2 b=q-vec2(.02,.075);b.y+=.42*b.x*b.x-.45*b.x*b.x*b.x;d=min(d,sdLimb(b,vec2(-.40,0),vec2(.44,0),.026,.024));  // brim
    float c=max(sdLimb(q,vec2(-.01,.08),vec2(-.03,.19),.185,.145),q.y-.265+.030*exp(-pow((q.x+.02)/.05,2.))+.16*q.x);
    return min(d,c);
}
void shoot(vec2 uv){
    if(SHOT==0){
        // a man in the rain against the last of the light, water running off his
        // hat. Drips are scratched, so they are black on the sky, white on him.
        vec2 q=(uv-vec2(-.14,.05))*.90;
        float edge=uv.y-.52+.16*fxRise3(vec2(uv.y*2.+3.,uv.x*2.2+4.),.25,T,5.);
        INK=1.-fxIn(-edge,PIX);INK*=step(-.40+.06*noise(uv.x*3.),uv.y);
        INK=mix(INK,0.,fxIn(hatted(q),PIX));
        fxScratch(max(fxRain(uv,T,.22,.55,1.),fxDrips(q,PIX*.90,T,vec2(-.38,-.03),vec2(.45,.0),-.08,.60,1.9,7,2.)));
        return;
    }
    if(SHOT==1){
        INK=.0;float gnd=step(uv.y,-.12);
        gnd=step(uv.y,-.13+.03*noise(uv.x*3.)+.02*noise(uv.x*9.));INK=mix(step(.56,noise(uv*vec2(1.6,4.)+vec2(T*.3,2.))+.4*(.1-uv.y)),0.,gnd);
        fxScratch(fxRain(uv,T,.85,.95,4.));
        fxLight(fxRainHits(uv,T,-.46,-.16,.5,1.),0.);
        return;
    }
    if(SHOT==2){
        float r=-.28+.10*uv.x+.04*noise(uv.x*5.);
        INK=0.;float s=fxSnow(uv,T,-1.7,.6,1.);
        INK=max(.8*fxSpindrift(vec2(-uv.x+.35,uv.y-.12),PIX,T,1.2,.22,1.),0.);
        float peak=uv.y-(.13-1.1*abs(uv.x-.38)+.05*noise(uv.x*17.)*2.-.05);
        INK=mix(INK,.95*step(uv.x,.40+.05*noise(uv.y*24.)-.3*(.13-uv.y)),fxIn(peak,PIX));
        INK=mix(INK,.95,fxIn(uv.y-r,PIX));
        fxSpeck(s,0.);return;
    }
    if(SHOT==3){
        float t0=.6,t1=2.1;float k=flash(T,t0)+flash(T,t1);vec2 at=T<t1?vec2(-.35,.22):vec2(.4,.25);
        vec2 e=fxThunderhead(uv,at,k,.02,.55,T,1.);INK=e.x*e.y;
        INK=max(INK,T<t1?fxBolt(uv,at,vec2(-.18,-.30),PIX,T-t0,3.):fxBolt(uv,at,vec2(.55,-.30),PIX,T-t1,8.));
        float hill=uv.y+.30-.05*noise(uv.x*2.+3.);
        INK=mix(INK,0.,fxIn(hill,PIX));INK=max(INK,k*fxIn(abs(hill)-.010,PIX));
        return;
    }
    if(SHOT==5){
        // the wedge, close, coming for a wagon. Lightning turns the light round
        // at .5 s and again at 1.9 s.
        float k=max(flash(T,.5),flash(T,1.9));bool lit=k>.35;
        vec2 q=uv-vec2(.34-.05*T,-.34);
        float deck=uv.y-.38+.20*fxRise3(vec2(uv.y*2.+3.,uv.x*2.6+6.),.3,T,2.)+.10*exp(-pow((uv.x-.42+.05*T)/.42,2.));
        INK=lit?0.:step(uv.y,.5);INK=mix(INK,0.,fxIn(-deck,PIX));
        vec2 e=fxTornado(q,PIX,T,.76,.92,.10,.75,vec3(-.96,.15,.10),0.,lit?1.:0.,2.);
        INK=mix(INK,e.x,e.y);
        float hill=uv.y+.34-.05*noise(uv.x*2.2+3.);INK=mix(INK,0.,fxIn(hill,PIX));if(lit)INK=max(INK,fxIn(abs(hill)-.010,PIX));
        vec2 w=uv-vec2(-.56,-.200);w.y-=.006*sin(T*9.);
        float d=sdBox(w-vec2(0,-.012),vec2(.150,.022));                                  // bed
        vec2 c=w-vec2(0,.02);c.x+=.10*c.y;d=min(d,max(max(abs(c.x)-.135-.42*c.y,-c.y),c.y-.105-.05*pow(abs(c.x)/.15,2.)-.008*cos(c.x*70.)));
        d=min(d,min(length(w-vec2(-.095,-.052))-.040,length(w-vec2(.095,-.048))-.048));
        d=min(d,sdLimb(w,vec2(-.15,-.03),vec2(-.30,-.055),.007,.006));
        INK=mix(INK,0.,fxIn(d-PIX,PIX));
        if(lit)INK=max(INK,fxIn(d,PIX)*sat(.5+(.02-w.x+.3*(w.y-.05))*-40.)*step(.022,w.y));
        fxScratch(fxRain(uv,T,.9,.30,2.));
        return;
    }
    // left half of the time by the last of the day, then by lightning
    float k=flash(T,2.1)+.9*flash(T,2.9);bool night=T>2.;
    float deck=uv.y-.40+.24*fxRise3(vec2(uv.y*2.+3.,uv.x*2.4+6.),.3,T,2.);
    INK=night?0.:.95;
    vec2 e=fxTornado(uv-vec2(-.30+.05*T,-.32),PIX,T,.68,.46,.24,.35,vec3(-.85,.15,.15),0.,night?k:1.,1.);
    INK=mix(INK,0.,fxIn(-deck,PIX));
    // the stroke catches the hanging lip of the deck either side of the funnel
    if(night)INK=max(INK,k*fxIn(abs(deck+.012)-.004-.026*noise(uv.x*5.+2.),PIX)*step(.42,noise(uv.x*3.1+7.)));
    INK=mix(INK,e.x,e.y*(night?1.:step(deck,-.0)));
    float hill=uv.y+.32-.03*noise(uv.x*2.+3.);INK=mix(INK,0.,fxIn(hill,PIX));
    if(night)INK=max(INK,k*fxIn(abs(hill)-.009,PIX));
}
#include "head.glsl"
