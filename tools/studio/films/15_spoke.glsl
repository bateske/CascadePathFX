//@ shot 1.6 sharp=.8 hold=.05
//@ shot 1.3 sharp=.8 hold=.05
//@ shot 1.2 sharp=.8 hold=.05
//@ shot 5.4 sharp=.8 hold=.05
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "fire.glsl"
#include "wagon.glsl"
const int GROUND=80,SPOKE=81,TYRE=82;
vec3 RING;float SPIN,FLAT;                               // the loose tyre: where, how far round, how nearly down
float lay(vec2 p){return .06*noise(p*.7)+.02*noise(p*2.9)-.05;}
// The iron tyre settling like a dropped coin.
void tyre(vec3 p){
    vec3 q=p-RING;if(length(q)>1.2){put(length(q)-.8,TYRE,q);return;}
    float a=mix(PI*.5,.03,FLAT);vec3 n=vec3(sin(a)*cos(SPIN),cos(a),sin(a)*sin(SPIN));
    q.y-=.56*sin(a);float h=dot(q,n);float r=length(q-n*h);
    put(length(max(abs(vec2(r-.56,h))-vec2(.012,.035),0.))-.012,TYRE,q);
}
// The front wheel and the stone. AXLE is the hub, BED the weight that rides on it.
const vec3 STONE=vec3(-.30,0,0);const float SR=.20;
vec2 AXLE;float TURNED,FOLD,CRACK,BED,SWING;
void wheelset(vec3 p){
    put(p.y-.6*lay(p.xz)-.01,GROUND,p);
    vec3 s=p-STONE;put((sdEll(s,vec3(.27,SR,.20))+.045*noise(s*6.+3.)-.02)*.8,SPOKE,s);
    heroWheel(p-vec3(AXLE.x,AXLE.y-.74,0),TURNED,CRACK,FOLD);
    float y=p.y-BED;
    put(sdBox(vec3(p.x-AXLE.x-1.2,y-1.60+.03*(p.x-AXLE.x-1.)*(p.x-AXLE.x-1.),p.z-.62),vec3(2.4,.92,.45))-.02,SPOKE,p);     // the box
    put(sdBox(vec3(p.x-AXLE.x,y-.38,p.z-.55),vec3(.16,.34,.10))-.02,SPOKE,p);                     // on its bolster
    put(sdBox(vec3(p.x-AXLE.x,y-.06,p.z-.75),vec3(.09,.12,.62))-.02,SPOKE,p);                   // the axle tree
    put(sdBez(p,vec3(AXLE.x-.1,BED,.75),vec3(AXLE.x-1.6,BED-.02,.75),vec3(AXLE.x-3.2,BED-.30,.75),.075,.050),SPOKE,p);   // and the tongue
    vec3 b=p-vec3(AXLE.x+1.02,BED+.72,.10);b.xy=rot(SWING)*b.xy;                                 // a bucket, swinging a beat late
    if(length(b+vec3(0,.3,0))<.7){put(sdCap(b,vec3(0),vec3(0,-.24,0),.014),SPOKE,b);
        put(length(vec2(length((b.xy+vec2(0,.38))*vec2(1.,.8))-.13,b.z))-.014,SPOKE,b);
        put(max(length(b.xz)-.135-.12*(b.y+.52),abs(b.y+.52)-.13),SPOKE,b);}
    else put(length(b+vec3(0,.3,0))-.5,SPOKE,b);
    vec3 q=p-vec3(AXLE.x+2.5,.74,.0);float r=length(q.xy);                                      // the hind wheel, coming
    put(max(abs(r-.70)-.05,abs(q.z)-.05),SPOKE,q);
}
void scene(vec3 p){
    if(SHOT==0||SHOT==2){wheelset(p);return;}
    if(SHOT==3){
        put(p.y-lay(p.xz),GROUND,p);
        vec3 q=p-vec3(4.25,-.02,2.7);q.x=-q.x;q.xz=rot(-.10)*q.xz;wagon(q,.3,0.,.4);
        tyre(p);
    }
}
void dust(vec2 uv,vec2 at,float k,vec2 drift,float t);
// ---- paper people --------------------------------------------------------
// The company cut with scissors on the picture plane, as they stood at the grave in
// film 11. One unit is an OLED pixel when Jonah stands 32 tall. y=0 is the ground,
// everybody faces -x. THIN is the least half width a limb may have.
float THIN=.6;
float pLimb(vec2 p,vec2 a,vec2 b,float ra,float rb){return sdLimb(p,a,b,max(ra,THIN),max(rb,THIN));}
float pBez(vec2 p,vec2 a,vec2 b,vec2 c,float ra,float rb){return sdBez(vec3(p,0),vec3(a,0),vec3(b,0),vec3(c,0),max(ra,THIN),max(rb,THIN));}
vec2 pElbow(vec2 a,vec2 b,float l1,float l2,float side){
    vec2 d=b-a;float L=clamp(length(d),abs(l1-l2)+.01,l1+l2-.01);d=normalize(d);
    float x=(l1*l1-l2*l2+L*L)/(2.*L);return a+d*x+vec2(-d.y,d.x)*side*sqrt(max(l1*l1-x*x,0.));
}
float pBell(vec2 p,vec2 a,vec2 b,float wa,float wb,float curve){           // cloth from a waist to a hem
    float k=sat((a.y-p.y)/(a.y-b.y));
    return max((abs(p.x-mix(a.x,b.x,k))-mix(wa,wb,pow(k,curve)))*.92,max(p.y-a.y,b.y+.10*(p.x-b.x)-p.y));
}
float pHat(vec2 p,vec2 at,float a){                                        // the brim lies on y=0, the crown is dented
    vec2 q=rot(a)*(p-at)/1.10;
    float d=pBez(q,vec2(-6.4,-.5),vec2(0,1.1),vec2(6.,.1),.92,.85);
    float k=sat(q.y/4.6),c=max(abs(q.x+.1)-mix(3.2,2.55,k),max(-q.y,q.y-4.7+.10*q.x));
    c=max(c,1.5-length(q-vec2(-.2,5.7)));
    return min(d,c-.15);
}
// A foot that stays where it is put. S is half a step, d the ground covered, a cycle is 4 S.
vec2 pStep(float d,float S,float lift){
    float w=fract(d/(4.*S));return w<.5?vec2(mix(-S,S,w*2.),0):vec2(mix(S,-S,ease(w*2.-1.)),lift*sin(PI*(w*2.-1.)));
}
struct Man{vec2 hip,chest,head;float nod;vec2 hat;float tip;vec2 f0,f1,h0,h1;float e0,e1;};
float pMan(vec2 p,Man m){
    float d=9.;
    for(int i=0;i<2;i++){
        vec2 f=i==0?m.f0:m.f1,h=m.hip+vec2(i==0?-1.7:1.9,-4.),a=f+vec2(.7,1.6),k=pElbow(h,a,4.35,4.35,-1.);
        d=min(d,min(min(pLimb(p,h,k,1.8,1.5),pLimb(p,k,a,1.5,1.25)),pLimb(p,f+vec2(.7,1.1),f+vec2(-1.8,.8),1.25,.9)));
    }
    d=min(d,pBell(p,m.hip+vec2(0,2.5),m.hip+vec2(.3,-5.6),3.2,5.5,1.1));
    vec2 up=normalize(m.chest-m.hip),x=vec2(up.y,-up.x),s0=m.chest-x*3.7-up*.3,s1=m.chest+x*3.2;
    float t=smin(pLimb(p,m.chest-up*1.5,m.hip,3.7,3.3),pLimb(p,s0,s1,1.9,1.7),1.6);
    d=smin(d,t,1.2);
    d=smin(d,pLimb(p,m.chest+up*1.,m.head,1.5,1.3),.9);
    vec2 q=rot(m.nod)*(p-m.head);                                          // head, nose, beard
    float h=length(q*vec2(1.12,.92))-2.55;
    h=smin(h,pLimb(q,vec2(-1.,-1.2),vec2(-1.9,-4.4),1.7,.6),.8);
    h=min(h,pLimb(q,vec2(-2.2,.3),vec2(-3.1,-.5),.5,.35));
    d=min(d,h);
    vec2 e=pElbow(s0,m.h0,7.2,6.2,m.e0);
    d=min(d,min(pLimb(p,s0,e,1.75,1.4),pLimb(p,e,m.h0,1.4,1.15)));
    e=pElbow(s1,m.h1,7.2,6.2,m.e1);
    d=min(d,min(pLimb(p,s1,e,1.75,1.4),pLimb(p,e,m.h1,1.4,1.2)));
    return min(d,pHat(p,m.hat,m.tip));
}
// Ida, 19 tall. Big head, two braids, a short dress, her brother's boots. Her shadow leaves the braids out.
float pIda(vec2 p,vec2 f0,vec2 f1,float lean,float nod,vec2 back,vec2 front,bool shade){
    float d=9.;
    for(int i=0;i<2;i++){
        vec2 f=i==0?f0:f1,h=vec2(i==0?-1.2:1.3,6.),k=pElbow(h,f+vec2(.4,1.4),2.9,2.9,-1.);
        d=min(d,min(min(pLimb(p,h,k,1.05,1.),pLimb(p,k,f+vec2(.4,1.4),1.,1.)),pLimb(p,f+vec2(.4,1.),f+vec2(-1.2,.8),1.15,.95)));
    }
    p=rot(lean)*(p-vec2(0,6.))+vec2(0,6.);
    d=min(d,pBell(p,vec2(0,12.4),vec2(.1,4.8),1.6,4.7,1.));
    d=min(d,min(pLimb(p,vec2(-1.1,11.8),front,1.1,.95),pLimb(p,vec2(1.1,11.8),back,1.1,.95)));
    vec2 q=rot(nod)*(p-vec2(-.1,12.6));
    d=min(d,pLimb(p,vec2(0,12.),vec2(-.1,14.5),1.,1.));
    float h=length((q-vec2(-.2,4.0))*vec2(1.,.94))-2.8;
    h=min(h,pLimb(q,vec2(-2.7,3.6),vec2(-3.3,3.3),.5,.4));
    vec2 k0=vec2(-.1,12.6)+vec2(1.4,5.)*rot(nod);                           // braids hang, whatever the head does
    if(!shade)h=min(h,min(pBez(p,k0,k0+vec2(3.4,.6),k0+vec2(4.2,-2.9+.3*sin(T*1.7)),.95,.85),
                          pBez(p,k0-vec2(0,2.),k0+vec2(1.7,-2.6),k0+vec2(2.,-5.4),.95,.85)));
    return min(d,h);
}
// ---- afterwards ------------------------------------------------------------
// Two paper figures standing on the set. UNIT is one of their units in metres.
const float UNIT=.0660;
vec3 AT0,AT1;                                            // where Jonah and Ida stand
float spokeAt(vec2 p,vec2 a,vec2 d){                     // what is left of it: sound at a, torn to a point the other way
    vec2 n=vec2(-d.y,d.x),b=a+d*11.2;
    float k=min(sdLimb(p,a,b,1.10,1.35),length(p-a)-1.4);
    k=min(k,sdLimb(p,b+n*.45,b+d*5.0+n*.7,.95,.10));
    return min(k,sdLimb(p,b-n*.5,b+d*2.2-n*2.0,.65,.10));
}
float jonah(vec2 u){
    float turn=glide(2.75,3.15,T);bool west=turn>.5;if(!west)u.x=-u.x;
    float th=1.-.40*sin(PI*turn),take=glide(3.40,4.15,T),b=.16*sin(T*1.8);u.x/=th;
    Man j;j.f0=vec2(-3.5,0);j.f1=vec2(3.4,0);j.hip=vec2(.1-.5*take,14.);
    j.chest=vec2(-.6-1.5*take,21.2+b-.3*take);j.head=j.chest+vec2(-1.9-.5*take,5.0);j.nod=mix(west?.18:.50,.26,take);
    j.h0=mix(vec2(-4.9,9.4),vec2(-15.9,17.3),take);j.e0=1.;
    j.h1=vec2(5.8,11.4+b);j.e1=1.;j.tip=-.80-.04*sin(T*1.5);j.hat=j.h1+vec2(6.0,-.2)*rot(j.tip);
    return pMan(u,j)*th;
}
float ida(vec2 u,bool shade){
    float far=1.12*max(2.40-T,0.),g=(2.8-far)/UNIT,walk=1.-ease(2.25,2.5,T),up=glide(2.40,3.05,T);
    u.x=-u.x;
    vec2 f0=mix(vec2(-2.4,0),pStep(g,3.1,1.3),walk),f1=mix(vec2(2.0,0),pStep(g+6.2,3.1,1.3),walk);
    u.y-=.5*up;f0.y-=.5*up;f1.y-=.5*up;
    float sw=sin(g/6.2*PI)*walk;
    vec2 h=mix(vec2(-6.0+.3*sw,9.8),vec2(-7.6,16.4+.10*sin(T*2.)),up)+vec2(-.8,0.)*sin(PI*up);
    vec2 d=normalize(vec2(mix(-.30,-.17,up)+.05*sw,1.));
    float k=pIda(u,f0,f1,.04*walk-.04*up,-.10-.34*up,vec2(3.6-.6*sw,6.9),h,shade);
    return min(k,spokeAt(u,h-d*3.0,d));
}
void after(vec2 uv){
    uv+=shake(.002,.8);
    float push=ease(.3,5.6,T);
    Cam c=lens(vec3(-.1-.25*push,1.95-.35*push,-6.9+1.9*push),vec3(.15-.40*push,.62+.22*push,0),1.80);vec3 rd=ray(c,uv);
    wgPx=footprint(9.5);wgDrop=-1.;wgTongue=0.;wgThru=1.15;wgGear=0.;
    vec3 l=normalize(vec3(-.45,.36,.75));
    // Ida comes in with what is left of it, seen first through the falling rim, and
    // holds it up to him. He turns. His hand closes on the other end.
    float far=1.12*max(2.40-T,0.);
    AT0=vec3(.12,.02,0.);AT1=vec3(-1.46-far*.92,.02,.05+far*.36);
    FLAT=pow(sat(T/1.60),1.6);SPIN=.4+T*(2.6+2.2*T);RING=vec3(-1.35,0,-2.3);
    float t=march(c.ro,rd,2.,60.);INK=1.;
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.004);DEPTH=t;ID=float(M);
        if(M==GROUND){
            INK=shadow(p+n*.02,l,.03,9.,12.);
            for(int i=0;i<2;i++){                        // their shadows come down the ground at us
                vec3 a=i==0?AT0:AT1;float s=(a.z-p.z)/l.z;if(s<0.)continue;
                vec2 q=vec2(p.x+l.x*s-a.x,l.y*s)/UNIT;if(q.y>34.||abs(q.x)>26.)continue;
                THIN=.6;if((i==0?jonah(q):ida(q,true))<0.)INK=0.;
            }
        }
        else if(M<10){float sh=shadow(p+n*.02,l,.03,3.,12.);INK=paintWagon(n,rd,l,sh,footprint(t),0.);ID=1.;RIM=-1.;}
        else INK=0.;
    }
    for(int i=0;i<2;i++){
        vec3 a=i==0?AT0:AT1,s=toScreen(c,a);if(DEPTH<s.z-.1)continue;
        float px=s.z/c.foc/UNIT;vec2 q=(uv-s.xy)*px;THIN=.62*PIX*px;
        if(abs(q.x)<28.&&q.y>-3.&&q.y<36.&&(i==0?jonah(q):ida(q,false))<0.){INK=0.;ID=0.;RIM=0.;DEPTH=s.z;}
    }
    dust(uv,vec2(1.75,.10),1.-ease(.05,1.75,T),vec2(.25*T,0.),T+1.2);      // it clears towards the light
}
// Low beside it. It climbs the stone, hangs, and comes down with everything it carries.
void stone(vec2 uv){
    float f=sat((T-1.12)/.26),x=T<.52?mix(1.20,.28,T/.52):T<1.12?mix(.28,-.33,1.-pow(1.-(T-.52)/.60,1.8)):mix(-.33,-.95,f*f)-.10*(1.-exp(-max(T-1.38,0.)*8.));
    float dx=x-STONE.x,R=.74+SR,cy=max(.74,sqrt(max(R*R-dx*dx,.1)));
    float hit=T-1.36;AXLE=vec2(x,cy);TURNED=2.05-x/.74;FOLD=0.;CRACK=.0;BED=cy;
    float bang=step(0.,hit)*exp(-hit*9.);SWING=.10*sin(T*5.)+.30*smoothstep(1.1,1.35,T);
    uv+=shake(.004,3.)+vec2(0,.05*bang*cos(hit*60.));
    Cam c=lens(vec3(-.48-.22*T,.26,-2.15),vec3(-.26-.24*T,.74,0),1.28);vec3 rd=ray(c,uv);
    vec3 l=normalize(vec3(-.45,.36,.75));
    float t=march(c.ro,rd,.2,40.);INK=1.;
    DEPTH=t<0.?1e4:t;
    if(t>0.){vec3 p=c.ro+rd*t,n=normal(p,.003);INK=M==GROUND?shadow(p+n*.01,l,.02,5.,16.):0.;}
    float z,px;
    for(int i=0;i<2;i++){vec2 q=fxCard(c,vec3(-1.15+.50*float(i),.0,.25),uv,z,px);fxOver(fxPuff(q,px,hit,.9,vec2(-.60+1.1*float(i),.26),.34,vec3(-.6,.70,-.05),0.,1.,2.+float(i)),z);}
}
// One spoke, near enough to hear it. x runs from the hub out, y across.
float grain(float u){return .012+.150*(abs(fract(u*1.15+.12)-.5)-.25)+.085*(abs(fract(u*3.3+.4)-.5)-.25)+.03*(u-.9);}
float wood(vec2 q,float w0,float w1,float seed){           // how far inside a sound spoke, lit from above
    float w=mix(w0,w1,smoothstep(.0,.8,q.x))+.012*(noise(q.x*3.+seed)-.5);
    float d=max(abs(q.y)-w,-q.x);
    float lit=step(-w*.72+.05*(noise(q.x*2.3+seed)-.5),q.y);
    for(int i=0;i<2;i++){                                 // long cuts of the drawknife
        float a=.30+.95*float(i),y=w*(.62-1.05*float(i)),k=(q.x-a)/.55;
        if(k>0.&&k<1.)lit*=step(.010*sin(PI*k)+.004,abs(q.y-y-.02*k));
    }
    return fxIn(d,PIX)*lit;
}
void crack(vec2 uv){
    float s1=ease(.16,.22,T),s2=ease(.50,.57,T),s3=ease(.86,.97,T),end_=ease(1.08,1.30,T);
    float kick=exp(-T*7.)+step(.16,T)*exp(-(T-.16)*14.)*.6+step(.50,T)*exp(-(T-.50)*14.)*.8+step(.86,T)*exp(-(T-.86)*9.)*1.3;
    uv+=.028*kick*vec2(sin(T*83.),cos(T*97.));
    uv*=1.-.09*T;                                         // creeping in on it
    vec2 hub=vec2(-1.12,-.56);float a=.47+.10*T;           // still turning
    vec2 p=uv-hub;INK=0.;
    vec2 q=rot(a+.62)*p;INK=max(INK,wood(q-vec2(.2,0),.125,.095,3.));
    q=rot(a-.60)*p;INK=max(INK,wood(q-vec2(.2,0),.125,.095,7.));
    // the one that matters
    q=rot(a)*p-vec2(.2,0.);
    float run=.10+.50*s1+.52*s2+1.4*s3,g=(.006+.012*s1+.014*s2+.030*s3+.070*end_)*smoothstep(run,run-.55,q.x)*smoothstep(-.1,.25,q.x);
    float j=grain(q.x),h=q.y>j?1.:-1.,on=step(q.x,run)*s1;
    float w=wood(vec2(q.x,q.y-h*g*on),.185,.150,1.);
    if(on>0.&&abs(q.y-j)<g+PIX*.55*smoothstep(run,run-.12,q.x))w=0.;
    INK=max(INK*step(.21,abs(q.y)),w);
    for(int i=0;i<3;i++){                                 // splinters stand up behind it as it runs
        float u=i==0?.62:i==1?1.12:1.55,up=smoothstep(0.,.14,run-u);if(up<=0.)continue;
        float sd=i==1?-1.:1.;vec2 o=vec2(u,sd*(.14+g)),e=o+vec2(.24+.10*end_,sd*(.05+.05*up+.12*end_))*up;
        INK=max(INK,fxIn(sdLimb(q,o-vec2(.05,0),e,.030,.004),PIX));
    }
    // the hub, turned oak and an iron band
    float r=length(p);
    INK=mix(INK,step(-.25,dot(p/r,vec2(-.45,.90)))*step(.022,abs(r-.29)),fxIn(r-.36,PIX));
    INK=mix(INK,0.,fxIn(abs(r-.37)-.014,PIX));
    for(int i=0;i<14;i++){                                // chips
        vec2 k=hash2(vec2(float(i)+.5,6.));float t0=i<4?.17:i<8?.51:.87,age=T-t0;if(age<0.||age>.5)continue;
        vec2 v=vec2(.5+1.1*k.x,(k.y-.35)*2.6),b=rot(-a)*vec2(.35+(i<4?.2:i<8?.6:1.0)*k.y,.05)+hub+v*age-vec2(0,1.9*age*age);
        vec2 z=rot(age*14.*(k.x-.5)+k.y*6.)*(uv-b);float d=max(abs(z.x)-.035,abs(z.y)-.016*(1.-z.x/.05));
        INK=mix(INK,1.-INK,fxIn(d,PIX));
    }
}
// Dust, white with a dark crease under each roll. k 0 is none of it, 1 has
// swallowed the picture. It bursts from `at` and later drifts off the same way.
void dust(vec2 uv,vec2 at,float k,vec2 drift,float t){
    if(k<=0.)return;
    if(k>=.985){INK=1.;ID=0.;RIM=0.;return;}
    vec2 w=uv+(vec2(noise(uv*4.+t*.5),noise(uv*4.+9.-t*.4))-.5)*.09;
    fxClear(PIX);
    for(int i=0;i<22;i++){
        vec2 r=hash2(vec2(float(i)+.5,12.)),r2=hash2(vec2(float(i)+.5,22.));
        float g=sat((k-.30*r2.x)/(1.-.30*r2.x));if(g<=0.)continue;
        vec2 c=at+vec2((float(i)+.5)/22.*2.6-1.3-at.x,(r.y*r.y)*1.05-.12)*pow(g,.55)+drift*(.6+.8*r2.y);
        fxBall(w,c,(.16+.24*r2.y)*pow(g,.7)*1.35,float(i),t*(r.x-.5)*1.2);
    }
    float o=smoothstep(.55,.95,k);fxOver(fxBillow(vec3(-.42*(1.-o),.62*(1.-o),.80+o),0.,1.),0.);
}
// It lets go, and the whole weight of the house comes down on it.
void fold(vec2 uv){
    float f=sat((T-.06)/.40),hit=T-.46;f=f*f*(1.+.10*sin(hit*22.)*exp(-hit*6.)*step(0.,hit));
    FOLD=min(f,1.05);CRACK=1.;TURNED=1.2+.25*f;AXLE=vec2(-.62-.16*f,.74);BED=mix(.80,.02,f);SWING=-.5*f+.5*sin(max(hit,0.)*8.)*exp(-max(hit,0.)*2.);
    float bang=step(0.,hit)*exp(-hit*6.);uv+=vec2(.02*sin(hit*71.),.07*cos(hit*55.))*bang+shake(.004,3.);
    Cam c=lens(vec3(-.80,.30,-2.15),vec3(-.62,.66,0),1.28,.03*f);vec3 rd=ray(c,uv);
    vec3 l=normalize(vec3(-.45,.36,.75));
    float t=march(c.ro,rd,.2,40.);INK=1.;DEPTH=t<0.?1e4:t;
    if(t>0.){vec3 p=c.ro+rd*t,n=normal(p,.003);INK=M==GROUND?shadow(p+n*.01,l,.02,5.,16.):0.;}
    float z,px;
    vec2 q=fxCard(c,vec3(-.70,.50,-.3),uv,z,px);            // what is left of the spokes
    for(int i=0;i<6;i++){
        vec2 k=hash2(vec2(float(i)+.5,16.)),k2=hash2(vec2(float(i)+.5,26.));float age=T-.27-.03*float(i);if(age<0.)continue;
        float an=PI*(.12+.76*(float(i*5%6)+.5*k.x)/5.5);vec2 b=vec2(cos(an),sin(an))*(.42+(1.7+1.5*k.y)*age)-vec2(0,2.6*age*age);if(b.y<-.5)continue;
        vec2 u=vec2(cos(age*(8.+14.*k2.x)+k.x*9.),sin(age*(8.+14.*k2.x)+k.x*9.))*(.11+.07*k2.x);
        INK=mix(INK,1.-INK,fxIn(sdLimb(q,b-u,b+u,.042,.010),px));
    }
    dust(uv,vec2(-.05,-.38),pow(sat((T-.44)/.76),.55),vec2(0),T);
}
void shoot(vec2 uv){
    if(SHOT==1)crack(uv);
    if(SHOT==2)fold(uv);
    if(SHOT==0)stone(uv);
    if(SHOT==3)after(uv);
}
#include "head.glsl"
