// THE MACHINE. An arcade cabinet by J. Carpenter & Son, 1848. Planks, nails, rope, no electricity.
//
// The upper part is the same model in both pictures, only the deck is longer on a phone.
// Everything above the deck is laid out in picture units: x -1..1 across the picture, y up
// from the middle of the screen, 1 is half the width. pic() gives them for any point, and
// flat3(p,z) gives the same units on a plane z metres before (-) the screen, so what is
// drawn at a place lands exactly there whatever the lens does.
//@ picture cabinet size=1500,1560 arg=0 clear=1 ss=3 ink=2.2 step=.25 quality=92
//@ picture cabinet-tall size=1200,1548 arg=1 clear=1 ss=3 ink=2 step=.25 quality=92
//@ sign 0 size=1900,184 text=CASCADE_PATH margin=.01
//@ sign 1 size=1500,140 text=PLEASE_DO_NOT margin=.01
//@ sign 2 size=1500,110 text=SHOOT_THE_MACHINE margin=.01
//@ sign 3 size=600,480 text=ONE|OX|POWER gap=.26 margin=.02
//@ sign 4 size=700,300 text=INSERT|PELT gap=.26 margin=.02
//@ sign 5 size=1100,90 text=J._CARPENTER_&_SON margin=.02
//@ sign 6 size=900,90 text=THIS_SIDE_UP margin=.02
#include "core.glsl"
#include "march.glsl"
#include "lamp.glsl"
const int OAKB=1,PINEB=2,DARKB=3,REDB=4,IRONM=5,BRASSM=6,ROPEM=7,NOTICE=8,GLASS=9,DIAL=10,FUR=11,JAR=12,PETAL=13,STEM=14,
          SLOT=15,PLATEM=16,MAKER=17,DECK=18,LIP=19,TENON=20,SHINE=21,CRATE=22,PATCH=23,LABEL=24,EDGEB=25;
const float TH=.3665,XP=.8926;       // slope of the deck, middle of a side panel
float DD,YY,SY,ZF,YB,LEN,LOW;        // lens: distance, height. screen middle. deck: front, back height, length, foot of the lip
const float ZB=-.14;                 // back of the deck
void setup(){
    bool tall=ARG==1;
    DD=tall?23.1651:11.2054;YY=tall?5.8428:2.4768;SY=tall?.435:.17133;ZF=tall?-1.5425:-.814;YB=tall?-.1442:-.4004;
    LEN=(ZB-ZF)/cos(TH);LOW=(tall?-1.283:-1.034)-SY;
}
vec2 pic(vec3 p){float s=DD/(DD+p.z);return vec2(p.x*s,YY+(p.y-YY)*s-SY);}
vec3 flat3(vec3 p,float z){float s=DD/(DD+z);return vec3(p.x*s,YY+(p.y-YY)*s-SY,p.z-z);}
float high(float y,float z){return YY+(y+SY-YY)*(DD+z)/DD;}                        // back from the picture to metres
float slope(float z){return YB-tan(TH)*(ZB-z);}                                  // height of the deck
float arch(float x){x/=.70;return (ARG==1?.742:.752)+.066*(1.-x*x);}                           // top of the red board
const vec2 LAMPAT=vec2(.835,.70);

// Quieter grain than lamp.glsl has: few lines, each swelling and running out to a point.
float lines(vec2 p,float seed,float gap,float much){
    p+=seed*vec2(3.7,1.3);float w=p.y/gap+1.6*(noise(vec2(p.x*1.7,p.y*7.))-.5)+.5*(noise(vec2(p.x*6.,p.y*25.))-.5),i=floor(w);
    float wide=(.07+.24*hash(i*1.7+3.))*smoothstep(1.-much,1.25-much,noise(vec2(p.x*1.6+i*5.7,i*3.1)));
    return step(abs(fract(w)-.5),wide)*step(.045,wide);
}
// A board from a to b, its face at z, th thick. Sawn by hand, so no edge is quite straight.
void plank(vec3 q,vec2 a,vec2 b,float z,float th,float seed,int m,bool up){
    vec3 c=vec3((a+b)*.5,z+th*.5),h=vec3((b-a)*.5,th*.5);q-=c;
    q.xy+=.0035*(vec2(noise(q.y*9.+seed*7.),noise(q.x*9.+seed*5.))-.5);
    put(sdBox(q,h-.003)-.003,m,vec3(up?q.yx+c.yx:q.xy+c.xy,seed));
}
void nailAt(vec3 q,vec2 a,float z,float turn){q-=vec3(a,z);q.xy=rot(turn)*q.xy;put(sdBox(q,vec3(.0052,.0052,.004))-.0015,IRONM,q);}
void bentNail(vec3 q,vec2 a,vec2 b,float z){q.z-=z;put(sdCap(q,vec3(a,0),vec3(b,-.006),.0036),IRONM,q);q.xy-=b;put(sdBox(q+vec3(0,0,.006),vec3(.007,.0045,.004))-.001,IRONM,q);}

void lampModel(vec3 q){                      // q in the crest's plane, x mirrored
    vec3 l=q-vec3(LAMPAT.x,0,-.15);
    float b=sdBox(q-vec3(.80,.66,-.10),vec3(.13,.19,.16));if(b>.08){put(b,0,q);return;}
    float r=length(l.xz),y=l.y;
    // The bracket: a plate on the post, an arm, a curl under it.
    put(sdBox(q-vec3(.722,.555,-.028),vec3(.013,.052,.006))-.003,IRONM,q);
    put(sdCap(q,vec3(.722,.535,-.04),vec3(LAMPAT.x,.527,-.15),.0085),IRONM,q);
    put(length(vec2(length(l.xy-vec2(-.045,.494))-.024,l.z*.7))-.0065,IRONM,q);
    // Reservoir, collar, wheel.
    put(sdEll(l-vec3(0,.572,0),vec3(.060,.034,.060)),BRASSM,l);
    put(sdCyl(l-vec3(0,.538,0),.036,.006)-.003,BRASSM,l);
    put(sdCyl(l-vec3(0,.612,0),.027,.010)-.004,BRASSM,l);
    put(sdCap(l,vec3(0,.612,-.02),vec3(.044,.607,-.02),.0035),BRASSM,l);put(sdSphere(l-vec3(.046,.607,-.02),.009),BRASSM,l);
    // Chimney.
    float w=.024+.021*exp(-pow((y-.665)/.030,2.))+.004*smoothstep(.72,.80,y)+.007*smoothstep(.806,.818,y);
    put(max(r-w,max(.624-y,y-.818))*.7,GLASS,l);
    // Fluted reflector behind it.
    vec2 e=q.xy-LAMPAT;float R=length(e),a=atan(e.y,e.x);
    put(max(R-.088-.0035*cos(a*18.),abs(q.z+.03-.35*R*R)-.004)*.7,SHINE,vec3(a,R,0));
}
void crest(vec3 p){
    vec3 q=flat3(p,-.36);float b=sdBox(q-vec3(0,.64,.12),vec3(.95,.23,.42));if(b>.10){put(b*.9,0,q);return;}
    float ax=abs(q.x),sx=sign(q.x);
    // The name, carved through three planks under one arch.
    float j=.612+.004*sin(q.x*7.),k2=.716-.003*sin(q.x*9.),row=q.y<j?0.:q.y<k2?1.:2.;
    float face=.006*hash(row+3.)-.0045*exp(-pow(min(abs(q.y-j),abs(q.y-k2))/.0022,2.));
    put(max(max(ax-.705,.47-q.y),max(q.y-arch(q.x),abs(q.z-.02-face)-.02))*.8,REDB,vec3(q.xy,row));
    // Its frame: a steamed hoop on top, posts at the ends.
    float ah=(q.y-arch(q.x)-.012)/sqrt(1.+.07*ax*ax);
    put(max(max(abs(ah)-.017,ax-.735),abs(q.z)-.026)-.002,OAKB,vec3(q.x,ah,51.));
    vec3 e=vec3(ax,q.yz);
    plank(e,vec2(.690,.47),vec2(.742,.786),-.030,.06,52.+sx,OAKB,true);
    nailAt(e,vec2(.716,.765),-.031,.2*sx);
    // Lamp bays and the box behind.
    plank(e,vec2(.742,.47),vec2(.928,.742),.006,.03,54.+sx,DARKB,true);
    put(sdBox(q-vec3(0,.60,.24),vec3(.922,.142,.215))-.002,OAKB,vec3(q.x,q.z,56.+floor((q.z+.02)/.14)));
    plank(e,vec2(.742,.735),vec2(.944,.758),-.022,.10,57.+sx,OAKB,false);
    // The beam along the bottom: good oak, then the end of a crate.
    plank(q,vec2(-.946,.4316),vec2(.232,.486),-.040,.08,61.,OAKB,false);
    plank(q,vec2(.236,.4322),vec2(.946,.4815),-.034,.08,62.,CRATE,false);
    nailAt(q,vec2(.212,.470),-.042,.3);nailAt(q,vec2(.212,.447),-.042,.1);nailAt(q,vec2(.258,.468),-.036,.5);nailAt(q,vec2(.259,.446),-.036,0.);
    nailAt(q,vec2(.925,.468),-.036,.2);bentNail(q,vec2(.924,.446),vec2(.902,.438),-.037);
    nailAt(q,vec2(-.925,.470),-.042,.1);nailAt(q,vec2(-.925,.446),-.042,.4);
    put(sdBox(q-vec3(-.13,.459,-.043),vec3(.205,.0185,.002))-.002,MAKER,q-vec3(-.13,.459,0));
    lampModel(e);
}
void frame(vec3 p){
    vec3 q=flat3(p,-.10);vec2 u=pic(p);float k=sat(-p.z/.10);
    // Heavy frame. The hole follows the line of sight, so its inner edge is the exact rectangle.
    float hole=max(abs(u.x)-.78-.022*k,max(u.y-.39-.030*k,-u.y-.39-.016*k));
    float box=sdBox(q-vec3(0,.02,.06),vec3(.886,.445,.06));
    float d=max(box,-hole*.96);bool side=abs(u.x)-.78-.022*k>max(u.y-.39-.03*k,-u.y-.39-.016*k);
    bool in_=-hole*.96>box-.0005;
    put(d,in_?PINEB:OAKB,side?vec3(q.yx,71.+sign(q.x)+(in_?3.:0.)):vec3(q.xy,81.+sign(q.y)+(in_?3.:0.)));
    vec3 e=vec3(abs(q.x),q.yz);float sx=sign(q.x);
    put(sdBox(q-vec3(.852,.190,0),vec3(.034,.017,.004))-.001,IRONM,q);nailAt(q,vec2(.832,.190),-.006,.3);nailAt(q,vec2(.862,.190),-.006,.1);
    // Tenons with wedges, pegs.
    put(sdBox(e-vec3(.845,.285,0),vec3(.026,.012,.007))-.001,TENON,vec3(e.xy-vec2(.845,.285),sx));
    put(sdBox(e-vec3(.845,-.345,0),vec3(.026,.012,.007))-.001,TENON,vec3(e.xy-vec2(.845,-.345),sx));
    put(sdCyl((e-vec3(.845,.255,0)).xzy,.0065,.006),TENON,vec3(9));put(sdCyl((e-vec3(.845,-.315,0)).xzy,.0065,.006),TENON,vec3(9));
}
void panels(vec3 p){
    float y=p.y-SY,z=p.z,x=abs(p.x);
    float d1=-z-.155,d2=max((p.y-slope(z)-.050)*cos(TH),ZF-z-.01),d3=max(.40-y,-z-.335);
    float d=smin(smin(d1,d2,.30),d3,.16);
    d=smax(d,max(p.y-high(.752,-.335),z-.08),.05);d=max(d,LOW+.04-pic(p).y);
    float s=max(abs(x-XP)-.0205,d);
    put((s-.002)*.85,EDGEB,vec3(d1<d2?y:-z*1.1-.4,x-XP,91.+sign(p.x)));
    if(p.x>0.)put(max(s-.006,abs(y-.185)-.017)*.85,IRONM,p);
}
void ropes(vec3 p){                         // the left panel is laced to the frame through holes
    vec3 q=flat3(p,-.15);float b=sdBox(q-vec3(-.862,.06,0),vec3(.08,.12,.08));if(b>.05){put(b,0,q);return;}
    float yy=q.y-.10+.10*(q.x+.86),i=clamp(floor(yy/.0215+.5),-2.,2.),v=yy-i*.0215;
    vec2 g=vec2(q.x+.880,q.z-.03);float s=sdBox(g,vec2(.050,.034)-.016)-.016;
    float along=(abs(g.x)<.040?q.x:q.x+g.y);
    put((length(vec2(s-.004,v))-.0112)*.8,ROPEM,vec3(along,v,i));
    float e=sdBez(q,vec3(-.842,.062,-.014),vec3(-.826,.01,-.02),vec3(-.846,-.045,-.012),.0095,.0100+.003*noise(q.x*300.));
    put(e*.8,ROPEM,vec3(q.y,q.x+.84,7.));
}
void strip(vec3 p){
    vec3 q=flat3(p,ZB);float b=sdBox(q-vec3(0,-.52,0),vec3(.90,.13,.05));if(b>.10){put(b*.9,0,q);return;}
    plank(q,vec2(-.886,-.500),vec2(.886,-.420),.000,.05,31.,DARKB,false);
    plank(q,vec2(-.886,-.566),vec2(.300,-.502),.004,.05,32.,DARKB,false);
    plank(q,vec2(.303,-.566),vec2(.886,-.502),-.002,.05,33.,DARKB,false);
    plank(q,vec2(-.886,-.640),vec2(.886,-.568),.001,.05,34.,DARKB,false);
    plank(q,vec2(-.886,-.4255),vec2(.886,-.4075),-.022,.07,35.,OAKB,false);
    // The notice. It hangs from two nails, not quite level.
    vec3 n=q-vec3(-.022,-.517,0);n.xy=rot(-.016)*n.xy;
    plank(n,vec2(-.436,-.092),vec2(.436,.092),-.024,.018,36.,NOTICE,false);
    nailAt(n,vec2(-.414,.070),-.025,.2);bentNail(n,vec2(.414,.072),vec2(.398,.054),-.027);
    // One ox power.
    vec3 g=q-vec3(-.772,-.512,0);float r=length(g.xy);
    put(sdTorus((g-vec3(0,0,-.022)).xzy,.071,.0095),BRASSM,g);put(sdCyl((g-vec3(0,0,-.008)).xzy,.071,.012),DIAL,g);
    put(sdBox(g-vec3(.183,0,-.006),vec3(.083,.066,.004))-.002,PLATEM,g-vec3(.183,0,0));nailAt(g,vec2(.110,.056),-.011,.1);nailAt(g,vec2(.256,.055),-.011,.4);
    // Insert pelt.
    vec3 s=q-vec3(.578,-.514,0);
    plank(s,vec2(-.118,-.084),vec2(.118,.084),-.018,.016,38.,LABEL,false);
    float sl=sdBox(s.xy+vec2(0,.050),vec2(.080,.0085));
    put(max(max(sdBox(s-vec3(0,-.050,-.010),vec3(.094,.020,.012))-.002,-sl),-.1),IRONM,s);
    put(sdBox(s-vec3(0,-.050,-.016),vec3(.090,.016,.004)),SLOT,s);
}
float lipTop(float x){float y=pic(vec3(0,slope(ZF),ZF)).y+.004;
    return y-.010*exp(-pow((x+(ARG==1?.54:.53))/.13,2.))-.010*exp(-pow((x-(ARG==1?.46:.37))/.20,2.));}
void deck(vec3 p){
    vec3 o=p-vec3(0,YB,ZB);float l=-o.y*sin(TH)-o.z*cos(TH),h=o.y*cos(TH)-o.z*sin(TH);
    float b=max(h-.02,abs(p.x)-1.);if(b>.25){put(b,0,p);return;}
    const float seam[7]=float[7](-.655,-.402,-.196,.052,.268,.476,.690);
    float i=0.,g=9.;for(int k=0;k<7;k++){float x=p.x-seam[k]-.004*sin(l*5.+float(k)*2.);i+=step(0.,x);g=min(g,abs(x));}
    float top=h+.003*hash(i+2.)+.004*exp(-g*g/.000006);
    put(max(max(top,-h-.05),max(abs(p.x)-XP+.02,max(-l-.03,l-LEN)))*.9,DECK,vec3(l,p.x,i));
    float ln=min(abs(l-.045),abs(l-LEN+.045));if(h<.03)put(max(max(abs(g-.028),ln)-.0052,abs(h)-.006),IRONM,p);
    vec3 a=vec3(p.x+.775,l-LEN+.125,h);a.xy=rot(.14)*a.xy;put(sdBox(a,vec3(.052,.056,.0055))-.001,PATCH,a);
    vec2 af=abs(a.xy)-vec2(.041,.045);put(length(vec3(af,h-.006))-.0055,IRONM,p);
    // The lip. Hands have worn two hollows in it.
    float s=DD/(DD+ZF-.03);vec3 q=flat3(p,ZF-.03);float top2=lipTop(q.x);
    vec3 c=vec3(0,(top2+LOW)*.5,.04);vec3 hh=vec3(.992,(top2-LOW)*.5,.04);
    float lip=sdBox(q-c,hh-.014)-.014;put(lip*.9,LIP,vec3(q.xy,17.));
    float ends=.905-abs(q.x);put(max(max(lip-.005,ends),-lip-.02)*.9,IRONM,vec3(q.xy,7));
    vec3 e=vec3(abs(q.x),q.y,q.z);float m=(top2+LOW)*.5;
    nailAt(e,vec2(.925,m+.030),-.006,.2);nailAt(e,vec2(.925,m-.035),-.006,.6);nailAt(e,vec2(.970,m),-.006,.1);
}
float tail(vec2 v,float t){float y=clamp(v.y,-.768,-.64);return length(v-vec2(.012*sin((y+.64)*-24.),y))-mix(.017,.029,ease(t*1.6))*(1.-.75*ease(.80,1.06,t));}
void things(vec3 p){
    vec3 q=flat3(p,-.20);float b=sdBox(q-vec3(.70,-.46,0),vec3(.23,.30,.14));if(b>.10){put(b*.9,0,q);return;}
    // The back half of a raccoon, going in. It hangs from the slot and lies on the deck.
    vec2 v=pic(p)-vec2(.590,0);float bend=smin((p.y-slope(p.z))*cos(TH),-p.z-.160,.03),t=sat((-.645-v.y)/.138);
    float hide=sdLimb(v,vec2(0,-.545),vec2(0,-.630),.060,.044),ax=abs(v.x);
    hide=smin(hide,sdLimb(vec2(ax,v.y),vec2(.036,-.628),vec2(.084,-.683),.017,.0125),.022);
    hide=smin(hide,tail(v,t),.010)-.0045*abs(fract(v.y*70.+ax*30.)-.5)-.002*noise(v*160.);
    put(max(max(hide,v.y+.566),abs(bend-.008)-.006)*.62,FUR,vec3(v,t));
    // Ida's jar.
    vec3 j=q-vec3(.802,-.655,-.02);float r=length(j.xz),n=.046-.012*smoothstep(.098,.122,j.y);
    put(max(r-n,abs(j.y-.070)-.070)*.8-.003,JAR,j);put(sdTorus(j-vec3(0,.139,0),.035,.005),JAR,vec3(j.xy,1.));
    vec3 f=vec3(.848,-.285,-.03);
    put(sdBez(q,vec3(.797,-.60,-.02),vec3(.785,-.42,-.03),f+vec3(-.004,-.02,.012),.0042,.0036),STEM,q);
    put(max(sdLimb(q.xy,vec2(.795,-.455),vec2(.752,-.425),.010,.001),abs(q.z+.026)-.003),STEM,q);
    put(max(sdLimb(q.xy,vec2(.797,-.415),vec2(.838,-.392),.010,.001),abs(q.z+.026)-.003),STEM,q);
    vec3 g=q-f;g.xy=rot(.25)*g.xy;float an=atan(g.y,g.x),k6=TAU/7.,i=floor(an/k6+.5),da=an-i*k6,R=length(g.xy),ln=.052+.007*(hash(i+4.)-.5);
    vec2 e=R*vec2(cos(da),sin(da));
    put(max(sdLimb(e,vec2(.014,0),vec2(ln-.011,0),.005,.0118),abs(g.z+.10*R-.004*hash(i))-.0025)*.7,PETAL,vec3(e,i));
    put(sdEll(g+vec3(0,0,.004),vec3(.0145,.0145,.010)),BRASSM,g);
}
int tone(float l){return tone(l,.5,0.);}
void scene(vec3 p){crest(p);frame(p);panels(p);ropes(p);strip(p);deck(p);things(p);}

// An ox from the front, 1 is half his height. For the dial.
float oxHead(vec2 v){
    v.x=abs(v.x);float d=sdLimb(v,vec2(0,.12),vec2(0,-.62),.30,.20);
    d=min(d,sdLimb(v,vec2(0,-.66),vec2(.08,-.66),.20,.18));
    d=min(d,sdLimb(v,vec2(.30,.10),vec2(.66,.00),.10,.05));
    d=min(d,sdLimb(v,vec2(.15,.32),vec2(.62,.42),.12,.10));return min(d,sdLimb(v,vec2(.62,.42),vec2(.86,.92),.10,.015));
}
// Letters a child scratches with a nail: straight strokes only.
float scratch(vec2 v){
    float d=9.;
    #define S(a,b,c,e) d=min(d,sdSeg(v,vec2(a,b),vec2(c,e)));
    S(.52,3.00,.46,2.12)                                                        // I
    S(.22,1.92,.26,1.06) S(.20,1.92,.60,1.86) S(.60,1.86,.82,1.52) S(.82,1.52,.66,1.18) S(.66,1.18,.24,1.06)              // D
    S(.10,.02,.50,.90) S(.50,.92,.88,.00) S(.24,.34,.76,.30)                    // A
    v=v*1.25+vec2(.02,2.45);
    S(.30,2.00,.33,1.10)
    S(.84,2.02,.62,1.78) S(.62,1.78,.96,1.36) S(.96,1.36,.78,1.12) S(.78,1.12,.60,1.38) S(.60,1.38,1.00,1.80) S(1.00,1.80,.84,2.02)
    S(.44,.90,.14,.32) S(.14,.32,.60,.34) S(.46,.62,.44,-.02)
    S(.98,.90,.76,.66) S(.76,.66,1.12,.24) S(1.12,.24,.94,.00) S(.94,.00,.76,.26) S(.76,.26,1.14,.68) S(1.14,.68,.98,.90)
    return d;
}
vec4 paint(vec2 at){
    setup();vec2 uv=screen(at),u=uv-vec2(0,SY);
    if(abs(u.x)<.78&&abs(u.y)<.39){EDGE=-400.;return vec4(hex(0x050403),1);}
    vec3 ro=vec3(0,YY,-DD),rd=view(uv,DD,vec2(0,-YY));float t=walk(ro,rd,DD-2.,DD+1.2);
    if(t<0.){EDGE=-800.;return vec4(0);}
    vec3 p=ro+rd*t;int m=M;vec3 q=Q,n=normal(p,.0008);
    vec3 K=vec3(-3.3,SY+3.3,-2.6);float L=.07+2.0*lamp(p,n,K,4.2);
    EDGE=float(m)*10.+p.z*7.;float b=noise(q.xy*vec2(7.,60.)+q.z);
    // Pools of the two oil lamps on the crest.
    float pool=0.;if(u.y>.425&&p.z<-.18){vec2 e=vec2(abs(u.x),u.y)-LAMPAT;float R=length(e*vec2(1.,1.15))+.012*(noise(u*16.)-.5);pool=step(R,.25)+step(R,.47);}
    vec3 c=vec3(1,0,1);
    float gr=m==IRONM?0.:lines(q.xy,q.z,.0165,m==REDB?.40:.52),bright=.90+.22*hash(q.z*3.1+.7);
    if(m==OAKB){EDGE+=fract(q.z*.37)*4.;int k=tone(L*bright*(abs(q.z-76.)<9.?.80:1.05),b,.12)+int(pool>1.);c=under(OAK,k-int(gr)*int(k>0));}
    if(m==DARKB){EDGE+=fract(q.z*.37)*4.;int k=min(tone(L*bright*.8,b,.12),2)+int(pool);c=under(OAK,k-int(gr)*int(k>0));}
    if(m==PINEB){EDGE+=fract(q.z*.37)*4.;int k=tone(L*bright*1.02,b,.12);if(q.z>81.5&&q.z<88.&&q.y>.2)k=0;c=under(PINE,k-int(gr)*int(k>0));}
    if(m==PINEB&&q.z>70.&&q.z<88.){float k=sat(-p.z/.10);if(k>.16&&k<.62){bool dim=q.z<74.||q.z>82.&&q.z<86.&&u.y>0.;c=under(BRASS,q.z>82.&&u.y>0.?0:dim?1:clamp(tone(L*1.3),1,3));}}
    if(m==EDGEB){int k=tone(L*1.1,b,.12)+int(pool);bool bare=noise(q.xy*vec2(9.,55.)+q.z)>.80;c=bare?under(PINE,k):under(BARN,k-int(gr)*int(k>1));}
    if(m==REDB){
        EDGE+=q.z;int k=clamp(tone(L*.95,b,.10),0,2)+int(pool);
        vec2 w=vec2(q.x/1.27+.5,0);float lo=.522,hi=arch(q.x)-.048;w.y=(hi-q.y)/(hi-lo);
        float e=.0018,cc=carve(0,w);
        c=under(BARN,k-int(gr)*int(k>1));
        float rim=min(min(.690-abs(q.x),(arch(q.x)-q.y)),q.y-.486);
        if(abs(rim-.018)<.0028)c=under(PAPER,1+int(pool>0.));
        if(cc<.012&&cc>=0.)c=under(BARN,0);
        if(cc<0.){vec2 cut=vec2(.0085/1.27,.0105/(hi-lo));
            c=carve(0,w-cut)>0.?under(BARN,pool>1.?1:0):carve(0,w+cut*.42)>0.?under(PAPER,4):under(PAPER,pool>0.?4:3);}
    }
    if(m==CRATE){int k=tone(L*1.05,b,.12)+int(pool>1.);k-=int(gr);c=under(PINE,k);vec2 w=1.-vec2((q.x-.300)/.41,(.477-q.y)/.040);if(carve(6,w)<0.)c=under(OAK,k-2);}
    if(m==IRONM)c=under(IRON,max(tone(L*1.15),1));
    if(m==BRASSM)c=cel(BRASS,max(L*1.15,u.y>.425?.12+.75*sat(dot(n,normalize(vec3(-.5,.75,-.6)))):0.));
    if(m==SHINE){int k=3+int(step(.5,fract(q.x*18./TAU)))-int(step(.074,q.y));c=under(BRASS,k);if(q.y<.052)c=FLAME;}
    if(m==GLASS){
        vec2 f=q.xy-vec2(0,.652);float w=.024+.021*exp(-pow((q.y-.665)/.030,2.)),fl=length(vec2(f.x+.12*max(f.y,0.)*sin(f.y*40.),f.y<0.?f.y:f.y*.40))-.0165;
        c=q.y>.766+.10*q.x?under(BRASS,2):FIRE;if(length(vec2(f.x*1.35,f.y*.62-.004))<.040)c=under(BRASS,4);
        if(abs(q.x+w-.0085)<.0022&&q.y<.800)c=vec3(1,.95,.8);if(fl<0.)c=hex(0xfffdf2);if(length(vec2(f.x,f.y+.013))<.0060)c=FIRE;
    }
    if(m==ROPEM){EDGE+=q.z*2.;float st=fract((q.x+q.y*.9)/.0165);int k=tone(L*1.1);c=under(ROPE,st<.16?0:k-int(st>.72));}
    if(m==NOTICE){
        int k=clamp(tone(L*1.75,b,.05),1,3);c=under(PAPER,k);if(gr>.5&&k>1)c=under(PAPER,k-1);
        float fr=min(.436-abs(q.x),.092-abs(q.y));if(abs(fr-.0125)<.0024)c=hex(NIGHT[1]);
        if(carve(1,vec2((q.x+.010)/.765+.5,(.069-q.y)/.070))<0.||carve(2,vec2((q.x+.010)/.765+.5,(-.011-q.y)/.055))<0.)c=hex(NIGHT[1]);
        for(int i=0;i<2;i++){                    // somebody did
            vec2 h=q.xy-(i<1?vec2(.399,.006):vec2(.406,-.054));float R=length(h),a=atan(h.y,h.x),big=i<1?1.:.82;
            if(R<big*(.0205+.0065*sin(a*4.+1.)*sin(a*3.+float(i)*2.))||(i<1&&h.x>0.&&abs(h.y-.10*h.x)<.0026))c=under(PINE,1);if(R<big*.0125)c=hex(NIGHT[0]);}
    }
    if(m==LABEL){int k=clamp(tone(L*2.0,b,.05),1,3);c=under(PINE,k-int(gr));if(carve(4,vec2(q.x/.196+.5,(.072-q.y)/.084))<0.)c=under(OAK,0);}
    if(m==PLATEM){int k=clamp(tone(L*1.75),1,3);c=under(BRASS,k);if(carve(3,vec2(q.x/.142+.5,(.0555-q.y)/.111))<0.)c=hex(NIGHT[1]);}
    if(m==MAKER){int k=clamp(tone(L*1.3),1,3);c=under(BRASS,k);if(carve(5,vec2(q.x/.385+.5,(.0155-q.y)/.031))<0.)c=hex(NIGHT[1]);}
    if(m==DIAL){
        c=under(PAPER,clamp(tone(L*1.3),1,4));float r=length(q.xy),a=atan(q.x,q.y);          // 0 at the top, + to the right
        float tk=abs(fract(a/.42+.5)-.5)*.42*r;if(abs(a)<2.2&&r>.047&&r<.059&&tk<.0018)c=hex(NIGHT[1]);if(abs(a)<2.12&&abs(r-.060)<.0014)c=hex(NIGHT[1]);
        if(oxHead((q.xy+vec2(0,.013))/.043)<0.)c=hex(NIGHT[2]);
        vec2 nd=rot(-1.62)*q.xy;if(nd.y>.024&&nd.y<.056&&abs(nd.x)<.0065*(.056-nd.y)/.032)c=under(BARN,3);
    }
    if(m==FUR){int k=clamp(tone(L*1.35,noise(q.xy*vec2(150.,40.)),.2),1,3);float x=abs(q.x);bool rear=q.z>.16&&tail(q.xy,q.z)<.006;
        bool ring=q.z>.86||rear&&fract(q.z*4.4+.10*abs(fract(q.x*60.)-.5)+.42)>.5;
        if(ring)c=under(OAK,k-2);else if(rear)c=under(ROPE,k);
        else{k-=int(x<.015+.004*sin(q.y*190.));c=under(OAK,k);float tuft=fract(q.y*48.+3.*noise(q.x*40.));if(tuft<.13&&noise(q.xy*vec2(60.,46.))>.60)c=under(OAK,k-1);}}
    if(m==JAR){int k=1;if(q.z>.5)c=under(GREEN,3);else{if(q.y<.075)k=2;if(q.x<-.024&&q.x>-.036)k=4;if(q.x>.032)k=3;c=under(GREEN,k);if(abs(q.x+.002-.03*(q.y-.05))<.004)c=under(GREEN,0);if(abs(q.y-.075)<.002)c=under(GREEN,3);}}
    if(m==PETAL){EDGE+=q.z;c=under(PAPER,L>.3?4:2);if(abs(q.y)<.0012&&q.x<.034)c=under(PAPER,2);}
    if(m==STEM)c=under(GREEN,L>.3?3:1);
    if(m==SLOT)c=hex(NIGHT[0]);
    if(m==TENON){if(q.x>5.)c=under(PINE,L>.3?3:1);else c=abs(q.x+.35*q.y)<.0035?under(OAK,0):under(PINE,L>.3?3:2);}
    if(m==DECK){EDGE+=fract(q.z*.37)*4.;int k=clamp(tone(L*1.28*(.94+.12*hash(q.z+5.)),b,.10),0,3);if(q.z>6.5)k--;c=under(PINE,k-int(lines(q.xy*vec2(.8,1.),q.z+3.,.022,.50)));}
    if(m==DECK){vec2 e=vec2(q.x-LEN+.13,q.y-.80)/vec2(.026,.017);e*=1.+.12*(noise(e*1.3)-.5);float R=length(e);
        if(R<3.3&&(abs(R-2.0)<.13||abs(R-2.95)<.11))c=under(PINE,1);if(R<1.42)c=under(OAK,2);if(R<1.)c=length(e+vec2(.18,.18))>.95?under(OAK,1):hex(NIGHT[0]);}
    if(m==DECK&&q.z<.5){float a=q.x-LEN+.125,e=(q.y+.775+.14*a)/.017,i=floor(e)+step(a,0.)*9.;            // splinters round the patch, along the grain
        if(abs(e)<2.4&&abs(a)<.052+(.012+.034*hash(i+2.))*(1.-2.*abs(fract(e)-.5-.2*(hash(i)-.5))))c=under(OAK,1);}
    if(m==PATCH){int k=clamp(tone(L*1.2),1,3);if(q.x+.7*q.y>.052+.006*sin(q.y*70.))k++;c=under(IRON,k);}
    if(m==LIP){int k=tone(L*1.1,b,.12);
        float y=(q.y-lipTop(q.x))/.042;vec2 e=vec2((q.x-(ARG==1?.46:.37))/.23,y),e2=vec2((q.x+(ARG==1?.54:.53))/.15,y);
        bool worn=min(length(e),length(e2))+.12*(b-.5)<1.;c=under(OAK,worn?max(k,2)+1:k-int(gr));}
    // Ida was here.
    if(m==OAKB){float s=scratch((u-vec2(.810,-.09))/.066);if(s<.066&&u.x>0.)c=under(PINE,3);}
    return vec4(c,1);
}
