//@ shot 8.0 sharp=.9 dodge=.5 gain=1.1 hold=.05 key=-.6,.8
// Model sheet. Flat daylight on every beast. ARG picks the angle, SHOT the subject.
//@ shot 8.0 sharp=.9 dodge=.5 gain=1.1 hold=.05 key=-.6,.8
//@ shot 8.0 sharp=.9 hold=.05 key=-.6,.8
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
const int GROUND=80;
void scene(vec3 p){
    put(p.y,GROUND,p);
    if(SHOT==0)ox(p,T*.9,ARG/10,1.,ARG/10==0?0.:1.);
    else if(SHOT==2){wagon(p,T*.9,0.,1.);teamAndTongue(p,T*.9,2,ARG/10,1.);}
    else if(ARG<100)horse(p,T*horseStride(ARG/10),ARG/10,1.,0.);
    else horseman(p,T*horseStride(ARG/10%10),ARG/10%10,1.,0.,ARG/100-1);
}
void shoot(vec2 uv){
    Cam c;int v=ARG%10;float up=SHOT==1?.35:0.;
    if(v==0)c=lens(vec3(.3-up,1.1,-5.2),vec3(.3-up,1.+up,0),2.-up);
    else if(v==1)c=lens(vec3(4.2,1.5,-3.2),vec3(.35,1.,0),2.);
    else if(v==2)c=lens(vec3(5.,1.3,0),vec3(.3,1.05,0),2.);
    else if(v==3)c=lens(vec3(3.0,1.35+up,-1.2),vec3(1.2,1.2+up*1.5,0.),2.2);
    else c=lens(vec3(-4.2,1.5,-3.2),vec3(.35,1.,0),2.);
    if(SHOT==2)c=v==0?lens(vec3(3.6,1.6,-10.),vec3(3.6,1.5,0),1.9):v==1?lens(vec3(11.,2.4,-4.4),vec3(4.6,1.1,0),2.):v==2?lens(vec3(6.6,1.9,-2.6),vec3(4.3,1.1,0),1.6):lens(vec3(-2.,4.,-7.),vec3(4.6,1.,0),2.);
    vec3 rd=ray(c,uv),l=normalize(c.r*-.6+vec3(0,1.,0)-c.f*.6);
    INK=.8;float t=march(c.ro,rd,.3,30.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.002);float px=footprint(t),sh=shadow(p+n*.01,l,.02,3.,10.);
        INK=M==GROUND?.4+.3*sh:.08+.75*sat(dot(n,l))*sh+.15*sat(n.y*.5+.5);
        INK*=M==BEASTEYE?.1:1.;
        DEPTH=t;
    }
    ID=INK;                                                  // the greys, for a full-size look
}
#include "head.glsl"
