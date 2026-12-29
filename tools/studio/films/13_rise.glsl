//@ shot 3.0 sharp=.9 hold=.06 key=-.2,1
//@ shot 3.2 sharp=.8 hold=.05 key=-.2,1
//@ shot 2.6 sharp=.8 hold=.05 key=-.7,.7
// THE RISE. A trout, a fly, a father and his boy.
//   0 out of the deep. He slides through the shafts, sees the fly on the silver
//     window overhead and turns up to it. White in the dark, then black on the light.
//   1 out of the lake and across the sun. Water is white on the sky, black on the sun.
//   2 the bank, the same sun. The rod bent double, and a hand on the boy's back.
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "land.glsl"
#include "wild.glsl"
#include "fire.glsl"
Trout F;mat3 R=mat3(1);vec3 P=vec3(0);float FS=1.;
mat3 aim(float yaw,float pitch,float roll){
    vec3 f=vec3(cos(pitch)*cos(yaw),sin(pitch),-cos(pitch)*sin(yaw)),z=normalize(cross(f,vec3(0,1,0))),y=cross(z,f);
    return mat3(f,y*cos(roll)+z*sin(roll),z*cos(roll)-y*sin(roll));
}
void scene(vec3 p){vec3 q=(p-P)*R/FS;trout(q,F);if(SHOT<2)D*=FS;}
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
// Emmet, twelve, 24 tall. Long legs, a short jacket, a flat cap that he may hold in his hand.
float pCap(vec2 p,vec2 at,float a){
    vec2 q=rot(a)*(p-at);
    return min(max(length((q-vec2(.2,-.2))*vec2(.86,1.25))-2.75,-q.y-.2),pLimb(q,vec2(-2.,.2),vec2(-4.5,-.3),.8,.6));
}
float pEmmet(vec2 p,vec2 f0,vec2 f1,float lean,float nod,vec2 h0,vec2 h1,vec2 capAt,float capTip){
    float d=9.;
    for(int i=0;i<2;i++){
        vec2 f=i==0?f0:f1,h=vec2(i==0?-.9:1.1,10.2),k=pElbow(h,f+vec2(.5,1.4),4.6,4.7,-1.);
        d=min(d,min(min(pLimb(p,h,k,1.45,1.2),pLimb(p,k,f+vec2(.5,1.4),1.15,1.05)),pLimb(p,f+vec2(.5,1.),f+vec2(-1.5,.8),1.15,.9)));
    }
    p=rot(lean)*(p-vec2(0,10.))+vec2(0,10.);
    d=smin(d,pLimb(p,vec2(0,10.4),vec2(-.1,16.),2.1,2.5),.8);
    d=min(d,pBell(p,vec2(0,13.),vec2(.2,8.8),2.2,3.1,1.));
    vec2 e=pElbow(vec2(-1.7,16.2),h0,5.2,4.8,1.);
    d=min(d,min(pLimb(p,vec2(-1.7,16.2),e,1.3,1.1),pLimb(p,e,h0,1.05,.95)));
    e=pElbow(vec2(1.7,16.),h1,5.2,4.8,1.);
    d=min(d,min(pLimb(p,vec2(1.7,16.),e,1.3,1.1),pLimb(p,e,h1,1.05,.95)));
    d=min(d,pLimb(p,vec2(-.1,16.4),vec2(-.3,18.6),1.2,1.1));
    vec2 q=rot(nod)*(p-vec2(-.4,18.4));
    d=min(d,min(length((q-vec2(-.1,2.3))*vec2(1.04,.94))-2.45,pLimb(q,vec2(-2.3,2.1),vec2(-2.9,1.7),.5,.4)));
    return min(d,capAt.x>50.?pCap(q,vec2(-.2,3.7),-.04):pCap(p,capAt,capTip));
}
// ---- the leap ----------------------------------------------------------
const float V0=3.75;                                     // metres a second as he leaves the water
float slow(float t){                                     // film time to lake time: a burst, a held breath, a fall
    t-=.16;if(t<0.)return t*.4;
    float s=1.0*min(t,.19);
    if(t>.19)s+=.20*(min(t,2.02)-.19);
    if(t>2.02)s+=.80*(t-2.02);
    return s;
}
vec2 arc(float s){return vec2(.27-.68*s,-.27+V0*s-4.9*s*s);}
vec2 arcV(float s){return vec2(-.68,V0-9.8*s);}
// Water he takes with him. Every drop leaves the tail at its own moment and falls by itself.
float drops(vec2 p,float px,float s){
    float g=0.;
    for(int i=0;i<34;i++){
        float k=float(i);vec2 r=hash2(vec2(k+.5,3.)),r2=hash2(vec2(k+.5,17.));
        float te=.06+.0075*k,a=s-te;if(a<=0.)continue;
        vec2 o=arc(te)-vec2(-.10,.20);o.y=max(o.y,0.);
        float fan=mod(k*.618,1.);                                              // golden fan, so no two fly together
        vec2 u=vec2(mix(-.55,1.75,fan),mix(1.0,3.45,r.y)-.9*max(fan-.5,0.));
        vec2 q=o+u*a-vec2(0,4.9*a*a);if(q.y<0.)continue;
        vec2 w=u-vec2(0,9.8*a);
        float z=(.75+1.15*r2.y*r2.y)*px;
        g=max(g,fxIn(sdLimb(p,q,q-w*.014,z,z*.5),px));
    }
    return g;
}
// The lake opens and closes. Fat tongues of water, each on its own arc, and the beads they let go.
float crown(vec2 p,float px,float a,float size,float seed){
    if(a<=0.)return 0.;
    float g=0.,up=sqrt(19.6*size),life=2.*up/9.8;
    if(a>life*1.7)return 0.;
    for(int i=0;i<9;i++){
        float x=(float(i)-4.)/4.;vec2 r=hash2(vec2(float(i)+.5,seed));
        x+=.12*(r.x-.5);
        vec2 u=vec2(x*size*1.7/life,up*(1.-.42*x*x)*(.62+.42*r.y));
        vec2 q=vec2(x*size*.22,0)+u*a-vec2(0,4.9*a*a);
        float h=max(q.y,0.);
        if(q.y>0.){
            vec2 b=vec2(x*size*(.30+.55*a/life),-.01);
            float th=size*.105*(1.-.65*a/life)+px*.5;
            g=max(g,fxIn(sdBez(vec3(p,0),vec3(b,0),vec3(b+vec2(x*.05*size,h*.62),0),vec3(q,0),th*1.25,max(th*.35,px*.6)),px));
        }
        for(int j=0;j<2;j++){if(j==1&&i%2==0)continue;                                                   // beads thrown ahead of each tongue
            vec2 r3=hash2(vec2(float(i*2+j)+.5,seed+5.));
            vec2 e=u*vec2(1.25+.7*r3.x,1.02+.34*r3.y),d=vec2(x*size*.25,0)+e*a-vec2(0,4.9*a*a),w=e-vec2(0,9.8*a);
            if(d.y>0.&&a>.05)g=max(g,fxIn(sdLimb(p,d,d-w*.012,px*(.75+.6*r3.x),px*.5),px));
        }
    }
    return g;
}
// The sun going down behind the far shore, one torn bank of cloud lying across it.
// x: light, y: inside the disc.
vec2 lowsun(vec2 uv,vec2 at,float r,float cloud,float seed){
    float s=disc(uv,at,r);
    vec2 q=uv-at;
    float n=noise(vec2(q.x*4.+seed+T*.05,1.))*.6+noise(vec2(q.x*10.+seed*3.+T*.08,4.))*.4;
    float b=q.y-cloud-.06*q.x,w=(.008+.060*n)*smoothstep(-.02,.30,q.x)*smoothstep(1.1,.4,q.x);
    float l=s;if(b<w&&b>-w*.28-.004)l=0.;
    return vec2(l,s);
}
void shoot(vec2 uv){
    Cam c;vec3 l,rd;float px,t;
    if(SHOT==0){
        uv+=shake(.004,.7);
        float up=glide(1.2,3.2,T),see=glide(1.0,1.45,T),go=pow(sat((T-1.5)/1.5),2.1);                  // he is still gathering speed at the cut
        c=lens(vec3(.12-.10*U,-.66+.08*up,-1.12),vec3(-.02-.12*U,-.63+.50*up,0),1.35);rd=ray(c,uv);px=1.05*PIX/1.35;
        FS=1.38;
        F=troutSwim(T,.35+.9*go,px);F.curl=.10*sin(T*1.1)-.65*bump(1.25,1.65,1.85,2.4,T);F.jaw=.15+.85*ease(2.4,2.8,T);
        P=vec3(mix(1.30,.14,ease(-.6,1.6,T))-.36*go,-.73+.012*sin(T*2.)+.50*go*(.4+.6*go),.02+.10*go);
        R=aim(PI-.16-.20*see,.02+.80*glide(1.3,2.3,T),.10*sin(T*1.6)+.20*go);
        l=normalize(vec3(-.30,1.,-.70));
        // the window overhead: solid light, torn into bars where the water turns to mirror
        float win=0.;
        if(rd.y>.01){
            float ct=-c.ro.y/rd.y;vec3 p=c.ro+rd*ct;vec2 q=p.xz-vec2(-.35,.55);
            float pp=footprint(ct),pz=pp/rd.y,r=length(q*vec2(.55,1.));
            float b=landBars(p.xz+.25*sin(p.zx*1.7+T*.9),pp,pz,16.,4.,.25);
            win=step(.5,b*1.9+1.5*(1.02-r));
        }
        float top=toScreen(c,vec3(-.35,0.,1.95)).y;
        if(uv.y>top+.16)win=1.;                                                     // clean light behind the fly
        // three shafts, leaning, that open and close with the swell
        float beams=0.,y=top+.10-uv.y;
        for(int i=0;i<4;i++){
            float k=float(i),x0=(i==0?-1.02:i==1?-.70:i==2?-.10:.74)+.04*sin(T*.6+k*2.)-.05*T,w=(i==0?.10:i==1?.022:i==2?.060:.030)*(.85+.25*sin(T*.9+k*3.))*(1.+.8*y);
            float end=i==0?1.0:i==1?.62:i==2?.85:.55;
            w*=smoothstep(end,end*.35,y);
            if(y>0.&&abs(uv.x-x0-.36*y)<w)beams=1.;
        }
        INK=max(win,beams);
        t=march(c.ro,rd,.1,4.);
        if(t>0.){vec3 p=c.ro+rd*t,n=normal(p,.001);DEPTH=t;ID=2.;INK=win>.5?0.:M==WFIN?1.:paintWild(n,rd,l,1.,footprint(t),0.);RIM=win>.5?0.:-1.;}   // white over the deep, black across the window
        // The fly: two wings, a body, the bend of the hook, and the line it hangs from.
        vec2 fp=toScreen(c,vec3(-.46,-.005,.22)).xy/PIX,e=uv/PIX-(floor(fp)+.5);
        float fl=min(sdLimb(e,vec2(-2.6,.2),vec2(2.6,0),1.0,1.5),min(sdLimb(e,vec2(.8,.6),vec2(4.6,4.4),.7,1.3),sdLimb(e,vec2(-.6,.6),vec2(-1.4,5.2),.7,1.3)));
        fl=min(fl,min(sdSeg(e,vec2(2.6,0),vec2(3.8,-1.6))-.55,sdBez(vec3(e,0),vec3(3.8,-1.6,0),vec3(3.6,-4.4,0),vec3(.8,-3.,0),.55,.5)));
        fl=min(fl,sdBez(vec3(e,0),vec3(-2.6,.2,0),vec3(-9.,6.+1.5*sin(T*1.7),0),vec3(-13.,60.,0),.5,.5));
        if(fl<0.&&win>.5&&DEPTH>100.)INK=0.;
    }else if(SHOT==1){
        float s=slow(T);vec2 at=arc(s),v=arcV(s);
        uv+=shake(.003,1.);
        c=lens(vec3(.10-.18*U,.075,-1.24),vec3(.04-.12*U,.345,0),1.55);rd=ray(c,uv);px=1.24*PIX/1.55;
        float k=ease(.10,.60,s);
        F=Trout(s*1.4,.5,mix(-.7,1.25,ease(.12,.40,s))-1.9*ease(.50,.70,s),.55+.45*sin(s*14.),1.,px/.6);
        P=vec3(at,0);
        R=aim(PI-.10,mix(1.25,.45,ease(.08,.46,s))-1.55*ease(.47,.74,s),.30+.85*k);
        vec2 sun=vec2(.03-.03*U,-.115);
        float shore=toScreen(c,vec3(0,.075,60.)).y;
        vec2 L=lowsun(uv,sun,.585,.375,0.);
        float hills=shore+.015+.10*smoothstep(-.05,-.72,uv.x)+.05*smoothstep(.2,.8,uv.x)+.022*noise(uv.x*7.);
        if(uv.y<hills)L=vec2(0);
        INK=L.x;float S=L.y;
        t=march(c.ro,rd,.2,4.);
        vec3 pp=c.ro+rd*t;
        if(t>0.&&pp.y>0.){vec3 n=normal(pp,.001);DEPTH=t;ID=2.;l=normalize(vec3(-.2,.8,-.35));INK=S>.5?(M==WEYE?paintWild(n,rd,l,1.,footprint(t),0.):0.):paintWild(n,rd,l,1.,footprint(t),0.);}
        float z,q;vec2 card=fxCard(c,vec3(0),uv,z,q);
        float dr=drops(card,q,s);
        dr=max(dr,crown(card-vec2(.20,0),q,s*.8-.02,.12,5.));
        dr=max(dr,crown(card-vec2(-.25,0),q,s-.72,.26,2.));
        if(dr>.5){INK=S>.5?0.:1.;SPECK=1.;}
        if(rd.y<0.&&card.y<0.){float tt=-c.ro.y/rd.y;vec3 p=c.ro+rd*tt;INK=step(.5,lightroad(c.ro,rd,p,normalize(vec3(sun.x*.6,.1,1.)),.30,.2));}
        if(rd.y<0.&&t<0.){float tt=-c.ro.y/rd.y;vec3 p=c.ro+rd*tt;if(fxRings(p.xz-vec2(-.25,0),footprint(tt)*1.6,s-.86,1.2,1.5,vec2(0,1),3.)>.5)INK=1.;}
    }else{
        c=lens(vec3(-.42,.50,-5.2),vec3(-.36-.04*U,.92,0),2.20+.12*U);rd=ray(c,uv);px=footprint(5.2);
        float leap=T-.80;                                                          // he comes out once more, far off
        float run=sin(T*3.6),pull=.5+.5*run,lay=glide(.30,1.10,T);
        // the trout at the end of the line
        float ls=max(leap,0.)*.60;vec2 fa=vec2(-1.72-.40*ls,-.30+3.75*ls-4.9*ls*ls);
        FS=leap>0.&&fa.y>-.35?1.25:0.;
        F=Trout(ls*2.,.5,1.1*sin(ls*11.+.5),.8,1.,px/.6);P=vec3(fa,0);R=aim(PI-.2,1.2-3.6*ls,.4+1.6*ls);
        // The same sun, all of it behind the two of them. Pixels from the middle of the frame.
        vec2 p=uv/PIX,at=vec2(23.-1.5*U,3.);const float K=1.22;THIN=.62/K;
        float ground=-21.5+.8*sin(p.x*.10+1.)+.5*sin(p.x*.27)-14.*smoothstep(-24.,-36.,p.x+1.5*sin(p.y*.8));
        float far=-19.+.9*sin(p.x*.13+2.);                                         // the other shore
        float S=step(length(p-at),37.5);
        vec2 cl=p-at-vec2(37.,17.);if(abs(cl.y-.05*cl.x-.4*sin(cl.x*.4))<2.9*sat(1.-abs(cl.x)/20.)-.3)S=0.;
        if(p.y<far)S=0.;
        INK=S;
        t=FS>0.?march(c.ro,rd,1.,30.):-1.;
        vec3 pp=c.ro+rd*t;
        if(t>0.&&pp.y>.0){DEPTH=t;INK=S>.5?0.:1.;ID=2.;}
        float z,q;vec2 card=fxCard(c,vec3(-1.80,0.,0),uv,z,q);
        float dr=max(crown(card,q,(T-.82)*.7,.16,3.),crown(card-vec2(-.26,0),q,(T-2.0)*.7,.26,7.));
        if(dr>.5){INK=S>.5?0.:1.;SPECK=1.;}
        // Emmet, heels in, leaning back on it with everything he has.
        vec2 E=vec2(8.,-21.),J=vec2(36.5,-21.);
        float lean=-.24-.13*pull,b=.15*sin(T*1.9);
        vec2 h0=vec2(-6.6,14.6+.5*pull),h1=vec2(-4.4,12.);
        vec2 u=(p-E)/K;
        float d=pEmmet(u,vec2(-5.2,0),vec2(4.6,0),lean,.10,h0,h1,vec2(99),0.)*K;
        // Jonah bends down to him. One hand on the boy's shoulder: hold on, let him run.
        Man j;j.f0=vec2(-3.2,0);j.f1=vec2(4.0,0);j.hip=vec2(.8,14.);
        j.chest=vec2(-.4-2.4*lay,21.+b-.9*lay);j.head=j.chest+vec2(-1.2-1.7*lay,5.2-.5*lay);j.nod=.10+.30*lay;
        j.tip=.02-.24*lay;j.hat=j.head+vec2(.1,1.75)*rot(-j.tip);
        vec2 back=E+K*(rot(-lean)*vec2(1.6,7.6)+vec2(0,10.));                       // where that shoulder is
        j.h0=mix(vec2(-5.6,10.),(back-J)/K,lay);j.e0=1.;j.h1=vec2(4.0,13.4);j.e1=1.;
        d=min(d,pMan((p-J)/K,j)*K);
        if(d<0.||p.y<ground)INK=0.;
        if(p.x>-30.&&grass(vec2(-p.x,p.y-ground)*PIX,9.,.045,.75,2.)>.5)INK=0.;
        // Rod and line. Black on the sun, white on the night.
        vec2 A=E+K*(rot(-lean)*(h0-vec2(0,10.))+vec2(0,10.)),A2=E+K*(rot(-lean)*(h1-vec2(.6,11.6))+vec2(0,10.));
        vec2 dir=normalize(A-A2),B=vec2(-25.+1.5*pull,50.-2.*pull),C=vec2(-37.-1.*pull,11.-4.*pull);
        vec2 L=FS>0.?toScreen(c,vec3(fa,0.)+R*vec3(.26,0,0)).xy/PIX:toScreen(c,vec3(-1.74+.06*run-.30*step(1.5,T),-.02,.0)).xy/PIX;
        d=min(sdBez(vec3(p,0),vec3(A,0),vec3(B,0),vec3(C,0),1.05,.62),sdLimb(p,A,A2,1.05,1.2));
        d=min(d,sdSeg(p,C,L)-.44);
        if(d<0.&&p.y>ground)INK=S>.5?0.:1.;
        // the lake, a few level bars of the same light
        if(card.y<0.&&uv.x<-.15){float br=landBars(vec2(uv.x*4.,uv.y*14.),PIX*4.,PIX*14.,26.,2.2,.5);if(br*1.3-.8*abs(card.x+.05)>.52)INK=1.;}
    }
}
#include "head.glsl"
