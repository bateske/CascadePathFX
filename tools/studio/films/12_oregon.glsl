// 12 OREGON CITY. The end of the whole road.
//  a  The last ridge, before sunrise. Light comes down Mount Hood, floods the valley
//     and finds five people and a wagon standing in front of it.
//  b  The town. A mill wheel turning, a church, smoke going straight up. No wind.
//  c  Evening. A door opens and they go in one by one. Ida is last. She looks back.
//  d  She sets a jar with a wildflower in the window. Then we leave them to it.
//@ shot 4.6 sharp=.9 hold=.06 key=-.5,.9
//@ shot 3.3 sharp=.9 hold=.06 key=-.5,.9
//@ shot 7.0 sharp=.9 hold=.05 key=-.5,.9
//@ shot 6.6 sharp=.9 hold=.05 key=-.5,.9
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wagon.glsl"
#include "people.glsl"
#include "build.glsl"
#include "land.glsl"
#include "nature.glsl"
#include "fire.glsl"
const int GROUND=80;
float BLOOM=0.;vec3 JAR=vec3(9);   // BLOOM: the flower holds its size as we leave it
float yard(vec2 p){return .10*(noise(p*.6+7.)-.5)+.03*(noise(p*2.1)-.5);}
// The cabin's own space faces +x. Here its front looks down -z, at us.
vec3 home(vec3 p){return bTurn(p,-PI*.5);}
const vec3 SILL=vec3(-1.15,.905,-2.13);
// Ida's flower, facing us. Seven petals, none alike, and an eye. h tall, r across.
void daisy(vec3 p,float h,float r){
    if(length(p-vec3(0,h*.6,0))>h){put(length(p-vec3(0,h*.6,0))-h*.85,B_PETAL,vec3(0,0,-1));return;}
    float sway=.012*sin(T*1.3);
    vec3 k=vec3(.035+sway,h,-.01);
    put(sdBez(p,vec3(0,-.10,0),vec3(-.045,h*.55,0),k,.0085,.0075),B_PETAL,vec3(0,0,-1));
    put(sdLimb(p,vec3(-.018,h*.36,0),vec3(-.085,h*.58,0),.017,.004),B_PETAL,vec3(0,0,-1));
    put(sdLimb(p,vec3(-.016,h*.22,0),vec3(.062,h*.42,0),.016,.004),B_PETAL,vec3(0,0,-1));
    vec3 q=p-k;q.xy=rot(.25+sway*3.)*q.xy;q.y/=.90;
    float a=atan(q.y,q.x),w=TAU/7.,i=floor(a/w+.5),n=hash(i+4.),d=a-i*w+.10*(n-.5);
    vec2 e=length(q.xy)*vec2(cos(d),sin(d));
    float pe=sdLimb(e,vec2(r*.42,0),vec2(r*(.74+.12*n),0),r*.10,r*.215);
    put(max(pe,abs(q.z)-.008)*.8,B_PETAL,vec3(0,0,-1));
    put(max(length(q.xy)-r*.20,abs(q.z)-.014),B_PETAL,vec3(0,0,-1));
}
void jar(vec3 p){
    if(length(p-vec3(0,.1,0))>.3){put(length(p-vec3(0,.1,0))-.2,B_PETAL,p);return;}
    float r=length(p.xz),w=.066-.018*smoothstep(.125,.155,p.y);
    float wall=abs(max(r-w,abs(p.y-.085)-.085))-.008;
    put(max(wall,-p.z*0.-1.),B_PETAL,vec3(0,0,-1));
}

void scene(vec3 p){
    put((p.y-yard(p.xz))*.9,GROUND,p);
    cabin(home(p),0.,0.,T);
    company(p);
    if(BLOOM<=0.){jar(p-JAR);daisy(p-JAR-vec3(0,.16,0),.27,.125);}
}
// ---- one take ----------------------------------------------------------
// The ray, the four taps of the normal and the walk to the lamp all go through a
// single call to map(), so the driver has to swallow the set only once.
struct Take{float t;vec3 p,n,l;float r,sh;int m;vec3 q;};
vec4 lampFor(vec3 p,vec3 n);              // direction and distance, w<0 leaves the shadow out
Take take(vec3 ro,vec3 rd,float tmin,float tmax,float e0){
    Take h;h.t=-1.;h.sh=1.;h.m=0;
    float t=tmin,s=0.,px=PIX/FOC*.12,e=0.;int stage=0,k=0;vec3 x=ro+rd*t,o;
    for(int i=0;i<380;i++){
        float d=map(x);
        if(stage==0){
            if(d<px*t*.5+1e-4){
                h.t=t;h.p=x;h.m=M;h.q=Q;h.n=vec3(0);stage=1;e=max(e0,footprint(t)*.06);x=h.p+e*vec3(1,-1,-1)*.5773;continue;
            }
            t+=d*.88;if(t>tmax||i>250)break;
            x=ro+rd*t;
        }else if(stage==1){
            vec3 v=k==0?vec3(1,-1,-1):k==1?vec3(-1,-1,1):k==2?vec3(-1,1,-1):vec3(1);
            h.n+=v*d;k++;
            if(k<4){v=k==1?vec3(-1,-1,1):k==2?vec3(-1,1,-1):vec3(1);x=h.p+e*v*.5773;continue;}
            h.n=normalize(h.n);M=h.m;Q=h.q;
            vec4 a=lampFor(h.p,h.n);h.l=a.xyz;h.r=abs(a.w);if(a.w<0.)break;
            stage=2;o=h.p+h.n*e*2.;s=max(e*3.,.02);x=o+h.l*s;
        }else{
            if(24.*d<.5*s){h.sh=0.;break;}
            s+=clamp(d,e,h.r*.12);if(s>h.r)break;
            x=o+h.l*s;
        }
    }
    M=h.m;Q=h.q;DEPTH=h.t<0.?1e4:h.t;return h;
}
vec4 lampFor(vec3 p,vec3 n){return vec4(normalize(vec3(-.55,.75,-.30)),M<10?6.:-1.);}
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
        vec2 f=i==0?m.f0:m.f1,h=m.hip+vec2(i==0?-1.7:1.9,-4.),a=f+vec2(.7,1.6),k=pElbow(h,a,4.7,4.7,-1.);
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
// He takes off his hat. t runs in seconds, bow 1 lowers his head over a grave, -1 lifts
// it. low is where the hat comes to rest.
Man hatsOff(float t,float bowed,vec2 low){
    float up=glide(.75,1.50,t),lift=glide(1.45,1.95,t),dn=glide(1.80,3.05,t),bow=bowed*glide(2.35,3.45,t),b=.18*sin(T*1.75);
    Man m;
    m.f0=vec2(-3.6,0);m.f1=vec2(3.2,0);m.hip=vec2(.1,14.);
    m.chest=vec2(-.2-1.1*bow,21.3+b*.6-.6*max(bow,0.));m.head=m.chest+mix(vec2(-.5,5.3),bow>0.?vec2(-3.5,4.5):vec2(.6,5.3),abs(bow));m.nod=bow>0.?.60*bow:.38*bow;
    vec2 on=m.head+vec2(.1,1.75);
    vec2 brim=on+vec2(-6.2,-.3),high=brim+vec2(-2.6,3.);
    m.h0=mix(vec2(-5.2,9.6),brim,up)+vec2(-3.2,0)*sin(PI*up);
    m.h0=mix(m.h0,high,lift);m.h0=mix(m.h0,low+vec2(0,b),dn)+vec2(-3.,0)*sin(PI*dn);
    m.tip=-.30*lift*(1.-dn)+1.50*dn;
    m.hat=lift>0.?m.h0+vec2(6.2,.3)*rot(m.tip):on;
    m.e0=1.;m.h1=vec2(4.9,9.2);m.e1=1.;
    return m;
}
// Ada, 29 tall in the same units. The bonnet, the shawl, the long skirt. hand is where hers goes.
float pAda(vec2 p,float nod,vec2 hand,float swing){
    float d=pBell(p,vec2(0,16.),vec2(.7+swing,-.5),2.3,6.6+.25*sin(T*1.1),.80);
    d=smin(d,pBell(p,vec2(-.2,22.6),vec2(.5,13.2),1.5,4.5,.55),.6);          // the shawl
    vec2 e=pElbow(vec2(-1.8,20.4),hand,6.4,5.8,1.);
    d=min(d,min(pLimb(p,vec2(-1.8,20.4),e,1.7,1.3),pLimb(p,e,hand,1.3,1.1)));
    vec2 q=rot(nod)*(p-vec2(-.5,22.6));
    float h=pLimb(q,vec2(.2,3.6),vec2(-3.4,3.9),3.,2.9);                    // the scoop of the bonnet
    h=max(h,-(q.x+5.6-.55*(q.y-3.4)));
    h=smin(h,pLimb(q,vec2(2.,2.6),vec2(3.1,-.6),1.2,1.0),.8);
    d=min(d,min(h,pLimb(p,vec2(-.2,20.5),vec2(-.4,24.),1.5,1.5)));
    return d;
}
// Nell, 27 tall. No bonnet: it hangs at her back. A knot of hair, a narrow waist.
float pNell(vec2 p,float nod,vec2 hand,vec2 other){
    float d=pBell(p,vec2(0,14.4),vec2(.5,-.5),1.7,5.7+.2*sin(T*1.2+2.),.72);
    d=smin(d,pLimb(p,vec2(0,14.),vec2(-.1,18.8),1.8,2.5),.8);
    d=min(d,pLimb(p,vec2(-.2,19.),vec2(-.3,22.),1.2,1.1));
    vec2 q=rot(nod)*(p-vec2(-.3,21.5));
    d=min(d,length((q-vec2(-.5,2.7))*vec2(1.06,.94))-2.55);
    d=min(d,length(q-vec2(2.5,3.6))-1.45);                                   // the knot
    d=min(d,pLimb(q,vec2(-2.7,2.5),vec2(-3.3,2.1),.5,.4));
    vec2 e=pElbow(vec2(-1.6,18.7),hand,5.6,5.2,1.);
    d=min(d,min(pLimb(p,vec2(-1.6,18.7),e,1.25,1.05),pLimb(p,e,hand,1.05,.95)));
    e=pElbow(vec2(1.7,18.5),other,5.6,5.2,1.);
    return min(d,min(pLimb(p,vec2(1.7,18.5),e,1.25,1.05),pLimb(p,e,other,1.05,.95)));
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
// The wildflower against the light: petals, and an eye the light comes through. r in the units of p.
float pBloom(vec2 p,float r,float eye){
    float a=atan(p.y,p.x)+.32,k=TAU/7.,i=floor(a/k+.5),n=hash(mod(i,7.)+3.),l=length(p);a-=i*k;
    vec2 q=l*vec2(cos(a),sin(a));
    return max(min(sdLimb(q,vec2(r*.40,0),vec2(r*(.68+.10*n),0.),r*.16,r*.285),l-r*.52),eye-l);
}
// Ida, 19 tall. Big head, two braids, a short dress, her brother's boots. fly 0..1 is how far the braids stream.
float pIda(vec2 p,vec2 f0,vec2 f1,float lean,float nod,vec2 back,vec2 front,float fly){
    float d=9.;
    for(int i=0;i<2;i++){
        vec2 f=i==0?f0:f1,h=vec2(i==0?-1.2:1.3,6.),k=pElbow(h,f+vec2(.4,1.4),2.9,2.9,-1.);
        d=min(d,min(min(pLimb(p,h,k,1.05,1.),pLimb(p,k,f+vec2(.4,1.4),1.,1.)),pLimb(p,f+vec2(.4,1.),f+vec2(-1.2,.8),1.15,.95)));
    }
    p=rot(lean)*(p-vec2(0,6.))+vec2(0,6.);
    d=min(d,pBell(p,vec2(0,12.4),vec2(.1+1.6*fly,4.8),1.6,4.7,1.));
    d=min(d,min(pLimb(p,vec2(-1.1,11.8),front,1.1,.95),pLimb(p,vec2(1.1,11.8),back,1.1,.95)));
    vec2 q=rot(nod)*(p-vec2(-.1,12.6));
    d=min(d,pLimb(p,vec2(0,12.),vec2(-.1,14.5),1.,1.));
    float h=length((q-vec2(-.2,4.0))*vec2(1.,.94))-2.8;
    h=min(h,pLimb(q,vec2(-2.7,3.6),vec2(-3.3,3.3),.5,.4));
    vec2 k0=vec2(-.1,12.6)+vec2(1.4,5.)*rot(nod);                           // braids hang, whatever the head does
    h=min(h,min(pBez(p,k0,k0+vec2(3.4,.6),k0+vec2(4.2+.8*fly,-2.9+.3*sin(T*1.7)+3.8*fly),.95,.85),
                pBez(p,k0-vec2(0,2.),k0+vec2(1.7+1.2*fly,-2.6+.6*fly),k0+vec2(2.+3.4*fly,-5.4+3.6*fly),.95,.85)));
    return min(d,h);
}
// ---- in the picture plane ------------------------------------------------
// p counts OLED pixels from the middle of the frame, y up.
float cloud1(float x,float s){return noise(x*.13+s)*.65+noise(x*.37+s*3.)*.35-.5;}
float fir(vec2 p,float h,float s){                           // boughs in steps, heavier to one side
    float k=p.y/h;if(k<0.||k>1.)return 9.;
    float f=fract(k*4.3+s),w=(1.-k)*h*.30*(.62+.55*(1.-f));
    return abs(p.x+.25*sin(k*9.+s*7.))-max(w,.6);
}
// Mount Hood with the light on one side of it. q from the summit. 1 lit, 0 shade, -1 sky.
float hood(vec2 q){
    float ax=abs(q.x),dp=-q.y;
    float sk=ax*(q.x<0.?.96:1.04)/(1.+.0105*ax)+2.2*(noise(q.x*.30+4.)-.42)*sat(ax*.16)+.9*(noise(q.x*.9)-.5)*sat(ax*.3);
    if(dp<sk)return -1.;
    float k=1.;
    float spine=.8+.10*dp+3.2*sin(dp*.30+.6)*sat(dp*.10);           // where the light turns
    if(q.x>spine)k=0.;
    float a=.50*dp+1.6*sin(dp*.42)+1.5,w=.13*(dp-6.);               // the shoulder behind takes some of it
    if(dp>6.&&q.x>a&&q.x<a+w)k=1.;
    if(q.x>0.&&dp<sk+1.5)k=1.;                                      // and the far edge burns
    float g=-.34*dp+1.2*sin(dp*.36+2.);if(abs(q.x-g)<.105*(dp-6.)*step(6.,dp))k=0.;       // gullies
    g=-.86*dp+1.3*sin(dp*.31+.4)-1.;if(abs(q.x-g)<.10*(dp-10.)*step(10.,dp))k=0.;
    return k;
}
float pWheel(vec2 p,float r,float a){
    float l=length(p);vec2 q=rot(a)*p;float s=9.;
    return min(min(abs(l-r+.8)-.8,l-1.5),max(min(abs(q.x),abs(q.y))-.62,l-r+.5));
}
// The wagon at rest, faces -x, x 0 between the axles. x: how far outside of it. y: 1 where
// its canvas could take the light, between the bows.
vec2 pWagon(vec2 p){
    float d=min(pWheel(p-vec2(8.2,6.2),6.4,.3),pWheel(p-vec2(-9.4,5.4),5.6,.1));
    d=min(d,max(abs(p.x+.3)-13.6-.25*(p.y-9.),max(p.y-14.2,10.4+.006*p.x*p.x-p.y)));
    d=min(d,min(pLimb(p,vec2(8.2,6.),vec2(8.2,11.),.6,1.2),pLimb(p,vec2(-9.4,5.),vec2(-9.4,11.),.6,1.2)));
    float k=sat((p.y-13.)/13.),x=p.x+.6;
    float w=13.4+(x<0.?4.6:3.2)*pow(k,1.5),top=26.2+.019*x*x+.5*sin(x*.52+.6);     // it sags between the bows
    vec2 c=vec2(max(abs(x)-w+4.5,0.),max(p.y-top+4.5,0.));
    float cl=max(length(c)-4.5,12.6-p.y);
    float in_=max(cl+1.25,14.6+.10*sin(x*.7)-p.y);
    float lit=step(in_,0.);
    for(int i=-1;i<2;i++)if(abs(x-float(i)*(7.6+1.2*k*k))<.62+.30*(1.-k))lit=0.;      // the bows, seen through the cloth
    return vec2(min(d,cl),lit);
}
// a. The last ridge --------------------------------------------------------
void lastRidge(vec2 uv){
    vec2 p=uv/PIX,q;
    // Stars. The day puts them out one by one, the low ones first.
    float hs=hash(floor(p)+3.),k=stars(uv,.013,5.)*step(T,1.20+1.15*sat((p.y+2.)/34.)+.30*hs);
    INK=k;SPECK=k;
    vec2 q0=floor(p-vec2(24.,23.));if(abs(q0.x)+abs(q0.y)<1.5){INK=1.;SPECK=1.;}      // one of them stays: it stood over the grave
    // The mountain. Light comes down it like a tide.
    q=p-vec2(-33.5+.5*U,28.);
    float m=hood(q),down=mix(-1.,34.,ease(.15,2.7,T));
    if(m>-.5){SPECK=0.;INK=m*step(-q.y,down+2.4*(noise(q.x*.35+2.)-.5)-.10*q.x);}
    // Timber round the foot of it.
    float x=p.x+.8*U,tim=5.6+2.4*cloud1(x+20.,2.)-.035*abs(x+30.);
    float teeth=1.8*abs(fract(x*.31+.3*sin(x*.4))-.5)*2.;
    if(p.y<tim+teeth){INK=0.;SPECK=0.;}
    // Mist in the valley. The sun gets there last, and it goes up like a lake.
    float front=mix(-150.,118.,ease(1.7,3.5,T));
    float lamp=step(p.x+.9*p.y+16.*(noise(p.y*.13+5.)-.5),front);
    float top=1.0+1.5*sin(x*.050+1.9-T*.10)+.8*sin(x*.13+T*.16);
    if(p.y<top){INK=lamp;SPECK=0.;}
    // A wooded shoulder behind the wagon, for the canvas to burn against.
    x=p.x+2.4*U;
    float sh=-9.+19.*smoothstep(27.,35.,x)+1.6*cloud1(x*1.5,8.);
    float under=-13.2-1.6*smoothstep(26.,34.,x)+.6*sin(x*.45);
    bool wood=p.y<sh&&p.y>under&&x>25.;
    if(fir(vec2(x-29.4,p.y+10.),11.,.41)<0.||fir(vec2(x-24.6,p.y+12.),7.5,.7)<0.)wood=true;
    if(wood)INK=0.;
    // The ridge they have come to.
    x=p.x+3.6*U;
    float yr=mix(-31.,-26.8,smoothstep(-60.,-16.,x))+.7*sin(x*.085+.4)+.35*sin(x*.31);
    if(p.y<yr||grass(vec2(-x,p.y-yr)*PIX,8.,x>27.?.02:.055,.75,1.)>.5)INK=0.;
    // Five of them.
    const float K=.78;THIN=.62/K;
    #define ON(X) (vec2(x-(X),p.y-(mix(-31.,-26.8,smoothstep(-60.,-16.,(X)))+.7*sin((X)*.085+.4)-.4))/K)
    vec2 grip=vec2(4.4,8.4);
    float up=glide(3.05,3.65,T),d;
    d=pMan(ON(-22.5),hatsOff(T-1.25,-1.,vec2(-10.6,9.4)));
    q=ON(-7.);vec2 fl=mix(vec2(-4.8,8.),vec2(-6.4,14.6),up);
    d=min(d,pIda(q,vec2(-2.2,0),vec2(1.6,0),0.,-.18-.22*up,grip,fl,0.));
    d=min(d,min(pBloom(q-fl-vec2(-.9,2.9),3.3,1.),pLimb(q,fl,fl+vec2(-.9,2.9),.5,.5)));
    q=ON(2.2);d=min(d,pAda(q,-.12,vec2(-6.6,8.2),0.));
    q=ON(16.);float brow=glide(2.75,3.4,T);
    d=min(d,pNell(q,-.10,mix(vec2(-3.6,10.2),vec2(-4.2,22.6),brow),vec2(2.8,8.8)));
    q=ON(-41.);float wave=glide(3.25,3.6,T),w=.32*sin((T-3.3)*9.)*wave;
    vec2 hc=mix(vec2(-3.4,9.6),vec2(-3.6+4.*w,25.2),wave);
    d=min(d,pEmmet(q,vec2(-2.6,0),vec2(2.4,0),0.,-.12,hc,vec2(2.7,7.4),wave>.35?hc+vec2(-.6,1.6):vec2(99),-.5+w));
    if(d<0.)INK=0.;
    q=vec2(x-47.5,p.y+26.6)/.90;THIN=.70;
    vec2 g=pWagon(q);if(g.x<0.)INK=g.y*lamp;
}
// b. The town --------------------------------------------------------------
// The mill wheel: one rim, six spokes, twelve square paddles. q from its axle, R to the
// outside of the rim, a its turn. Below 0 is wood.
float bigWheel(vec2 q,float R,float a){
    float l=length(q),g=atan(q.y,q.x)-a,k=TAU/6.,d=abs(l-R+1.8)-1.8;
    float s=mod(g,k)-k*.5;vec2 e=l*vec2(cos(s),sin(s));
    d=min(d,max(abs(e.y)-1.5,e.x-R+1.));
    k=TAU/12.;s=mod(g+k*.5,k)-k*.5;e=l*vec2(cos(s),sin(s));
    d=min(d,max(abs(e.y)-2.1,abs(e.x-R-1.8)-3.));
    return min(d,l-4.);
}
float box2(vec2 p,float x0,float x1,float y0,float y1){return max(max(x0-p.x,p.x-x1),max(y0-p.y,p.y-y1));}
float gable(vec2 p,float w,float y0,float eave,float top){return max(max(abs(p.x)-w,y0-p.y),p.y-mix(top,eave,abs(p.x)/w));}
void theTown(vec2 uv){
    float m=ease(-.15,1.15,U);
    vec2 p=uv/PIX,W=vec2(mix(27.,35.,m),-3.),q=p-W;const float R=22.;
    float x=p.x+5.*m-1.;                                          // the far bank slides slower than the wheel
    // The wooded hill behind the town, and a bluff where the mill stands.
    float hill=6.4+1.6*sin(x*.06+.6)+1.2*cloud1(x+3.,4.)+4.*exp(-pow((x+58.)/9.,2.)),bl=q.x+R+13.;
    hill+=9.*smoothstep(-9.,2.,bl)+1.2*(noise(q.x*.35)-.5);
    bool dark=p.y<hill;
    for(int i=0;i<13;i++){float f=float(i),r=hash(f+3.),fx=-61.+5.2*f+2.6*r;if(abs(fx+24.)<7.5)continue;if(fir(vec2(x-fx,p.y-4.5-1.4*r),6.+7.*hash(f+9.),r)<0.)dark=true;}
    if(q.x>-R+4.)dark=false;                                      // nothing behind the wheel but morning
    INK=dark?0.:1.;
    // The church. Its spire goes black where it leaves the hill.
    vec2 c=vec2(x+24.,p.y);
    float w=min(gable(c-vec2(4.2,0),7.4,-15.,-6.2,.4),box2(c,-3.6,3.2,-15.,9.));
    if(w<0.&&dark)INK=1.;
    if(abs(c.x-3.5)<.55&&c.y>-15.&&c.y<0.)INK=0.;                  // the corner of the tower
    if(box2(c,-1.7,1.3,-15.,-10.)<0.||length((c-vec2(-.2,-10.))*vec2(1.,.8))<1.5)INK=0.;
    if(box2(c,-1.2,.8,-2.,2.6)<0.)INK=0.;                         // the bell
    if(box2(c,6.2,8.2,-10.6,-6.8)<0.)INK=0.;
    if(c.y>7.&&abs(c.x+.2)<4.3*(1.-(c.y-7.)/14.5))INK=0.;
    if(box2(c,-.75,.35,19.,26.)<0.||box2(c,-2.4,2.,22.3,23.5)<0.)INK=0.;
    // A house, and what goes up from it. No wind at all this morning.
    vec2 h=vec2(x+49.5,p.y+15.5)/1.12;
    float sy=h.y-13.5,smx=h.x-6.2-1.1*sin(sy*.20-T*1.2)*sat(sy*.08);
    if(sy>0.&&abs(smx)<1.2+.060*sy+.7*sin(sy*.50-T*2.7)*sat(sy*.12))INK=dark?1.:0.;
    float gb=gable(h-vec2(-4.4,0),5.2,0.,5.4,10.8),roof=max(max(5.4-h.y,h.y-10.8+.05*h.x),h.x-10.8+(h.y-5.4)*.30);
    if(h.x>-4.4&&roof<0.&&dark)INK=h.y<10.8-(h.x+4.4)*1.04+1.5&&h.y>10.8-(h.x+4.4)*1.04?0.:1.;      // its roof, a dark edge between it and the gable
    if(box2(h,1.6,10.,0.,4.3)<0.||box2(h,4.8,7.4,9.,13.5)<0.)INK=1.;
    if(gb<0.)INK=1.;
    if(box2(h,-5.6,-3.,0.,4.6)<0.||box2(h,4.2,6.4,1.3,3.4)<0.)INK=0.;
    // The river comes past them all.
    float shore=-17.4+.7*sin(x*.11+1.)+.4*sin(x*.31-T*.5);
    if(p.y<shore&&q.x<-R+4.){
        INK=1.;
        for(int i=0;i<5;i++){float f=float(i),y=-19.6-2.6*f+.4*sin(f*3.),cx=mod(f*41.+7.-T*(2.+.6*f),96.)-78.,L=7.+3.*sin(f*2.)+f;if(abs(p.y-y)<.95*(1.-pow(abs(x-cx)/L,2.)))INK=0.;}
    }
    // The pool the wheel stands in, and the light broken up on it.
    float pool=-23.+.6*sin(p.x*.25-T*2.)+.5*sin(p.x*.6+T*3.);
    float bank_=q.x+R+10.+1.4*sin(p.y*.4);
    if(bank_>0.&&p.y<pool){
        INK=0.;
        for(int i=0;i<5;i++){float f=float(i),y=-25.6-1.9*f,cx=mod(f*37.+T*(5.+f),74.)-R-6.,L=6.+4.*sin(f*2.+1.);if(abs(p.y-y)<.9*(1.-pow(abs(q.x-cx)/L,2.)))INK=1.;}
    }
    // Water: along the flume, over the top of the wheel and down the far side with it.
    float l=length(q),g=atan(q.y,-q.x),s,o;                        // g: 0 is the left of the wheel, PI/2 the top
    if(q.y>0.){s=(1.62-g)*(R+5.);o=l-R-2.4;}else{s=1.62*(R+5.)-q.y;o=-q.x-R-2.4;}
    float wide=5.4+.030*s+.5*sin(s*.33-T*9.);
    bool wet=s>0.&&o<wide&&o>-1.&&p.y>pool-1.&&q.x<3.;
    float d=bigWheel(q,R,T*.62);
    if(d<0.&&p.y>pool-1.5&&!(wet&&o>.4))INK=0.;
    if(wet&&o>.4){
        INK=1.;
        if(!dark&&o>wide-1.15)INK=0.;                             // on the sky it needs an edge
        for(int i=0;i<2;i++){float f=float(i),a=noise(vec2(s*.085-T*2.1+f*7.,f*3.));if(abs(o-1.9-2.1*f-.012*s*f)<1.15*sat((a-.42)*5.)*sat((s-22.)*.15))INK=0.;}
    }
    float fl=R+7.4+.02*q.x;                                       // the flume
    if(q.x>-1.5&&abs(p.y-W.y-fl)<2.6)INK=abs(p.y-W.y-fl-.6)<.75?1.:0.;
    // Where it lands.
    vec2 e=q-vec2(-R-5.,pool-W.y);float foam=9.;
    for(int i=0;i<6;i++){float f=float(i),a=f-2.5;foam=min(foam,length((e-vec2(a*2.9,.2+1.2*sin(T*7.+f*2.3)))*vec2(.9,1.))-2.7+.28*abs(a)-.5*sin(T*9.+f*4.));}
    if(foam<0.&&e.y>-2.6+.5*sin(e.x*.7+T*4.))INK=1.;
}
// c. The door --------------------------------------------------------------
// Black house, one lamp. They cross the light one at a time and are home. q counts pixels
// from the foot of the left door post, y up from the threshold.
const float DOORW=30.,DOORH=49.,KD=1.24;                      // KD: pixels to one of their units
float folk(vec2 q){
    float d=9.,x,g;
    THIN=.7/KD;
    // Emmet cannot wait.
    x=mix(39.,-14.,remap(.42,1.28,T));
    if(T<1.3&&abs(q.x-x)<14.){
        vec2 u=(q-vec2(x,0))/KD;g=(39.-x)/KD;float b=.7*abs(sin(g/11.6*TAU));
        vec2 f0=pStep(g,5.8,3.2),f1=pStep(g+11.6,5.8,3.2);
        d=min(d,pEmmet(u-vec2(0,b),f0-vec2(0,b),f1-vec2(0,b),.16,-.10,vec2(-4.6+f1.x*.5,11.),vec2(3.8-f1.x*.5,10.4),vec2(99),0.)*KD);
    }
    // Ada, who has carried them all.
    x=46.-28.*max(T-.90,0.);
    if(T<3.0&&abs(q.x-x)<14.){
        vec2 u=(q-vec2(x,0))/KD;g=(39.-x)/KD;
        vec2 f0=pStep(g,3.4,1.),f1=pStep(g+6.8,3.4,1.);float b=.35*sin(g/6.8*TAU);
        d=min(d,pAda(u-vec2(0,b),.05+.05*sin(g/6.8*TAU),vec2(-7.4,13.2),.9+.6*sin(g/13.6*TAU))*KD);
        vec2 bag=u-vec2(-7.7+.3*sin(g/6.8*TAU),8.6);                // all she would not leave behind
        d=min(d,min(max(max(abs(bag.x)-3.1-.12*bag.y,abs(bag.y)-2.3),-9.),abs(length((bag-vec2(0,2.6))*vec2(1.,.8))-1.7)-.45)*KD);
        d=min(d,min(pLimb(u,f0+vec2(1.,1.),f0+vec2(-1.4,.8),1.1,.8),pLimb(u,f1+vec2(1.,1.),f1+vec2(-1.4,.8),1.1,.8))*KD);
    }
    // Jonah. He takes off his hat, because it is a house.
    x=39.-27.*max(T-2.22,0.);
    if(T>2.2&&T<4.2&&abs(q.x-x)<19.){
        vec2 u=(q-vec2(x,0))/KD;g=(39.-x)/KD;float b=.45*cos(g/9.2*TAU);
        Man j=hatsOff((T-1.92)*1.55,0.,vec2(-8.6,12.5));
        j.f0=pStep(g,4.6,1.6)+vec2(-.4,0);j.f1=pStep(g+9.2,4.6,1.6)+vec2(-.4,0);j.h1+=vec2(-.35*j.f1.x,.4);
        j.f0.y-=b;j.f1.y-=b;
        d=min(d,pMan(u-vec2(0,b),j)*KD);
    }
    // Ida comes last. She stops in the light and looks back down the road.
    if(T>3.1){
        float go=max(T-3.26,0.),still=5.62;
        x=44.-24.*min(go,1.02);x-=3.2*(1.-exp(-max(go-1.02,0.)*7.));
        x-=26.*max(T-still-.10,0.)*sat((T-still)*4.);
        g=(39.-x)/KD;
        float back=glide(4.52,4.74,T)-glide(5.42,5.62,T);bool turned=back>.5;
        vec2 u=(q-vec2(x,0))/KD;if(turned)u.x=-u.x;
        float th=1.-.40*sin(PI*back);u.x/=th;
        float walk=mix(1.,0.,ease(4.18,4.43,T))+ease(still,still+.2,T);
        vec2 f0=mix(vec2(-2.,0),pStep(g,3.1,1.3),walk),f1=mix(vec2(1.7,0),pStep(g+6.2,3.1,1.3),walk);
        float lift=turned?glide(4.70,5.10,T):0.;
        vec2 h=mix(vec2(-5.2,8.6+.4*sin(g/6.2*TAU)*walk),vec2(-5.8,11.),lift),b=h+vec2(-1.3,3.4);
        d=min(d,pIda(u,f0,f1,.03*walk,turned?.10:.02,vec2(3.,6.8),h,0.)*KD*th);
        d=min(d,min(pBloom(u-b,3.4,1.0),pLimb(u,h,b,.5,.5))*KD*th);
    }
    return d;
}
void theDoor(vec2 uv){
    float in_=ease(-.1,1.1,U),z=mix(.97,1.05,in_);
    vec2 p=uv/PIX/z,q=p-vec2(-1.,-19.5);                          // the door stands a little right of the middle
    float open=ease(.10,.85,T)*(1.-ease(6.02,6.72,T));
    INK=0.;
    // The window, lit already. Somebody has been waiting for them.
    vec2 w=p-vec2(-33.,12.5);w.x+=.03*w.y;
    if(abs(w.x)<10.6&&abs(w.y)<12.2&&abs(w.x-.3)>.95&&abs(w.y-3.6-.03*w.x)>.95)INK=1.;
    // Light through the crack all round it, while it is shut.
    vec2 e=q-vec2(DOORW,DOORH)*.5;float rim=max(abs(e.x)-DOORW*.5,abs(e.y)-DOORH*.5);
    if(abs(rim)<.62&&q.y>1.)INK=1.;
    // The leaf swings in on its left side. Straight boards, narrower as it goes.
    float edge=DOORW*cos(open*1.62),deep=5.*sin(open*1.62);        // its free edge, and how much smaller that is
    edge=max(edge,0.);
    if(rim<0.&&open>0.){
        INK=1.;
        float k=edge>.5?q.x/edge:9.;
        if(k<1.&&q.y<DOORH-deep*k&&q.y>deep*k*.55)INK=0.;
        if(folk(q)<0.)INK=0.;
    }
    // The light it lets out on the ground, with their shadows in it.
    if(q.y<0.&&open>0.){
        float y=-q.y,l=edge*.98-.55*y*(1.-edge/DOORW),r=DOORW+1.05*y;
        if(q.x>l&&q.x<r){
            INK=1.;
            vec2 s=vec2((q.x-DOORW*.5)/(1.+.050*y)+DOORW*.5,y*.8);
            if(y<1.3||folk(s)<.35*y/8.)INK=0.;                   // the sill, and long shadows down the yard
        }
    }
}
// d. The window ----------------------------------------------------------
// The house, cut out by hand round its window. u is pixels of the front wall from
// the middle of the glass, as they fall when the camera stops.
const float HOUSE=25.;
void homestead(vec2 u,vec2 uv){
    vec2 px=uv/PIX,q;                                        // pixels from the middle of the frame
    // Stars, and one of them bright: the one that stood over the grave.
    INK=stars(uv,.013,7.);SPECK=INK;
    q=floor(px-vec2(24.,23.));
    if(abs(q.x)+abs(q.y)<1.5){INK=1.;SPECK=1.;}
    // Mount Hood. The moon has the near side of it, the far side is only an edge.
    q=px-vec2(50.,20.);
    float sk=-.95*pow(abs(q.x),.93)-.8*cloud1(q.x*1.6+30.,1.)*sat(abs(q.x)*.3)*3.;
    if(q.y<sk){
        float rib=1.+.16*q.y+2.6*sin(q.y*.36+.7)*sat(-q.y*.18);  // the spine between light and dark
        INK=q.x<-rib||q.y>sk-1.5?1.:0.;
        SPECK=0.;
    }
    // Firs along the foot of it, and the open snow.
    float far=-10.+2.4*cloud1(px.x+9.,2.)-.03*(px.x-20.);
    for(int i=0;i<9;i++){float f=float(i),r=hash(f+3.);if(fir(px-vec2(15.+6.6*f+3.*r,far-1.),9.+6.*r+3.*sin(f*1.9),r)<0.){INK=0.;SPECK=0.;}}
    if(px.y<far+2.&&px.x>4.){INK=0.;SPECK=0.;}
    if(px.y<far){INK=1.;SPECK=0.;}
    // Snow on the roof, heavy, sagging in the middle and hanging over the eaves.
    float e=sat((u.y-15.4)/11.),sag=1.6*(1.-pow((u.x-9.)/38.,2.));
    float top=27.-sag+.5*sin(u.x*.33),eave=15.6+.7*sin(u.x*.17+1.)+.6*sin(u.x*.47);
    float l=mix(-35.,-26.,e)+.6*sin(u.y*.6),r=mix(52.,43.5,e)+.6*sin(u.y*.5+2.);
    vec2 c=vec2(max(max(l+2.-u.x,u.x-r+2.),0.),max(max(eave+2.-u.y,u.y-top+2.),0.));
    if(length(c)<4.){INK=0.;SPECK=0.;}
    // Smoke, going straight up. No wind tonight either.
    q=u-vec2(35.,31.2);q.x-=2.2*sin(q.y*.30-T*.9+1.)*sat(q.y*.14)+.05*q.y;
    if(q.y>0.&&abs(q.x)<1.3+.20*q.y+.9*sin(q.y*.62-T*2.2)*sat(q.y*.15)){INK=1.;SPECK=0.;}
    // Chimney: the moon has one side of it.
    q=u-vec2(35.,0.);
    if(u.y>18.&&u.y<31.2&&abs(q.x)<5.){INK=q.x<1.&&u.y<29.+.1*q.x||u.y>29.9+.1*q.x?1.:0.;SPECK=0.;}
    // The wall. Black, all of it, except where somebody lives.
    float lean=.35*sin(u.y*.2);
    if(u.x>-30.8+lean&&u.x<47.+lean&&u.y>-30.&&u.y<18.){INK=0.;SPECK=0.;}
    // Snow on the roof, with a line of night round it.
    if(length(c)<2.){INK=1.;
        float y=25.5-u.y;if(y>-2.&&y<6.5&&abs(u.x-37.5-.62*y)<3.-.22*max(y,0.))INK=0.;}         // the chimney's shadow lies on it
    // The door, shut. Lamplight all round it.
    vec2 d=u-vec2(36.9,-3.6);float w=max(abs(d.x)-5.5,abs(d.y)-13.);
    if(abs(w)<.62&&u.y>-16.5){INK=1.;}
    // Snow in the yard, drifted up against the logs, and the ruts that end here.
    float g=-17.2+.9*sin(u.x*.13+.8)+2.0*exp(-pow((u.x+30.)/5.,2.))+2.4*exp(-pow((u.x-48.)/5.,2.))-.10*max(abs(u.x-9.)-36.,0.);
    if(u.y<g){
        INK=1.;SPECK=0.;
        float z=(g-u.y)/9.,mid=36.9+5.*z+15.*z*z;
        for(int i=-1;i<=1;i+=2){float x=mid+float(i)*(3.4+4.6*z)-u.x;if(abs(x)<(.9+1.6*z)*(1.+z)&&z>.12)INK=0.;}
    }
}
// The flower and its jar on the front of the sill, metres from the foot of the jar.
// k 0 is Ida's, as it was modelled. k 1 is the same one drawn for ten pixels.
float posy(vec2 p,float k){
    float h=.27,r=mix(.125,.212,k),w=mix(.066,.110,k)-.018*smoothstep(.125,.155,p.y);
    float d=max(abs(p.x)-w,abs(p.y-.085)-.09);
    p.y-=.16;float sway=.012*sin(T*1.3),th=mix(.0085,.030,k);
    vec2 t=vec2(.035-.032*k+sway*(1.-k),h-.01*k);
    d=min(d,sdBez(vec3(p,0),vec3(0,-.1,0),vec3(-.045,h*.55,0),vec3(t,0),th,th));
    d=min(d,sdLimb(p,vec2(-.018,h*.36),vec2(-.085,h*.58),mix(.017,.030,k),mix(.004,.012,k)));
    d=min(d,sdLimb(p,vec2(-.016,h*.22),vec2(.062,h*.42),.016,.004)+.03*k);
    vec2 q=rot(.25+sway*mix(3.,6.,k))*(p-t);q.y/=mix(.90,1.,k);
    float a=atan(q.y,q.x),i=floor(a/(TAU/7.)+.5),n=hash(i+4.);a+=-i*TAU/7.+.10*(n-.5);
    float l=length(q);vec2 e=l*vec2(cos(a),sin(a));
    d=min(d,sdLimb(e,vec2(r*.42,0),vec2(r*mix(.74+.12*n,.70,k),0),r*mix(.10,.24,k),r*mix(.215,.27,k)));
    if(k<.35)d=min(d,l-r*.20);
    return max(d,k>.35?r*.36*sat((k-.35)*3.)-l:-9.);
}
// Ten pixels of glass are too few for a lens, so from where we stop it is cut by hand: eight
// petals round an open eye, a leaf, the jar. A number to a row, feet first, bit 0 on the
// left, once for each width the pane has left. It is the last picture of the film.
const int POSY10[18]=int[18](252,252,252,252,252,48,496,816,102,510,1023,974,902,391,463,1023,510,204);
const int POSY9[16]=int[16](124,124,124,124,16,112,208,54,254,511,454,455,199,511,254,108);
const int POSY8[16]=int[16](124,124,124,124,16,112,208,16,54,126,255,230,103,255,126,108);
// q in pixels from its lower left corner, per pixels to a metre.
bool keepsake(ivec2 q,float per){
    if(q.x<0||q.x>9||q.y<-1)return false;q.y=max(q.y,0);     // it stands on the sill, whatever the sill does
    int row=per>27.3?(q.y<18?POSY10[q.y]:0):q.y>15?0:per>25.64?POSY9[q.y]:POSY8[q.y];
    return(row>>q.x&1)==1;
}
void theWindow(vec2 uv){
    float back=glide(2.0,6.3,T);
    float foc=mix(2.3,1.75,back),D3=2.75*exp(log(foc*64./HOUSE/2.75)*back);
    vec3 W=vec3(-1.15,1.40,-2.1);
    vec2 S=mix(vec2(.02,.0),vec2(-.4375,-.140625),ease(0.,.95,back));  // where the window sits in the frame
    Cam c=lens(vec3(mix(vec2(-1.30,1.42),W.xy-S*D3/foc,back),-2.1-D3),W-vec3(S,0)*D3/foc,foc);
    vec3 rd=ray(c,uv);bPx=.07;PEOPLE_PX=footprint(D3);wgPx=footprint(D3+3.);
    float down=glide(.2,1.2,T),off=glide(1.6,2.3,T);
    BLOOM=ease(0.,.9,back);
    JAR=SILL+vec3(.21,.15*(1.-down),.08+.10*(1.-down));
    Pose a=poseStand(T);a.hat=1.;a.look=vec3(.35-.15*off,-.15+.10*off,.12*off);
    CASTN=T<4.4?1:0;float gone=glide(3.1,4.3,T);vec3 at=vec3(-1.40-.75*gone,.12-.10*gone,-1.50+.5*gone);CAST[0]=stage(WHO_IDA,a,at,-PI*.5+.05);
    vec3 grip=into(CAST[0],JAR+vec3(-.05,.10,.10));
    a.hl=vec4(mix(grip,vec3(.18,.62,.12),off),1);
    a.hr=vec4(mix(grip-vec3(0,.02,.06),vec3(.16,.62,-.12),off),1);
    CAST[0]=stage(WHO_IDA,a,at,-PI*.5+.05);
    vec2 u=((c.ro+rd*((-2.1-c.ro.z)/rd.z)).xy-W.xy)*HOUSE;
    INK=0.;
    if(abs(u.x)<12.2&&abs(u.y)<13.9||back<=0.){              // the room, for as long as we can see into it
        castFor(c.ro,rd);Take h=take(c.ro,rd,.6,60.,.003);
        if(h.t>0.){
            if(M<20){INK=0.;ID=3.;}
            else{INK=M==B_GLOW&&Q.z>.5?1.:0.;ID=2.;RIM=M==B_SHAKE?1.:0.;}
        }
        float per=foc/(D3*PIX);
        if(per<28.4){                                        // always one white column off the glazing bar
            vec2 at=toScreen(c,vec3(-1.157,.923,-2.1)).xy/PIX;
            ivec2 q=ivec2(floor(uv/PIX))-ivec2(floor(at+.5))-ivec2(1,0);
            if(keepsake(q,per))INK=0.;
            if(q.x>=0&&q.x<10&&q.y>=0&&q.y<18)SPECK=1.;      // or the lab would close the eye
        }else if(back>0.&&posy((c.ro+rd*((JAR.z-c.ro.z)/rd.z)-JAR).xy,BLOOM)<0.)INK=0.;
    }else homestead(u,uv);
}
void shoot(vec2 uv){
    if(SHOT==0)lastRidge(uv);
    else if(SHOT==1)theTown(uv);
    else if(SHOT==2)theDoor(uv);
    else theWindow(uv);
}
#include "head.glsl"
