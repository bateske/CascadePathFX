//@ shot 3.0 sharp=.9 hold=.05 key=-.2,1
//@ shot 3.0 sharp=.9 hold=.05 key=-.2,1
//@ shot 2.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 3.0 sharp=.9 hold=.05 key=-.2,1
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wild.glsl"
Trout F;mat3 R;vec3 P;
void scene(vec3 p){trout((p-P)*R,F);}
float clay(vec3 n){
    float v=n==vec3(0)?.45:(M==WDARK||M==WEYE?.2:M==WFIN?1.:.7)*(.12+.88*sat(dot(n,normalize(vec3(-.4,.8,-.6)))*.6+.4));
    return step(hash(gl_FragCoord.xy+.5),v);
}
mat3 aim(float yaw,float pitch,float roll){
    vec3 f=vec3(cos(pitch)*cos(yaw),sin(pitch),-cos(pitch)*sin(yaw)),z=normalize(cross(f,vec3(0,1,0))),y=cross(z,f);
    return mat3(f,y*cos(roll)+z*sin(roll),z*cos(roll)-y*sin(roll));
}
void shoot(vec2 uv){
    Cam c;vec3 l=normalize(vec3(-.2,1.,-.35));P=vec3(0);float px;
    if(SHOT==0){c=lens(vec3(0,0,-.78),vec3(0),1.7);px=.78*PIX/1.7;F=troutSwim(T,.5,px);R=aim(0.,.03,0.);P=vec3(0,.01*sin(T*2.),0);}
    else if(SHOT==1){c=lens(vec3(.25,.12,-.75),vec3(0,.0,0),1.75);px=.78*PIX/1.75;F=troutSwim(T,.9,px);R=aim(.55,.1*sin(T),.15*sin(T*1.3));}
    else if(SHOT==2){c=lens(vec3(0,0,-.95),vec3(0),1.6);px=.95*PIX/1.6;F=troutLeap(T,px);R=aim(.2,1.0-1.2*U,1.2*U+.3);}
    else {c=lens(vec3(.2,.02,-.42),vec3(.12,.0,0),1.25);px=.4*PIX/1.25;F=troutSwim(T,.2,px);R=aim(.45,.0,.0);}
    /*LKEY*/
    vec3 rd=ray(c,uv);
    INK=ARG==1?clay(vec3(0)):0.;
    float t=march(c.ro,rd,.05,6.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.001);float f=footprint(t);DEPTH=t;
        if(ARG==1){INK=clay(n);return;}
        INK=paintWild(n,rd,l,1.,f,.0);ID=2.;RIM=.9;
    }
}
#include "head.glsl"
