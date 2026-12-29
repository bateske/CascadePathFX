//@ shot 3.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 3.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 3.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 3.0 sharp=.9 hold=.05 key=-.5,1
// The raft at game size, 32 px long. 0 and 1 from behind and above, as the
// player sees it, straight and swung to the right. 2 and 3 the side and the
// bow. Even shots on dead black, odd ones on white with a black keyline.
#include "core.glsl"
#include "march.glsl"
#include "build.glsl"
float SLOT;
void scene(vec3 p){
    p=bTurn(p,SHOT<2?PI/2.-.75*SLOT:-PI/2.*SLOT-.45*SLOT);
    p.yz=rot(.10*sin(T*2.3+SLOT))*p.yz;p.xy=rot(.08*sin(T*2.9+SLOT))*p.xy;
    raft(p,.7*sin(T*1.7+SLOT),.2,T);
}
void shoot(vec2 uv){
    SLOT=step(0.,uv.x);
    vec2 q=vec2(uv.x+.5-SLOT,uv.y);
    INK=SHOT%2==1?1.:0.;
    Cam c=lens(SHOT<2?vec3(0,11.3,-8.8):vec3(0,3.5,-14.),vec3(SHOT<2||SLOT>.5?0.:-.7,.6,SHOT<2?-.5:0.),1.25);
    vec3 rd=ray(c,q);bPx=footprint(14.);
    float t=march(c.ro,rd,3.,40.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.01),k=normalize(SHOT<2?vec3(-.36,.84,-.42):vec3(-.55,.55,-.62));
        INK=paintBuild(n,rd,k,shadow(p,k,.05,8.,20.),footprint(t),0.);ID=2.;DEPTH=t;if(SHOT%2==1)RIM=-1.;
    }
}
#include "head.glsl"
