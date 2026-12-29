//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08 key=.5,.8
// Every prop in nature.glsl. 0 cumulus with the light behind us, 1 the sun
// breaking out of it, 2 shafts walking over the west, 3 the shelf cloud rolling
// in, 4 mares' tails at sundown, 5 inside the forest.
#include "core.glsl"
#include "sky.glsl"
#include "land.glsl"
#include "nature.glsl"
void scene(vec3 p){grove(p,2.5);}
bool plain(vec3 ro,vec3 rd,vec3 l,float shade,float amb){
    float g=reachPrairie(ro,rd,1.,1600.);if(g<0.)return false;
    Q=ro+rd*g;float px=footprint(g);
    INK=paintPrairie(prairieNormal(Q.xz,px),rd,l,shade>0.?cloudshade(Q.xz,shade,46.,vec2(5.,3.)):1.,px,amb);return true;
}
void shoot(vec2 uv){
    float t,s;vec3 l;vec2 k;Cam c;vec3 rd;RUTS=0.;
    if(SHOT<2){
        c=lens(vec3(T*.1,0.,0.),vec3(0.,2.6,10.),1.3);rd=ray(c,uv);
        l=SHOT==0?normalize(vec3(-.8,.5,-.3)):normalize(vec3(-.12,.40,1.));
        vec2 sun=skyScreen(c,l);s=SHOT==0?0.:disc(uv,sun,.13);
        if(SHOT==1)s=max(s,godrays(uv,sun,30.,1.2,2.)*step(.2,length(uv-sun)));
        k=cumulus(c.ro,rd,l,vec3(9.,.5,18.),2.6,2.2,7.,t);s=mix(s,k.y,k.x);
        k=cumulus(c.ro,rd,l,vec3(-7.,.7,16.),2.2,2.,4.,t);s=mix(s,k.y,k.x);
        k=cumulus(c.ro,rd,l,vec3(.5+T*.05,.8,11.),2.6,1.6,1.,t);s=mix(s,k.y,k.x);
        INK=s;return;
    }
    if(SHOT==2){
        c=lens(vec3(T*.3,9.,-14.),vec3(T*.3,12.,20.),1.1);rd=ray(c,uv);l=normalize(vec3(.10,.55,1.));
        if(plain(c.ro,rd,l,.56,.14))return;
        INK=godrays(uv,vec2(.10+.02*T,.62),30.,1.5,5.);
        k=cumulus(vec3(0),rd,l,vec3(-4.+T*.05,4.6,12.),2.2,2.2,1.,t);INK=mix(INK,k.y,k.x);
        k=cumulus(vec3(0),rd,l,vec3(6.+T*.05,5.0,12.),2.2,2.2,6.,t);INK=mix(INK,k.y,k.x);
        return;
    }
    if(SHOT==3){
        c=lens(vec3(0.,.05,-3.4),vec3(0.,.62,0.),1.1);rd=ray(c,uv);l=normalize(vec3(-.8,.30,-.5));
        float v=shelfcloud(c.ro,rd,l,.45*U,t);INK=t>0.?v:1.;
        vec3 gd=normalize(rd-vec3(0,.012,0));if(reachPrairie(vec3(T*.3,2.2,-14.),gd,1.,900.)>0.)INK=0.;
        return;
    }
    if(SHOT==4){
        c=lens(vec3(0.),vec3(0.,3.0,10.),1.2);rd=ray(c,uv);l=normalize(vec3(-.35,.06,1.));
        vec2 sun=skyScreen(c,l);
        INK=max(cirrus(rd,vec2(.02,.01),.44,1.5,1.)*step(.30,length(uv-sun)),disc(uv,sun,.22));
        if(reachPrairie(vec3(0,2.,0),rd,1.,900.)>0.)INK=0.;return;
    }
    l=normalize(vec3(.45,.95,.55));
    c=lens(vec3(-1.+T*.25,1.3,-9.),vec3(-.6+T*.2,1.9,0.),1.15);rd=ray(c,uv);
    t=march(c.ro,rd,.5,40.);
    INK=groveShafts(c.ro,rd,t<0.?40.:t,l,2.2,1.);
    if(t>0.){vec3 p=c.ro+rd*t,n=normal(p,.01+footprint(t)*.5);DEPTH=t;ID=M==DUFF?1.:2.;
        INK=max(INK*step(3.,t),paintGrove(n,rd,l,groveLight(p,l,2.2),footprint(t),0.));if(M==TRUNK&&t<16.)RIM=1.;}
}
#include "head.glsl"
