// The in-game sprite, side on and facing left, no perspective. The wagon alone
// stands 24 pixels tall. Shot 0: ink on paper and lit on black. Shot 1: lit,
// twice. Shot 2: wagonFar() at 14 pixels wide in ink and 20 pixels wide lit.
//@ shot 2.0 sharp=1.0 hold=.0 key=-.7,.7 crumb=0
//@ shot 2.0 sharp=1.0 hold=.0 key=-.7,.7 crumb=0
//@ shot 2.0 sharp=1.0 hold=.0 key=-.7,.7 crumb=0
#include "core.glsl"
#include "march.glsl"
#include "wagon.glsl"
const float TALL=24.,SCALE=3.36/TALL;                   // metres in one pixel
int WHICH;
void scene(vec3 p){
    p.x=-p.x;float d=T*1.0;
    if(SHOT<2)wagon(p,d,wagonSway(d+3.)*1.4,1.);
    else wagonFar(p,d,wagonSway(d+3.)*1.4,1.);
}
void shoot(vec2 uv){
    vec2 s=uv/PIX;                                       // pixels from the centre
    float half_=s.x<0.?-32.:32.;WHICH=s.x<0.?0:1;
    float size=SHOT==2?(WHICH==0?14.:20.)/4.4:1./SCALE;    // pixels in one metre
    vec2 w=vec2(s.x-half_,s.y+(SHOT==2?8.:12.))/size;     // metres, y=0 on the wheels
    FOC=1e2;                                             // parallel rays, so no footprint() here
    vec3 ro=vec3(w,-6.),rd=vec3(0,0,1);
    bool ink=SHOT==0&&WHICH==0||SHOT==2&&WHICH==0;
    wgPx=1./size;wgTongue=0.;wgGear=ink?0.:1.;
    INK=ink?1.:0.;
    vec3 l=normalize(vec3(-.42,.62,-.66));
    float t=march(ro,rd,.5,14.);
    if(t>0.){
        vec3 p=ro+rd*t;float px=1./size;vec3 n=normal(p,px*.2);DEPTH=t;ID=2.;
        INK=paintWagon(n,rd,l,shadow(p+n*.02,l,.05,5.,14.),px,.05);
        if(ink)RIM=-1.;
    }
}
#include "head.glsl"
