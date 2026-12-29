//@ shot 4.0 sharp=.6 hold=.05
//@ shot 3.4 sharp=.6 hold=.05
//@ shot 3.4 sharp=.6 hold=.05
//@ shot 3.0 sharp=.6 hold=.04
//@ shot 2.4 sharp=.5 hold=.03
//@ shot 3.0 sharp=.7 hold=.05
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "fire.glsl"
float OPEN;
void scene(vec3 p){
    if(SHOT==5){fxStrip(p-vec3(-1.7,2.6,0),T,3.0,.8,.8,2.);put(length(p.xz-vec2(-1.75,0))-.06-.02*noise(p.y*3.),81,p);put(p.y,80,p);return;}
    put(p.y+.03*noise(p.xz*3.),80,p);
    // a wall with double doors opening away from us
    float wall=max(abs(p.z-4.)-.12,-sdBox(p.xy-vec2(0,1.3),vec2(1.15,1.45)));
    wall+=.02*noise(vec2(p.x*7.,p.y*.7));
    put(wall,81,p);
    put(sdBox(p-vec3(-1.15+(-OPEN)*.5-.0,1.3,4.),vec3(1.15-OPEN*.5,1.45,.06)),81,p);
    put(sdBox(p-vec3(1.15+OPEN*.5,1.3,4.),vec3(1.15-OPEN*.5,1.45,.06)),81,p);
}
float still(vec2 uv){                                    // a cabin under stars, one lit window
    float r=uv.y-(-.02-.42*abs(uv.x+.25)+.01*noise(uv.x*30.));
    float house=max(r,abs(uv.x+.25)-.46);house=max(house,-uv.y-.32);
    float roof=max(max(r,-r-.05),abs(uv.x+.25)-.52);
    float g=step(uv.y,-.30+.02*noise(uv.x*4.));
    float s=stars(uv,.02,3.);s=max(s,disc(uv,vec2(.55,.24),.11));
    s=mix(s,.06,fxIn(house,PIX));s=max(s,fxIn(roof,PIX));
    s=mix(s,.9*step(.42,strokes(uv*vec2(1,3),PIX,1.5,6.)),g);
    float win=sdBox(uv-vec2(-.10,-.19),vec2(.055,.055));s=max(s,fxIn(win,PIX)*step(.008,abs(uv.x+.10)));
    return s;
}
void shoot(vec2 uv){
    if(SHOT==0){
        OPEN=.03+1.1*glide(.1,.95,U);
        Cam c=lens(vec3(1.9,.85,-3.),vec3(.35,1.0,3.),1.5);vec3 rd=ray(c,uv);
        vec3 sill=vec3(0,0,4.),lamp=vec3(.1,1.5,7.),n=vec3(0,0,-1);
        float t=march(c.ro,rd,.3,14.),far=t>0.?t:14.;
        INK=.0;
        if(t>0.){vec3 p=c.ro+rd*t,nn=normal(p,.004);DEPTH=t;ID=float(M);
            float v=fxThrough(p+vec3(0,.02,0),sill,n,OPEN,2.7,lamp);
            if(M==80)INK=dry(1.05*v,strokes(p.xz*vec2(1.,1.),footprint(t),1.5,5.),.6);
            if(M==81)INK=p.z>4.2?.0:.0;
            if(p.z>4.05&&M==80)INK=1.;}
        else INK=1.;
        float b=fxBeam(c.ro,rd,far,sill,n,OPEN,2.7,lamp,.17,T);
        INK=max(INK,b);
        fxSpeck(fxMotes(uv,T,.35,1.)*smoothstep(.18,.3,b),0.);
        return;
    }
    if(SHOT==1){
        // forest, light coming through the crown
        vec2 at=vec2(.35,.62);
        float g=fxGodRays(uv,at,9.,1.35,T,1.);
        INK=.95*g;
        float gr=uv.y+.36-.05*noise(uv.x*4.);
        INK=mix(INK,.9*step(.52,strokes(vec2(uv.x,uv.y*2.),PIX,1.5,6.)+.25*fxGodRays(vec2(uv.x,-.4),at,9.,1.6,T,1.)-.1),fxIn(gr,PIX));
        for(int i=0;i<6;i++){float x=-1.+.38*float(i)+.13*hash(float(i)*3.)-.03*T*(1.+hash(float(i)));float w=.025+.05*hash(float(i)+4.);
            INK*=1.-fxIn(abs(uv.x-x-.03*sin(uv.y*3.+float(i)))-w*(1.-.3*uv.y)-.05*smoothstep(-.3,-.45,uv.y),PIX)*step(-.44+.03*float(i&1),uv.y);}
        INK*=1.-step(.56,noise(uv*vec2(7.,9.)+vec2(.2*T,0.))*.6+noise(uv*vec2(17.,21.))*.4+1.3*(uv.y-.30));
        return;
    }
    if(SHOT==2){
        // under the river
        float top=.33+.02*sin(uv.x*4.+T);
        INK=.95*fxDeepLight(uv,top,.35,.95,T,1.);
        if(uv.y>top){float z=.28/(uv.y-top+.03);INK=fxCaustics(vec2(uv.x*z,z*1.6-T*.4),T);}
        float bed=uv.y+.40-.06*noise(uv.x*4.)-.03*noise(uv.x*11.);INK*=1.-fxIn(bed,PIX);
        return;
    }
    if(SHOT==3){
        INK=still(uv);
        INK*=T<1.5?fxIris(uv,vec2(-.10,-.19),ease(.1,1.4,T),1.):fxInkFade(uv,vec2(-.10,-.19),remap(1.55,2.95,T),1.);
        return;
    }
    if(SHOT==4){
        // torn canvas in a gale, a flash frame turns it inside out, rain comes in late
        float k=flash(T,1.2);
        INK=.0;
        float bow=uv.y-.36+.30*uv.x*uv.x;
        vec2 e=fxTatters(uv-vec2(-.95,.30),PIX,T,1.15,.72,.60,1.);INK=mix(INK,e.x,e.y);
        e=fxRag(uv-vec2(-.05,-.16),PIX,T,.92,.26,.92,3.);INK=mix(INK,e.x,e.y);
        INK=max(INK,fxIn(abs(bow)-.02,PIX));
        INK=fxNegative(INK,k);
        if(T>1.5)fxScratch(fxRain(uv,T,-.8,.7,1.));
        return;
    }
    Cam c=lens(vec3(.2,1.5,-4.2),vec3(.0,1.85,0),1.7);vec3 rd=ray(c,uv);
    float t=march(c.ro,rd,.5,20.);
    INK=.0;
    if(t>0.&&M!=80){vec3 p=c.ro+rd*t,n=normal(p,.006),l=normalize(vec3(-.45,.45,-.75));DEPTH=t;ID=float(M);
        INK=M==81?.0+.9*step(.4,dot(n,l)):paintFire(n,rd,l,shadow(p+n*.03,l,.05,2.,10.),footprint(t),.0);}
    vec2 e=fxRag(uv-vec2(-.72,-.18),PIX,T,.5,.10,.35,5.);
    INK=mix(INK,e.x,e.y);
}
#include "head.glsl"
