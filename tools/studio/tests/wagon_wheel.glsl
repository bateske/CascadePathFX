// The wheel, close. Westbound b, then Broken spoke a, b and what is left.
//@ shot 3.0 sharp=.9 hold=.05 key=.7,.7
//@ shot 2.6 sharp=.9 hold=.05 key=.7,.7
//@ shot 2.2 sharp=.9 hold=.05 key=.7,.7
//@ shot 3.0 sharp=.9 hold=.05 key=.7,.7
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
const int GROUND=90;
float X,CR,CO;
void scene(vec3 p){
    put((p.y+.02-.05*noise(p.xz*2.5)-.02*noise(p.xz*9.))*.9,GROUND,p);
    vec3 q=p-vec3(X,0,0);
    heroWheel(q,PI*.5-X/.74+(SHOT==3?.5:0.),CR,CO);   // + turn rolls towards -x
    if(SHOT!=3)put(sdBox(q-vec3(.2,.74-.42*CO,.75),vec3(1.8,.09,.12))-.02,WOOD,q);
}
void shoot(vec2 uv){
    CR=0.;CO=0.;X=0.;Cam c;vec3 l;
    uv+=shake(.003,3.);
    if(SHOT==0){X=-.35*ease(.5,3.,T);c=lens(vec3(-.55,.42,-1.75),vec3(-.12,.62,0),1.15);l=normalize(vec3(.62,.42,-.52));}
    if(SHOT==1){X=.25-.2*T;CR=ease(.4,2.4,T);c=lens(vec3(X-.30,.95,-1.15),vec3(X+.02,1.06,0),1.75);l=normalize(vec3(.62,.5,-.6));}
    if(SHOT==2){X=-.22*(1.-exp(-T*3.));CR=1.;float f=sat((T-.15)/.75);CO=f*f*(1.+.10*sin(T*16.)*exp(-(T-.9)*5.)*step(.9,T));
        c=lens(vec3(-.6,.62,-2.35),vec3(-.05,.62-.12*CO,0),1.2);l=normalize(vec3(.62,.5,-.6));uv.y+=.03*CO*sin(T*40.)*exp(-T*2.);}
    if(SHOT==3){CR=1.;CO=1.;c=lens(vec3(-1.1+.08*T,.8,-2.1),vec3(0,.38,0),1.25);l=normalize(vec3(.70,.42,-.45));}
    vec3 rd=ray(c,uv);
    float t=march(c.ro,rd,.2,30.);
    INK=0.;
    if(t>0.){
        vec3 p=c.ro+rd*t;float px=footprint(t);vec3 n=normal(p,max(.002,px*.1));DEPTH=t;
        float sh=shadow(p+n*.008,l,.02,4.,20.);
        if(M==GROUND){float g=noise(p.xz*vec2(1.2,5.)+3.);INK=.02+.95*sh*step(.52+.12*p.z,g);ID=1.;}
        else{INK=paintWagon(n,rd,l,sh,px,.05);ID=2.;}
    }
}
#include "head.glsl"
