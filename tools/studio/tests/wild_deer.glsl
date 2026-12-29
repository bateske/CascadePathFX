//@ shot 4.0 sharp=.9 dodge=.5 gain=1.2 hold=.05 key=-.7,.7
//@ shot 3.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 2.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 3.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 4.0 sharp=.9 dodge=.6 gain=1.2 hold=.05 key=.7,.7
//@ shot 4.0 sharp=.9 hold=.05 key=.7,.7
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wild.glsl"
const int GROUND=80;
Beast A,B,C2,D2;float X;
void scene(vec3 p){
    put(p.y+.02,GROUND,p);
    if(SHOT==3){
        deer(p-vec3(-2.6,0,0),A);deer(p-vec3(-.8,0,0),B);deer(p-vec3(1.0,0,0),C2);deer(p-vec3(2.6,0,0),D2);
    }else deer(p-vec3(X,0,0),A);
}
// ARG 1 is the sculptor's view: greys, by chance, before the cut.
float clay(vec3 n){
    float v=n==vec3(0)?.45:(M==WDARK||M==WEYE?.2:M==WPALE?1.:M==WHORN?.9:.7)*(.12+.88*sat(dot(n,normalize(vec3(-.4,.8,-.6)))*.6+.4));
    return step(hash(gl_FragCoord.xy+.5),v);
}
void shoot(vec2 uv){
    X=0.;Cam c;vec3 l=normalize(vec3(-.6,.6,-.5));
    float px;
    if(SHOT==0){c=lens(vec3(.35,.9,-4.2),vec3(.25,.98,0),1.75);px=4.2*PIX/1.75;A=wildStand(BUCK,T,.5,ease(2.,2.5,T),0.,px);}
    else if(SHOT==1){X=-1.+T*.9;c=lens(vec3(X+.2,.06,-4.1),vec3(X+.15,.98,0),1.7);px=4.1*PIX/1.7;A=wildWalk(BUCK,X,px);}
    else if(SHOT==2){X=0.;c=lens(vec3(.1,.06,-4.6),vec3(.1,1.12,0),1.7);px=4.6*PIX/1.7;A=wildRun(BUCK,T*1.6,px);}
    else if(SHOT==3){c=lens(vec3(.0,.06,-6.6),vec3(0,1.25,0),1.65);px=6.6*PIX/1.65;
        A=wildStand(DOE,T,.3,0.,0.,px);B=wildStand(PRONG,T+3.,.3,0.,0.,px);C2=wildStand(BUCK,T+9.,.0,0.,1.,px);D2=wildStand(ELK,T,.2,0.,0.,px);}
    else if(SHOT==4){c=lens(vec3(1.35,1.40,-1.95),vec3(.84,1.66,-.12),1.62);px=2.1*PIX/1.62;A=wildStand(BUCK,T,.35+.35*ease(1.,1.8,T),.4,0.,px);l=normalize(vec3(1.,.38,-.25));}
    else {float u=U;X=-2.+4.*u;c=lens(vec3(0,.06,-5.8),vec3(0,1.35,0),1.65);px=5.8*PIX/1.65;A=wildLeap(BUCK,u,.9,px);}
    /*LKEY*/
    vec3 rd=ray(c,uv);
    bool white=SHOT==1||SHOT==2||SHOT==3||SHOT==5;
    INK=white?1.:0.;
    if(ARG==1){INK=clay(vec3(0));white=false;}
    if(SHOT==9&&ARG==0){
        float m=uv.y+.10+.08*noise(uv.x*3.+T*.2);
        INK=step(-.5,m);
        INK*=step(.06+.02*noise(uv.y*6.),abs(uv.x+.72-.1*uv.y))*step(.035+.01*noise(uv.y*5.),abs(uv.x-.62-.05*uv.y));
    }
    float t=march(c.ro,rd,.3,30.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.003);float f=footprint(t);DEPTH=t;
        if(ARG==1){INK=clay(n);return;}
        if(M==GROUND){INK=0.;ID=1.;}
        else if(white){INK=0.;ID=2.;}
        else{INK=paintWild(n,rd,l,shadow(p,l,.03,3.,14.),f,.06);ID=2.;RIM=SHOT==4?0.:.8;}
    }
}
#include "head.glsl"
