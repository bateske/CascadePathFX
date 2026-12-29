// One figure, turned round. ARG = who + 10*pose. Shot 0: side, front and back on
// paper with a keyline. Shot 1: the same against night with a burning edge. Shot 2: close.
// Shot 3: silhouettes from six sides, everybody 20 pixels tall.
//@ shot 4.0 sharp=.9 hold=.05 key=.8,.6
//@ shot 4.0 sharp=.9 hold=.05 key=.8,.6
//@ shot 4.0 sharp=.9 hold=.05 key=.8,.6
//@ shot 4.0 sharp=.8 hold=.05
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "people.glsl"
const int GROUND=90;
Body R0;float A;
void scene(vec3 p){
    put(p.y,GROUND,p);
    p.xz=rot(A)*p.xz;
    person(p,R0);
}
Pose act(int k){
    if(k==1)return poseWalk(gait(ARG%10,T*1.1,.62),.62);
    if(k==2)return poseRun(T*1.7);
    if(k==3)return poseSit(T,.55);
    if(k==4)return poseSit(T,1.);
    if(k==5)return poseKneel(T);
    if(k==6)return poseLayFlower(T,U);
    if(k==7)return poseCrouch(T);
    if(k==8)return poseHaul(gait(ARG%10,T*.6,.52));
    if(k==9)return poseSweep(T,sin(T*1.6));
    return poseStand(T);
}
void shoot(vec2 uv){
    R0=solve(ARG%10,act(ARG/10));
    A=0.;
    if(SHOT<2){
        float k=floor((uv.x+1.)*1.5);uv.x=uv.x-(-2./3.+k*2./3.);
        A=k<.5?0.:k<1.5?-1.05:2.2;
    }else A=T<2.?0.:-.9;
    float s=R0.s;
    if(SHOT==3){float k=floor((uv.x+1.)*3.);uv.x-=-1.+(k+.5)/3.;A=k*.7854;}
    Cam c=SHOT==3?lens(vec3(0,1.0*s,-9.),vec3(0,1.0*s,0),20.*PIX*9./(s*(ARG%10==2?1.75:1.95))):SHOT<2?lens(vec3(0,1.0*s,-8.),vec3(0,.98*s,0),3.5/s):lens(vec3(0,1.6*s,-6.),vec3(0,1.42*s,0),5.2/s);
    PEOPLE_PX=footprint(SHOT==3?9.:SHOT<2?8.:6.);
    vec3 rd=ray(c,uv);
    float bg=SHOT!=1?1.:0.;INK=bg;
    float t=march(c.ro,rd,3.,20.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.003),l=normalize(vec3(.75,.55,-.60));
        float px=footprint(t);
        if(M==GROUND){INK=bg*shadow(p,l,.03,3.,20.);}
        else{INK=paintPerson(n,rd,l,shadow(p+n*.01,l,.02,2.,20.),px,.06);ID=2.;RIM=SHOT==3?0.:SHOT==1?1.:-.8;}
        DEPTH=t;
        if(SHOT==3)INK=M==GROUND?1.:0.;
    }
}
#include "head.glsl"
