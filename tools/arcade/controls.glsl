// WHAT THE HANDS TOUCH. The stick, the two buttons and the bell on the cabinet's deck.
// Sprites without a deck: the wood they stand on is empty, their shadow is ink at half alpha.
//@ picture stick    size=1440,1440 cells=3,3 arg=0 clear=1 ss=4 ink=3.4 step=.25 quality=92
//@ picture button-a size=720,360   cells=2,1 arg=1 clear=1 ss=4 ink=4.2 step=.25 quality=92
//@ picture button-b size=720,360   cells=2,1 arg=2 clear=1 ss=4 ink=4.2 step=.25 quality=92
//@ picture bell     size=520,260   cells=2,1 arg=3 clear=1 ss=4 ink=4.0 step=.25 quality=92
//@ sign 0 size=400,400 text=A margin=.02
//@ sign 1 size=400,400 text=B margin=.02
#include "core.glsl"
#include "march.glsl"
#include "lamp.glsl"
// The deck is the plane y=0, x right, z away from us. A pixel of a cell is a millimetre.
// The eye looks down so that a circle on the deck is .62 as high as wide.
// A sprite has several materials; EDGE takes their numbers, so every part gets its ink line.
const vec3 LOOK=vec3(0,-.62,.7846),UPP=vec3(0,.7846,.62);
const vec3 SUN=normalize(vec3(-.31,1.,.29));              // the lamp, for shadows: left, above, a little behind
const vec3 KEY=normalize(vec3(-.52,.92,-.30));            // the same lamp for tones, moved towards us so that faces are lit
const float FAR=1.5;
const int KNOBM=1,STICKM=2,BARKM=3,BOOTM=4,CORDM=5,SHOEM=6,NAILM=7,CAPM=8,FOOTM=9,BELLM=10,PLUNGEM=11,ENDM=12,ROPEM=13,WHIPM=14;
const int LEATHER[5]=int[5](0x1c0b07,0x3a1710,0x602a1a,0x8b472b,0xc27a4c);

float turns(vec2 p,float n){return atan(p.y,p.x)/TAU*n;}                   // angle in n parts
vec2 fold(vec2 p,float n){return rot(round(turns(p,n))*TAU/n)*p;}          // brings n copies onto +x

// ---- the stick ---------------------------------------------------------
vec3 leaning(){
    vec2 d=vec2(CELL%3-1,1-CELL/3);if(dot(d,d)>1.)d*=.7071;
    float a=.49*length(d);return vec3(sin(a)*d.x/max(length(d),1e-4),cos(a),sin(a)*d.y/max(length(d),1e-4));
}
vec3 upright(vec3 p,vec3 d){vec3 k=-cross(vec3(0,1,0),d);return p+cross(k,p)+cross(k,cross(k,p))/(1.+d.y);}   // back to a standing stick
void stick(vec3 p){
    vec3 d=leaning(),q=upright(p,d);
    // knob: turned on a lathe, one painted ring
    const float H=.211,R=.068;
    vec3 k=q-vec3(0,H,0);float r=length(k.xz);
    float knob=length(vec3(k.x,k.y*1.04,k.z))-R;
    knob=max(knob,-(length(vec2(r-.0665,k.y+.022))-.0025));
    put(knob*.9,KNOBM,k);
    put(sdCyl(q-vec3(0,H-R-.001,0),.022,.006)-.003,KNOBM,vec3(0,-9,0));
    // whittled branch
    vec3 s=q;s.x+=.005*sin(q.y*30.);s.z+=.003*sin(q.y*41.+1.);
    float a=turns(s.xz,7.),f=floor(a),cut=floor(q.y/.034+hash(f)*3.),fa=(a-f-.5)*TAU/7.;
    float w=length(s.xz)*cos(fa)-mix(.0165,.0135,sat(q.y/.14))+.0016*hash(vec2(f,cut));
    put(max(w,abs(q.y-.07)-.075)*.8,STICKM,vec3(q.y,f,cut));
    float edge=.070+.012*sin(a*TAU/7.*2.)+.006*sin(a*5.);
    put(max(length(s.xz)-.0185+.0014*sin(a*9.+q.y*90.),abs(q.y-edge*.5)-edge*.5)*.7,BARKM,vec3(q.y,a,0));
    // the stump of a twig
    vec3 t=q-vec3(.010,.076,-.006),td=normalize(vec3(.80,.62,-.25));float tl=dot(t,td);
    put(max(length(t-td*tl)-.0085,abs(tl-.012)-.018)*.8,tl>.028?ENDM:BARKM,vec3(tl,length(t-td*tl),1));
    // leather boot round its foot, pulled along by the stick
    float h=sat(p.y/.052);vec3 c=d*(.052*h/d.y)*smoothstep(0.,1.,h);vec2 o=p.xz-c.xz;
    float ang=atan(o.y,o.x),rad=mix(.066,.020,pow(h,.60))+.0040*sin(ang*7.+.8*sin(ang*2.))*(1.-h)*smoothstep(-.1,.3,h);
    put(max(length(o)-rad,abs(p.y-.026)-.026)*.55,BOOTM,vec3(o,h));
    put(sdCyl(p-vec3(0,.003,0),.089,.002)-.002,BOOTM,vec3(p.xz,-1));
    put(sdTorus(q-vec3(0,.052,0),.021,.0062),CORDM,vec3(atan(q.z,q.x),q.y,0));
    vec2 n=fold(p.xz,12.);put(length(vec3(n.x-.0815,(p.y-.006)*1.3,n.y))-.0042,NAILM,vec3(1,0,0));
}
// A horseshoe, open towards us. Q.x is the angle along it from the toe, Q.y across.
void horseshoe(vec3 p){
    vec2 q=vec2(p.x,p.z/1.13);float a=atan(q.x,q.y),lim=2.42,b=clamp(a,-lim,lim);
    float R=.131-.012*smoothstep(1.5,2.5,abs(b)),w=mix(.0240,.0175,abs(b)/lim);
    vec2 c=vec2(sin(b),cos(b))*R;vec2 e=q-c;
    float across=length(q)-R,d2=abs(a)<lim?abs(across)-w:length(max(vec2(abs(dot(e,normalize(c)))-w,abs(dot(e,vec2(cos(b),-sin(b))))),0.));
    vec2 k2=vec2(d2+.004,abs(p.y-.006)-.004);float d=length(max(k2,0.))+min(max(k2.x,k2.y),0.)-.004;
    put(d*.85,SHOEM,vec3(b,across-.002,p.y));
    for(int i=0;i<4;i++)for(int s=-1;s<2;s+=2){
        if(i==3&&s==1)continue;                                     // one nail was needed elsewhere
        float an=float(s)*(.52+.42*float(i));vec2 m=vec2(sin(an),cos(an)*1.13)*(.133-.012*smoothstep(1.5,2.5,abs(an)));
        vec3 k=p-vec3(m.x,.0125,m.y);k.xz=rot(an+.3*hash(float(i*s)))*k.xz;
        put(sdBox(k,vec3(.0052,.003,.0052))-.0008,NAILM,vec3(0,0,0));
    }
}
// ---- the buttons: a turned bung in a ring of rope -------------------------
void button(vec3 p){
    p/=.96;
    float up=CELL==0?.086:.010,r=length(p.xz),a=atan(p.z,p.x);
    float y=p.y-up+.35*r*r;                                         // a slightly domed top
    vec2 e=vec2(r-.117-.010*sat((up-p.y)/.09),y);
    float d=length(max(e+.010,0.))+min(max(e.x+.010,e.y+.010),0.)-.010;
    d=max(d,-(length(vec2(r-.104,y))-.0022));                        // turned grooves
    d=max(d,-(length(vec2(r-.1205,p.y-up+.027))-.0024));
    put(d*.9,CAPM,vec3(p.xz,p.y-up));
    // three strands laid round each other
    vec2 o=vec2(r-.141,p.y-.016);
    put((length(o)-.0205)*.7+step(.20,abs(a+.85))*.02,WHIPM,vec3(a,0,0));
    for(int i=0;i<3;i++){float f=a*9.+float(i)*TAU/3.;put((length(o-.0088*vec2(cos(f),sin(f)))-.0098)*.6,ROPEM,vec3(i,a,0));}
}
// ---- the bell ------------------------------------------------------------
void bell(vec3 p){
    p/=1.08;
    float r=length(p.xz),hit=float(CELL);
    float foot=sdCyl(p-vec3(0,.010,0),.098,.008)-.004;foot=min(foot,sdCyl(p-vec3(0,.024,0),.084,.004)-.003);
    put(foot,FOOTM,p);
    vec3 b=p-vec3(0,.036,0);b.xy=rot(-.07*hit)*b.xy;float br=length(b.xz);
    float dome=length(vec3(b.x,b.y*1.12,b.z))-.071;dome=max(abs(dome)-.002,-b.y);
    dome=smin(dome,length(vec2(br-.072,b.y-.001))-.004,.012);
    put(dome*.8,BELLM,b);
    float top=.0665+(hit>.5?.004:.019);
    put(sdCyl(b-vec3(0,.066,0),.008,.02*(1.-hit*.6)),PLUNGEM,b);
    put(sdEll(b-vec3(0,top,0),vec3(.019,.0095,.019)),PLUNGEM,b);
}
void scene(vec3 p){
    if(ARG==0){stick(p);horseshoe(p);}
    else if(ARG==3)bell(p);
    else button(p);
}
// ---- light ---------------------------------------------------------------
#define HEART vec2(ARG==1?-.022:.026,ARG==1?.018:.012)
float blocked(vec3 p){
    int m=M;vec3 q=Q;float t=.0015,hit=0.;
    for(int i=0;i<140;i++){vec3 s=p+SUN*t;float d=map(s);if(d<.00025){hit=1.;break;}t+=max(d*.9,.0006);if(s.y>.30)break;}
    M=m;Q=q;return hit;
}
// A struck bell: flat strokes over its shoulders.
float stroke(vec2 p){
    float d=1.;for(int i=-1;i<2;i++){vec2 q=rot(float(i)*.82)*p;d=min(d,sdLimb(q,vec2(0,.095),vec2(0,.119),.0040,.0098));}return d;
}
vec4 paint(vec2 at){
    vec2 socket=ARG==0?vec2(.5,.62):ARG==3?vec2(.5,.66):vec2(.5,.55);
    vec2 o=(at-SIZE*socket)*.001;o.y=-o.y;
    vec3 ro=-LOOK*FAR,rd=normalize(LOOK*FAR+vec3(1,0,0)*o.x+UPP*o.y);
    if(ARG==3&&CELL==1){float d=stroke(o-vec2(0,.032));if(d<0.){EDGE=200.;return vec4(FLAME,1);}}
    float ground=ro.y/-rd.y,t=FAR-.36;bool hit=false;
    for(int i=0;i<260;i++){float d=map(ro+rd*t);if(d<.00012){hit=true;break;}t+=d*.9;if(t>ground)break;}
    EDGE=0.;
    if(!hit||t>ground){                                              // the deck: only our shadow
        vec3 g=ro+rd*ground;return blocked(g+vec3(0,.0004,0))>.5?vec4(vec3(18,10,6)/255.,.5):vec4(0);
    }
    vec3 p=ro+rd*t;map(p);int m=M;vec3 q=Q,n=normal(p,.0005);
    float s=dot(n,SUN),L=.07+.85*sat(dot(n,KEY));if(s>0.)L=mix(L,min(L,.20),blocked(p+n*.0012));else L=min(L,.45);   // a shadow is dim, not black
    float b=noise(p.xz*vec2(60.,240.)),part=0.;
    vec3 c=vec3(1,0,1);
    if(m==KNOBM){vec3 h=vec3(q.x-.030,(q.y-.012)*1.45,0);float a=atan(h.y,h.x),w=length(h)*(1.+.07*noise(vec2(a*1.7,4.)))/.0125,i=floor(w);
        float g=step(abs(fract(w)-.5),.13*smoothstep(.30,.62,noise(vec2(a*1.3+i*3.7,i+8.))));bool ring=q.y>-1.&&abs(q.y+.022)<.0065;part=ring?.3:q.y<-1.?.6:0.;c=ring?cel(BRASS,L):under(BARN,tone(L,.5,0.)-int(max(g,step(w*.0125,.0045))*step(-1.,q.y)*step(.34,L)*step(L,.88)));}
    if(m==STICKM){c=cel(PINE,L+.12);part=.1*mod(q.y,2.);}
    if(m==BARKM)c=cel(OAK,L*.9,b,.2);
    if(m==ENDM)c=under(PINE,q.y<.003?1:4);
    if(m==BOOTM){c=cel(LEATHER,q.z<0.?L*.85:L*1.06,.5,0.);part=q.z<0.?.4:0.;}
    if(m==CORDM){float s=fract(q.x/TAU*14.+q.y*60.);c=s<.16?under(ROPE,0):cel(ROPE,L+.1);}
    if(m==SHOEM){bool groove=abs(q.y)<.0062&&abs(abs(q.x)-1.18)<.92&&q.z>.011;int k=tone(L*1.06,b,.05);c=under(IRON,groove?k-2:k);part=groove?.4:0.;}
    if(m==NAILM)c=q.x>.5?cel(BRASS,L*1.1):cel(IRON,L*1.15);
    if(m==ROPEM){c=cel(ROPE,L);part=q.x*.3;}
    if(m==WHIPM){float f=fract(q.x*17.);c=f<.22?under(LEATHER,0):cel(LEATHER,L*1.05);}
    if(m==FOOTM)c=cel(OAK,L);
    if(m==BELLM||m==PLUNGEM)c=cel(BRASS,L*1.05);
    if(m==CAPM){
        vec2 uv=vec2(q.x/.128,-q.y/.170)+.5;float l=carve(ARG-1,uv);bool face=q.z>-.012;
        float r=length(q.xy),a=atan(q.y,q.x);int k=tone(L,.5,0.);
        if(CELL==1&&face&&length(q.xy-vec2(.013,-.012))>.104)k--;       // the rope's shadow on a sunk cap
        // end grain under the paint: year rings round a heart off the middle, one crack; upright grain on the side
        vec2 h=q.xy-HEART;float ring=length(h)*(1.+.05*noise(vec2(atan(h.y,h.x)*2.,1.))),w=ring/.0115,i=floor(w);
        float g=step(abs(fract(w)-.5),.13*smoothstep(.35,.7,noise(vec2(atan(h.y,h.x)*1.3+i*3.7,i))));
        float ca=abs(mod(atan(h.y,h.x)-2.2+.12*sin(ring*90.)+PI,TAU)-PI)*ring;g=max(g,step(ca,.0016*smoothstep(.03,.11,ring)));
        if(q.z<-.010){float v=a*7.+.25*noise(vec2(a*3.,q.z*25.)),j=floor(v);g=step(abs(fract(v)-.5),.09+.07*hash(j))*step(.35,noise(vec2(j*3.1,q.z*14.)));}
        k-=int(g);
        bool bare=q.z>-.013&&r>.1165-.013*smoothstep(.60,.80,noise(vec2(a*4.6+3.,float(ARG)*7.3)))-.0025*noise(vec2(a*40.,1.));   // paint worn off the rim
        if(face&&l<0.)c=under(PAPER,k);
        else c=ARG==1?under(BARN,k):under(GREEN,k);
        if(bare)c=under(PINE,k);
        part=face&&l<0.?.4:0.;
    }
    EDGE=float(m)*7.3+part+t*12.5;
    // two slots to let the sound out, which happen to say pause
    if(m==BELLM&&abs(abs(q.x)-.0135)<.0062&&abs(q.y-.030)<.017&&q.z<0.){c=under(BRASS,0);EDGE+=.6;}
    return vec4(c,1);
}
