//@ shot 8.0 sharp=.8
// Light table. T: azimuth of the lamp (0 screen left, 1.57 at the lens, 3.14 right). ARGF: height. ARG: head*10+pose.
#include "core.glsl"
#include "march.glsl"
#include "faces.glsl"
Face F;float TURN;int HEAD;
void scene(vec3 p){
    vec3 q=faceTurn(p,TURN);
    if(HEAD==0)jonah(q,F);else if(HEAD==1)ida(q,F);else if(HEAD==2)ada(q,F);else if(HEAD==3)rider(q,F);else if(HEAD==4)hunter(q,F);
}
void shoot(vec2 uv){
    F=face();HEAD=(ARG/10)%10;int po=ARG%10,ex=ARG/100;
    if(ex==1)F.lid=.5;if(ex==2)F.lid=1.;
    if(ex==3){F.pitch=.22;F.gaze=vec2(0,.25);F.brow=1.;F.mouth=1.;}
    if(ex==4){F.gaze=vec2(.45,0);}
    if(ex==5){F.gaze=vec2(-.45,0);F.brow=-1.;F.mouth=-1.;}TURN=po==0||po==4?.12:po==1?.45:po==2?.9:1.45;
    Cam c=lens(vec3(0.,-.18,-9.),vec3(0.,-.18,0),3.6);
    vec3 rd=ray(c,uv),l=normalize(vec3(-cos(T),ARGF,-sin(T)));
    INK=po==4?1.:0.;
    float t=march(c.ro,rd,3.,14.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.005);
        INK=paintFace(n,rd,l,faceShadow(p,n,l,14.)*faceCrease(p,n,.16),footprint(t),.03);
    }
}
#include "head.glsl"
