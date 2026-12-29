//@ shot 3.6 sharp=.9 hold=.06 key=-.6,.8
//@ shot 2.4 sharp=.8 hold=.05 key=.6,.8
//@ shot 3.0 sharp=.9 hold=.05 key=-.7,.7
// THE BUCK. One animal, one rifle, and the time it takes to decide.
//   0 a shaft of light in the big timber. Branches rise into it, and they are antlers.
//   1 the eye behind the sight. It aims. Then it only looks.
//   2 over the windfall and into the light.
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "land.glsl"
#include "wild.glsl"
#include "faces.glsl"
#include "fire.glsl"
const int LOG=81,GROUND=80;
Beast A;Face H;float X=0.,TURN=0.;
vec3 flip(vec3 p){return vec3(-p.x,p.y,p.z);}
float hill(vec2 p){return .10*noise(p*.6)+.05*noise(p*2.1);}
void scene(vec3 p){
    if(SHOT==0)deer(flip(p),A);
    if(SHOT==1){vec3 q=faceTurn(p,TURN);jonah(q,H);}
    if(SHOT==2){
        deer(flip(p)-vec3(X,0,0),A);
        put(p.y-hill(p.xz)+.16,GROUND,p);
        vec3 a=vec3(1.7,.05,.5),b=vec3(-1.2,.62,-.35);                 // the windfall
        float d=sdLimb(p,a,b,.24,.15)-.05*noise(p*vec3(3,9,9));
        d=min(d,sdLimb(p,mix(a,b,.75),vec3(-.75,1.05,-.6),.055,.02));d=min(d,sdLimb(p,mix(a,b,.55),vec3(.35,.95,.45),.05,.02));
        d=min(d,sdLimb(p,mix(a,b,.9),vec3(-1.45,.95,-.1),.05,.02));
        put(d*.8,LOG,p);
    }
}
// A trunk in the picture plane: x at eye level, half width w, leaning, flared at the root.
float trunk(vec2 uv,float x,float w,float lean,float seed){
    float e=uv.x-x-lean*uv.y-.35*w*sin(uv.y*5.+seed*3.);
    float ww=w*(1.-.18*uv.y)+.22*w*(noise(vec2(uv.y*7.+seed*9.,seed+step(0.,e)*3.))-.5)+w*.9*smoothstep(-.22,-.62,uv.y);
    return step(abs(e),ww);
}
// A dead bough: from a to b, sagging.
float bough(vec2 uv,vec2 a,vec2 b,float sag,float w){return step(sdBez(vec3(uv,0),vec3(a,0),vec3((a+b)*.5-vec2(0,sag),0),vec3(b,0),w,w*.35),0.);}
// ---- an eye, drawn -----------------------------------------------------------
// The buck as he stands in the clearing, for the inside of an eye. The iris is one unit
// in radius, his hooves are at -.60, he faces left. up 0 grazing .. 1 head high.
float stag(vec2 q,float up,float w){
    float d=sdLimb(q,vec2(.36,-.02),vec2(-.12,.02),.165,.185);
    vec2 k=mix(vec2(-.50,.10),vec2(-.33,.40),up),n=k+mix(vec2(-.16,-.16),vec2(-.23,-.05),up);  // poll, muzzle
    d=smin(d,sdLimb(q,vec2(-.14,.06),k,.155,.085),.06);
    d=min(d,sdLimb(q,k,n,.088,.045));
    d=min(d,sdLimb(q,k+vec2(.04,.02),k+vec2(.20,.05),.045,.020));                             // ear
    vec3 e=vec3(q-k,0);
    d=min(d,sdBez(e,vec3(-.03,.06,0),vec3(-.36,.16,0),vec3(-.24,.50,0),w,w*.8));              // two beams
    d=min(d,sdBez(e,vec3(.03,.06,0),vec3(.34,.18,0),vec3(.24,.52,0),w,w*.8));
    d=min(d,sdLimb(q-k,vec2(-.20,.19),vec2(-.42,.36),w*.9,w*.7));d=min(d,sdLimb(q-k,vec2(-.10,.10),vec2(-.07,.38),w*.9,w*.7));
    d=min(d,sdLimb(q-k,vec2(.20,.21),vec2(.44,.36),w*.9,w*.7));d=min(d,sdLimb(q-k,vec2(.09,.11),vec2(.08,.38),w*.9,w*.7));
    d=min(d,min(sdLimb(q,vec2(-.20,-.08),vec2(-.24,-.62),.075,w),sdLimb(q,vec2(-.06,-.08),vec2(-.02,-.62),.075,w)));
    d=min(d,min(sdLimb(q,vec2(.43,-.04),vec2(.55,-.32),.10,w),sdLimb(q,vec2(.55,-.32),vec2(.50,-.62),w*1.1,w)));
    d=min(d,min(sdLimb(q,vec2(.30,-.08),vec2(.27,-.34),.09,w),sdLimb(q,vec2(.27,-.34),vec2(.20,-.62),w*1.1,w)));
    return min(d,sdLimb(q,vec2(.50,.06),vec2(.60,-.08),.045,.025));
}
// From the space of his head to the set, for things painted on the face.
vec3 onFace(vec3 h){
    vec3 v=vec3(-.28,-1.05,0);h-=v;h.yz=rot(-H.roll)*h.yz;h+=v;
    float a=cos(TURN),b=sin(TURN);return vec3(-a*h.x+b*h.z,h.y,-b*h.x-a*h.z);
}
// One eye. q: 1 is half its width, +x away from the nose. open 0 shut .. 1 wide. px: an OLED
// pixel in the same units. dark 0..1 how far the shadow of the brim has come down to the lid, -1
// for none. reach: the patch of face it covers. Returns tone, or -1 where it leaves the face alone.
float eyeInk(vec2 q,float open,vec2 gaze,float px,float up,float dark,vec2 reach){
    float s=sat(q.x*.5+.5),base=mix(-.12,.03,s),hump=pow(max(4.*s*(1.-s),0.),.72);
    float yu=base+mix(-.20,.60,open)*hump*(1.12-.24*s),yl=base-mix(.20,.34,open)*hump*(.80+.35*s);
    float in_=step(abs(q.x),1.);
    float zone=length((q-vec2(.05,.04))/reach)-1.;
    if(zone>0.)return -1.;
    float ink=1.;
    float o=q.x-.06,cr=mix(.42,.91,open)-.58*o*o;cr=smax(cr,.22+.16*q.x,.25)+.05*sin(q.x*3.)+.9*(1.-dark);   // over the fold the brow keeps it dark
    float nose=-1.10+.09*sin(q.y*3.4+.6)-.75*smoothstep(-.25,-1.1,q.y)-.75*(1.-dark);                         // and so does the nose
    if(dark>=0.&&(q.y>cr||q.x<nose))ink=0.;
    if(in_>.5&&q.y<yu&&q.y>yl){                                               // the ball
        vec2 g=q-gaze;float r=length(g)/.50;
        ink=1.;
        if(r<1.){
            ink=0.;
            vec2 w=(g+vec2(.060,.036))/(.388*smoothstep(.10,.05,px)+1e-4);         // black from afar. Close to, a lit clearing inside a ring
            if(length(w)<1.){float hz=-.56+.05*sin(w.x*5.);ink=w.y>hz&&stag(w*1.04-vec2(.02,-.03),up,.054)>0.?1.:0.;}
            if(length(g-vec2(.355,.215))<max(.054,px*.9))ink=1.;                         // and carries the glint
        }
        if(q.y>yu-.09*hump*open)ink=0.;                                       // the lid's own shadow
    }
    // upper lid: a heavy line, thickest over the outer half, running past the corner
    float x=clamp(q.x,-1.,1.14),t=max(.075+.055*smoothstep(-1.,.4,x)-.10*smoothstep(.7,1.14,x),.75*px);
    if(q.x>-1.02&&q.x<1.14&&q.y>=yu-.01-(q.x>1.?.10*(q.x-1.):0.)&&q.y<yu+t)ink=0.;
    if(in_>.5&&q.y<=yl+.005&&q.y>yl-max(.050*smoothstep(-.9,.3,q.x),.85*px))ink=0.;
    if(px<.09){
        for(int i=0;i<8;i++){                                                // lashes, fanned by the curve of the lid
            float f=float(i)/7.,sx=mix(-.62,1.02,f),ss=sx*.5+.5;
            vec2 a=vec2(sx,mix(-.12,.03,sat(ss))+mix(-.20,.60,open)*pow(max(4.*ss*(1.-ss),0.),.72)*(1.12-.24*ss)+.05);
            vec2 b=a+mix(vec2(-.15,.13),vec2(.28,.13),f)*mix(vec2(1,-.6),vec2(1),open),m=mix(a,b,.5)-vec2(.02,.05)*mix(-1.,1.,f);
            if(sdBez(vec3(q,0),vec3(a,0),vec3(m,0),vec3(b,0),.036,.010)<0.)ink=0.;
        }
    }
    return ink;
}
// ---- the rifle, drawn -------------------------------------------------------
// q in pixels of the opening frame, x right and y down, measured from his open eye. The barrel comes
// in from the lower left under his nose, the stock runs on under his cheek, and his hand is round it.
// Returns ink, or -1 where there is no gun.
float gun(vec2 q){
    float ink=-1.;
    const vec2 B=vec2(7.,18.4);                              // the breech
    // stock: everything under the line of the comb, then the lit edge of the wood below the hand
    float comb=mix(14.6,33.,pow(sat((q.x-5.)/38.),1.25));
    if(q.x>4.&&q.y>comb)ink=0.;
    const vec2 u=vec2(-.973,.231),n=vec2(.231,.973);         // along to the muzzle, and down across
    float s=dot(q-B,u),v=dot(q-B,n),w=3.4+.022*max(s,0.);
    if(s>-2.&&v>-w-1.2)ink=0.;                               // steel and shadow, and nothing below it
    if(s>1.&&v>-w&&v<-w*.02)ink=1.;                          // the top flat
    if(s>13.&&v>w+.2&&v<w+1.9)ink=1.;                        // the edge of the fore-stock
    // the rear sight, a notch right under the eye that uses it
    if(s>.6&&s<8.&&v>-w-5.2&&v<=-w+.6&&!(s>3.1&&s<5.5&&v<-w-1.6))ink=0.;
    float d;
    // his hand: three knuckles round the wrist of the stock, and the thumb across the top
    for(int i=2;i>=0;i--){
        float f=float(i);vec2 k=vec2(29.+f,26.+5.*f),e=vec2(13.5+1.6*f*f-1.*f,21.6+5.2*f);
        d=min(sdLimb(q,k,mix(k,e,.55)+vec2(0.,-.8),2.9,2.5),sdLimb(q,mix(k,e,.55)+vec2(0.,-.8),e,2.5,2.0));
        if(d<0.)ink=1.;else if(d<1.4&&q.x<27.)ink=0.;
    }
    d=min(sdLimb(q,vec2(31.,24.),vec2(24.,18.6),3.6,2.7),sdLimb(q,vec2(24.,18.6),vec2(17.,17.2),2.7,2.0));
    if(d<0.)ink=1.;else if(d<1.5)ink=0.;
    return ink;
}
void shoot(vec2 uv){
    Cam c;vec3 l,rd;float px,t;
    if(SHOT==0){
        uv+=shake(.004,.6);
        float tr=.050-.410*(1.-glide(.45,1.95,T))+.05*U;                                    // the camera goes with the head
        c=lens(vec3(-.98+tr,1.42,-2.75+.20*U),vec3(-.89+tr,1.60,0),1.62);rd=ray(c,uv);px=5.2*PIX/1.62;                 // a stout rack
        float up=glide(.55,1.75,T),turn=glide(2.55,3.05,T);
        A=wildStand(BUCK,T,-.20+.62*turn,.40*up,1.-up,px);
        A.ear=vec2(1.1*bump(1.95,2.12,2.40,2.60,T));                                  // an ear goes round to a sound, then the head follows it
        l=normalize(vec3(.75,.65,.35));
        // the big timber: black, and one great shaft leaning through it
        vec2 g=uv+vec2(.05*U,0);
        float u=g.x+.20*g.y+.030*(noise(g.y*4.+T*.2)-.5);
        float S=step(-.16,u)*step(u,.50);
        S=max(S,step(abs(u+.74),.030));S=max(S,step(abs(u-.66),.022));S=max(S,step(abs(u-.86),.040));
        S*=1.-trunk(uv+vec2(.07*U,0),.56,.034,-.03,2.);
        S*=1.-trunk(uv+vec2(.12*U,0),.84,.09,.05,5.);
        S*=1.-trunk(uv+vec2(.10*U,0),-.66,.050,-.05,7.);
        INK=S;
        t=march(c.ro,rd,.3,12.);
        if(t>0.&&M==WHORN&&T>2.35&&T<2.68&&uv.x<-.07&&uv.y>.34)t=-1.;                 // the far antler's loose tip, five frames of it
        if(t>0.){vec3 p=c.ro+rd*t,n=normal(p,.003);DEPTH=t;ID=2.;INK=0.;if(S<.5)RIM=1.;if(M==WEYE&&uv.y<.3){INK=1.;SPECK=1.;}}
        vec3 ns=toScreen(c,flip(A.poll+A.H*vec3(.36,-.05,0)));
        float br=fxBreath(uv-ns.xy-vec2(-.005,-.005),PIX,T-1.45,1.45,vec2(-.52,.10),4.)*step(1.45,T);
        if(br>.5&&t<0.)INK=1.;
    }else if(SHOT==1){
        // A face behind a rifle. One eye shut, one along the barrel. Then we go in, and he is in there.
        uv+=shake(.003,.8);
        H=face();TURN=1.28;
        float in_=glide(.56,1.78,T),soft=glide(.75,1.75,T);
        H.wink=1.;H.lid=.25*(1.-soft);H.brow=-.7+1.2*soft;
        l=normalize(vec3(.20,-.10,-.95));faceLamp(l,TURN);
        H.roll=.13;vec3 eye=onFace(vec3(.90,.0,.335)),far=onFace(vec3(.90,.0,-.335));
        vec3 at=mix(vec3(-.10,-.25,0),eye+vec3(.0,.044,0),in_);
        c=lens(at+vec3(0,.20*(1.-in_),-9.),at,5.2*pow(23.5/5.2,in_)*(1.+.015*T));rd=ray(c,uv);
        // behind him, out of focus, the same light in the same timber
        vec2 g=(uv+vec2(0,.02))*5.2/c.foc;
        INK=step(.17+.05*noise(g.x*5.+2.)+.03*noise(g.x*14.),g.y)*(1.-trunk(g,-.70,.050,.05,4.))*(1.-trunk(g,.93,.13,-.04,6.));
        t=march(c.ro,rd,2.,14.);
        if(t>0.){
            vec3 p=c.ro+rd*t,n=normal(p,.004);float sh=faceShadow(p,n,l,14.)*faceCrease(p,n,.16);
            ID=1.;DEPTH=t;
            INK=paintFace(n,rd,l,sh,footprint(t),.03);
            if(M==FSCARF||M==FCLOTH||M==FFELT||M==FHAIR&&Q.y>-5.)INK=0.;
            bool skin=M==FSKIN||M==FEYE||M==FINK;
            if(skin){
                vec3 s=toScreen(c,eye),z=toScreen(c,far);vec2 x=normalize(s.xy-z.xy),q=uv-s.xy;float k=s.z/c.foc/.27;
                vec2 b=q*vec2(1.,-1.)*5.2/c.foc/PIX;                     // pixels of the opening frame, y down
                if(b.y>1.5&&b.y<17.8&&b.x>-34.&&b.x<1.){                 // the nose: one straight wedge of shadow down its side,
                    float v=b.y-2.,ball=-19.2-3.3*exp(-pow((b.y-12.6)/3.6,2.))+3.6*pow(sat((b.y-14.)/3.8),2.);
                    INK=b.x<ball&&b.x>-19.6-.56*v||b.x<-33.6+.036*b.y*b.y?0.:1.;
                    if(sdBez(vec3(b,0),vec3(-8.0,8.8,0),vec3(-4.4,10.6,0),vec3(-6.4,15.4,0),1.05,.5)+1.6*ease(.2,.6,in_)<0.)INK=0.;   // and the wing
                }
                q=vec2(dot(q,x),dot(q,vec2(-x.y,x.x)))*k;
                float e=eyeInk(q,mix(.62,1.,soft),vec2(-.10,.03),PIX*k,glide(1.35,1.95,T),in_,mix(vec2(1.45,.95),vec2(2.6,2.0),in_));if(e>=0.){INK=e;SPECK=0.;}
                q=uv-z.xy;k=z.z/c.foc/.25;q=vec2(-dot(q,x),dot(q,vec2(-x.y,x.x)))*k;
                e=eyeInk(q,.0,vec2(0),PIX*k,0.,-1.,vec2(1.15,.62));if(e>=0.)INK=e;
            }
        }
        g=(uv-toScreen(c,eye).xy)*vec2(1.,-1.)*5.2/c.foc/PIX;                    // the rifle breathes with him
        float e=gun(g-vec2(0.,2.9+.45*sin(T*2.6)+13.*ease(.90,1.20,T)));if(e>=0.){INK=e;SPECK=0.;}
    }else{
        float w=T/2.32,u=min(w,1.);X=-3.25+7.3*w+2.6*pow(max(T-1.7,0.),2.);
        uv+=shake(.004,1.2);
        float cx=.62-.92*glide(-.15,1.05,U);
        c=lens(vec3(cx,.55,-5.0),vec3(cx-.25,1.55,0),1.60);rd=ray(c,uv);px=5.0*PIX/1.60;
        A=wildLeap(BUCK,u,.72,px);
        {   // the hind hooves bite where they strike, and drive out behind him as he goes
            float go=max(T-1.90,0.)*3.15+2.6*(pow(max(T-1.7,0.),2.)-.04)*step(1.90,T),k=min(go,.62),up=.55*max(go-.55,0.);
            #define PUSH(L,j) L.e+=vec3(-k-j,up,0);L.d+=vec3(-.94*k-j,up*1.1+.03*k,0);L.c+=vec3(-.62*k,-.10*k+up*.7,0);L.b+=vec3(-.24*k,-.06*k,0);
            PUSH(A.hn,0.)PUSH(A.hf,.10*k)
        }
        // dark timber behind him, morning in front
        float pan=cx*.32;
        vec2 g=uv+vec2(pan*.6,0);
        float e=g.x+.42*g.y+.035*(noise(g.y*4.+T*.2)-.5);
        float S=step(e,.66);S=max(S,step(abs(e-.86),.030));S=max(S,step(abs(e-1.22),.05));
        vec2 f=uv+vec2(pan*.5,0);
        S*=1.-trunk(f,.40,.026,-.04,4.);
        f=uv+vec2(pan,0);
        S*=1.-trunk(f,.80,.060,.03,6.);
        INK=S;
        t=march(c.ro,rd,.3,40.);
        if(t>0.){DEPTH=t;INK=0.;ID=M==GROUND?1.:M==LOG?3.:2.;}
        // rolling ground, and mist lying in the hollow beyond the log
        vec2 mq=vec2(uv.x+pan,uv.y);
        float gr=-.405+.035*sin(mq.x*2.3+1.)+.030*noise(mq.x*6.)+.05*smoothstep(-.1,.7,mq.x);
        if(uv.y<gr||grass(vec2(mq.x,uv.y-gr+.02),11.,.09,.2,8.)>.5){INK=0.;RIM=0.;SPECK=0.;}
        float me=smoothstep(.02,-.45,mq.x),up=-.345+.025*sin(mq.x*5.+T*.5)+.05*noise(vec2(mq.x*3.5+T*.35,T*.3)),lo=-.44+.03*noise(vec2(mq.x*5.-T*.3,9.));
        if(!(t>0.&&ID==2.)&&abs(uv.y-(up+lo)*.5)<(up-lo)*.5*me){INK=1.;RIM=0.;SPECK=0.;}   // it lies beyond him
        // turf: four clods flung up behind him as he drives off, each its own way
        for(int i=0;i<4;i++){
            float f=float(i),t=T-1.90;if(t<0.)continue;
            vec2 q=(uv-toScreen(c,vec3(-2.26,.10,0)).xy)/PIX;
            vec2 a=vec2(f<.5?4.:f<1.5?22.:f<2.5?38.:60.,f<.5?58.:f<1.5?74.:f<2.5?50.:60.)*t-vec2(0,80.*t*t);if(a.y<-4.)continue;
            float w=f*2.1+t*7.;vec2 d=vec2(cos(w),sin(w))*(f==1.?1.6:.9);
            if(sdLimb(q,a-d,a+d,1.45,1.)<0.){INK=0.;RIM=0.;SPECK=1.;}
        }
        // something black and near
        f=uv+vec2(cx*.75,0);
        if(trunk(f,1.02,.11,.02,9.)>.5){INK=0.;RIM=0.;}
        if(grass(uv+vec2(cx*.6,.51),12.,.13,.15,3.)>.5){INK=0.;RIM=0.;}
        f=uv+vec2(cx*.45,.012*sin(T*1.3));                                          // a fir bough hanging into the frame
        float sw=.010*sin(T*1.7),bo=1.;
        for(int j=0;j<2;j++){
            vec2 a=j==0?vec2(-1.40,.68):vec2(-1.40,.52),b=j==0?vec2(-.95,.57):vec2(-1.10,.44),e=j==0?vec2(-.56,.39+sw):vec2(-.80,.26+sw);
            bo=min(bo,sdBez(vec3(f,0),vec3(a,0),vec3(b,0),vec3(e,0),.022,.007));
            for(int i=0;i<10;i++){                                                // fronds, hanging both sides of the limb
                float k=float(i),v=(k+.6)/10.2,sd=mod(k,2.)*2.-1.;vec2 h=hash2(vec2(k,float(j)+3.));
                vec2 q=mix(mix(a,b,v),mix(b,e,v),v),w=vec2(.075+.05*h.x,sd>0.?.012:-.085-.05*h.y)*(1.15-.65*v);
                bo=min(bo,sdLimb(f,q,q+w+vec2(0,sw*.6*sd),.017,.005));
            }
        }
        if(bo<0.){INK=0.;RIM=0.;}
    }
}
#include "head.glsl"
