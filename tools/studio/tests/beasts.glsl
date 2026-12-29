// Every beast the storyboard asks for, in the light it asks for.
//@ shot 3.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 3.0 sharp=.9 hold=.05 key=.5,.8
//@ shot 3.0 sharp=.9 hold=.05 key=.7,.6
//@ shot 3.0 sharp=.9 hold=.05 key=.7,.6
//@ shot 3.0 sharp=.9 hold=.05 key=-.7,.6
//@ shot 3.0 sharp=.9 hold=.05 key=-.4,.9
//@ shot 2.0 sharp=.9 hold=.05 key=-.7,.6
//@ shot 3.0 sharp=.9 hold=.05 key=-.4,.9
//@ shot 3.0 sharp=.9 hold=.05 key=-.5,.8
//@ shot 3.0 sharp=.9 hold=.05 key=.2,.9
//@ shot 2.0 sharp=.9 hold=.05 key=.2,.9
//@ shot 2.0 sharp=.9 hold=.05 key=-.2,.9
//@ shot 2.0 sharp=.9 hold=.05 key=.6,.7
//@ shot 3.0 sharp=.9 hold=.05 key=.6,.7
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
const int GROUND=80,WATER=81;
float X;
float hill(vec2 p){return .10*noise(p*.35)+.04*noise(p*1.7);}
float crest(vec3 p){float z=max(p.z-.9,0.);return (p.y+.05-.5*hill(p.xz)-.02*sin(p.x*23.)*noise(p.x*3.)+.10*z*z)*.8;}  // ground that falls away behind
void scene(vec3 p){
    if(SHOT==0){                                             // 30 px tracking shot
        put(p.y-.6*hill(p.xz)+.05,GROUND,p);
        ox(p-vec3(X,0,0),X,OX_WALK,1.,0.);
    }else if(SHOT==1){                                       // the whole outfit
        put(crest(p),GROUND,p);
        vec3 q=p-vec3(X,0,0);
        wagon(q,X,wagonSway(X),1.);
        teamAndTongue(q,X,3);
    }else if(SHOT==2){                                       // close-up
        ox(p,X,OX_STAND,1.,1.);
    }else if(SHOT==3){                                       // the crossing
        put(p.y-1.37+.03*sin(p.x*4.+T*3.+2.*noise(p.xz*2.))*sin(p.z*5.-T*2.),WATER,p);
        for(int i=0;i<2;i++){
            float s=float(i);
            ox(p-vec3(X-1.5*s,.03*sin(T*3.+s),s*1.45),X,OX_WADE,1.,s+.3);
        }
    }else if(SHOT==4){                                       // strain, stand, rear
        put(crest(p),GROUND,p);
        ox(p-vec3(-3.1,0,0),X,OX_STRAIN,1.,0.);
        ox(p-vec3(-.2,0,.3),X,OX_STAND,1.,1.);
        ox(p-vec3(2.9,0,0),X,OX_REAR,ease(.0,.5,T),2.);
    }else if(SHOT==5){                                       // riders across the moon
        put(crest(p),GROUND,p);
        horseman(p-vec3(X+.1,0,0),X,HORSE_GALLOP,1.,0.,RIFLE);
        horseman(p-vec3(X-4.3,0,1.4),X,HORSE_GALLOP,1.,1.3,BARE);
    }else if(SHOT==6){                                       // hooves
        put(crest(p),GROUND,p);
        horse(p-vec3(X,0,0),X,HORSE_GALLOP,1.,0.);
        horse(p-vec3(X-.9,0,1.3),X,HORSE_GALLOP,1.,1.6);
    }else if(SHOT==7){                                       // the gang, far off
        put(crest(p-vec3(0,6.*hill(vec2(p.x,0.)*.12),2.)),GROUND,p);
        for(int i=0;i<4;i++){
            float s=float(i),x=X-s*4.4-1.2*sin(s*2.);
            horseman(p-vec3(x,6.*hill(vec2(x,0.)*.12),s*.9),X,HORSE_GALLOP,1.,s*1.27,i==1?TORCH:i==0?RIFLE:BARE);
        }
    }else if(SHOT==9){                                       // mid river, afloat
        put(p.y-1.05+.03*sin(p.x*2.+T*2.+2.*noise(p.xz))*sin(p.z*3.-T*1.6),WATER,p);
        vec3 q=p-vec3(X,0,0);
        wagon(wagonAfloat(q-vec3(0,1.05,0),T,.80,.08),X,0.,1.);
        teamAndTongue(q,X,2,OX_WADE,1.);
    }else if(SHOT==11){                                      // by his own torch
        put(crest(p),GROUND,p);
        horseman(p-vec3(X,0,0),X,HORSE_GALLOP,1.,0.,TORCH);
    }else if(SHOT==12){                                      // straight at us
        put(crest(p),GROUND,p);
        horseman(p-vec3(X,0,0),X,HORSE_GALLOP,1.,0.,RIFLE);
    }else if(SHOT==13){                                      // a horse waiting
        horse(p,0.,HORSE_STAND,1.,.3);
    }else if(SHOT==10){                                      // the storm
        put(p.y-.5*hill(p.xz)+.05,GROUND,p);
        wagon(p,0.,.05*sin(T*5.),3.);
        teamAndTongue(p,0.,2,OX_REAR,ease(-.2,.5,T));
    }else{                                                   // stand, canter, rear
        put(crest(p),GROUND,p);
        horse(p-vec3(-3.4,0,0),0.,HORSE_STAND,1.,1.);
        horseman(p-vec3(-.2,0,.6),X,HORSE_CANTER,1.,0.,BARE);
        horseman(p-vec3(3.,0,0),0.,HORSE_REAR,ease(.0,.6,T),2.,TORCH);
    }
}
void shoot(vec2 uv){
    Cam c;vec3 l,k;vec2 sun=vec2(9);float r=.3,bright=0.,rim=1.;
    X=T*1.0;
    if(SHOT==0){
        c=lens(vec3(X+.2,.75,-5.2),vec3(X+.3,1.0,0),2.);
        k=normalize(vec3(.62,.48,-.62));rim=0.;
    }else if(SHOT==1){
        c=lens(vec3(X+4.6,.25,-11.),vec3(X+4.5,1.75,0),1.3);
        k=normalize(vec3(.1,.35,1.));bright=1.;rim=0.;
    }else if(SHOT==2){
        c=lens(vec3(3.2-T*.05,1.0,-1.25),vec3(1.36,1.07,0.),1.65);
        k=normalize(vec3(.62,.60,-.50));
    }else if(SHOT==3){
        c=lens(vec3(X+3.3-T*.22,1.46,-.42),vec3(X+.8,1.70,.20),1.6);
        k=normalize(vec3(.70,.60,-.33));sun=vec2(.80,.36);r=.17;
    }else if(SHOT==4){
        c=lens(vec3(0.,.25,-8.),vec3(0.,1.45,0.),1.7);
        k=normalize(vec3(-.5,.7,.35));bright=1.;rim=0.;
    }else if(SHOT==5){
        X=T*10.;rim=0.;
        c=lens(vec3(X-.7,.2,-9.),vec3(X-.7,1.72,0.),2.05);
        k=normalize(vec3(-.3,.8,.4));sun=vec2(.13,.04);r=.52;
    }else if(SHOT==6){
        X=T*10.;
        c=lens(vec3(X+.5,.16,-3.2),vec3(X+.2,.56,0.),1.75);
        k=normalize(vec3(-.75,.60,.25));
    }else if(SHOT==7){
        X=T*10.;
        float g=6.*hill(vec2(X-6.5,0.)*.12);c=lens(vec3(X-6.5,.3+g,-24.),vec3(X-6.5,2.9+g,0.),2.6);
        k=normalize(vec3(-.3,.8,.4));sun=vec2(-.06,.06);r=.50;rim=0.;
    }else if(SHOT==9){
        c=lens(vec3(X+4.3,1.35,-8.),vec3(X+4.2,1.75,0),1.6);
        k=normalize(vec3(.1,.35,1.));bright=1.;rim=0.;
    }else if(SHOT==11){
        X=T*10.;rim=0.;
        c=lens(vec3(X+1.6,1.2,-6.),vec3(X-.05,1.70,0.),1.75);
    }else if(SHOT==12){
        X=T*10.;rim=0.;
        c=lens(vec3(X+5.6,.7,-2.7),vec3(X+.4,1.55,-.05),1.9);
        k=normalize(vec3(.45,.55,-.70));
    }else if(SHOT==13){
        c=lens(vec3(3.1,1.9,-1.5),vec3(1.12,1.72,0.),1.9);rim=0.;
        k=normalize(vec3(.55,.55,-.62));
    }else if(SHOT==10){
        c=lens(vec3(11.2,.8,-5.6),vec3(4.4,1.75,0.),1.7);
        k=normalize(vec3(.55,.60,-.55));bright=1.;rim=-1.;
    }else{
        c=lens(vec3(0.,.25,-9.),vec3(0.,1.6,0.),1.8);
        k=normalize(vec3(-.5,.7,.35));bright=1.;rim=0.;
    }
    if(ARG==1){k=normalize(vec3(-.4,.7,.6));bright=0.;rim=1.;}   // --arg 1: any shot by night, on rims alone
    vec3 rd=ray(c,uv);
    bsPx=footprint(length(c.ro-vec3(X+(SHOT==1?3.:0.),1.,0)));wgPx=bsPx;if(SHOT==2||SHOT==11)bsCoat=0.;if(SHOT==1||SHOT==9)wgThru=1.15;
    INK=max(bright,disc(uv,sun,r));
    if(SHOT==6){                                             // the dust they raise, lit from behind
        vec2 d=uv*vec2(1.,1.5)+vec2(T*1.6,0);
        INK=step(uv.y+.10-.30*fbm(d*2.2+vec2(0,-T*.5),4)-.30*smoothstep(.6,-1.,uv.x),.0);
    }
    if(SHOT==2){
        vec3 z=toScreen(c,oxMuzzle(X,OX_STAND,1.,1.));
        float a=fract(T/1.6+.15);
        INK=max(INK,breath(uv,z.xy+vec2(.02,-.02),vec2(.42,.02),.16,a));
    }
    float t=march(c.ro,rd,.3,60.);
    if(t>0.){
        vec3 p=c.ro+rd*t;float px=footprint(t);vec3 n=normal(p,max(.002,px*.08));
        if(SHOT==11)k=normalize(vec3(X,0,0)+torchAt(X,HORSE_GALLOP,1.,0.)+vec3(.1,.15,-1.0)-p);
        float sh=shadow(p+n*.015,k,.04,SHOT==11?.04:3.,14.);
        DEPTH=t;
        if(M==GROUND){
            float g=strokes(p.xz,px,1.5,6.);
            INK=0.;ID=1.;
            if(SHOT==0&&ARG==0)INK=dry(.62*smoothstep(7.,14.,t+2.*noise(p.x*.6)),g,.5);   // a pale far plain, dark underfoot
        }else if(M==WATER){
            float w=strokes(p.zx*vec2(1.,1.4)+vec2(0,T*.6),px,3.,5.);
            float road=smoothstep(.60,.0,abs(uv.x-sun.x));
            INK=step(.70,w*.6+road*.5);ID=1.;if(SHOT==9)INK=0.;
            // A wake: how far is this drop of water from the nearest hide?
            float keep=D;D=1e4;
            if(SHOT==9){vec3 q=p-vec3(X,0,0);teamAndTongue(q,X,2,OX_WADE,1.);wagon(wagonAfloat(q-vec3(0,1.05,0),T,.80,.08),X,0.,1.);}
            else for(int i=0;i<2;i++){float s=float(i);ox(p+vec3(.05,0,0)-vec3(X-1.5*s,0,s*1.45),X,OX_WADE,1.,s+.3);}
            float wk=D+.05*(noise(p.xz*9.+vec2(T*2.,0))-.5);D=keep;
            if(wk<.10)INK=step(.035,wk);
            else if(wk<.16)INK=0.;
        }else{
            INK=M<10?paintWagon(n,rd,k,sh,px,.05):paintBeast(n,rd,k,sh,px,.03);
            if(bright>0.&&SHOT!=10)INK=M==FLAME?1.:M<10?INK:0.;
            ID=2.;RIM=beastRim()||rim<0.?rim:0.;
        }
    }
}
#include "head.glsl"
