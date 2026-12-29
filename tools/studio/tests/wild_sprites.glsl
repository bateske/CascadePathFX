//@ shot 2.0 sharp=.9 hold=.0 crumb=2 key=-.7,.7
//@ shot 2.0 sharp=.9 hold=.0 crumb=2 key=-.7,.7
//@ shot 2.0 sharp=.9 hold=.0 crumb=2 key=-.7,.7
// The hunting sprites as they will be photographed: a flat side view, 32 x 32
// cells, four to a row. Orthographic, so every frame keeps its feet on the line.
#include "core.glsl"
#include "march.glsl"
#include "wild.glsl"
Beast A;Hare H;Bird B;int cell;
void scene(vec3 p){
    if(cell==5||cell==6)hare(p,H);else if(cell==4||cell==7){if(cell==7&&SHOT==2)bird(p,B);else bison(p,A);}
    else deer(p,A);
}
void shoot(vec2 uv){
    vec2 g=vec2(uv.x*2.+2.,uv.y*2.+1.);vec2 k=floor(g),q=fract(g)-.5;    // 4 x 2 cells
    cell=int(k.x)+4*int(1.-k.y);
    float W=cell==4||cell==7?3.4:cell==5||cell==6?.78:cell==3?3.3:cell==2?2.0:2.45;       // metres across a cell
    if(cell==7&&SHOT==2)W=1.3;
    float px=W/32.,t=T*1.25;
    if(cell==5||cell==6)H=cell==5?hareSit(T,0.,px):hareRun(t*1.4,px);
    else if(cell==7&&SHOT==2)B=birdPerch(RAVEN,T,px);
    else if(cell==4||cell==7)A=cell==4?wildWalk(BISON,T*.9,px):wildRun(BISON,t,px);
    else{
        int kind=cell==2?(SHOT==0?DOE:SHOT==1?PRONG:DOE):cell==3?(SHOT==2?PRONG:ELK):BUCK;
        A=cell==0?(SHOT==0?wildStand(BUCK,T,.0,0.,0.,px):SHOT==1?wildWalk(BUCK,T*.9,px):wildStand(BUCK,T,.0,0.,1.,px)):cell==1?wildRun(BUCK,t,px):SHOT==1?wildRun(kind,t,px):wildStand(kind,T,0.,0.,0.,px);
    }
    vec3 ro=vec3(q.x*W+W*.04,(q.y+.47)*W,-6.),rd=vec3(0,0,1);FOC=1e3;
    INK=1.;
    float s=march(ro,rd,.1,12.);
    if(s>0.)INK=0.;
}
#include "head.glsl"
