// A MILE OF SILENCE. It plays when a traveler dies.
//@ shot 4.2 sharp=.9 hold=.06 key=-.8,.5
//@ shot 4.2 sharp=.9 hold=.06 key=-.8,.5
//@ shot 6.8 sharp=.9 hold=.06 key=-.8,.5
#include "core.glsl"
#include "march.glsl"
#include "land.glsl"
#include "people.glsl"
#include "wagon.glsl"
const int HILL=90,CROSS=91;
// ---- a hand -------------------------------------------------------------
// Fingers run along +x, the back of the hand is +y, the thumb is on +z. One unit
// is wrist to fingertip. Finger 0 is the thumb. Every finger has its own
// material so the lab can ink the lines between them.
float LONG1=1.;             // stretches a pointing finger
const int HPALM=100,HCUFF=106,HNAIL=107;
struct Hand{
    vec3 o;mat3 B;float s;     // wrist, axes, length in metres
    float kid;                 // 1 short and round, 0 long and worked
    vec4 a,b;                  // knuckle and middle joint of index..little, radians
    vec3 th;                   // thumb: out from the palm, down, bend
    float fan;                 // fingers spread
    vec4 cuff;                 // where the sleeve starts, its radius, its flare. w 1 for the other hand
};
mat3 handAxes(vec3 fwd,vec3 back){fwd=normalize(fwd);back=normalize(back-fwd*dot(fwd,back));return mat3(fwd,back,cross(fwd,back));}
vec3 hdDir(float a,float w){return vec3(cos(a)*cos(w),-sin(a),cos(a)*sin(w));}
void hdChain(Hand h,int i,out vec3 p0,out vec3 p1,out vec3 p2,out vec3 p3){
    if(i==0){
        float k=mix(1.,.86,h.kid);
        p0=vec3(.10,-.03,.10);float w=h.th.x,d=h.th.y;
        p1=p0+.24*k*hdDir(d,w);p2=p1+.17*k*hdDir(d+h.th.z*.35,w-h.th.z*.55);p3=p2+.13*k*hdDir(d+h.th.z*.6,w-h.th.z*1.15);return;
    }
    float f=float(i-1),z=.155-.103*f,L=(i==1?.41*LONG1:i==2?.46:i==3?.42:.33)*mix(1.,.86,h.kid);
    float w=h.fan*(.16-.11*f),a=h.a[i-1],b=h.b[i-1];
    p0=vec3((i==1?.50:i==2?.52:i==3?.49:.44)-.07*h.kid,.015-.02*abs(f-1.2),z);
    p1=p0+L*.46*hdDir(a,w);p2=p1+L*.30*hdDir(a+b,w);p3=p2+L*.24*hdDir(a+b*1.6,w);
}
vec3 handTip(Hand h,int i){vec3 a,b,c,d;hdChain(h,i,a,b,c,d);if(h.cuff.w>.5)d.z=-d.z;return h.o+h.B*d*h.s;}
void hand(vec3 p,Hand h){
    vec3 q=(p-h.o)*h.B/h.s;if(h.cuff.w>.5)q.z=-q.z;
    float bb=length(q-vec3(.25,-.1,0))-1.05;
    if(bb>.25){put(bb*h.s,HPALM,q);return;}
    float fat=mix(1.,1.36,h.kid),d=9.;
    for(int i=0;i<4;i++){float z=.155-.103*float(i);
        d=smin(d,sdLimb(q,vec3(.06,.0,z*.55),vec3((i==3?.42:.48)-.07*h.kid,.01-.02*abs(float(i)-1.2),z),.078*fat,.062*fat),.07);}
    d=smin(d,sdLimb(q,vec3(.07,-.03,.07),vec3(.30,-.055,.185),.085*fat,.066*fat),.08);
    d=smin(d,sdLimb(q*vec3(1,1.15,1),vec3(-.55,.0,.0),vec3(.05,.0,.0),.115*fat,.095*fat),.08);
    put(d*h.s*.9,HPALM,q);
    for(int i=0;i<5;i++){
        vec3 a,b,c,e;hdChain(h,i,a,b,c,e);
        float r=(i==0?.066:i==4?.050:.058)*fat*mix(1.,1.10,h.kid);
        float f=smin(sdLimb(q,a,b,r*1.06,r*1.0),sdLimb(q,b,c,r*1.03,r*.95),.02);
        f=smin(f,sdLimb(q,c,e,r*.95,r*.82),.02);
        if(i>0)f=smin(f,length(q-a-vec3(-.005,.012,0))-r*1.08,.03);
        put(f*h.s*.9,HPALM+1+i,q);
    }
    if(h.cuff.x!=0.){
        float x=q.x-h.cuff.x,g=atan(q.z,q.y),R=h.cuff.y+h.cuff.z*sat(-x)+.018*sin(g*5.+1.)+.012*sin(g*9.);
        float s=max(length(q.yz)-R,x-.02*sin(g*3.));
        s=smin(s,length(vec2(length(q.yz)-h.cuff.y*1.02,x+.03))-.035,.02);
        put(s*h.s*.8,HCUFF,q);
    }
}
bool isHand(){return M>=HPALM&&M<=HCUFF;}
// ---- paper people --------------------------------------------------------
// Jonah, cut with scissors on the picture plane. One unit is an OLED pixel when he
// stands 32 tall. y=0 is the ground, he faces -x. THIN is the least a limb may be.
float THIN=.6;
float pLimb(vec2 p,vec2 a,vec2 b,float ra,float rb){return sdLimb(p,a,b,max(ra,THIN),max(rb,THIN));}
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
    float d=sdBez(vec3(q,0),vec3(-6.4,-.5,0),vec3(0,1.1,0),vec3(6.,.1,0),max(.92,THIN),max(.85,THIN));
    float k=sat(q.y/4.6),c=max(abs(q.x+.1)-mix(3.2,2.55,k),max(-q.y,q.y-4.7+.10*q.x));
    c=max(c,1.5-length(q-vec2(-.2,5.7)));
    return min(d,c-.15);
}
struct Man{vec2 hip,chest,head;float nod;vec2 hat;float tip;vec2 f0,f1,h0,h1;float e0,e1;};
float pMan(vec2 p,Man m){
    float d=min(pLimb(p,m.hip+vec2(-1.7,-4.),m.f0+vec2(.7,1.6),1.8,1.25),pLimb(p,m.hip+vec2(1.9,-4.),m.f1+vec2(.7,1.6),1.8,1.25));
    d=min(d,min(pLimb(p,m.f0+vec2(.7,1.1),m.f0+vec2(-1.9,.8),1.25,.9),pLimb(p,m.f1+vec2(.7,1.1),m.f1+vec2(-1.7,.8),1.25,.9)));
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
// He takes off his hat. t runs in seconds.
Man hatsOff(float t){
    float up=glide(.75,1.50,t),lift=glide(1.45,1.95,t),dn=glide(1.80,3.05,t),bow=glide(2.35,3.45,t),b=.18*sin(T*1.75);
    Man m;
    m.f0=vec2(-3.6,0);m.f1=vec2(3.2,0);m.hip=vec2(.1,14.);
    m.chest=vec2(-.2-1.1*bow,21.3+b*.6-.6*bow);m.head=m.chest+mix(vec2(-.5,5.3),vec2(-3.5,4.5),bow);m.nod=.60*bow;
    vec2 on=m.head+vec2(.1,1.75);
    vec2 brim=on+vec2(-6.2,-.3),high=brim+vec2(-2.6,3.),low=vec2(-10.8,11.2+b);
    m.h0=mix(vec2(-5.2,9.6),brim,up)+vec2(-3.2,0)*sin(PI*up);
    m.h0=mix(m.h0,high,lift);m.h0=mix(m.h0,low,dn)+vec2(-3.,0)*sin(PI*dn);
    m.tip=-.30*lift*(1.-dn)+1.50*dn;
    m.hat=lift>0.?m.h0+vec2(6.2,.3)*rot(m.tip):on;
    m.e0=1.;m.h1=vec2(4.9,9.2);m.e1=1.;
    return m;
}
// Ada, 29 tall in the same units. The bonnet, the shawl, the long skirt. hand is where hers goes.
float pAda(vec2 p,float nod,vec2 hand){
    float d=pBell(p,vec2(0,16.),vec2(.7,-.5),2.3,6.6+.25*sin(T*1.1),.80);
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
// Ida, 19 tall. Big head, two braids, a short dress, her brother's boots. fly 0..1 is how far the braids stream.
float pIda(vec2 p,vec2 f0,vec2 f1,float lean,float nod,vec2 back,vec2 front,float fly,bool bloom){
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
    h=min(h,min(sdBez(vec3(p,0),vec3(k0,0),vec3(k0+vec2(3.4,.6),0),vec3(k0+vec2(4.2+.8*fly,-2.9+.3*sin(T*1.7)+3.8*fly),0),max(.95,THIN),max(.85,THIN)),
                sdBez(vec3(p,0),vec3(k0-vec2(0,2.),0),vec3(k0+vec2(1.7+1.2*fly,-2.6+.6*fly),0),vec3(k0+vec2(2.+3.4*fly,-5.4+3.6*fly),0),max(.95,THIN),max(.85,THIN))));
    d=min(d,h);
    if(bloom){
        vec2 c=front+vec2(-1.7,4.2);
        d=min(d,pLimb(p,front-vec2(-.4,1.8),c,.5,.5));
        vec2 r=p-c;float a=atan(r.y,r.x)+.3,k=TAU/5.,f=(fract(a/k)-.5)*k,l=length(r);
        d=min(d,min(sdLimb(l*vec2(cos(f),sin(f)),vec2(1.,0),vec2(1.9,0),.7,.95),l-1.2));
    }
    return d;
}
// The wagon going away, 53 long in the same units, x 0 between the axles, faces -x. Every
// wheel and hoof is given the ground under it. turn rolls the wheels, ph the oxen.
float pWheel(vec2 p,float r,float a){
    float l=length(p);vec2 q=rot(a)*p;
    return min(min(abs(l-r+.7)-.7,l-1.1),max(min(abs(q.x),abs(q.y))-.5,l-r+.5));
}
float pOx(vec2 p,float ph){
    float d=pLimb(p,vec2(5.2,8.6),vec2(-3.6,9.),3.1,3.4);
    d=smin(d,pLimb(p,vec2(-4.6,9.8),vec2(-8.2,8.2),2.1,1.5),1.2);
    d=min(d,pLimb(p,vec2(-8.2,8.4),vec2(-9.9,6.6),1.5,1.0));                 // head, carried low
    d=min(d,sdBez(vec3(p,0),vec3(-8.,9.6,0),vec3(-10.2,10.2,0),vec3(-10.,12.4,0),max(.6,THIN),max(.5,THIN)));
    d=min(d,sdBez(vec3(p,0),vec3(8.,10.2,0),vec3(9.6,8.8,0),vec3(9.,5.,0),max(.5,THIN),max(.6,THIN)));
    for(int i=0;i<4;i++){
        float w=TAU*(ph+float(i)*.25+(i>1?.12:0.)),x=i<2?-3.4:5.2;
        vec2 f=vec2(x-1.9*cos(w),.9+1.2*max(sin(w),0.)),h=vec2(x,7.);
        d=min(d,pLimb(p,h,f,1.2,.75));
    }
    return d;
}
float pWagon(vec2 p,float turn,float ph,float sway){
    float d=min(pWheel(p-vec2(7.8,6.2),6.2,turn/6.2),pWheel(p-vec2(-9.,5.6),5.6,turn/5.6+.5));
    vec2 q=rot(sway)*(p-vec2(0,8.))+vec2(0,8.);
    d=min(d,max(abs(q.x+.3)-13.2-.25*(q.y-9.),max(q.y-13.6,10.6+.006*q.x*q.x-q.y)));      // the box, clear of the hill
    d=min(d,min(pLimb(p,vec2(7.8,6.),vec2(7.8,11.),.6,1.2),pLimb(p,vec2(-9.,5.),vec2(-9.,11.),.6,1.2)));
    float k=sat((q.y-13.)/12.),x=q.x+.6;
    float w=13.1+(x<0.?3.8:2.4)*pow(k,1.5),top=26.6+.014*x*x;                       // the cloth swells to both ends
    vec2 c=vec2(max(abs(x)-w+4.5,0.),max(q.y-top+4.5,0.));
    float cl=max(length(c)-4.5,12.6-q.y);
    cl=max(cl,-length((q-vec2(9.7,20.2))/vec2(2.2,4.2))*2.2+2.2);                          // the round mouth of it
    d=min(d,cl);
    d=min(d,pLimb(p,vec2(-13.,9.),vec2(-21.,8.6),.6,.6));
    return min(d,min(pOx(p-vec2(-27.,.0),ph),pOx(p-vec2(-29.6,.5),ph+.37)));
}
// ---- the set --------------------------------------------------------------
Hand H;vec3 FAT,FDIR,FFACE;
float crest(float x){return .16*sin(x*.33+.9)-.028*x*x*step(x,0.)*.55+.05*noise(x*.9+4.)+.17*exp(-pow((x+.55)/.75,2.))-.16;}
float hillAt(vec3 p){return crest(p.x)-.035*p.z*p.z;}
void marker(vec3 p,float w){                            // two boards off the wagon, one nailed crooked over the other
    vec3 q=p;q.xy=rot(-.055)*q.xy;
    q.x+=.015*sin(q.y*3.);
    put(sdBox(q-vec3(0,.45,0),vec3(w,.75,.03))-.006,CROSS,q);
    vec3 a=q-vec3(.02,.82,-.04);a.xy=rot(.10)*a.xy;
    put(sdBox(a,vec3(.36,w*.95,.03))-.006,CROSS,a+7.);
}
const int DPETAL=95,DEYE=96,DSTEM=97;
float FRAD=.05;vec3 FTOP;
float mound(vec2 p){return .022-.16*(p.x-.05)*(p.x-.05)-.10*p.y*p.y-.25*max(p.y-.15,0.)+.022*noise(p*9.)+.02*noise(p*3.1);}
// The wildflower, close. at is the cut end of the stem, top the heart of the bloom.
void daisy(vec3 p,vec3 at,vec3 top,vec3 face,float r){
    face=normalize(face);
    if(length(p-mix(at,top,.5))>length(top-at)+r+.1){put(length(p-mix(at,top,.5))-length(top-at)*.6-r,DSTEM,p);return;}
    vec3 mid=mix(at,top,.55)+vec3(0,.018,0);
    put(sdBez(p,at,mid,top-face*r*.15,ppT(r*.07),ppT(r*.07))*.9,DSTEM,p);
    vec3 u=normalize(cross(face,vec3(.13,1,.07))),v=cross(u,face),q=p-top;
    q=vec3(dot(q,u),dot(q,v),dot(q,face));
    float l=length(q.xy),g=atan(q.y,q.x),k=TAU/9.,i=floor(g/k+.5),n=hash(mod(i,9.)+3.),c=g-i*k+.16*(hash(mod(i,9.)+8.)-.5);
    vec2 e=l*vec2(cos(c),sin(c));
    float L=.62+.09*n;vec2 w=(e-vec2(r*(.22+L*.75),0.))/vec2(r*L*.72,r*(.205+.02*n));
    float pe=(length(w)-1.)*r*.16;
    float z=q.z-.30*r*(l/r)*(l/r)*(.35+.8*n)+.03*r;
    put(max(pe,abs(z)-max(r*.045,.3*PEOPLE_PX))*.7,DPETAL,q);
    put(sdEll(q-vec3(0,0,r*.03),vec3(vec2(max(r*.25,1.5*PEOPLE_PX)),r*.15)),DEYE,q);
}
float farRidge(float x){return -1.75+.10*(x+6.)+.35*noise(x*.35+2.)-.40*max(x+5.6,0.);}
float WDIST;
void scene(vec3 p){
    if(SHOT==1){
        put((p.y-mound(p.xz))*.7,HILL,p);
        hand(p,H);
        daisy(p,FAT,FTOP,FFACE,FRAD);
        return;
    }

    if(SHOT==0||SHOT==2){
        put((p.y-hillAt(p))*.8,HILL,p);
        marker(p-vec3(-1.35,crest(-1.35),0.),.075);
    }
}
float bez2(vec2 p,vec2 a,vec2 b,vec2 c,float r0,float r1,float mn){return sdBez(vec3(p,0),vec3(a,0),vec3(b,0),vec3(c,0),max(r0,mn),max(r1,mn));}
// The one tree. A lifetime of wind has pushed it over the place. Metres, root at 0.
float oldTree(vec2 p,float px){
    float m=px*.62,k=.02*sin(T*1.1),d;
    p+=.10*(vec2(noise(p*1.7+3.),noise(p*1.7+41.))-.5)+.05*(vec2(noise(p*4.1+7.),noise(p*4.1+23.))-.5);   // nothing grows straight
    d=bez2(p,vec2(.30,-.3),vec2(.02,1.),vec2(-.15,1.9),.27,.16,m);
    d=min(d,bez2(p,vec2(-.45,-.25),vec2(.0,.0),vec2(.05,.9),.10,.16,m));
    d=smin(d,bez2(p,vec2(-.15,1.8),vec2(.15,2.8),vec2(.75,4.2),.15,.08,m),.08);
    d=smin(d,bez2(p,vec2(-.13,1.75),vec2(-.6,2.95),vec2(-2.1,3.0+k*.5),.15,.085,m),.12);
    d=min(d,bez2(p,vec2(-2.1,3.0+k*.5),vec2(-3.1,3.05),vec2(-4.2,2.55+k*2.),.085,.03,m));
    d=smin(d,bez2(p,vec2(-1.1,2.78),vec2(-1.5,3.6),vec2(-2.3,4.1),.07,.04,m),.05);
    d=smin(d,bez2(p,vec2(-2.4,3.02),vec2(-3.0,3.6),vec2(-3.9,3.75+k),.05,.03,m),.04);
    d=min(d,bez2(p,vec2(-3.0,2.98+k),vec2(-3.25,2.7),vec2(-3.3,2.35+k*2.),.04,.03,m));
    d=min(d,bez2(p,vec2(-1.75,3.0),vec2(-2.2,3.25),vec2(-3.0,3.3+k),.06,.03,m));
    d=min(d,bez2(p,vec2(-3.4,2.92+k),vec2(-3.9,3.1),vec2(-4.4,3.05+k*2.),.05,.03,m));
    d=min(d,bez2(p,vec2(.35,3.2),vec2(.2,3.7),vec2(-.4,4.3),.08,.04,m));
    d=smin(d,bez2(p,vec2(.0,1.3),vec2(.5,2.1),vec2(1.5,2.5),.10,.05,m),.08);
    return d;
}
// Grass along the crest. One blade stays rooted to one spot of ground while the camera moves.
float crestGrass(Cam c,vec2 uv,float z,float n,float h,float bend,float seed){
    float s0=c.foc/10.,s=c.foc/(z-c.ro.z);
    vec2 w=vec2(c.ro.x+uv.x/s,c.ro.y+(c.f.y/c.f.z+uv.y/c.foc)*(z-c.ro.z));
    w.y-=crest(w.x)-.035*z*z;
    return grass(vec2(-w.x,w.y)*s0,n,h*s0,bend,seed);
}
void shoot(vec2 uv){
    Cam c;vec3 rd;
    if(SHOT==0){
        float D=mix(8.3,7.3,T/SEC);
        uv+=shake(.002,.7);
        c=lens(vec3(.68,1.17,-D),vec3(.68,1.17,0.),2.25);rd=ray(c,uv);
        CASTN=0;INK=1.;
        float s=c.foc/D,px=PIX/s;vec2 w=uv/s+c.ro.xy;
        if(oldTree((w-vec2(3.42,crest(3.35)))/.85,px/.85)<0.)INK=0.;
        float t=march(c.ro,rd,4.,30.);                     // the hill and the cross
        if(t>0.)INK=0.;
        const float K=17.;THIN=.62*px*K;                     // the company, paper on paper
        float bow=glide(2.3,3.4,T);
        vec2 J=vec2(.19,crest(.19)+.05),A=vec2(2.10,crest(2.10)+.03),I=vec2(1.26,crest(1.26)+.06);
        vec2 grip=vec2(1.58,I.y+.50);
        float d=pMan((w-J)*K,hatsOff(T));
        d=min(d,pAda((w-A)*K,.14+.30*glide(1.9,3.3,T)+.02*sin(T*1.3),(grip-A)*K));
        d=min(d,pIda((w-I)*K,vec2(-2.2,0),vec2(1.6,0),0.,-.05-.42*glide(1.7,2.4,T)+.85*glide(3.0,3.8,T),(grip-I)*K,vec2(-5.4,7.6+.15*sin(T*1.7)),0.,true));
        if(d<0.)INK=0.;
        if(crestGrass(c,uv,0.,8.,.32,.75,1.)>.5)INK=0.;
        return;
    }
    if(SHOT==1){
        // Her hand. It lets go of the stem, starts to leave, and cannot.
        uv+=shake(.003,.8);
        c=lens(vec3(.015,.36,-1.15),vec3(.008,.090,0.),mix(4.5,5.1,U));rd=ray(c,uv);PEOPLE_PX=footprint(1.2);
        vec3 l=normalize(vec3(-.60,.56,-.44));
        float lay=glide(-.25,1.3,T),open=glide(1.4,1.9,T),back=glide(1.75,2.5,T)-glide(2.8,3.6,T),rest=glide(3.2,3.9,T);
        H.s=.175;H.kid=1.;H.fan=1.3;H.cuff=vec4(-.30,.19,.35,0);
        vec3 o0=vec3(.36,.25,-.06),o1=vec3(.165,.130,-.06);
        H.B=handAxes(mix(vec3(-.80,-.40,-.10),vec3(-.90,-.36,-.02),lay)-vec3(0,.10*rest,0),vec3(-.05,.80,-.62));
        vec4 a0=vec4(.50,.70,.85,1.),b0=vec4(.70,.85,.9,.9);vec3 t0=vec3(.45,.40,.5);
        H.a=mix(mix(a0,vec4(.20,.28,.38,.5),open),vec4(.10,.55,.70,.85),rest);H.b=mix(mix(b0,vec4(.40,.45,.5,.55),open),vec4(.22,.75,.8,.8),rest);H.th=mix(t0,vec3(.75,.15,.4),open);
        H.o=mix(o0,o1,lay)+vec3(.055,.035,0)*back+vec3(.006,.004,0.)*rest;
        Hand g=H;g.B=handAxes(mix(vec3(-.80,-.40,-.10),vec3(-.90,-.36,-.02),lay),vec3(-.05,.80,-.62));
        g.a=a0;g.b=b0;g.th=t0;g.o=mix(o0,o1,lay);          // the flower stays where the fingers let it go
        FAT=mix(handTip(g,0),handTip(g,1),.5);
        vec3 d=normalize(mix(vec3(-.55,.85,.0),vec3(-.95,.30,-.14),lay));
        FFACE=normalize(mix(vec3(-.3,.3,-1.),vec3(-.25+.06*sin(T*2.1),.72,-.95),lay));
        FTOP=FAT+d*.085+vec3(0,.002*sin(T*2.6),0);FAT-=d*.06;FRAD=.052;
        float t=march(c.ro,rd,.6,6.);
        // The cross stands behind it on the last of the sky, black on white, and the
        // hill climbs away to the right to give her hand something to be white against.
        vec2 k=uv/PIX*4.5/c.foc;                           // pixels from the middle, before the push
        float sk=-7.+46.*smoothstep(-28.,28.,k.x)+2.5*noise(k.x*.07)-4.*smoothstep(-40.,-64.,k.x);
        INK=step(sk,k.y);
        if(k.x<20.&&grass(vec2(-k.x,k.y-sk)*PIX,6.,.12,.7,3.)>.5)INK=0.;
        vec2 b=rot(-.05)*(k-vec2(-35.,0.));b.x+=.5*sin(b.y*.21+1.);
        float cr=max(abs(b.x)-4.6-.4*noise(b.y*.15),b.y-29.6+.25*b.x);
        vec2 e=rot(.09)*(b-vec2(.5,14.5));e.y+=.4*sin(e.x*.17);
        cr=min(cr,max(abs(e.y)-3.9,abs(e.x+.5*e.y*.3)-22.));
        if(cr<0.&&k.y>-20.){
            INK=0.;
            if(min(sdLimb(e,vec2(-3.0,-2.6),vec2(2.8,2.4),.9,.7),sdLimb(e,vec2(-2.8,2.4),vec2(3.,-2.6),.7,.9))<0.)INK=1.;   // lashed
        }
        if(t<0.)return;
        vec3 p=c.ro+rd*t,n=normal(p,.0006);float px=footprint(t);
        float sh=shadow(p+n*.003,l,.004,.5,30.);
        if(M==HILL)return;
        DEPTH=t;
        if(isHand()){
            INK=(.16+1.0*dot(n,l))*mix(.44,1.,sh);ID=float(M);RIM=-1.;
            if(M==HPALM||M==HPALM+1){INK=1.;ID=float(HPALM);}      // the thumb grows out of the palm
        }
        else{INK=M==DEYE?0.:1.;ID=float(M);RIM=-1.;}
        return;
    }
    if(SHOT==2){
        // Everyone goes. The light goes. What is left is one flower and one star.
        uv+=shake(.002,.7);
        float in_=glide(-1.,7.4,T),D=mix(9.6,6.6,in_),cx=mix(-2.75,-1.95,in_);
        c=lens(vec3(cx,mix(1.10,1.0,in_),-D),vec3(cx,mix(1.22,.88,in_),0.),2.25);rd=ray(c,uv);PEOPLE_PX=footprint(D);
        INK=1.;CASTN=0;
        // Night comes down like a lid.
        float lid=mix(1.0,.03,glide(2.7,4.6,T))-.10*sat((T-4.2)/1.2)-.62*ease(5.1,6.1,T);
        float cl=fbm(vec2(uv.x*1.1-T*.05,(uv.y-lid*.35)*7.),3)-.5;
        bool night=uv.y-lid+cl*mix(.42,.16,ease(3.6,4.8,T))>0.;if(night)INK=0.;
        float z=1.2,s=c.foc/(z-c.ro.z);vec2 w=uv/s+c.ro.xy;w.y=c.ro.y+(c.f.y/c.f.z+uv.y/c.foc)*(z-c.ro.z);
        if(oldTree(w-vec2(3.35,crest(3.35)),PIX/s)<0.)INK=0.;
        // The wagon goes, along the brow of the next hill.
        const float FAR=12.,K=6.6;s=c.foc/(FAR-c.ro.z);
        vec2 f=vec2(c.ro.x+uv.x/s,c.ro.y+(c.f.y/c.f.z+uv.y/c.foc)*(FAR-c.ro.z));
        if(f.y<farRidge(f.x)+.10*noise(f.x*3.))INK=0.;
        WDIST=T*.85;float wx=-5.75-WDIST;
        if(abs(f.x-wx)<8.){                                 // nothing but sky under the box
            float ya=farRidge(wx+1.2),yb=farRidge(wx-1.4),yo=farRidge(wx-4.3),k=(f.x-wx+1.4)/2.6;
            float g=f.x<wx-1.4?mix(yo,yb,smoothstep(wx-4.3,wx-1.4,f.x)):mix(yb,ya,k);
            THIN=.60*PIX/s*K;
            if(pWagon(vec2(f.x-wx,f.y-g-.06)*K,WDIST*K,WDIST*.42,wagonSway(WDIST*1.4)*.8)<0.)INK=0.;
        }
        // She stands, looks back, and runs.
        float run=max(T-2.05,0.),sp=2.9,pace=run<.5?sp*run*run:sp*(run-.25);
        pace=min(pace,4.3)+.9*max(run-1.75,0.);
        vec2 at=vec2(-2.35,-.1)+vec2(-.33,.944)*min(pace,4.3)-vec2(max(pace-4.3,0.),0);
        s=c.foc/(at.y-c.ro.z);w=vec2(c.ro.x+uv.x/s,c.ro.y+(c.f.y/c.f.z+uv.y/c.foc)*(at.y-c.ro.z));
        const float G=16.;THIN=.62*PIX/s*G;
        vec2 q=(w-vec2(at.x,crest(at.x)-.035*at.y*at.y+.09))*G;
        float back=glide(.40,.95,T)-glide(1.70,2.10,T),d;
        if(run<=.0){
            bool turned=back>.5;if(turned)q.x=-q.x;             // she turns on her heel
            float th=1.-.40*sin(PI*back);q.x/=th;
            d=pIda(q,vec2(-2.2,0),vec2(1.6,0),0.,turned?.34*back:.02,vec2(3.2,6.6),vec2(-2.9,6.4),0.,false)*th;
        }else{
            float ph=pace*G/12.5*PI*mix(1.,.8,sat(run-1.)),go=sat(run*3.),b=abs(sin(ph));
            vec2 f0=vec2(-5.4*cos(ph),3.6*max(sin(ph),0.)),f1=vec2(5.4*cos(ph),3.6*max(-sin(ph),0.));
            q.y-=.9*b*go;f0.y-=.9*b*go*step(sin(ph),0.);f1.y-=.9*b*go*step(0.,sin(ph));
            d=pIda(q,mix(vec2(-2.2,0),f0,go),mix(vec2(1.6,0),f1,go),.24*go,-.10*go,mix(vec2(3.2,6.6),vec2(3.6-3.*cos(ph),8.6),go),mix(vec2(-2.9,6.4),vec2(-3.6+3.*cos(ph),8.8),go),go,false);
        }
        if(d<0.)INK=0.;
        // Her hill, and the cross. When there is no sky left behind it, starlight finds the near side of it.
        float t=march(c.ro,rd,4.,40.);
        if(t>0.){
            INK=0.;
            if(M==CROSS&&night){float px=footprint(t);bool post=Q.y<5.;INK=(post?Q.x<-.078+2.1*px:Q.y-7.>.074-2.1*px)?1.:0.;}
        }
        if(crestGrass(c,uv,0.,10.,.30,.75,1.)>.5){INK=0.;RIM=0.;}
        // The flower keeps the last of the light.
        vec2 fl=toScreen(c,vec3(-1.06,crest(-1.35)-.07,-.62)).xy;fl=(floor(fl/PIX)+.5)*PIX;      // it never shimmers
        q=rot(.10*sin(T*2.1)+.06*sin(T*3.7+1.))*(uv-fl)/PIX;
        float R=mix(5.2,6.8,in_),l=length(q),g=atan(q.y,q.x)+.32,k=TAU/7.,i=floor(g/k+.5),n=hash(mod(i,7.)+3.);
        g-=i*k;q=l*vec2(cos(g),sin(g));
        if(sdLimb(q,vec2(R*.40,0),vec2(R*(.68+.10*n),0.),R*.16,R*.285)<0.||l<R*.52)INK=l<1.8?0.:1.;
        // The first star.
        q=floor((uv-vec2(-.42,.26))/PIX+.5);float tw=T-4.5;
        if(tw>0.){float l=abs(q.x)+abs(q.y);if(l<.5||(l<1.5&&tw>.12)||(tw>.25&&tw<.42&&l<2.5&&q.x*q.y==0.)){INK=1.;SPECK=1.;RIM=0.;}}
        return;
    }
}
#include "head.glsl"
