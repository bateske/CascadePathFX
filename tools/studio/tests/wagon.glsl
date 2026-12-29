// The hero wagon from every side the storyboard asks for.
//@ shot 4.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 4.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 4.0 sharp=.9 hold=.05 key=.8,.6
//@ shot 3.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 4.0 sharp=.7 hold=.05 key=.2,1
//@ shot 4.0 sharp=.8 hold=.05 key=.6,.8
//@ shot 4.0 sharp=.8 hold=.05 key=-.6,.8
//@ shot 4.0 sharp=.9 hold=.05 key=0,1
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
const int GROUND=90;
float X;
float hill(vec2 p){return .14*noise(p*.35)+.05*noise(p*1.7)-.12;}
void scene(vec3 p){
    float g=p.y-(SHOT==7?.03-.06*abs(p.z)-.04*sin(p.x*.9)*sin(p.x*.35):hill(p.xz));
    put(g*.9,GROUND,p);
    vec3 q=p;
    if(SHOT==7){                                         // a far train on the ridge
        q.x=-q.x-T*.9;float i=clamp(floor(q.x/7.+.5),-1.,1.);q.x-=i*7.;
        wagonFar(q,T*.9+i*3.,wagonSway(T*.9+i*3.),1.);return;
    }
    if(SHOT==0||SHOT==4||SHOT==5||SHOT==6)q.x=-q.x;      // west is left
    float d=X;
    q.x-=(SHOT==0||SHOT>=4)?X:0.;
    wagon(q,d,wagonSway(d+3.),1.);
}
void shoot(vec2 uv){
    X=T*.8-1.6;
    vec3 l,sunAt=vec3(0);Cam c;float amb=.06;
    uv+=shake(.0025,2.);
    if(SHOT==0){c=lens(vec3(-1.4,1.1,-7.2),vec3(-.2,1.55,0),1.75);l=normalize(vec3(-.45,.62,-.62));}
    if(SHOT==1){c=lens(vec3(-6.9+.2*T,3.7,-3.9),vec3(-.1,1.35,0),1.75);l=normalize(vec3(-.60,.60,-.42));}
    if(SHOT==2){c=lens(vec3(6.0-.2*T,.55,-3.6),vec3(.75,1.72,0),1.4);l=normalize(vec3(.75,.55,-.30));}
    if(SHOT==3){c=lens(vec3(-7.6,1.9,-.45),vec3(0,1.60,0),1.55);l=normalize(vec3(-.55,.70,-.45));}
    if(SHOT==4){c=lens(vec3(.3,.5,-7.4),vec3(-.1,1.75,0),1.55);l=normalize(vec3(-.02,.18,1.));wgThru=1.15;amb=0.;}
    if(SHOT==5){c=lens(vec3(-3.2,1.7,-6.4),vec3(-.1,1.5,0),1.6);l=normalize(vec3(.25,.93,-.04));wgThru=.0;amb=0.;wgInk=.35;}
    if(SHOT==6){c=lens(vec3(-3.4,2.3,-6.6),vec3(-.1,1.4,0),1.6);l=normalize(vec3(-.5,.55,.60));wgThru=.0;amb=0.;wgGear=0.;
        wgGlow=1.25+.12*(noise(T*7.)-.5);wgLamp=vec3(.60+.03*sin(T*2.),.62,.0);}
    if(SHOT==7){c=lens(vec3(0,.4,-34.),vec3(0,3.9,0),2.2);l=normalize(vec3(.05,.085,1.));wgThru=1.3;amb=0.;}
    vec3 rd=ray(c,uv);
    wgPx=footprint(length(c.ro-vec3(0,1.2,0)));
    float s=0.;
    if(SHOT<4&&SHOT!=2){vec2 b=banks(uv-vec2(0,.02),T*.02,1.,.42);s=mix(.0,b.y*.9,b.x);}
    if(SHOT==4){vec2 sun=skyScreen(c,l);float h=halo(uv,sun,.40,.08);s=max(disc(uv,sun,.40),.4*h);vec2 b=banks(uv-vec2(0,-.10),T*.02,3.,.40);s=mix(s,.1+.3*h*b.y,b.x*.9);GRAIN=.3*h*(1.-h);}
    if(SHOT==7){vec2 sun=skyScreen(c,l);s=disc(uv,sun,.40);}
    else if(SHOT>=5)s=stars(uv,.012,4.);
    INK=s;
    float t=march(c.ro,rd,.3,60.);
    if(t>0.){
        vec3 p=c.ro+rd*t;float px=footprint(t);
        vec3 n=normal(p,max(.004,px*.12));
        GRAIN=0.;DEPTH=t;
        float sh=shadow(p+n*.01,l,.03,6.,18.);
        if(M==GROUND){
            float g=strokes(p.xz,px,1.5,6.);
            if(SHOT<4){float w=SHOT==0?p.x-X:p.x;
                float road=max(smoothstep(.34,.20,abs(abs(p.z+.12*sin(p.x*.4))-.95)),smoothstep(9.,14.,p.z)*step(SHOT,0));
                road*=smoothstep(.2,.45,noise(p.xz*vec2(.5,1.3)+7.));
                INK=dry(.04+.95*road*sh,g,.5);}
            else if(SHOT==4)INK=dry(.10+.9*pow(sat(dot(reflect(rd,normalize(n+vec3(0,2,0))),l)),3.),g,.9);
            else if(SHOT==7)INK=0.;
            else if(SHOT==5)INK=dry(.02+.42*sh*exp(-t*.05),g,1.);
            else{float r=length(p.xz-vec2(-X,-1.));INK=dry(1.15*exp(-r*r*.055),g,1.);}
            ID=1.;
        }else{
            INK=paintWagon(n,rd,l,sh,px,amb);ID=2.+(SHOT==5&&(M==WG_SPOKE||M==IRON)?.3:0.);
            if(SHOT==7)RIM=-1.;
            if(SHOT>=5&&SHOT<7&&M!=WG_SPOKE)RIM=1.;
        }
    }
}
#include "head.glsl"
