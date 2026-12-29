//@ shot 3.3 sharp=.9 hold=.05 key=.6,.8
//@ shot 4.4 sharp=.9 hold=.05 key=-.4,.9
//@ shot 3.2 sharp=.9 hold=.05 key=-.5,.8
// THE CROSSING. One low moon, a black river, and a house that floats.
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "land.glsl"
#include "fire.glsl"
const int WATER=81;
float X,W;                                  // metres travelled, height of the river
float swell(vec2 p){return .030*sin(p.x*1.9+T*1.7+1.3*sin(p.y*.8))+.035*sin(p.y*1.5-T*1.3+p.x*.6);}
float NOD,ROLL=0.;
// ---- the wagon as a boat. The same bend of space both ways, so a rope can hold it.
float LIST=0.,NOSE=0.,DRAFT=.95,HEAD=0.;    // leaning to +z, bow up, depth, swung round
vec3 aboard(vec3 p){
    p-=vec3(X,W-DRAFT+.9,0);p.xz=rot(HEAD)*p.xz;p.yz=rot(LIST)*p.yz;p.xy=rot(NOSE)*p.xy;return p+vec3(0,.9,0);
}
vec3 ashore(vec3 q){
    q-=vec3(0,.9,0);q.xy=q.xy*rot(NOSE);q.yz=q.yz*rot(LIST);q.xz=q.xz*rot(HEAD);return q+vec3(X,W-DRAFT+.9,0);
}
// Who is in there. Ada and the child, thrown on the cloth by the moon. x is towards
// the horses, y up from the rail. fall 0..1 pitches them forward together.
float huddle(vec2 p,float fall){
    p-=vec2(.22,-.12);p=rot(.34*fall)*p;p.y+=.02*sin(T*1.9);
    float d=sdLimb(p,vec2(-.10,.0),vec2(-.06,.66),.36,.17);         // her back and shawl
    vec2 b=p-vec2(.02,1.02);                                        // the bonnet, a scoop open to the front
    float k=max(sdLimb(b,vec2(-.06,.0),vec2(.20,.05),.19,.21),b.x-.24+.35*b.y);
    d=min(d,k);
    d=min(d,sdLimb(p,vec2(.0,.50),vec2(.56,.30),.13,.10));          // an arm right round
    d=min(d,length(p-vec2(.50,.62))-.165);                          // the child's head, under her chin
    d=min(d,sdLimb(p,vec2(.46,.05),vec2(.46,.42),.26,.15));
    return d;
}
float FALL;
vec3 R0,R1,R2;float SAG;                    // the rope: hand, shoulder, wagon
const int ROPE=82,BANK=83,EAR=84;
float KEEN=0.;                              // he has heard something: the ear comes round to us, the eye opens
// The near ear of the lead ox, swivelled broadside on. oxPose() has just left his bones behind.
void nearEar(vec3 p){
    if(KEEN<=0.)return;
    vec3 h=p-vec3(bOut(bPoll),.018*sin(TAU*bPh)*bStep*-1.);
    h.xz=rot(bYaw)*h.xz;h.xy=rot(bHp)*h.xy;h.yz=rot(bRol)*h.yz;h/=1.24;
    vec3 e=vec3(h.xy,abs(h.z))-vec3(-.03,-.03,.12);
    e.xz=rot(.10+bEar)*e.xz;e.yz=rot(.42+bEar*.6)*e.yz;e.z-=.165;
    float w=.028+.030*KEEN,u=sat((e.z+.17)/.34);          // a leaf: round at the root, pointed at the tip
    put(max(sdEll(e,vec3(.030,w*(1.18-.45*u),.178))*1.24*.8,h.z),EAR,p);
}
// ---- the far bank. The wheels ride on it, so the whole wagon tips as they climb.
float slope(float x){x=min(x,3.7);return .06+.34*x-.045*max(x,0.)*max(x,0.);}
float XR,TIP,SLACK;                               // where the rear wheel stands, how steeply she lies
vec3 climbing(vec3 p){p-=vec3(XR,slope(XR),0);p.xy=rot(TIP)*p.xy;return p-vec3(1.22,0,0);}
vec3 climbed(vec3 q){q+=vec3(1.22,0,0);q.xy=q.xy*rot(TIP);return q+vec3(XR,slope(XR),0);}
void beasts(vec3 p){
    if(SHOT==0){
        bsHead=vec3(.28*NOD,.10*NOD,-.10*NOD);
        ox(p-vec3(X,.05*sin(T*2.4),0),X,OX_WADE,1.,0.);
        nearEar(p-vec3(X,.05*sin(T*2.4),0));
        bsHead=vec3(0);
        ox(p-vec3(X-1.0,.05*sin(T*2.4+1.),2.05),X,OX_WADE,1.,1.29);
    }else if(SHOT==1){
        wagon(aboard(p),0.,0.,1.);
        company(p);
        put(min(sdLimb(p,R0,R1,.026,.026),sdBez(p,R1,(R1+R2)*.5-vec3(0,2.*SAG,0),R2,.026,.050)),ROPE,p);
    }
}
bool DRY=false;                             // true: leave the river out, to measure the bodies in it
void scene(vec3 p){
    if(SHOT==2){
        vec3 q=climbing(p);float d0=D;int m0=M;vec3 q0=Q;D=1e4;
        wagon(q,XR,ROLL,.6);D=max(D,min(.86-q.y,-q.z-.35));  // the far wheels would only muddle the near ones
        D=max(D,-sdBox(q-vec3(.02,.55,0),vec3(1.12,.29,.5)));  // and nothing hangs under the box but water
        if(d0<D){D=d0;M=m0;Q=q0;}
        float spit=smoothstep(.75,-.15,-p.z);         // a narrow tongue of land, the river shining behind the wheels
        if(!DRY)put((p.y-slope(p.x)+.09-.10*(noise(p.xz*1.3)-.5)*smoothstep(.9,1.6,p.z)+2.*(1.-spit))*.6,BANK,p);
        company(p);
        put(sdBez(q,vec3(1.2,.55,0),vec3(4.4,.66-.25*SLACK,.1),vec3(8.0,1.25,.3),.055,.045),ROPE,q);
        if(!DRY)put((p.y-W-.6*swell(p.xz))*.9,WATER,p);
        return;
    }
    if(!DRY)put((p.y-W-swell(p.xz))*.9,WATER,p);
    beasts(p);
}
float bodies(vec3 p){int m=M;vec3 q=Q;float k=D;D=1e4;DRY=true;scene(p);DRY=false;float d=D;D=k;M=m;Q=q;return d;}
// The far bank, black, with a few spruces to catch on the moon.
float farbank(vec2 q,float h,float seed){return max(stand(q,9.,h,seed),step(q.y,.025+.05*noise(q.x*3.+seed)));}
// A bow wave: two arms of light that open behind a swimmer at the origin facing +x.
float bowwave(vec2 p,float px,float seed){
    float u=.95-p.x,v=abs(p.y),r=v-.34-.42*max(u,0.)-.10*sqrt(max(u,0.));
    float w=max(.045,px*1.5)*(1.5-.9*noise(vec2(u*1.6+T*1.5,seed)));
    float on=step(.22,noise(vec2(u*.9-T*.7,seed+sign(p.y)*3.)))*step(-.25,u)*step(u,5.);
    float second=r+.32+.10*u;
    return max(step(abs(r),w)*on,step(abs(second),w*.8)*step(.55,noise(vec2(u*1.7-T*1.1,seed+7.)))*step(.7,u)*step(u,4.));
}
// Water running out of her. It hangs from the lower edge of the box in long tongues that
// thin to a point, longest while she heaves, and lets go in drops. Dark, because we see it against the river; light where it bursts on the black
// bank. p on the near side of the wagon, px one OLED pixel in metres. 0 nothing, 1 water,
// 2 the splash.
int pouring(vec3 p,float px){
    vec3 q=climbing(p);int got=0;
    for(int j=0;j<4;j++){
        float k=float(j),h=fract(k*.618+.13),s=-.33+.31*k+.07*sin(k*4.),t0=T-1.40-.20*h;
        if(t0<0.)continue;
        vec3 top=climbed(vec3(s,.90,0.));float land=slope(top.x)-.09,F=top.y-land;
        float gone=ease(1.95+.25*h,2.55+.3*h,T);
        float L=min(4.6*t0*t0,F*mix(.42+.34*h,.24+.20*h,gone))*(1.+.10*sin(T*7.+k*2.));
        float v=(top.y-p.y)/L,x=p.x-top.x-(.035*sin(v*4.-T*9.+k*2.)*v+.05*v*v)*(1.-.6*gone);
        float w=px*(.75+.65*h);
        if(v>-.3&&v<1.&&abs(x)<w*pow(1.-max(v,0.),.7)+w*exp(-max(v,0.)*L/px*.45))got=1;
        float hit=0.;
        if(t0>.25){                                      // drops, one after the other
            float c=fract(T*mix(3.2,1.9,step(2.5,T))+h*3.),y=L+4.9*c*c*.40;
            vec2 g=vec2(p.x-top.x-.02,p.y-(top.y-y))/px;
            if(y<F&&(length(g)<1.35||g.y>0.&&g.y<3.4&&abs(g.x)<1.1*(1.-g.y/3.4)))got=1;
            hit=step(F,y)*(1.-smoothstep(.0,.2,c-.55));
        }
        if(hit>.25){                             // it bursts on the stones
            vec2 g=vec2(p.x-top.x-.03,p.y-land)/px;float a=2.2+2.*h+1.2*sin(T*17.+k*2.4);
            if(abs(g.y+1.9-.16*abs(g.x))<.95&&abs(g.x)<a)return 2;
        }
    }
    return got;
}
void shoot(vec2 uv){
    Cam c;vec3 l;float moon=.26;
    if(SHOT==0){
        uv.x=-uv.x;                             // west is left: he goes by us on that side
        X=T*.85;W=1.32;NOD=ease(1.4,2.5,T);
        // We drift in on him, and stop while there is still a whole animal to look at.
        float in_=min(T,1.85),late=max(T-1.85,0.),near=2.80+3.35*pow(1.-in_/2.9,1.3)-.03*T-.25*(1.-exp(-4.45*late));
        c=lens(vec3(X+near,1.46+.03*sin(T*1.7),-.55),vec3(0.,1.93+.03*T+.12*glide(1.85,2.8,T),-.75+.05*T+.22*glide(1.85,2.9,T)),2.1,.02*sin(T*1.1));
        NOD=NOD<.3?NOD:.3+.3*(1.-exp(1.-NOD/.3));KEEN=ease(1.90,2.25,T);
        l=normalize(vec3(-1.,.155,-.31));
        bsPx=footprint(3.);
    }else if(SHOT==1){
        X=T*.45;W=1.02;moon=.27;wgTongue=0.;wgWet=.10;wgInk=.55;wgThru=2.3;
        float hit=ease(1.35,1.85,T)*(1.-glide(2.2,3.7,T));   // the current gets under her
        LIST=.06+.05*sin(T*1.5)+.34*hit;NOSE=.04*sin(T*1.7+1.)-.17*hit+.10*bump(2.5,3.2,3.4,4.2,T);FALL=ease(1.45,1.75,T)*(1.-glide(1.95,2.8,T))-.25*bump(2.5,2.9,3.,3.8,T);DRAFT=.95+.05*sin(T*1.7)+.12*hit;HEAD=-.55-.25*hit;
        c=lens(vec3(7.6+.45*T,W+.30+.03*sin(T*1.6),5.0),vec3(2.35+.42*T,W+.95,0.),2.0,.02*sin(T*1.3)-.03*hit);
        l=normalize(vec3(-.505,.15,-.85));
        float j=ease(1.5,1.8,T)*(1.-glide(1.95,2.7,T)),dig=glide(2.0,2.8,T)*(1.-.6*glide(3.5,4.4,T));
        Pose a=poseHaul(gait(WHO_JONAH,X,.52));
        a.lean=mix(a.lean,.34,j)+.24*dig;a.hip.x-=.05*j;           // it pulls him up straight, but he keeps his feet, and the moon
        a.look.y+=.25*j-.2*dig;
        a.hr.xyz=mix(a.hr.xyz,vec3(-.10,.12,-.20),j*.6);
        CASTN=1;CAST[0]=stage(WHO_JONAH,a,vec3(X+4.95-.04*j-.30*dig,.30,.75),.0);
        PEOPLE_PX=footprint(6.);wgPx=footprint(10.5);
        R0=outof(CAST[0],handR(CAST[0]));R1=outof(CAST[0],CAST[0].sr*CAST[0].s+vec3(-.02,.12,.02));R2=ashore(vec3(2.05,1.02,0));
        SAG=.34*(1.-ease(1.35,1.6,T))+.02+.10*glide(3.7,4.4,T)+.07*sin((T-1.6)*34.)*exp(-(T-1.6)*5.)*step(1.6,T);
    }
    else{
        W=0.;moon=.13;wgTongue=0.;wgThru=2.3;wgInk=.6;wgWet=.12;
        // Creep, bite, slip, and then she comes.
        float slip=bump(.85,1.0,1.05,1.40,T),heave=glide(1.15,2.6,T);
        XR=-3.3+.70*ease(-.3,.85,T)-.16*slip+2.5*heave+.10*max(T-2.3,0.);
        TIP=atan(slope(XR+2.5)-slope(XR),2.5);ROLL=.05*sin(T*5.)*(1.-heave)+.035*sin((T-2.5)*7.)*exp(-(T-2.4)*2.2)*step(2.4,T);
        SLACK=slip;
        // Close while she fights, then we fall back until all of her is in the picture, and the moon.
        float back=glide(1.15,2.95,T);
        c=lens(mix(vec3(-.95+.56*(XR+3.3)*.9,1.42+.12*T,6.1),vec3(XR+.95,1.90,6.1),back),
               mix(vec3(-1.75+.56*(XR+3.3),.86+.14*T,.0),vec3(XR+.55,1.80,0.),back),mix(1.72,1.35,back),.012*sin(T*1.3)*(1.-.6*back));
        l=normalize(vec3(-.52,.24,-1.));wgPx=footprint(5.);PEOPLE_PX=footprint(5.);bsPx=wgPx;
        Pose a=poseHaul(gait(WHO_JONAH,XR+3.3,.46)+.1);
        a.lean+=.10+.14*bump(.5,1.4,2.3,2.8,T)-.30*slip;a.hip.y-=.10*bump(.9,1.5,2.2,2.7,T);a.look.y+=.15;
        float up=ease(1.25,2.3,T);                    // out of the deep, and his whole weight goes in: one line from heel to hand
        a.hip.x+=.34*up;a.hip.y-=.06*up;a.lean+=.18*up;a.look.y+=.25*up;a.lag=mix(a.lag,vec3(-.02,0,0),up);
        float jx=XR-1.95-.10*slip-.32*up;Body b0=stage(WHO_JONAH,a,vec3(jx,mix(max(slope(jx),-1.05),-.18,up)-.02,.40),.0);
        a.hr=vec4(into(b0,climbed(vec3(-2.12,1.02,.40))),1.);a.hl=vec4(into(b0,climbed(vec3(-2.12,1.12,.15))),1.);
        CASTN=1;CAST[0]=stage(WHO_JONAH,a,b0.at,.0);
        uv+=shake(.006,7.)*bump(.3,.8,1.6,2.6,T);
    }
    vec3 rd=ray(c,uv);vec2 at=skyScreen(c,l);
    INK=disc(uv,at,moon);
    float hz=skyScreen(c,normalize(vec3(rd.x,0.,rd.z))).y;
    INK*=1.-farbank(uv-vec2(at.x+.10,hz),SHOT==1?.10:.19,3.);
    float t=march(c.ro,rd,.1,60.);
    if(t>0.){
        vec3 p=c.ro+rd*t;float px=footprint(t);vec3 n=normal(p,max(.003,px*.10));DEPTH=t;
        if(M==WATER){
            ID=1.;float d=bodies(p+vec3(0,.02,0));
            INK=step(.5,lightroad(c.ro,rd,p,l,.14,.3));
            if(SHOT==2){                        // the whole river is silver here, cut by a few long strokes
                vec2 f=normalize(c.f.xz),q=p.xz-c.ro.xz,g=(uv-vec2(0,hz))/PIX;
                float b=landBars(vec2(dot(q,vec2(f.y,-f.x)),dot(q,f)),px,px/max(-rd.y,.03),17.,2.8,.3);
                INK=step(.26+.14*smoothstep(10.,60.,abs(g.x-(at.x/PIX))),b);
                vec3 w=toScreen(c,climbed(vec3(1.28,.56,.78)));                       // still water behind her wheels
                if(length((uv-w.xy)*w.z/FOC/vec2(1.4,1.))<.66)INK=1.;
                w=toScreen(c,climbed(vec3(-1.22,.74,.80)));if(length((uv-w.xy)*w.z/FOC/vec2(1.3,1.))<.90)INK=1.;
                w=toScreen(c,CAST[0].at+vec3(.1,.8,0));if(length((uv-w.xy)*w.z/FOC/vec2(1.05,1.2))<1.)INK=1.;   // and behind him
                vec3 r=normalize(vec3(rd.x,-rd.y,rd.z)+c.r*(b-.5)*.12);DRY=true;       // she stands on her own dark image
                float u=march(p+vec3(0,.02,0),r,.05,7.);DRY=false;
                if(u>0.&&p.z>.3&&M<10)INK=M==CANVAS?1.:b<mix(.42,-.1,ease(1.7,2.4,T))?0.:1.;
                M=WATER;
                if(g.y>-1.2-3.2*noise(g.x*.055+3.)-1.*noise(g.x*.21+8.))INK=0.;       // low hills along the far side
            }
            if(SHOT==0)INK=max(INK,max(bowwave(p.xz-vec2(X,0.),px/max(-rd.y,.25),1.),bowwave(p.xz-vec2(X-1.0,2.05),px/max(-rd.y,.25),2.)));
            if(SHOT==1){                        // the pale cloth, upside down in the river, broken into bars
                float b=landBars(p.zx*vec2(1.,1.)+3.,px,px/max(-rd.y,.03),16.,2.8,.3)-.5;
                vec3 q=vec3(p.x,2.*W-p.y,p.z),r=normalize(vec3(rd.x,-rd.y,rd.z)+c.r*b*.10);DRY=true;
                float u=march(p+vec3(0,.02,0),r,.05,14.);DRY=false;
                if(u>0.&&(M==CANVAS)&&b>-.12){vec3 h=p+r*u;INK=max(INK,step(.5,paintWagon(normal(h,.02),r,l,1.,px,0.)));}
                M=WATER;
            }
            float k=d+.05*(noise(p.xz*4.+vec2(T*2.,0))-.5);
            if(SHOT==0&&p.x<X+mix(-2.,.35,KEEN))k=1.;
            if(k<.13)INK=SHOT==2?max(INK,step(.02,k)*step(k,.10)):step(.02,k)*step(k,.08);
        }else if(SHOT==1){
            float bg=INK;ID=M<10?2.:M==ROPE?4.:3.;RIM=1.;
            INK=M<10?paintWagon(n,rd,l,1.,px,0.):0.;
            if(M==CANVAS&&Q.z>0.){float h=huddle(Q.xy,FALL);if(h<.17&&Q.y>.1&&Q.y<1.18)INK=1.;if(h<0.)INK=0.;}
            if(M==WOOD||M==WG_ROLL||M==WG_KEG)RIM=0.;           // the hull stays lost in the river
            if(M>=10&&M<20&&Q.y<0.)RIM=0.;
            if(M==ROPE){INK=1.-bg;RIM=0.;}
            if(M==WG_SPOKE||M==IRON)RIM=0.;
        }else if(SHOT==2){
            float bg=INK;ID=M==BANK?1.:M<10?2.:3.;INK=M==CANVAS?paintWagon(n,rd,l,1.,px,0.):0.;
            if(M==ROPE)INK=1.-bg;
            if(M==CANVAS)RIM=-1.;
            if(M>=10&&M<20&&T>1.5&&p.y<.20&&p.x>CAST[0].at.x+.22)INK=1.;   // no toe without a leg to it
        }else{
            vec3 k=normalize(vec3(.56,.42,-.70));
            INK=paintBeast(n,rd,k,1.,px,.0);
            ID=2.;RIM=beastRim()?1.:0.;
            float lid=bump(2.72,2.80,2.86,3.02,T);
            if(p.z<1.1){
                if(M==HORN&&Q.y>-4.)INK=step(-.35,dot(n,k));      // a whole crescent, like the moon
                vec2 e=rot(.12)*(vec2(M==OXHIDE?Q.x-20.:Q.x,Q.y)-vec2(.205,.016));
                if(KEEN>0.&&(M==BEASTEYE||M==OXHIDE&&floor((Q.x+10.)/20.)==1.)){            // a round dark eye, one wet light in it
                    if(KEEN>.3&&length(e/vec2(.092,.070))<1.)INK=1.;
                    if(length(e/mix(vec2(.040),vec2(.066,.048),KEEN))<1.)INK=0.;
                    if(length((e-vec2(.004,.013))/vec2(.0195,.0145))<KEEN){INK=1.;SPECK=1.;}
                    float z=Q.z-8.*floor((Q.z+4.)/8.);if(M==OXHIDE&&z<-.18)INK=1.;       // his ear, all of it
                }
                if(lid>0.&&length(e/vec2(.070,.046+.012*KEEN))<1.&&abs(e.y+.020*lid)>.046*(1.-lid)+.007)INK=1.;   // he blinks
            }
            if(M==OXHIDE&&(floor((Q.x+10.)/20.)!=1.||p.z>1.1)){INK=0.;}
            if(p.z>1.1&&M!=HORN)RIM=0.;
            if(M==OXHIDE&&floor((Q.x+10.)/20.)!=1.&&p.y>mix(2.3,.9,ease(1.9,2.3,T)))RIM=0.;   // the neck stays lost in the dark
            if(M==EAR){RIM=0.;INK=1.;}
        }
    }
    if(SHOT==2){
        float u=(.62-c.ro.z)/rd.z;vec3 p=c.ro+rd*u;
        if(M==WATER&&T>1.5){                    // his legs, braced wide under the wet coat
            Body b=CAST[0];
            for(int i=0;i<2;i++){
                vec3 h=outof(b,b.P-vec3(.10,.05,0)),f=outof(b,(i==0?b.ar:b.al)+vec3(i==0?-.30:.16,0,0));f.y=max(f.y,.02);
                vec3 a=toScreen(c,h),e=toScreen(c,f),k=toScreen(c,mix(h,f,.5)+vec3(.09,.04,0));
                if(min(sdLimb(uv,a.xy,k.xy,2.6*PIX,1.7*PIX),sdLimb(uv,k.xy,e.xy,1.7*PIX,1.25*PIX))<0.)INK=0.;
            }
        }
        if(u<DEPTH+.6&&!(M<10&&DEPTH<u)){int w=pouring(p,footprint(u));if(w==1)INK=0.;if(w==2)INK=1.;}
    }
}
#include "head.glsl"
