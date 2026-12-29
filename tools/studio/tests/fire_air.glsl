//@ shot 4.0 sharp=.6 hold=.05
//@ shot 4.0 sharp=.6 hold=.05
//@ shot 3.0 sharp=.7 hold=.05
//@ shot 2.6 sharp=.7 hold=.05
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "fire.glsl"
// the old wheel, so this test does not wait for the wagon shop
void testWheel(vec3 p,vec3 at,float r,float a,float n){
    vec3 q=p-at;float rr=length(q.xy);
    if(max(rr-r,abs(q.z)-.2)>.35){put(max(rr-r,abs(q.z)-.2),WOOD,q);return;}
    float rim=length(max(abs(vec2(rr-r+.045,q.z))-vec2(.032,.035),0.))-.014;
    vec2 e=rot(a)*q.xy;float k=TAU/n,b=(fract(atan(e.y,e.x)/k)-.5)*k;vec2 s=rr*vec2(cos(b),sin(b));
    float spoke=length(vec2(max(abs(s.x-r*.5)-r*.46,0.),length(vec2(s.y,q.z))))-.032;
    put(min(min(rim,spoke),max(rr-.105+.03*abs(q.z)*4.,abs(q.z)-.17)),WOOD,q);
}
void scene(vec3 p){
    put(p.y+.02*noise(p.xz*3.),80,p);
    testWheel(p,vec3(0,.74,0),.74,T*2.4,14.);
    testWheel(p,vec3(0,.74,1.6),.74,T*2.4+.2,14.);
}
void shoot(vec2 uv){
    if(SHOT==0){
        // left: moonlit smoke on night. right: dark smoke on a bright evening
        bool day=uv.x>0.;vec2 q=uv-vec2(day?.45:-.5,-.12);
        INK=day?.95:0.;
        vec3 l=day?vec3(-.8,.45,.0):vec3(-.8,.45,.35);
        fxOver(fxPlume(q/.16,PIX/.16,T,3.7,.13,.50,day?.9:-.5,l,0.,1.,day?2.:1.),5.);
        float roof=max(uv.y-(-.18-.55*abs(q.x+.12)+.012*noise(uv.x*30.)),-1.);
        float chim=sdBox(q-vec2(0,-.04),vec2(.035,.05));
        INK=mix(INK,0.,max(fxIn(roof,PIX),fxIn(chim,PIX)));
        if(!day){float e=max(fxIn(abs(roof)-.008,PIX)*step(q.x,-.12)*step(uv.y,-.17),fxIn(abs(q.x+.033)-.006,PIX)*step(abs(q.y+.04),.05));INK=max(INK,e);}
        return;
    }
    if(SHOT==1){
        // breath from a bearded man against the dawn, a kettle steaming at night
        if(uv.x<.1){
            INK=0.;
            vec2 q=uv-vec2(-.68,.0);
            float a=mod(T,2.2);
            float br=fxBreath(uv-vec2(-.46,-.03),PIX,T,2.2,vec2(.42,.02),2.);INK=br;
            float d=min(sdLimb(q,vec2(-.02,.03),vec2(.02,-.05),.17,.14),sdLimb(q,vec2(.12,.03),vec2(.19,-.01),.025,.022));
            d=min(d,sdLimb(q,vec2(.05,-.08),vec2(.09,-.20),.12,.05));
            d=min(d,sdLimb(q,vec2(-.38,.13),vec2(.30,.10),.016,.010));
            d=min(d,sdLimb(q,vec2(-.05,.16),vec2(-.02,.25),.16,.13));
            d=min(d,sdLimb(q,vec2(-.15,-.1),vec2(-.35,-.6),.12,.38));
            INK=mix(INK,0.,fxIn(d,PIX));
            INK=max(INK,fxIn(abs(d)-.011,PIX)*smoothstep(.0,.1,q.x+.4*abs(q.y)*step(0.,q.y)-.02)*step(-.34,q.y));
            return;
        }
        INK=0.;
        vec2 k=uv-vec2(.62,-.17);
        fxOver(fxFlame(uv-vec2(.64,-.47),PIX,T,.40,.52,0.,3.),5.);
        float pot=min(length(k*vec2(1.,1.2))-.13,sdLimb(k,vec2(-.10,-.02),vec2(-.23,.12),.04,.018));
        pot=min(pot,max(length(k-vec2(0,.08))-.07,-k.y));pot=min(pot,length(k-vec2(0,.165))-.018);
        pot=min(pot,abs(length((k-vec2(0,.06))*vec2(1.,.8))-.17)-.010);
        fxLight(fxWisp(k-vec2(-.24,.14),PIX,T,.50,.030,-.12,1.),5.);
        INK=mix(INK,0.,fxIn(pot-PIX*.6,PIX));
        INK=max(INK,fxIn(abs(pot)-.009,PIX)*step(.02,k.y));
        return;
    }
    if(SHOT==2){
        Cam c=lens(vec3(.9,.35,-3.2),vec3(.7,.62,0),1.35);vec3 rd=ray(c,uv);
        float s=halo(uv,vec2(.75,.0),.12,.3);INK=disc(uv,vec2(-.30,.06),.42);
        float t=march(c.ro,rd,.2,40.);
        vec3 l=normalize(vec3(-.35,.2,.9));
        if(t>0.){
            vec3 p=c.ro+rd*t,n=normal(p,.004);float px=footprint(t);
            if(M==80){vec3 r=p+vec3(T*1.8,0,0);INK=dry(.75*shadow(p+n*.02,l,.03,5.,12.)*exp(-t*.05)+.1,strokes(r.xz,px,1.5,6.),.9);ID=1.;}
            else {INK=paintWagon(n,rd,l,1.,px,0.);ID=2.;RIM=1.;}
            DEPTH=t;
        }
        float z,px;vec2 q=fxCard(c,vec3(.1,0,1.7),uv,z,px);
        fxOver(fxDust(q,px,T+3.,2.6,1.0,vec3(-.75,.6,.15),.0,1.,3.),z);
        q=fxCard(c,vec3(.15,0,-.2),uv,z,px);
        fxOver(fxDust(q,px,T+3.,2.4,.62,vec3(-.75,.6,.15),.0,1.,1.),z);
        for(int i=0;i<3;i++){q=fxCard(c,vec3(-1.3+.5*float(i),0,-.5),uv,z,px);fxOver(fxPuff(q,px,T-.3-.7*float(i),.9,vec2(.25,.22),.22,vec3(-.75,.6,.15),0.,1.,4.+float(i)),z);}
        return;
    }
    // a rifle goes off
    float t0=.5,a=T-t0;vec2 m=vec2(-.12,.02);
    float kick=.03*exp(-max(a,0.)*5.)*step(0.,a);
    fxOver(fxPuff(uv-m,PIX,a,2.1,vec2(.62,.05),.22,vec3(-.6,.7,.10),0.,1.,7.),5.);
    fxOver(fxPuff(uv-m-vec2(-.33,.05),PIX,a,1.2,vec2(-.02,.14),.08,vec3(-.45,.7,.45),0.,1.,9.),5.);
    vec2 g=uv+vec2(kick,-kick*.5);
    float gun=min(sdLimb(g,vec2(-.75,-.10),m+vec2(-.38,0),.045,.028),sdLimb(g,m+vec2(-.4,0.),m,.016,.012));
    gun=min(gun,sdLimb(g,vec2(-1.1,-.35),vec2(-.62,-.08),.13,.05));
    INK=mix(INK,0.,fxIn(gun-.012,PIX));INK=max(INK,fxIn(abs(gun)-.007,PIX)*step(0.,g.y+.05+.1*(g.x+.5)));
    INK=max(INK,fxMuzzle(uv-m,PIX,a,vec2(1,.02),.55,1.));
}
#include "head.glsl"
