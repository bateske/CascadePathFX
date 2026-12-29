//@ shot 4.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 3.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 2.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 4.0 sharp=.9 hold=.05 key=-.7,.7
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wild.glsl"
const int GROUND=80;
Beast A,B;float X;
void scene(vec3 p){
    put(p.y+.02,GROUND,p);
    bison(p-vec3(X,0,0),A);
    if(SHOT==1)bison(p-vec3(X-3.4,0,2.),B);
}
float clay(vec3 n){
    float v=n==vec3(0)?.45:(M==WDARK||M==WEYE?.2:M==WPALE?1.:M==WHORN?.9:.7)*(.12+.88*sat(dot(n,normalize(vec3(-.4,.8,-.6)))*.6+.4));
    return step(hash(gl_FragCoord.xy+.5),v);
}
void shoot(vec2 uv){
    X=0.;Cam c;vec3 l=normalize(vec3(-.6,.6,-.5));float px;
    if(SHOT==0){c=lens(vec3(.4,1.0,-6.),vec3(.25,1.0,0),1.75);px=6.*PIX/1.75;A=wildStand(BISON,T,.35,ease(2.,2.6,T),0.,px);}
    else if(SHOT==1){X=T*.9;c=lens(vec3(X-.8,.10,-8.),vec3(X-.9,1.35,0),1.6);px=8.*PIX/1.6;A=wildWalk(BISON,X,px);B=wildWalk(BISON,X+.7,px);}
    else if(SHOT==2){c=lens(vec3(.1,.10,-7.),vec3(.1,1.35,0),1.6);px=7.*PIX/1.6;A=wildRun(BISON,T*1.5,px);}
    else {c=lens(vec3(3.2,1.0,-2.6),vec3(.9,1.15,-.1),2.0);px=3.*PIX/2.;A=wildStand(BISON,T,.2,0.,0.,px);l=normalize(vec3(-.3,.7,-.9));}
    /*LKEY*/
    vec3 rd=ray(c,uv);
    bool white=(SHOT==1||SHOT==2)&&ARG==0;
    INK=white?1.:0.;if(ARG==1)INK=clay(vec3(0));
    float t=march(c.ro,rd,.3,30.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.004);float f=footprint(t);DEPTH=t;
        if(ARG==1){INK=clay(n);return;}
        if(M==GROUND){INK=0.;ID=1.;}
        else if(white){INK=0.;ID=2.;}
        else{INK=paintWild(n,rd,l,shadow(p,l,.03,3.,14.),f,.06);ID=2.;}
    }
}
#include "head.glsl"
