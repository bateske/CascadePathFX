//@ shot 4.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 2.0 sharp=.9 hold=.05 key=-.7,.7
#include "core.glsl"
#include "march.glsl"
#include "wild.glsl"
Hare A;
void scene(vec3 p){put(p.y+.005,80,p);hare(p,A);}
float clay(vec3 n){
    float v=n==vec3(0)?.45:(M==WDARK||M==WEYE?.2:M==WPALE?1.:.7)*(.12+.88*sat(dot(n,normalize(vec3(-.4,.8,-.6)))*.6+.4));
    return step(hash(gl_FragCoord.xy+.5),v);
}
void shoot(vec2 uv){
    Cam c;vec3 l=normalize(vec3(-.6,.6,-.5));float px;bool white=SHOT==1&&ARG==0;
    if(SHOT==0){c=lens(vec3(.1,.25,-1.3),vec3(.0,.27,0),1.9);px=1.3*PIX/1.9;A=hareSit(T,ease(1.8,2.3,T),px);}
    else {c=lens(vec3(.0,.03,-1.6),vec3(.0,.26,0),1.9);px=1.6*PIX/1.9;A=hareRun(T*2.,px);}
    vec3 rd=ray(c,uv);
    INK=ARG==1?clay(vec3(0)):white?1.:0.;
    float t=march(c.ro,rd,.1,9.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.002);float f=footprint(t);DEPTH=t;
        if(ARG==1){INK=clay(n);return;}
        if(M==80){INK=0.;return;}
        INK=white?0.:paintWild(n,rd,l,shadow(p,l,.01,1.,14.),f,.0);
    }
}
#include "head.glsl"
