//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.10
//@ shot 3.0 sharp=.9 hold=.08
//@ shot 3.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 3.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 4.0 sharp=.9 hold=.08
//@ shot 3.0 sharp=.9 hold=.08
//@ shot 3.0 sharp=.9 hold=.08
// Every prop in land.glsl at the size and in the light the storyboard wants.
//  0 the divide     1 mount hood   2 cloud shadow   3 the trail    4 moonlit river
//  5 rapids         6 under water  7 chimney rock   8 independence 9 the gorge
// 10 a crest       11 one tree    12 forest in mist 13 bare and dead trees 14 river at dawn
#include "core.glsl"
#include "sky.glsl"
#include "land.glsl"
#include "nature.glsl"
void scene(vec3 p){
    if(SHOT==5)put((p.y-rapids(p.xz,1.))*.55,RAPID,p);
    if(SHOT==7)chimney(p);
    if(SHOT==8)independence(p);
    if(SHOT==9)gorge(p);
    if(SHOT==10)crag(p);
}
// The plain behind a rock. Leaves tone in INK when it is nearer than t.
bool plain(Cam c,vec3 rd,vec3 l,float t,float lit,float amb){
    float g=reachPrairie(c.ro,rd,1.,1600.);if(g<0.||(t>0.&&t<g))return false;
    Q=c.ro+rd*g;float px=footprint(g);DEPTH=g;
    INK=paintPrairie(prairieNormal(Q.xz,px),rd,l,lit<1.?cloudshade(Q.xz,lit,60.,vec2(6.,1.)):1.,px,amb);return true;
}
float bank(vec2 q){return max(stand(q,9.,.20,3.),step(q.y,.02+.03*noise(q.x*3.)));}
void shoot(vec2 uv){
    float t,d;vec2 k;vec3 l;Cam c;vec3 rd;
    if(SHOT==0){                                    // crane up past the spruces
        l=normalize(vec3(-.9,.42,-.12));float up=glide(U);
        c=lens(vec3(-.1+T*.02,.35+up*.12,0.),vec3(.3,1.45+up*.3,7.),1.35);rd=ray(c,uv);
        INK=mountains(c.ro,rd,l,PEAKS,1.,1.1,t);DEPTH=t<0.?1e4:t;
        if(t<0.){k=cumulus(c.ro,rd,l,vec3(5.+T*.05,3.6,14.),1.8,2.6,4.,d);INK=k.y;}
        INK=max(INK,spindrift(uv,toScreen(c,summit(PEAKS,0)).xy,.50,1.));
        INK=max(INK,spindrift(uv,toScreen(c,summit(PEAKS,1)).xy,.26,4.));
        vec2 q=uv+vec2(T*.03,.62+up*.42);
        float g=max(max(spruce(q-vec2(-.78,0),.92,1.),spruce(q-vec2(-.42,-.06),.62,2.)),max(spruce(q-vec2(.95,-.02),.86,3.),spruce(q-vec2(.62,-.10),.55,7.)));
        g=max(g,step(q.y,.10+.03*noise(q.x*5.)));
        if(g>.5)INK=0.;return;
    }
    if(SHOT==1){
        l=normalize(vec3(-.9,.42,-.12));
        c=lens(vec3(-1.6+T*.05,.7,-6.),vec3(.3,1.55,0.),1.45);rd=ray(c,uv);
        INK=mountains(c.ro,rd,l,HOOD,1.2,1.1,t);DEPTH=t<0.?1e4:t;
        if(t<0.){k=cumulus(c.ro,rd,l,vec3(9.6+T*.04,2.1,12.),1.9,1.6,1.,d);INK=k.y;}
        return;
    }
    if(SHOT==2||SHOT==3){
        l=normalize(SHOT==2?vec3(-.9,.24,.25):vec3(1.,.14,.05));
        c=SHOT==2?lens(vec3(T*.5,2.6,-14.),vec3(T*.5,1.2,20.),1.2):lens(vec3(-6.+T,1.5,.5),vec3(20.+T,1.9,0.),1.2);rd=ray(c,uv);
        if(plain(c,rd,l,-1.,SHOT==2?.47:1.,SHOT==2?.13:-.14))return;
        if(SHOT==2){k=cumulus(c.ro,rd,normalize(vec3(-.8,.5,-.4)),vec3(4.+T*.2,6.,60.),14.,1.6,1.,d);INK=k.y;}
        else INK=disc(uv,skyScreen(c,l),.24);
        return;
    }
    if(SHOT==4){
        l=normalize(vec3(.22,.19,1.));
        c=lens(vec3(T*.15,1.6,0.),vec3(T*.15,1.25,10.),1.3);rd=ray(c,uv);
        vec2 moon=skyScreen(c,l);float h=skyScreen(c,normalize(vec3(rd.x,0.,rd.z))).y,pan=T*.012;
        if(uv.y>h){INK=disc(uv,moon,.115)*(1.-bank(uv-vec2(-pan,h)));return;}
        vec3 p=c.ro+rd*reachWater(c.ro,rd,0.);
        vec2 q=vec2(uv.x,h-uv.y)+ripple(c.ro,rd,p,.4)+vec2(pan,0.);
        INK=lightroad(c.ro,rd,p,l,.15,.4)*(1.-bank(q));return;
    }
    if(SHOT==5){
        l=normalize(vec3(-.5,.5,.6));
        c=lens(vec3(T*.3,1.15+.08*sin(T*3.),-6.),vec3(T*.3,.75,2.),1.3,.03*sin(T*2.));rd=ray(c,uv);t=march(c.ro,rd,1.,60.);
        if(t>0.){vec3 p=c.ro+rd*t,n=normal(p,.02);INK=paintRapids(n,rd,l,1.,footprint(t),0.);}
        for(int i=0;i<3;i++){vec3 s=toScreen(c,vec3(-2.6+2.4*float(i),.35,1.+float(i)));if(spray(uv,s.xy,.13,float(i)+1.)>0.){INK=1.;SPECK=1.;}}
        return;
    }
    if(SHOT==6){
        l=normalize(vec3(.15,.75,.6));
        c=lens(vec3(T*.1,-2.,0.),vec3(T*.1,-1.7,6.),1.);rd=ray(c,uv);
        INK=max(undersurface(c.ro,rd,l,t),godrays(uv,vec2(.12,.8),22.,1.35,3.));
        if(rd.y<0.){float b=(-3.6-c.ro.y)/rd.y;vec3 p=c.ro+rd*b;if(b<4.5)INK=max(INK,caustics(p.xz*.6,footprint(b),1.));}
        return;
    }
    if(SHOT==7){
        RUTS=0.;l=normalize(vec3(.05,.11,1.));c=lens(vec3(-30.+T*3.,6.,-330.),vec3(-6.,46.,0.),2.3);rd=ray(c,uv);
        t=march(c.ro,rd,1.,900.);
        if(!plain(c,rd,l,t,1.,-.18)&&t<0.)INK=disc(uv,skyScreen(c,l),.42);return;
    }
    if(SHOT==8){
        l=normalize(vec3(-.9,.40,-.05));c=lens(vec3(-30.+T*3.,6.,-150.-T*6.),vec3(2.,24.,0.),1.6);rd=ray(c,uv);RUTS=0.;
        t=march(c.ro,rd,1.,900.);if(plain(c,rd,l,t,1.,-.10))return;
        if(t<0.){INK=stars(uv,.012,2.);SPECK=INK;return;}
    }
    if(SHOT==9){
        l=normalize(vec3(.35,.7,-.75));c=lens(vec3(-260.+T*8.,120.,-10.),vec3(T*8.,40.,14.),1.2);rd=ray(c,uv);
        t=march(c.ro,rd,1.,1400.);float g=reachWater(c.ro,rd,0.);if(g>0.&&(t<0.||g<t)){INK=1.;return;}
    }
    if(SHOT==10){
        l=normalize(vec3(-.8,.5,-.2));c=lens(vec3(T*.4,.9,-10.),vec3(T*.4,.9,0.),1.2);rd=ray(c,uv);t=march(c.ro,rd,1.,80.);
    }
    if(SHOT==11){
        vec2 sun=vec2(.10,-.03-.012*T),at=vec2(-.10,-.30);
        float h=-.31+.05*sin(uv.x*1.7+.6)+.025*noise(uv.x*3.);
        float g=max(tree(uv-at,.80,0,3.,.6,1.),step(uv.y,h));
        INK=disc(uv,sun,.40)*(1.-g);
        float v=grasslit(uv-vec2(0,-.52),9.,.30,.7,1.,d);if(d>.5)INK=v*step(.2,abs(uv.x-sun.x)-.2);
        return;
    }
    if(SHOT==12){float v=forest(uv-vec2(0,-.5),T*.05,.85,.5,2.,d);INK=d>.5?v:1.;return;}
    if(SHOT==13){
        float g=max(tree(uv-vec2(-.55,-.38),.8,1,3.,.6,1.),tree(uv-vec2(.45,-.36),.8,2,5.,.5,1.));
        INK=1.-max(g,step(uv.y,-.34+.03*sin(uv.x*2.)+.02*noise(uv.x*4.)));
        float s=seedheads(uv-vec2(0,-.52),4.5,.42,.6,4.,d);if(max(s,grass(uv-vec2(0,-.52),12.,.22,.7,2.))>.5)INK=0.;
        return;
    }
    if(SHOT==14){
        c=lens(vec3(T*.2,1.3,0.),vec3(T*.2,1.15,10.),1.3);rd=ray(c,uv);
        float h=skyScreen(c,normalize(vec3(rd.x,0.,rd.z))).y,pan=T*.016;
        if(uv.y>h){INK=1.-bank(uv-vec2(-pan,h));return;}
        vec3 p=c.ro+rd*reachWater(c.ro,rd,0.);vec2 r=ripple(c.ro,rd,p,.4);
        INK=(1.-bank(vec2(uv.x+pan,(h-uv.y)*.8)+r*1.6))*step(-.40,r.y*20.);return;
    }
    if(t<0.)return;
    vec3 p=c.ro+rd*t,n=normal(p,max(.02,footprint(t)*.7));DEPTH=t;ID=1.;
    INK=paintRock(n,rd,l,shadow(p+n*footprint(t),l,footprint(t)*2.,SHOT==10?8.:80.,30.),footprint(t),0.);
}
#include "head.glsl"
