//@ shot 8.0
// Clay turntable for sculpting. T picks the angle, ARG the head, ARGF the eyelid.
#include "core.glsl"
#include "march.glsl"
#include "faces.glsl"
Face F;float TURN;
void scene(vec3 p){
    vec3 q=faceTurn(p,TURN);
    if(ARG==0)jonah(q,F);else if(ARG==1)ida(q,F);else if(ARG==2)ada(q,F);else if(ARG==3)rider(q,F);else if(ARG==4)hunter(q,F);
}
void shoot(vec2 uv){
    F=face();TURN=T;F.lid=ARGF;
    Cam c=lens(vec3(0.,.12,-9.),vec3(0.,.12,0),2.9);
    vec3 rd=ray(c,uv),l=normalize(vec3(-.6,.7,-.8));
    INK=.35;
    float t=march(c.ro,rd,3.,14.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.004);
        float s=shadow(p+n*.02,l,.03,3.,10.),o=occlusion(p,n,.25);
        INK=.12*o+.18*o*(.5+.5*n.y)+.75*sat(dot(n,l))*(.25+.75*s);
        if(M==FEYE||M==FINK)INK=paintFace(n,rd,l,1.,footprint(t)*.5,.3);
    }
}
// Its own exit: the darkroom would cut the greys.
void main(){
    INK=0.;shoot((gl_FragCoord.xy/RES*2.-1.)*vec2(1,.5));
    oInk=vec4(INK,0,0,0);oDepth=1.;
}
