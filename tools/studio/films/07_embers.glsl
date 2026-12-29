//@ shot 3.5 sharp=.6 hold=.05
//@ shot 4.9 sharp=.8 hold=.05 key=0,1
//@ shot 4.3 sharp=.8 hold=.08
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "fire.glsl"
#include "wagon.glsl"
#include "people.glsl"
#include "faces.glsl"
const int GROUND=80,FIST=82,CUFF=83,WOOL=84;
vec3 FIRE;float FLK;
// He plays the old way, the fiddle held low against the chest, so it stands clear of
// his hat. One bow stroke a beat, and he is never quite still.
const vec3 STRING=vec3(.36,-.10,.06),BOW=vec3(.52,.84,-.10);
float bowing(float t){return .37+.25*sin(t*5.6+.7*sin(t*1.4));}
Pose poseFiddler(float t){
    Pose a=poseStand(t);float b=sin(t*2.8),r=sin(t*1.4);
    a.hip+=vec3(0,-.02-.018*b,.05*r);a.side=.06*r;a.twist=.10*r;a.lean=.02+.03*b;a.roll=.05*r;
    a.look=vec3(.10*r,-.10+.05*b,.10*sin(t*1.4-.5));
    a.hl=vec4(.51,-.03,.0,0);                            // the left hand on the neck
    a.hr=vec4(STRING-normalize(BOW)*bowing(t)+vec3(0,0,.205),0);
    a.elbow=.35;a.toe.x=-.35*max(sin(t*5.6),0.);a.lag=vec3(-.02*b,0,.05*sin(t*1.4-.9));return a;
}
void lowFiddle(vec3 p,Body r){
    p=into(r,p);vec3 o=r.C*r.s;
    if(length(p-o-r.B*vec3(.4,0,0))>1.4){put(length(p-o-r.B*vec3(.4,0,0))-1.05,PWOOD,p);return;}
    vec3 a=o+r.B*vec3(.10,-.14,.05)*r.s,b=handL(r)+r.B[1]*.02,d=normalize(b-a),u=normalize(r.B[1]-d*dot(r.B[1],d)),q=p-a;
    q=vec3(dot(q,d),dot(q,u),dot(q,cross(d,u)));
    float w=mix(.150,.118,smoothstep(.08,.34,q.x))-.045*smoothstep(.07,.0,abs(q.x-.20));
    put(max(length(vec2(max(abs(q.x-.19)-.10,0.),q.y))-w,abs(q.z)-.05)*.8,PWOOD,q);
    put(sdLimb(q,vec3(.2,.01,0),vec3(.68,.035,0),.030,.026),PWOOD,q);put(length(q-vec3(.71,.05,0))-.045,PWOOD,q);
    vec3 e=normalize(r.B*BOW),h=handR(r);put(sdLimb(p,h-e*.06,h+e*.92,.020,.015),PWOOD,p);
}
bool ALONE=false;                                        // nobody throws a shadow on the canvas
const float WSC=1.45;                                    // the wagon stands a little closer than it looks
Face F,G;float MTURN;vec3 HER,MUM;vec2 TILT,BLOOM;      // the two heads and how far they lean
// ---- the two of them ------------------------------------------------------
// Two heads cut for this one light. Rounder than the library's, without folds, the
// features inked on the skin so nothing small is left to the lamp.
const int MUMSKIN=92,MUMHAIR=93,HOOD=94,SHAWL=95,DARK=96;
void mother(vec3 p,Face f){
    float bd=sdEll(p-vec3(-.1,-.7,0),vec3(2.3,2.7,2.6));
    if(bd>.5){put(bd,DARK,p);return;}
    vec3 h=fcHead(p,f,vec3(-.26,-1.0,0)),a=fcMir(h,.0015);
    float d=sdEll(h-vec3(-.08,.42,0),vec3(.99,.82,.74));
    d=smin(d,sdEll(h-vec3(.24,-.26,0),vec3(.60,.66,.56)),.25);
    d=smin(d,sdLimb(a,vec3(.04,-.50,.42),vec3(.62,-.86,.10),.15,.15),.22);         // jaw
    d=smin(d,length(h-vec3(.73,-.90,0))-.150,.14);
    d=smin(d,length(a-vec3(.52,-.26,.38))-.23,.25);                              // cheek
    d=smax(d,-sdEll(a-vec3(1.02,.03,.36),vec3(.20,.14,.20)),.14);
    float n=sdLimb(h,vec3(.86,.06,0),vec3(1.03,-.23,0),.055,.070);
    n=smin(n,length(h-vec3(1.055,-.25,0))-.080,.06);
    n=smin(n,length(a-vec3(.94,-.30,.09))-.060,.06);
    d=smin(d,sdLimb(h,vec3(.80,.0,0),vec3(.90,-.30,0),.09,.09),.06);
    d=smin(d,n,.10);
    d=smin(d,sdEll(h-vec3(.76,-.58,0),vec3(.16,.20,.25)),.09);
    d=smin(d,sdLimb(a,vec3(.955,-.520,0),vec3(.86,-.575,.16),.055,.02),.03);
    d=smin(d,sdLimb(a,vec3(.940,-.685,0),vec3(.86,-.645,.12),.060,.02),.03);
    put(d*.9,MUMSKIN,h);
    // the lid is shut: one heavy lash line, lower in the middle, longer at the corner
    if(h.z>0.)put(sdBez(h,vec3(.80,-.05,.40),vec3(.84,-.20,.50),vec3(.58,-.03,.64),.034,.058),FINK,h);
    if(h.z>0.)put(sdBez(h,vec3(.93,.26,.20),vec3(.95,.38,.36),vec3(.70,.29,.58),.034,.018),FINK,h);
    put(sdLimb(h,vec3(-.10,-.55,0),vec3(-.28,-1.9,0),.33,.38),DARK,h);
    float c=sdEll(h-vec3(-.12,.38,0),vec3(1.02,.90,.86));
    c=smax(c,-(length((h-vec3(1.08,-.22,0))/vec3(.86,1.06,.80))-1.)*.7,.06);c=max(c,-.62-h.y);
    put(c*.75,MUMHAIR,h);
    // the hood, slipped back, standing behind her hair like a shell
    vec3 b=h-vec3(-.30,.16,0);
    float shell=sdEll(b,vec3(1.10,1.12,1.06)),edge=b.x-.16+.10*b.y*b.y-.22*b.y;
    shell=smax(shell,edge*.8,.06);shell=max(shell,-(sdEll(b,vec3(1.02,1.04,.98))));
    put(shell*.7,HOOD,b);
    float v=sdEll(p-vec3(-.55,-2.75,-.2),vec3(1.5,1.25,2.0));
    v=smin(v,sdLimb(p,vec3(-.30,-1.45,0),vec3(-.4,-2.2,0),.46,.9),.5);
    put(v*.7,SHAWL,p);
}
// Ida's eyes, brows, nose and mouth. x across the face, y up. lid 0 open .. 1 asleep.
float inked(vec3 h,Face f){
    float x=abs(h.z),s=sign(h.z),y=h.y,L=f.lid,d=9.;
    if(h.x<.25)return d;
    float u=(x-.395)/.235,arc=1.-u*u;
    float lash=mix(-.05+.190*arc,-.12-.085*arc,L)+.02*u;
    d=min(d,(abs(y-lash)-mix(.028,.040,L)-.012*smoothstep(-1.,.4,u))+max(abs(u)-1.,0.)*.25);
    if(L<.9){                                             // the iris hangs from the lid, with the fire in it
        vec2 i=vec2(x-.395-f.gaze.x*s,y+.045-f.gaze.y*.3);d=min(d,max(length(i)-.122,y-lash));
        if(length(i-vec2(-.036*s,.030))<.046&&y<lash-.03){SPECK=1.;return 1.;}
    }
    float b=(x-.40)/.19;d=min(d,abs(y-.36-.06*(1.-b*b)+.035*b-.05*f.brow)-.024+max(abs(b)-1.,0.)*.1);   // brow
    d=min(d,length(vec2(max(abs(h.z)-.080,0.),y+.325))-.036);                                         // under the nose
    d=min(d,abs(y+.515-1.5*h.z*h.z)-.027+max(abs(h.z)-.155,0.)*.6);                   // mouth
    return d;
}
// Ida, drawn. x across the face to the right, y up, one unit ten centimetres. A whole
// round face, hair parted in the middle, a line of light over the crown and one plait.
float oval(vec2 p,vec2 c,vec2 r){p=(p-c)/r;return (length(p)-1.)*min(r.x,r.y);}
// Returns 1 lit, 0 dark, -1 where she is not.
float girl(vec2 p,Face f,float nod){
    float d=smin(oval(p,vec2(0.,.18),vec2(.81,.80)),oval(p,vec2(0.,-.24),vec2(.80,.62)),.12);
    d=smin(d,length(p-vec2(-.02,-.60))-.37,.25);
    d=max(d,(p.x-.80+.50*smoothstep(-.42,-1.10,p.y))*.9);                    // the shadow turns round her cheek
    float x=p.x-.05,ax=abs(x),line_=.79-.98*pow(ax,1.75);                  // where the hair begins
    float crown=oval(p,vec2(0.,.20),vec2(1.03,.97));
    // the plait
    float pl=9.;
    for(int i=0;i<5;i++){
        float k=float(i),s=mod(k,2.)*2.-1.;vec2 q=p-vec2(.965+.018*k*k*.5+.050*s,-.40-.225*k);q=rot(.55*s)*q;
        pl=min(pl,oval(q,vec2(0.),vec2(.150,.098)*(1.-.05*k)));
    }
    if(pl<0.)return 1.;
    if(d<0.&&p.y<line_)return step(0.,inked(vec3(1.,p.y+.055*nod,p.x+.02),f));
    float back=sdLimb(p,vec2(.85,.30),vec2(.95,-1.3),.14,.20);               // the hair behind her ear, and the plait's own dark
    if(crown<0.||d<.06||back<.03){
        float v=sat((p.y-line_)/max((p.y-line_)-crown*1.05,.02)),lit=0.;   // 0 at the hairline, 1 on the crown
        float side=sign(x),a=abs(atan(x,p.y-.05));                          // 0 at the parting
        if(p.y>line_&&crown<0.){
            float len=side<0.?1.62:1.25;
            for(int i=0;i<2;i++){float at=.30+.36*float(i),w=(.115-.020*float(i))*smoothstep(.12,.50,a)*smoothstep(len,len-.75,a);lit=max(lit,step(abs(v-at),w)*step(.02,w));}
            lit=max(lit,step(abs(x-.05*(p.y-.8)),.030)*step(.78,p.y)*step(p.y,1.12));   // the parting
        }
        if(crown<0.&&crown>-.066*smoothstep(1.75,1.0,a+.12*side)&&a<1.6)lit=1.;       // light along the top of her head
        return lit;
    }
    return -1.;
}
// ---- the hand on the stick --------------------------------------------------
// A left fist seen from outside, in units of its own: +x along the stick to its tip,
// +y up across it, +z away from us. The stick lies on the x axis. The knuckles run
// into each other as one ridge and only three tapering cuts part the fingers.
void fist(vec3 p){
    float d=1e3;
    for(int i=0;i<4;i++){                                // each finger drops across the stick and rolls under it
        float k=float(i),x=.27-.185*k;
        vec3 a=vec3(x-.05,.17-.02*k-.015*(k-1.)*(k-1.),-.20),b=vec3(x+.03,-.10-.01*k,-.23+.01*k),c=vec3(x+.02,-.17,.04);
        d=smin(d,min(sdLimb(p,a,b,.108,.098),sdLimb(p,b,c,.098,.085)),.12);
    }
    vec3 w=vec3(-.66,.42,-.08),u=normalize(vec3(-.45,.24,0));
    d=smin(d,sdLimb(p,vec3(.10,.14,-.14),w,.15,.13),.10);    // the back of the hand, narrowing to the wrist
    d=smin(d,sdLimb(p,vec3(-.26,.12,-.13),w,.13,.15),.12);
    d=smin(d,sdLimb(p,vec3(-.06,.18,-.06),w,.15,.13),.10);
    d=smin(d,sdLimb(p,w,w+u*.47,.145,.16),.10);
    float t=smin(sdLimb(p,vec3(-.02,.27,.02),vec3(.32,.275,-.04),.13,.112),sdLimb(p,vec3(.32,.275,-.04),vec3(.57,.110,-.10),.112,.088),.03);
    put(smin(d,t,.04)*.9,FIST,p);                            // and the thumb laid forward along the top
    vec3 q=p-w-u*.16;float l=dot(q,u),r=length(q-u*l);
    put(max(r-.24-.12*l,abs(l-.10)-.14)-.02,CUFF,p);
    put(max(r-.30-.15*l,.24-l)-.02,WOOL,p);
}

void scene(vec3 p){
    if(SHOT==0){fist(p);return;}
    if(SHOT==2){
        vec3 q=p-MUM;q.xy=rot(TILT.y)*q.xy;mother(faceTurn(q,MTURN),G);
        return;
    }
    if(SHOT==1){
        put(p.y+.02-.05*noise(p.xz*1.3),GROUND,p);
        vec3 q=(p-vec3(.35,-1.05,2.7))/WSC;q.x=-q.x;q.xz=rot(-.10)*q.xz;
        float d0=D;int m0=M;vec3 q0=Q;D=1e4;wagon(q,.4,0.,.6);D*=WSC;if(d0<D){D=d0;M=m0;Q=q0;}
        company(p);
        if(!ALONE){
            lowFiddle(p,CAST[0]);
        }
    }
}
// Sparks that go up as a river and stay there as the Milky Way.
vec2 starAt(int i,out float big){
    vec2 r=hash2(vec2(float(i)+.5,3.)),r2=hash2(vec2(float(i)+60.5,3.));big=step(.88,r2.x);
    float y=r.y*1.5-.86;vec2 a;
    if(i%3!=0){float s=(r.x+r2.y+hash(float(i)*7.7)-1.5)*.42;a=vec2(-.10+.62*(y+.1)+.10*sin(y*5.)+s,y);}
    else a=vec2(r.x*2.1-1.05,y);
    return (floor(a/PIX)+.5)*PIX;
}
float river(vec2 uv,vec2 from,float k,float t,vec2 pan){
    float g=0.;
    for(int i=0;i<120;i++){
        float big;vec2 to=starAt(i,big)+pan,r=hash2(vec2(float(i)+.5,9.)),q[2];
        for(int j=0;j<2;j++){
            float a=sat((k-.45*r.x-float(j)*.012)/(1.-.45*r.x));a=1.-pow(1.-a,2.2);
            vec2 w=vec2(noise(a*3.1+r.x*40.)-.5,noise(a*2.3+r.y*40.)-.5)*a*(1.-a)*1.5;
            q[j]=mix(from+vec2((r.y-.5)*.30,0),to,vec2(a*a*(1.6-.6*a),a))+w*vec2(1.,.5);
        }
        float d=sdSeg(uv,q[0],q[1])-PIX*.60;
        g=max(g,sat(.5-d/(PIX*.4))*step(from.y+.02,q[0].y));
        if(big>0.&&k>.97)g=max(g,step(min(abs(uv.x-to.x),abs(uv.y-to.y)),PIX*.5)*step(max(abs(uv.x-to.x),abs(uv.y-to.y)),PIX*1.5));
    }
    return g;
}
// A log seen edge on to the fire: x along it, y across. Black, with a chewed outline.
vec2 along(vec2 p,vec2 a,vec2 b){vec2 u=normalize(b-a);p-=a;return vec2(dot(p,u),dot(p,vec2(-u.y,u.x)));}
float timber(vec2 p,vec2 a,vec2 b,float ra,float rb,float seed){
    vec2 q=along(p,a,b);float L=length(b-a),k=sat(q.x/L);
    float r=mix(ra,rb,k)+.030*(noise(vec2(q.x*7.+seed,step(0.,q.y)*5.))-.5)+.05*smoothstep(.03,.0,abs(q.x-L*.42))*step(0.,q.y);
    return max(abs(q.y)-r,max(q.x-L+.03*noise(vec2(q.y*30.,seed)),-q.x));
}
void fire(vec2 uv){
    uv+=shake(.003,1.1);
    float poke=.95,tilt=1.70*glide(1.15,3.3,T),k=ease(poke-.05,poke+.14,T),jolt=exp(-max(T-poke,0.)*2.6)*step(poke,T);
    float push=1.-.06*T;vec2 s=(uv+vec2(0,tilt))*push+vec2(0,-.02);
    if(s.y<1.4){
        float f=flicker(1.);
        // the bed of coals and the ground it lights
        vec2 e=(s-vec2(.02,-.385))/vec2(.98+.12*(f-.87),.150);
        float bed=length(e)-1.+.16*(noise(vec2(atan(e.y,e.x)*3.,T*.9))-.5);
        INK=fxIn(bed*.15,PIX);
        float hush=1.-.30*bump(poke-.05,poke+.04,poke+.08,poke+.22,T)+.26*bump(poke+.10,poke+.30,poke+.45,poke+1.3,T);
        fxOver(fxFlame(s-vec2(.02,-.34),PIX,T,1.05,.92*hush,.04,4.),2.);
        // black timber across the glare, sawn ends towards us
        for(int i=0;i<4;i++){
            vec2 a=i==0?vec2(-1.02,-.335):i==1?vec2(1.30,-.20):i==2?vec2(-.60,-.420):vec2(.50,-.390);
            vec2 b=i==0?vec2(.10,-.265):i==1?vec2(.10,-.28):i==2?vec2(.22,-.235):vec2(-.20,-.13-.07*k);
            float r=i<2?.040:i==2?.072:.060;
            float d=timber(s,a,b,r,r*.80,float(i)*2.3+1.);vec2 q=along(s,a,b);if(b.x<a.x)q.y=-q.y;
            INK=mix(INK,i<2?step(r*.15,q.y):0.,fxIn(d,PIX));
            if(i>1){
                vec2 u=normalize(b-a),e=s-a;e=vec2(dot(e,u)/.52,dot(e,vec2(-u.y,u.x)));float l=length(e)/r;
                INK=mix(INK,0.,fxIn((l-1.12)*r,PIX));INK=mix(INK,1.,fxIn((l-.86)*r,PIX));
            }
        }
        float fore=s.y+.50-.05*sin(s.x*3.1+1.)-.05*noise(s.x*3.7+2.);INK=mix(INK,0.,fxIn(fore,PIX));
        // the stick that stirs it, and the hand on it
        float in_=glide(.0,.80,T)*(1.-glide(1.15,1.9,T));
        vec2 tip=mix(vec2(1.0,.25),vec2(.16,-.05),in_)+vec2(-.05,-.08)*ease(poke-.10,poke+.05,T),v=normalize(vec2(-.90,-.36));
        float stick=timber(s,tip-v*1.6,tip,.036,.026,9.);vec2 g=along(s,tip,tip-v);
        INK=mix(INK,step(.004,g.y)*step(g.x,1.2),fxIn(stick-PIX*.3,PIX));
        const float S=.36;vec2 h=(s-tip+v*.55)/S;             // fist units, square to the stick
        vec3 o=vec3(dot(h,v),dot(h,vec2(v.y,-v.x)),-3.);
        if(length(o.xy-vec2(-.25,.45))<1.5){
            FOC=1.;float t=march(o,vec3(0,0,1),1.,5.);
            if(t>0.){
                vec3 p=o+vec3(0,0,t);int m=M;float k=dot(normal(p,.02),normalize(vec3(.78,-.36,-.50)));
                if(m==FIST){
                    INK=step(mix(.0,.34,smoothstep(.05,.45,p.y)),k)*step(0.,sdLimb(p.xy,vec2(.17,.20),vec2(.42,.06),.004,.046));
                    for(int i=0;i<3;i++){float x=.185-.185*float(i);INK*=step(0.,sdLimb(p.xy,vec2(x-.035,.10-.03*float(i)),vec2(x+.03,-.28),.004,.048));}
                }else INK=step(m==CUFF?.12:.60,k);
                ID=float(m);DEPTH=t;RIM=-1.;
            }
        }
        float up=fxSparks(s-vec2(0,-.2),PIX,T,1.05,.6,.1,12,1.);
        for(int i=0;i<30;i++){                            // and what flies up when he does
            vec2 r=hash2(vec2(float(i)+.5,5.)),r2=hash2(vec2(float(i)+.5,8.));float age=T-poke-.10*r2.y;if(age<0.||age>.5+.9*r2.x)continue;
            vec2 v0=vec2((r.x-.5)*1.5,.7+1.1*r.y),q=vec2(0),o=vec2(0);
            q=v0*(1.-exp(-age*2.2))/2.2+vec2(.05*sin(age*9.+r.x*20.),.22*age);float g=max(age-.045,0.);o=v0*(1.-exp(-g*2.2))/2.2+vec2(.05*sin(g*9.+r.x*20.),.22*g);
            up=max(up,sat(.5-(sdSeg(s-vec2(.10,-.18),o,q)-PIX*.62)/(PIX*.3)));
        }
        fxSpeck(up,0.);
    }
    fxSpeck(river(uv,vec2(0,-.24-tilt),remap(poke,3.25,T),T,vec2(0)),0.);
}
// The mother and the child against the lit canvas, cut out of black paper. Panel
// pixels, y up, origin where she sits. lean: the child goes to sleep against her.
// wrap: the bonnet comes down over her and an arm goes round. Below 0 is dark.
float two(vec2 q,float lean,float wrap,out float arm){
    float sw=.6*sin(T*1.4);q/=1.08;
    // Ada: a deep bonnet, a round back, a wide lap
    vec2 hd=vec2(11.6-1.2*wrap+sw,23.6-.4*wrap),b=rot(.12+.46*wrap)*(q-hd);
    float d=oval(b,vec2(1.2,.5),vec2(4.8,5.0));
    float brim=max(abs(b.y-.9+.05*b.x)-(4.2-.10*b.x),max(b.x-1.2,-7.4-b.x-.16*b.y));d=min(d,brim);
    d=min(d,sdLimb(q,hd+vec2(2.6,-3.),vec2(14.2,16.),3.0,3.6));                  // the curtain of it on her nape
    d=min(d,sdLimb(q,vec2(12.6,16.),vec2(12.6,8.),3.8,6.6));
    d=min(d,sdLimb(q,vec2(12.6,8.),vec2(11.,-6.),6.6,9.5));
    d=min(d,sdLimb(q,vec2(9.,-1.),vec2(-7.,-3.),5.,5.));
    // Ida: a round head, one braid hanging clear, a small back
    vec2 ih=mix(vec2(-9.6,15.4),vec2(-2.9,14.6),lean)+vec2(.5*sw,.25*sin(T*1.9)*lean);
    d=min(d,length((q-ih)*vec2(1.,.95))-3.9);
    d=min(d,sdLimb(q,ih+vec2(-.2,-5.4),mix(vec2(-8.6,0.),vec2(-5.4,0.),lean),3.0,5.0));
    vec2 br=ih+vec2(-3.0,-1.4),be=ih+mix(vec2(-6.4,-6.6),vec2(-7.0,-5.4),lean),bm=mix(br,be,.5)+vec2(-.9,.7);
    d=min(d,min(sdLimb(q,br,bm,1.25,1.15),sdLimb(q,bm,be,1.15,.85)));
    // the arm, and the firelight that runs along it
    vec2 sh=vec2(9.,15.),el=vec2(4.4,7.6),ha=mix(vec2(0.,1.),vec2(-5.4,6.4),wrap);
    d=min(d,min(sdLimb(q,sh,el,2.8,2.6),sdLimb(q,el,ha,2.5,1.8)));
    arm=max(sdBez(vec3(q,0.),vec3(9.6,14.6,0.),vec3(4.2,3.8,0.),vec3(-6.4,6.8,0.),.80,.66),mix(9.,-6.6,wrap)-q.x);
    if(wrap<.05)arm=9.;
    return d;
}
// The circle. The sky they are under is the one we have just left. We sit behind
// the two of them and he plays across the fire.
void circle(vec2 uv){
    uv+=shake(.0025,.9);
    float crane=glide(.15,2.4,T);
    FLK=flicker(1.);vec3 sway=fxFireSway(T,1.);
    Cam c=lens(vec3(.14-.05*T,.74,-4.6+.09*T),vec3(.0,1.42+5.2*(1.-crane),1.),1.86);
    vec3 rd=ray(c,ARG==1?uv*.3+vec2(-.28,.13):ARG==2?uv*.4+vec2(.3,-.05):uv);wgPx=footprint(7.6);PEOPLE_PX=footprint(4.4);
    wgTongue=0.;wgInk=.6;wgThru=0.;wgGear=0.;
    FIRE=vec3(-.02,.62,1.30)+sway*.07;
    float lean=glide(2.5,4.1,T);                         // she comes to rest against her mother
    CASTN=1;
    CAST[0]=stage(WHO_JONAH,poseFiddler(T),vec3(-.98,0,.2),-.28);
    float wrap=glide(2.8,4.3,T);                         // and her mother's bonnet comes down over her
    vec2 pan=vec2(0,round(.68*crane/PIX)*PIX);           // where last shot's sky has gone
    float s=river(uv,vec2(0,-9),1.,T,pan);INK=s;SPECK=s;
    castFor(c.ro,rd);float t=march(c.ro,rd,1.,30.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.004),d=FIRE-p;float r=length(d),px=footprint(t);d/=r;DEPTH=t;SPECK=0.;
        castFor(p,d);if(M<10){CASTMASK=0;ALONE=true;}
        if(M==GROUND){INK=shadow(p+n*.02,d,.03,max(r-.1,.05),10.)*step(length((p-FIRE).xz*vec2(1.,1.3)),1.45+.8*(FLK-.87)+.3*noise(atan(p.z,p.x)*3.));ID=1.;}
        else if(M>=10&&M<20){
            if(p.x<0.){                                  // him: black wool, a lit face, a lit fiddle
                INK=0.;ID=2.;
            }
        }
        else if(M<10){                                   // the canvas is a lamp and it breathes
            float hoop=abs(fract(Q.x/wgBow()+.5)-.5)*2.;
            INK=M==CANVAS?step(length((p-FIRE-vec3(.35,.9,0))*vec3(1.,1.55,0.)),2.50+1.7*(FLK-.87)+.14*noise(Q.x*3.))*step(.075*smoothstep(.55,1.5,Q.y+.25*sin(floor(Q.x/wgBow()+.5)*2.7)),1.-hoop):step(1.02,p.y)*step(abs(uv.x-.40),.10);ID=4.;}      // the brake lever would only be a scratch
        else {INK=0.;ID=5.;}
    }
    // the two of them, between us and the light
    vec2 at=toScreen(c,vec3(.61,.70,-1.15)).xy;float arm,both=two((uv-at)/PIX,lean,wrap,arm);
    if(both<0.){INK=arm<0.?1.:0.;ID=3.;DEPTH=3.4;SPECK=0.;RIM=0.;}
    float ft,px;vec2 q=fxCard(c,vec3(-.02,.03,1.45),uv,ft,px);
    FXKEY=1.1;fxOver(fxFlame(q,px,T,1.0,.78,.03,2.),ft);FXKEY=0.;
    fxSpeck(fxSparks(q,px,T,2.9,.5,.1,16,1.),ft);
}
// Her face by the fire. She falls asleep and her mother comes down out of the dark.
// A fold of cloth that takes the light: one stroke, full in the middle, sharp at both ends.
float fold(vec2 p,vec2 a,vec2 b,vec2 c,float r){
    float d=9.;vec2 q=a;
    for(int i=1;i<=12;i++){float t=float(i)/12.,u=t-1./12.;vec2 n=mix(mix(a,b,t),mix(b,c,t),t);d=min(d,sdLimb(p,q,n,r*pow(sin(PI*u),.8),r*pow(sin(PI*min(t,.999)),.8)));q=n;}
    return d;
}
void asleep(vec2 uv){
    float come=glide(.95,3.15,T),still=1.-ease(2.6,3.3,T),nod=glide(.9,2.2,T),br=sin(T*1.6);
    uv+=shake(.003,.7)*still;
    F=face();G=face();F.breath=.5+.5*br;
    // She fights it, loses, and lets her head go over towards her mother.
    F.lid=sat(.20+.55*bump(.30,.48,.55,.85,T)+.92*glide(1.10,1.95,T));F.brow=.35-.2*nod;F.gaze=vec2(0,-.10*nod);
    HER=vec3(-.55,-.29-.06*nod+.012*br*still,0);TILT.x=-.03-.09*nod;
    // Ada comes down out of the dark and stays.
    MTURN=.14;MUM=mix(vec3(3.9,2.7,-1.5),vec3(.59,.84+.008*br*still,-1.50),come);TILT.y=.32-.22*(1.-come);
    float foc=mix(3.35,2.85,glide(.7,3.1,T));vec2 at=mix(vec2(-.95,-.34),vec2(.02,.03),glide(.7,3.1,T));
    vec3 l=normalize(vec3(-.80,-.30,-.52)),l2=normalize(vec3(-.70,-.25,-.68));
    Cam c=lens(vec3(at,-9.),vec3(at,0),foc);vec3 rd=ray(c,uv);
    float t=march(c.ro,rd,3.,14.);bool hers=t<=0.;float g0=-1.;DEPTH=0.;            // the night never bites a keyline out of a face
    if(hers){
        vec2 p=uv*9./foc+at-HER.xy;p=rot(TILT.x)*(p+vec2(0.,.85))-vec2(0.,.85);
        g0=girl(p/1.05,F,nod);if(g0>=0.){INK=g0;ID=2.;DEPTH=9.;}
    }else{
        vec3 p=c.ro+rd*t;DEPTH=t;ID=3.;RIM=-1.7;
        int m=M;vec3 q=Q,n=normal(p,.012);
        if(m==MUMSKIN)INK=step(.16-.8*smoothstep(.40,.60,q.x),dot(n,l2));
        else if(m==MUMHAIR){
            float r=length((q.xy-vec2(1.08,-.22))/vec2(.86,1.06)),k=smoothstep(-.35,.1,q.y)*smoothstep(.95,.5,q.y);
            INK=step(abs(r-1.22),.055*k)+step(abs(r-1.46),.050*k);
        }else if(m==HOOD){
            float g=atan(q.y+.55,q.x+1.0),r=length(q.xy-vec2(-1.0,-.55));
            INK=step(.14,dot(n,l2))*step(.10*smoothstep(1.35,.5,r)*smoothstep(-.75,-.45,q.y),abs(fract(g*2.1+.25)-.5));
        }else INK=0.;                                    // wool, throat and dress stay in the dark
    }
    // her shawl, and her arm coming round
    vec2 w=uv*7.8/foc+at-MUM.xy;
    float lick=1.+.45*(noise(T*3.1+3.)-.5);              // the fire goes on moving after they have stopped
    float sh=fold(w,vec2(.80,-1.22),vec2(1.10,-2.25),vec2(-1.10,-2.42),.125*lick);
    sh=min(sh,fold(w,vec2(1.12,-1.20),vec2(1.75,-2.30),vec2(.10,-2.75),.10*lick));
    if(INK<.5&&sh<0.&&!hers){INK=1.;}
    // the points of her collar
    w=uv*9./foc+at-HER.xy-vec2(.02,-1.20-.12*nod);
    float col=min(fold(w,vec2(-.02,-.02),vec2(-.36,.10),vec2(-.66,-.16),.095),fold(w,vec2(.10,-.02),vec2(.42,.12),vec2(.66,-.10),.095));
    if(hers&&col<0.&&g0<0.)INK=1.;
    // the flower
    BLOOM=(vec2(-2.02,-.80)-at)*foc/9.;
    float wr=.150*foc/2.7;vec2 e=uv-BLOOM;e=rot(.25+.05*sin(T*1.6-.8))*e*vec2(1.,1.10);
    float g=atan(e.y,e.x),kk=TAU/8.,cc=(fract(g/kk)-.5)*kk,hn=hash(floor(g/kk)+3.),el=length(e);vec2 b=el*vec2(cos(cc),sin(cc));
    float pe=length(vec2(max(abs(b.x-wr*.58)-wr*(.20+.14*hn),0.),b.y))-wr*.20;
    float stem=sdBez(vec3(uv,0),vec3(BLOOM,0),vec3(BLOOM+vec2(.02,-.16),0),vec3(BLOOM+vec2(.14,-.32),0),PIX*.8,PIX*1.1);
    if(stem<0.){INK=1.;ID=0.;RIM=0.;}
    if(pe<PIX*.8){INK=0.;ID=0.;RIM=0.;}
    if(pe<0.){INK=step(wr*.27,el);}
}
void shoot(vec2 uv){
    if(SHOT==0)fire(uv);
    else if(SHOT==1)circle(uv);
    else asleep(uv);
}
#include "head.glsl"
