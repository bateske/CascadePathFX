//@ shot 2.4 sharp=.6 hold=.04
//@ shot 3.0 sharp=.6 hold=.04
//@ shot 3.0 sharp=.6 hold=.04
//@ shot 3.0 sharp=.6 hold=.04
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "fire.glsl"
void scene(vec3 p){put(p.y,80,p);}
void shoot(vec2 uv){
    if(SHOT==0){
        // something goes in. a black pool, the splash against the dark, rings running out
        Cam c=lens(vec3(0,.75,-3.),vec3(0,.42,0),1.6);vec3 rd=ray(c,uv);
        float a=mod(T,1.2)-.08;float s=1.+floor(T/1.2);
        if(rd.y<0.){float t=-c.ro.y/rd.y;vec3 p=c.ro+rd*t;INK=max(fxRings(p.xz,footprint(t),a,1.1,1.7,vec2(0,1),s),fxRings(p.xz-vec2(.9,.6),footprint(t),a-.35,.7,.35,vec2(0,1),s+2.));
            INK=max(INK,.8*step(.70,strokes(p.xz,footprint(t),1.3,12.))*smoothstep(2.,5.,p.z));DEPTH=t;}
        float z,px;vec2 q=fxCard(c,vec3(0),uv,z,px);fxSpeck(fxSplash(q,px,a,.62,s),z-.3);
        return;
    }
    if(SHOT==1){
        // the raft's forward logs slam down and throw the river over themselves
        INK=0.;float m=1.5,beat=mod(T,1.5),n=floor(T/1.5);
        float pitch=.16*sin(TAU*(beat/1.5+.18)),heave=.05*sin(TAU*(beat/1.5));
        vec2 q=rot(pitch)*(uv-vec2(.55,-.16+heave))+vec2(.62,0);
        float d=1.;
        for(int i=0;i<4;i++){vec2 e=q-vec2(.02*hash(float(i)+3.)+.11*float(i),.075*float(i)-.02);d=min(d,max(length(max(abs(e-vec2(.75,0))-vec2(.75,.0),0.))-.046-.006*noise(e.x*7.+float(i)),-1.));}
        float w=uv.y+.24-.05*sin(uv.x*4.+T*3.)-.02*sin(uv.x*11.-T*5.);
        INK=step(.60,strokes(vec2(uv.x-T*.7,uv.y*1.4),PIX,3.,7.))*fxIn(w,PIX);
        vec2 o=uv-vec2(-.06,-.22);
        vec2 e=fxDust(vec2(o.x,o.y+.05)*m,PIX*m,T,1.7,.50,vec3(-.3,.8,.35),0.,1.,3.);INK=mix(INK,e.x,e.y);
        INK=mix(INK,0.,fxIn(d-PIX,PIX));INK=max(INK,fxIn(abs(d)-.010,PIX)*step(.18,q.y+.02*sin(q.x*9.)));
        fxSpeck(fxSplash(o*m,PIX*m,beat-.35,.62,n+2.),0.);
        fxSpeck(fxSpray(o*m,PIX*m,T,vec2(-1.3,3.4),.5,.05,54,1.),0.);
        return;
    }
    if(SHOT==2){
        // hauled out of the river: canvas edge and an ox's flank, streaming
        INK=.0;
        float belly=uv.y-(.16+.03*sin(uv.x*3.+1.)-.10*smoothstep(-.2,-.6,uv.x));
        vec2 q=vec2(uv.x+.95,uv.y-.16);float m=1.5;
        float wet=mix(1.,.25,U);
        INK=max(INK,fxPour((uv-vec2(-.95,.14))*m,PIX*m,T,1.05*m,.62*m,wet,26,1.));
        INK=max(INK,fxPour((uv-vec2(.25,.02))*m,PIX*m,T,.55*m,.5*m,wet*.8,10,2.));
        float beast=min(sdLimb(uv,vec2(.35,.14),vec2(.75,.12),.15,.13),sdLimb(uv,vec2(.75,.14),vec2(.93,.25),.10,.07));
        beast=min(beast,min(sdLimb(uv,vec2(.3,.1),vec2(.27,-.42),.05,.03),sdLimb(uv,vec2(.75,.1),vec2(.78,-.42),.05,.03)));
        INK=mix(INK,0.,fxIn(beast,PIX));INK=max(INK,fxIn(abs(beast)-.011,PIX)*step(.08,uv.y));
        float cl=max(-belly,0.);INK=mix(INK,.95*step(.42,noise(vec2(uv.x*7.+uv.y*3.,uv.y*2.))),step(0.,belly)*step(uv.x,.12));
        float w=uv.y+.42;fxLight(fxRainHits(uv,T*.9,-.47,-.40,.95,2.),0.);
        return;
    }
    // a trout clear of the water with every drop backlit
    float a=T-.2,s=mod(a,1.4);
    float z=1.;vec2 q=(uv-vec2(0.,-.42))*1.5;float px=PIX*1.5;
    INK=.95*step(.60,strokes(vec2(uv.x,uv.y+.0),PIX,1.4,10.))*step(uv.y,-.42);
    INK=max(INK,disc(uv,vec2(.45,.22),.17));
    fxSpeck(fxSplash(q,px,s,.95,4.+floor(a/1.4)),0.);
}
#include "head.glsl"
