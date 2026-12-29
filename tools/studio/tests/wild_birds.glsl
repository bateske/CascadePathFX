//@ shot 4.0 sharp=.9 hold=.05 key=-.4,1
//@ shot 2.0 sharp=.9 hold=.05 key=-.4,1
//@ shot 3.0 sharp=.9 hold=.05 key=-.4,1
//@ shot 2.0 sharp=.9 hold=.05 key=-.4,1
//@ shot 3.0 sharp=.9 hold=.05 key=-.4,1
//@ shot 4.0 sharp=.9 hold=.05 key=-.4,1
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wild.glsl"
Bird F,G;mat3 R;vec3 P;
void scene(vec3 p){
    bird((p-P)*R,F);
    if(SHOT==3){bird(p-vec3(-.75,0,.3),G);put(max(p.y+.012*sin(p.x*9.),abs(p.z)-.3),80,p);}
}
float clay(vec3 n){
    float v=n==vec3(0)?.45:(M==WDARK||M==WEYE?.2:M==WPALE||M==WBILL?1.:.6)*(.12+.88*sat(dot(n,normalize(vec3(-.4,.8,-.6)))*.6+.4));
    return step(hash(gl_FragCoord.xy+.5),v);
}
mat3 aim(float yaw,float pitch,float roll){
    vec3 f=vec3(cos(pitch)*cos(yaw),sin(pitch),-cos(pitch)*sin(yaw)),z=normalize(cross(f,vec3(0,1,0))),y=cross(z,f);
    return mat3(f,y*cos(roll)+z*sin(roll),z*cos(roll)-y*sin(roll));
}
void shoot(vec2 uv){
    Cam c;vec3 l=normalize(vec3(-.3,1.,-.35));P=vec3(0);R=mat3(1);float px;bool white=false;
    if(SHOT==5){
        INK=1.;
        float k=max(geese(uv,vec2(.25-.10*T,.22),.13,9.,.17,-1.,T),crows(uv,vec2(-.55,-.2),vec2(.35,.2),.12,7,T));
        k=max(k,farEagle(uv,vec2(.55,-.2),.34,.15,T));k=max(k,farEagle(uv,vec2(.1,-.35),.17,-.1,T));
        INK=1.-k;return;
    }
    if(SHOT==0){c=lens(vec3(.1,-.55,-2.6),vec3(-.05,.05,0),1.9);px=2.7*PIX/1.9;F=birdSoar(EAGLE,T,px);R=aim(.5,.05,.30+.1*sin(T));white=true;}
    else if(SHOT==1){c=lens(vec3(.6,.2,-3.0),vec3(0,.0,0),1.9);px=3.*PIX/1.9;F=birdFlap(EAGLE,T*1.5,px);R=aim(.6,.05,.0);white=true;}
    else if(SHOT==2){c=lens(vec3(.95,.55,-1.15),vec3(-.05,.0,.05),1.35);px=1.5*PIX/1.35;F=birdSoar(EAGLE,T,px);R=aim(.05,.0,-.80);l=normalize(vec3(.5,.8,-.2));}
    else if(SHOT==3){c=lens(vec3(.1,.35,-2.2),vec3(-.2,.36,0),1.9);px=2.2*PIX/1.9;F=birdLand(RAVEN,U,px);float q=1.-ease(0.,.72,U);P=vec3(-1.6*q,.9*q*q,0);G=birdPerch(RAVEN,T,px);white=true;}
    else {c=lens(vec3(.4,-.2,-2.4),vec3(0,.0,0),1.9);px=2.4*PIX/1.9;F=birdFlap(GOOSE,T*2.4,px);R=aim(.25,.03,.0);white=true;}
    /*LKEY*/
    vec3 rd=ray(c,uv);if(ARG==1)white=false;
    INK=ARG==1?clay(vec3(0)):white?1.:0.;
    float t=march(c.ro,rd,.05,9.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.002);float f=footprint(t);DEPTH=t;
        if(ARG==1){INK=clay(n);return;}
        if(white){INK=0.;if(SHOT<2&&(M==WPALE||M==WBILL))INK=1.;ID=2.;if(SHOT<2)RIM=-.8;return;}
        INK=paintWild(n,rd,l,shadow(p,l,.03,2.,14.),f,.0);ID=2.;
    }
}
#include "head.glsl"
