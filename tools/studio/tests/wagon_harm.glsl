// The wagon in trouble, and the view from inside it.
//@ shot 3.0 sharp=.9 hold=.05 key=.7,.7
//@ shot 3.0 sharp=.9 hold=.05 key=.7,.7
//@ shot 4.0 sharp=.9 hold=.05 key=.3,1
//@ shot 4.0 sharp=.9 hold=.05 key=.3,1
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
const int GROUND=90,WATER=91;
float X,ROLL,WIND;
void scene(vec3 p){
    if(SHOT==2)put((p.y+.03*sin(p.x*1.7+T*2.)+.025*sin(p.z*2.6-p.x*.8+T*2.7))*.9,WATER,p);
    else put((p.y+.06-.12*noise(p.xz*.8))*.9,GROUND,p);
    vec3 q=p;if(SHOT<3)q.x=-q.x;q.x-=X;
    if(SHOT==2)q=wagonAfloat(q,T,.95,.13);
    wagon(q,SHOT==2?0.:X,ROLL,WIND);
}
void shoot(vec2 uv){
    X=0.;ROLL=0.;WIND=1.;Cam c;vec3 l;float amb=.05;
    if(SHOT==0){                                         // gale, frozen by lightning from the right
        uv+=shake(.008,6.);X=T*.35-.9;WIND=3.;wgTorn=.45+.55*ease(.2,1.6,T);ROLL=.05*sin(T*5.)+.05;
        c=lens(vec3(.5,.8,-6.4),vec3(.55,1.85,0),1.5);l=normalize(vec3(.35,.62,-.60));wgInk=.8;}
    if(SHOT==1){                                         // the front wheel lets go
        float f=sat((T-.5)/.45);wgDrop=-f*f*(1.-.10*sin(sat(T-.95)*18.)*exp(-(T-.95)*5.)*step(.95,T));
        X=T<.6?T*.5-.3:0.*T+0.-.0;X=min(T,.6)*.5-.3;wgTongue=0.;
        c=lens(vec3(-1.6,1.1,-7.0),vec3(-.2,1.45,0),1.65);l=normalize(vec3(-.45,.60,-.62));}
    if(SHOT==2){                                         // afloat on the moon road
        X=T*.2;wgTongue=0.;wgWet=.12;wgInk=.6;
        c=lens(vec3(-1.6,1.25,-7.2),vec3(-.2,.95,0),1.6);l=normalize(vec3(.25,.93,-.10));wgThru=0.;amb=0.;}
    if(SHOT==3){                                         // looking back out of the puckered oval
        wgInside=1.;wgOpen=1.25;wgThru=.55;X=0.;ROLL=.05*sin(T*1.7);WIND=1.;
        c=lens(vec3(-.30+.04*T,1.95,-.12),vec3(-1.9,2.12,.02),.86);l=normalize(vec3(-.35,.75,.55));amb=0.;}
    vec3 rd=ray(c,uv);
    wgPx=SHOT==3?.02:footprint(length(c.ro-vec3(0,1.2,0)));
    INK=0.;
    if(SHOT==3)INK=1.;
    if(SHOT==2)INK=disc(uv,vec2(.52,.36),.075);
    float t=march(c.ro,rd,.1,60.);
    if(t>0.){
        vec3 p=c.ro+rd*t;float px=footprint(t);vec3 n=normal(p,max(.003,px*.12));DEPTH=t;
        float sh=shadow(p+n*.01,l,.03,6.,18.);
        if(M==GROUND){INK=SHOT==3?step(.55,noise(p.xz*vec2(.12,.5))):.95*sh*step(.62,noise(p.xz*vec2(.5,1.9)+9.));ID=1.;}
        else if(M==WATER){
            float road=exp(-wgSq((p.x+1.4-.25*(p.z))*.42));
            INK=step(.5,road+.9*(noise(vec2(p.x*.9,p.z*3.2-T*.8))-.5))*step(.9,length((p.xz-vec2(-X,.3))/vec2(2.6,1.5)));ID=1.;}
        else{INK=paintWagon(n,rd,l,sh,px,amb);ID=2.;if(SHOT==2)RIM=1.;}
    }
}
#include "head.glsl"
