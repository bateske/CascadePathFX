// THE JOURNAL, landmarks 9 to 17. Nine still plates, 128x32, one above each camp story.
// Plates 11 and 13 are modelled in the round, and the lens saw most of 14 and 17 too.
// The others, the mother in 14 and the girl in 17 are drawn with the burin, in pixels.
//@ loop letters-west frames=9 size=128,32 loop=0 fps=1 sharp=.7 hold=0 crumb=5 key=-.7,.7
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "faces.glsl"
#include "beasts.glsl"
#ifdef ONLY
#define PLATE(n) (ONLY==n)
#else
#define PLATE(n) (FRAME==n)
#endif
const int SKIN=80,LINEN=81,WOOL=82,DEAL=83,SOOT=84,BLAZE=85,ROCK=86,PAPER=87,LOCKS=88,SERGE=89;

// ---- the camera, the lamp ----------------------------------------------
float NIB=.04;                          // how thick the pen is on lashes, brows and lips
Cam CAM;vec3 LAMP;float REACH=0.;       // REACH 0: LAMP is a direction. Else a point, and how far it carries
// mid lands on pixel m (counted from the top left). ppu pixels to a unit of ten centimetres.
void set(vec3 mid,vec2 m,vec3 look,float dist,float ppu){
    NIB=max(.03,.62/ppu);look=normalize(look);CAM=lens(mid-look*dist,mid,dist*ppu*PIX);
    vec2 o=vec2(m.x-64.,16.-m.y)/ppu;CAM.ro-=CAM.r*o.x+CAM.u*o.y;
}
float SKY=0.;                           // paper behind everything, or ink
bool WORD=false;                        // there is writing on the paper
vec2 px;                                // this sample in pixels, x right, y down
vec2 spot(vec3 p){vec3 s=toScreen(CAM,p);return vec2(64.,16.)+vec2(s.x,-s.y)/PIX;}

// ---- the burin -----------------------------------------------------------
// Faces and figures drawn straight on the block with flowing curves. Everything is
// in pixels from the top left corner, y down. shape() is a closed contour through
// the points (name one twice for a corner), stroke() an open cut that swells from
// w0 through w to w1.
float INKED;                                               // what has been cut so far, 1 is paper
vec2 spline(vec2 a,vec2 b,vec2 c,vec2 d,float t){return b+.5*t*(c-a+t*(2.*a-5.*b+4.*c-d+t*(3.*(b-c)+d-a)));}
#define BURIN(N) \
float shape(vec2 v,vec2 P[N]){\
    float d=1e6,s=1.;vec2 a=P[0];\
    for(int i=0;i<N*6;i++){\
        int k=i/6;vec2 b=spline(P[(k+N-1)%N],P[k],P[(k+1)%N],P[(k+2)%N],float(i%6+1)/6.),e=b-a,w=v-a;\
        d=min(d,len2(w-e*sat(dot(w,e)/max(dot(e,e),1e-6))));\
        if((a.y>v.y)!=(b.y>v.y)&&v.x<a.x+e.x*(v.y-a.y)/e.y)s=-s;\
        a=b;\
    }\
    return s*sqrt(d);\
}\
float stroke(vec2 v,vec2 P[N],float w0,float w,float w1){\
    float d=1e6;vec2 a=P[0];const int n=(N-1)*6;\
    for(int i=0;i<n;i++){\
        int k=i/6;vec2 b=spline(P[max(k-1,0)],P[k],P[k+1],P[min(k+2,N-1)],float(i%6+1)/6.),e=b-a,q=v-a;\
        float h=sat(dot(q,e)/max(dot(e,e),1e-6)),u=(float(i)+h)/float(n);\
        d=min(d,length(q-e*h)-.5*mix(mix(w0,w,sat(u*2.)),w1,sat(u*2.-1.)));\
        a=b;\
    }\
    return d;\
}
BURIN(2) BURIN(3) BURIN(4) BURIN(5) BURIN(6) BURIN(7) BURIN(8) BURIN(9) BURIN(10) BURIN(11) BURIN(12)
BURIN(13) BURIN(14) BURIN(15) BURIN(16) BURIN(17) BURIN(18) BURIN(19) BURIN(20) BURIN(21) BURIN(22) BURIN(23) BURIN(24)
void lay(float d,float tone){if(d<0.)INKED=tone;}
void lay(float d,float tone,float key){if(d<key)INKED=1.-tone;if(d<0.)INKED=tone;}
float ring(vec2 v,vec2 c,vec2 r,float w){vec2 q=v-c;float k=length(q/r);return abs(k*(k-1.)/max(length(q/(r*r)),1e-4))-w*.5;}
float egg(vec2 v,vec2 c,vec2 r,float a){vec2 q=rot(a)*(v-c);float k=length(q/r);return k*(k-1.)/max(length(q/(r*r)),1e-4);}
// A girl of seven, three-quarter face to the right. q from between her eyes, look moves
// them, joy is the corner of her mouth.
void girl(vec2 q,vec2 look,float joy){
    // hair: ink, with the light combed through it
    lay(shape(q,vec2[](vec2(-15.,3.),vec2(-15.,-6.),vec2(-10.,-13.),vec2(-1.,-16.5),vec2(8.,-15.),vec2(13.,-8.),vec2(13.,-1.),vec2(9.,6.),vec2(-9.,8.))),0.);
    lay(stroke(q,vec2[](vec2(1.,-16.),vec2(-6.,-13.4),vec2(-11.6,-7.),vec2(-13.6,1.)),.6,2.3,.6),1.);
    lay(stroke(q,vec2[](vec2(-6.,-17.),vec2(-12.,-12.),vec2(-16.,-4.)),.6,2.,.4),1.);
    lay(stroke(q,vec2[](vec2(4.,-15.6),vec2(9.6,-11.6),vec2(12.6,-5.)),.4,1.8,.4),1.);
    // face
    lay(shape(q,vec2[](vec2(-9.6,-6.),vec2(-5.,-9.6),vec2(2.2,-12.6),vec2(2.2,-12.6),vec2(6.4,-9.6),vec2(9.6,-5.4),vec2(10.4,-1.),vec2(12.2,4.),vec2(11.4,9.),vec2(7.6,12.6),vec2(2.4,14.4),vec2(-3.6,13.8),vec2(-9.8,10.4),vec2(-13.,5.),vec2(-11.6,-1.4))),1.);
    // eyes
    lay(stroke(q,vec2[](vec2(-9.2,1.),vec2(-5.2,-2.8),vec2(-.8,.4)),.9,2.,1.),0.);
    lay(stroke(q,vec2[](vec2(3.6,.2),vec2(7.,-2.6),vec2(10.,.8)),1.,1.9,.8),0.);
    vec2 a=q-vec2(-5.,1.3)-look,b=q-vec2(6.8,1.3)-look*.8;
    lay(length(a*vec2(1.,.88))-2.7,0.);lay(length(b*vec2(1.1,.88))-2.6,0.);
    a-=vec2(.9,-.9);b-=vec2(.8,-.9);
    if(max(abs(a.x),abs(a.y))<.8||max(abs(b.x),abs(b.y))<.8){INKED=1.;SPECK=1.;}
    // brows, the tip of a nose, a mouth
    lay(stroke(q,vec2[](vec2(-8.8,-4.6),vec2(-5.2,-6.4),vec2(-1.8,-5.6)),.6,1.3,.8),0.);
    lay(stroke(q,vec2[](vec2(4.4,-5.6),vec2(7.,-6.2),vec2(9.2,-4.4)),.8,1.2,.6),0.);
    float m=stroke(q,vec2[](vec2(2.,6.4),vec2(3.4,7.),vec2(4.8,6.2)),1.1,1.4,1.1);
    m=min(m,stroke(q,vec2[](vec2(-.4,10.6-joy),vec2(2.8,11.),vec2(5.8,10.4-joy)),.9,1.4,.9));
    if(m<0.){INKED=0.;SPECK=1.;}
    lay(shape(q,vec2[](vec2(-14.,-2.),vec2(-10.6,1.),vec2(-9.4,5.),vec2(-7.4,9.),vec2(-2.6,12.4),vec2(3.,13.6),vec2(3.,16.),vec2(-8.,16.),vec2(-14.,9.))),0.);
}
// A plait, strand over strand, from a down to b.
void plait(vec2 q,vec2 a,vec2 b,float w){
    vec2 d=b-a;float L=length(d);d/=L;q-=a;vec2 u=vec2(dot(q,vec2(-d.y,d.x)),dot(q,d));
    for(int i=0;i<6;i++){
        float y=float(i)*3.6+1.5,s=i%2==0?1.:-1.,r=w*(1.-.05*float(i));if(y>L)break;
        lay(egg(u,vec2(s*r*.25,y),vec2(r,2.4),-s*.6),1.,.9);
    }
}

// ---- hands -------------------------------------------------------------
// Bones worked out once in shoot(). In its own space the hand runs along +x from the
// wrist, the back is +y, the thumb is on +z. One unit is ten centimetres, like the heads.
struct Hand{vec3 at;mat3 R;float s,fat;vec3 j[20];};
Hand HA[3];int HANDS=0;
// curl: bend at the knuckle, then at the middle joint. x index .. w little. fan: radians to the thumb side.
Hand hand(vec3 at,vec3 along,vec3 back,float right,float s,float fat,vec4 c0,vec4 c1,vec4 fan,vec3 t1,vec3 t2,vec3 t3){
    Hand h;along=normalize(along);back=normalize(back-along*dot(back,along));
    h.at=at;h.R=mat3(along,back,cross(along,back)*right);h.s=s;h.fat=fat;
    vec3 k[4]=vec3[4](vec3(.98,.02,.30),vec3(1.03,.06,.09),vec3(.97,.03,-.13),vec3(.86,-.04,-.33));
    vec3 n[4]=vec3[4](vec3(.46,.28,.22),vec3(.51,.32,.23),vec3(.47,.30,.23),vec3(.37,.22,.20));
    for(int i=0;i<4;i++){
        float a=c0[i],f=fan[i];vec3 p=k[i];h.j[i*4]=p;
        for(int m=0;m<3;m++){p+=n[i][m]*vec3(cos(a)*cos(f),-sin(a),cos(a)*sin(f));h.j[i*4+m+1]=p;a+=m==0?c1[i]:c1[i]*.62;f*=.75;}
    }
    h.j[16]=vec3(.20,-.06,.24);h.j[17]=t1;h.j[18]=t2;h.j[19]=t3;return h;
}
float handAt(vec3 p,Hand h){
    p=(p-h.at)*h.R/h.s;
    float b=length(p-vec3(.8,-.2,0))-1.5;if(b>.4)return b*h.s;
    float f=h.fat;
    vec3 q=p-vec3(.54,.0,-.01);q.y+=.16*q.z*q.z;                          // the palm, arched across
    float d=length(max(abs(q)-vec3(.36,.02,.25-.05*q.x*-1.),0.))-.13*f;
    d=smin(d,sdLimb(p*vec3(1,1.15,1),vec3(-.9,.0,.0),vec3(.12,.0,.0),.27*f,.23*f),.18);
    d=smin(d,sdLimb(p,vec3(.18,-.12,.20),vec3(.52,-.15,.34),.17*f,.14*f),.10);
    d=smin(d,sdLimb(p,vec3(.16,-.12,-.20),vec3(.64,-.12,-.28),.15*f,.12*f),.10);
    float g=1e3;
    for(int i=0;i<5;i++){
        vec3 a=h.j[i*4],b1=h.j[i*4+1],c=h.j[i*4+2],e=h.j[i*4+3];
        float r=(i==3?.088:i==4?.125:.104)*f;
        if(i<4)d=smin(d,sdLimb(p,vec3(.30,.07,a.z*.45),a+vec3(-.04,.045,0),.055*f,.085*f),.06);   // tendon and knuckle
        float v=smin(sdLimb(p,a,b1,r*1.10,r*.98),sdLimb(p,b1,c,r*1.0,r*.90),.03);
        v=smin(v,sdLimb(p,c,e,r*.93,r*.80),.03);
        v=smin(v,length(p-b1)-r*1.07,.03);
        if(i<4)g=smin(g,v,.02);else d=smin(d,v,.09);
    }
    return smin(d,g,.07)*h.s*.92;
}
// A sleeve from the cuff a back to b, its folds dragged round the arm.
float cloth(vec3 p,vec3 a,vec3 b,float ra,float rb,float fold,float seed){
    vec3 d=normalize(b-a),q=p-a;float x=dot(q,d),L=length(b-a);
    vec3 u=normalize(cross(d,vec3(.13,.2,1.))),v=cross(d,u);float g=atan(dot(q,v),dot(q,u)),k=sat(x/L);
    float r=length(q-d*x)-mix(ra,rb,k);
    r+=fold*fcPart(vec2(g*1.1+x*1.5/ra*.4+seed,x*1.2/ra*.35+g*.4+seed));
    return smax(r*.75,abs(x-L*.5)-L*.5,.05);
}
#define HANDS_IN() for(int i=0;i<HANDS;i++)put(handAt(p,HA[i]),SKIN,p-HA[i].at);

// ---- heads the library does not have -------------------------------------
// Same space and light as faces.glsl. Shut eyes are one bold curve, so they still read at 25 pixels.
Face F,G;float TURN;vec3 AT;
const int GRAN=1,PA=3,BOY=4,CLERK=6;
void someone(vec3 p,Face f,int who){
    float bd=sdEll(p-vec3(-.1,-.4,0),vec3(1.7,2.3,1.7));
    if(bd>.6){put(bd,SOOT,p);return;}
    bool man=who==PA||who==CLERK,kid=who==BOY;
    vec3 h=fcHead(p,f,vec3(-.28,-1.05,0));float s=h.z<0.?-1.:1.;vec3 a=vec3(h.xy,abs(h.z));
    float d=man?fcJonahSkin(h,f):kid?fcIdaSkin(h,f):fcAdaSkin(h,f);
    vec3 at=man?vec3(.705,.0,.335):kid?vec3(.62,-.03,.345):vec3(.675,.0,.330);float r=kid?.235:.205;
    vec3 e=a-at;e.xz=rot(-.22)*e.xz;e.yz=rot(man?-.10:.08)*e.yz;
    if(f.lid>.9){
        d=smin(d,length((e+vec3(.03,-.02,0))*vec3(1,.9,.8))-r*1.12,.16);if(man)d=smin(d,sdLimb(a,vec3(.82,.14,.17),vec3(.88,-.26,.20),.075,.075),.14);          // a full lid, no socket to fill with ink
        float w=(e.z-.02)/(r*1.18),y=e.y+r*(.02+.48*(1.-w*w)-.10*w);                          // the lashes, drawn on the skin
        fcPut(d*.9,abs(w)<1.&&e.x>0.&&abs(y)<NIB*(1.25-.8*w*w)?FINK:man?FSKIN:FSOFT,h);
    }else{
        float up=mix((kid?.58:.44)+.5*f.gaze.y,-.40,f.lid),lo=mix(-.38+.35*f.gaze.y,-.44,f.lid*f.lid);
        d=fcLids(d,e,r,up,min(lo,up+.02),.05);
        fcPut(d*.9,man?FSKIN:FSOFT,h);
        fcBall(e,r,f.gaze,s,up,min(lo,up+.02),.034,f.lid);
    }
    float b=sdBez(a,vec3(.93,.19+.07*f.brow,.12),vec3(.96,.32+.07*f.brow,.34),vec3(.70,.20+.02*f.brow,.59),man?.070:.032,man?.04:.012);
    if(!man)b-=max(0.,NIB*.55-.03);
    fcPut(b*.8,man?FHAIR:FINK,h);
    if(who==CLERK)fcPut(sdBez(a,vec3(1.0,-.69,0),vec3(1.0,-.70,.16),vec3(.82,-.69,.32),max(NIB*.8,.03),.02),FINK,h);
    else if(man)fcPut(fcBeard(h,f.mouth),FHAIR,h-FDARK);
    else fcPut(sdBez(a,vec3(kid?.87:.955,kid?-.485:-.60,0),vec3(kid?.87:.955,kid?-.495:-.61,.10),vec3(kid?.785:.82,(kid?-.462:-.605)+.03*f.mouth,.20),max(NIB*.8,.03),.02),FINK,h);
    float c;vec3 dye=who==GRAN?vec3(0):FDARK;
    if(man)c=1e3;
    else if(kid){                                            // cut round a bowl, and slept on
        c=sdEll(h-vec3(-.14,.40,0),vec3(1.03,.86,.92));
        c=smin(c,sdEll(h-vec3(-.55,-.10,0),vec3(.50,.55,.70)),.2);
        c=smax(c,-(length((h-vec3(1.04,-.34,0))/vec3(.78,.92,.86))-1.)*.7,.06);
        c=smin(c,sdBez(h,vec3(-.55,1.1,.1),vec3(-.75,1.45,.1),vec3(-1.05,1.35,.12),.10,.02),.1);
    }else{                                                   // drawn back to a knot
        c=sdEll(h-vec3(-.12,.36,0),vec3(1.0,.84,.82));
        c=smin(c,sdEll(h-vec3(-.50,.0,0),vec3(.55,.55,.70)),.2);
        c=smax(c,-(length((h-vec3(1.02,-.24,0))/vec3(.80,.94,.72))-1.)*.7,.06);
        c=smin(c,sdEll(h-vec3(-1.16,-.02,0),vec3(.36,.38,.38)),.06);
    }
    c=smax(c,-(length((a-vec3(.04,-.20,.80))*vec3(1.,.8,1.))-.17),.06);
    if(c<.2){vec2 v=h.xy-vec2(-1.1,.0);c+=(man?.09:.075)*(man||kid?fcPart(vec2(h.x*3.8+h.y*1.9+h.z*1.5,h.y*.6-h.x*.3+5.)):fcPart(vec2(atan(v.y,v.x)*3.1+a.z*.6,length(v)*.7)));}
    fcPut(c*.75,who==GRAN?FHAIR:LOCKS,h-dye);
    if(who==PA||who==CLERK)fcPut(fcJonahHair(h,a),LOCKS,h-FDARK);
}

// ---- 9 Fort Bridger. My boy's still growing ----------------------------------
void draw0(vec2 v){
    INKED=0.;
    // her hair, white, drawn back from a parting to a knot
    lay(egg(v,vec2(5.4,8.),vec2(5.,6.2),.2),1.);
    lay(stroke(v,vec2[](vec2(3.,10.6),vec2(3.4,5.6),vec2(7.,5.6),vec2(6.6,9.)),.6,1.3,.6),0.);
    lay(shape(v,vec2[](vec2(8.6,19.),vec2(8.4,10.),vec2(10.6,2.),vec2(17.,-4.),vec2(34.,-4.),vec2(39.6,2.),vec2(40.4,9.),vec2(38.,12.),vec2(24.,14.))),1.,1.2);
    lay(stroke(v,vec2[](vec2(28.,-1.),vec2(18.,1.),vec2(12.6,7.),vec2(11.,14.)),.5,1.4,.5),0.);
    // her face
    lay(shape(v,vec2[](vec2(13.4,8.),vec2(19.,4.6),vec2(27.6,1.6),vec2(27.6,1.6),vec2(33.6,4.),vec2(37.2,8.4),vec2(37.4,14.),vec2(38.8,18.4),vec2(37.6,23.4),vec2(33.4,27.6),vec2(28.,30.),vec2(22.,29.4),vec2(15.4,25.),vec2(12.4,18.))),1.,1.2);
    lay(ring(v,vec2(19.6,13.6),vec2(4.7,4.3),1.1),0.);
    lay(ring(v,vec2(32.,13.6),vec2(4.1,4.3),1.1),0.);
    lay(stroke(v,vec2[](vec2(24.2,12.8),vec2(26.,11.8),vec2(27.9,12.8)),1.1,1.1,1.1),0.);
    lay(stroke(v,vec2[](vec2(16.8,13.2),vec2(19.8,15.2),vec2(22.6,13.6)),.9,1.7,.9),0.);
    lay(stroke(v,vec2[](vec2(29.6,13.4),vec2(32.2,15.2),vec2(34.8,13.2)),.9,1.7,.9),0.);
    lay(stroke(v,vec2[](vec2(28.,17.2),vec2(29.4,20.),vec2(27.2,20.8)),.6,1.2,1.),0.);
    lay(stroke(v,vec2[](vec2(20.8,23.2),vec2(25.6,25.6),vec2(32.6,23.2)),.9,1.7,.9),0.);
    // a sock for a giant
    lay(shape(v,vec2[](vec2(57.6,7.),vec2(57.6,7.),vec2(77.,7.),vec2(77.,7.),vec2(77.6,11.6),vec2(81.,14.8),vec2(92.,15.8),vec2(106.,15.8),vec2(116.,17.),vec2(123.,21.6),vec2(121.6,27.6),vec2(112.,30.6),vec2(90.,30.7),vec2(68.,30.6),vec2(59.,28.6),vec2(55.8,22.),vec2(57.,12.))),1.);
    for(int i=0;i<4;i++)lay(sdSeg(v,vec2(61.5+4.*float(i),6.),vec2(61.5+4.*float(i),12.))-.6,0.);
    lay(stroke(v,vec2[](vec2(56.,19.),vec2(64.,20.),vec2(69.,24.),vec2(69.6,31.)),1.3,1.5,1.3),0.);
    lay(stroke(v,vec2[](vec2(86.,14.),vec2(83.6,22.),vec2(86.,31.)),1.6,1.9,1.6),0.);
    lay(stroke(v,vec2[](vec2(94.,14.),vec2(91.6,22.),vec2(94.,31.)),1.6,1.9,1.6),0.);
    lay(stroke(v,vec2[](vec2(111.,14.4),vec2(107.6,22.6),vec2(111.,31.)),1.3,1.5,1.3),0.);
    // two needles through the top of it, and the wool
    lay(sdSeg(v,vec2(49.,8.6),vec2(77.,.6))-.75,1.);
    lay(sdSeg(v,vec2(86.,8.6),vec2(58.,.6))-.75,1.);
    lay(stroke(v,vec2[](vec2(77.,10.),vec2(85.,11.4),vec2(92.,12.4),vec2(100.,9.),vec2(108.,10.)),1.1,1.1,1.1),1.);
    lay(length(v-vec2(113.,7.))-6.4,1.,1.2);
    lay(stroke(v,vec2[](vec2(107.,5.),vec2(113.,5.4),vec2(118.,9.6)),.5,1.4,.5),0.);
    lay(stroke(v,vec2[](vec2(107.6,9.),vec2(112.,9.),vec2(115.4,12.4)),.5,1.4,.5),0.);
    lay(stroke(v,vec2[](vec2(111.,1.4),vec2(115.4,2.8),vec2(118.8,6.)),.5,1.3,.5),0.);
    INK=INKED;
}

// ---- 10 Soda Springs. Listen with your hands -----------------------------
void draw1(vec2 v){
    INKED=0.;
    // the warm rock, one clear line under all of him
    lay(shape(v,vec2[](vec2(-8.,24.),vec2(-2.,26.4),vec2(5.,28.),vec2(24.,28.4),vec2(60.,28.2),vec2(100.,28.4),vec2(120.,28.),vec2(126.,26.),vec2(136.,23.),vec2(136.,28.),vec2(122.,30.),vec2(64.,29.8),vec2(8.,30.),vec2(-8.,29.))),1.);
    // his waistcoat, only an edge of light along the top of it
    lay(stroke(v,vec2[](vec2(49.,14.),vec2(55.,8.),vec2(66.,4.4),vec2(78.,5.),vec2(90.,9.),vec2(100.,11.6),vec2(108.,12.6)),1.,2.2,.4),1.);
    // sleeve
    lay(shape(v,vec2[](vec2(43.,27.8),vec2(44.,21.),vec2(49.,16.),vec2(55.,15.),vec2(62.,17.4),vec2(74.,18.),vec2(85.,17.4),vec2(85.,17.4),vec2(85.6,27.2),vec2(85.6,27.2),vec2(72.,27.8))),1.);
    lay(stroke(v,vec2[](vec2(80.6,16.6),vec2(81.6,22.),vec2(80.8,28.)),1.1,1.3,1.1),0.);
    lay(stroke(v,vec2[](vec2(56.,16.),vec2(60.,19.4),vec2(68.,21.4)),1.,1.8,.4),0.);
    lay(stroke(v,vec2[](vec2(50.,26.),vec2(56.,23.6),vec2(63.,24.)),.4,1.6,.4),0.);
    // the hand that listens: thumb on the far side, little finger next to us
    lay(stroke(v,vec2[](vec2(90.,19.),vec2(98.,15.),vec2(105.,14.8)),4.4,3.6,2.6),1.);
    lay(stroke(v,vec2[](vec2(95.,19.),vec2(104.,17.8),vec2(112.,19.4),vec2(118.,21.6)),4.,3.4,2.4),1.,.9);
    lay(stroke(v,vec2[](vec2(95.,20.6),vec2(104.,20.4),vec2(114.,22.4),vec2(121.,25.)),4.,3.4,2.4),1.,.9);
    lay(stroke(v,vec2[](vec2(95.,23.),vec2(104.,23.6),vec2(112.,25.2),vec2(118.,27.2)),4.,3.4,2.4),1.,.9);
    lay(shape(v,vec2[](vec2(86.,18.6),vec2(91.,17.4),vec2(96.,17.),vec2(99.,19.),vec2(100.,22.),vec2(100.,26.),vec2(96.,27.6),vec2(86.,26.6))),1.);
    // his head, on its back: drawn upright, facing right, and laid down
    vec2 h=rot(-1.3)*(v-vec2(23.,16.));
    lay(max(v.y-27.2,shape(h,vec2[](vec2(-2.,-17.),vec2(4.,-16.),vec2(8.4,-12.5),vec2(10.2,-7.),vec2(11.8,-4.),vec2(11.4,-2.2),vec2(9.8,-.5),vec2(12.6,3.),vec2(16.4,6.8),vec2(15.6,8.6),vec2(12.,8.8),vec2(12.6,10.4),vec2(11.4,11.6),vec2(12.2,12.8),vec2(11.4,14.2),vec2(14.2,17.5),vec2(14.6,22.5),vec2(11.,26.6),vec2(7.,23.),vec2(1.,17.),vec2(-9.,12.),vec2(-12.,2.),vec2(-11.,-8.),vec2(-7.,-14.)))),1.);
    // what is left of his hair, dark round the ear
    lay(max(v.y-27.2,shape(h,vec2[](vec2(.4,2.),vec2(1.2,-2.4),vec2(-1.4,-5.4),vec2(-6.,-7.6),vec2(-14.,-6.4),vec2(-14.,3.),vec2(-11.,13.),vec2(-5.,17.),vec2(-1.4,11.6),vec2(.2,7.)))),0.);
    lay(stroke(h,vec2[](vec2(9.2,.6),vec2(6.8,3.2),vec2(2.8,1.8)),1.,2.2,.8),0.);                      // shut eye
    lay(stroke(h,vec2[](vec2(9.8,-4.6),vec2(6.8,-4.6),vec2(3.4,-2.8)),1.,1.7,.6),0.);                  // brow
    lay(stroke(h,vec2[](vec2(12.2,11.6),vec2(8.4,12.),vec2(5.2,8.6)),1.,1.8,.7),0.);                   // smile
    lay(shape(h,vec2[](vec2(-.6,8.6),vec2(-2.6,7.4),vec2(-5.4,5.2),vec2(-5.8,2.),vec2(-3.6,.6),vec2(-1.,2.4))),1.,.9);                                                 // ear
    lay(stroke(h,vec2[](vec2(-.4,4.6),vec2(-2.4,4.),vec2(-3.6,2.8)),1.,1.3,1.),0.);
    lay(stroke(h,vec2[](vec2(1.6,12.6),vec2(4.4,16.),vec2(8.6,17.2),vec2(12.6,16.)),.5,1.6,.8),0.);      // beard
    lay(stroke(h,vec2[](vec2(5.4,20.),vec2(9.6,21.4),vec2(12.4,24.6)),.4,1.6,.4),0.);
    INK=INKED;
}

// ---- 11 Fort Hall. They worked one yoke for years ---------------------------------
float SEEDA=0.,SEEDB=1.;vec3 HEADA=vec3(0),HEADB=vec3(0);
void scene2(vec3 p){
    vec3 q=(p-vec3(-17.6,0,0))*.1;
    D*=.1;bsHead=HEADA;ox(q,0.,OX_STAND,1.,SEEDA);
    q=(p-vec3(17.9,.4,-1.0))*.1;q.x=-q.x;bsHead=HEADB;ox(q,0.,OX_STAND,1.,SEEDB);
    D*=10.;
}
void plate2(){
    float z=5.1;
    bsPx=.1/z;SEEDA=1.6;SEEDB=.7;HEADA=vec3(.0,.70,0);HEADB=vec3(-.05,.62,.0);
    LAMP=vec3(-.2,14.,-9.);REACH=22.;
    set(vec3(.0,12.8,0),vec2(66,16),vec3(0,-.02,1.),60.,z);
}

// ---- 12 Snake River. She knows the cuffs she put on ----------------------
void draw3(vec2 v){
    INKED=0.;
    // the empty shirt, hung by its shoulders: one sleeve straight down, the other gone out to her
    lay(shape(v,vec2[](vec2(15.5,5.6),vec2(15.5,5.6),vec2(8.,11.),vec2(3.6,20.),vec2(1.,34.),vec2(10.,34.),vec2(13.,23.),vec2(14.,34.),vec2(44.,34.),vec2(44.,23.),vec2(52.,24.),vec2(61.,27.6),vec2(70.,29.4),vec2(80.,28.6),vec2(79.,18.8),vec2(69.,20.),vec2(59.,17.),vec2(50.,10.6),vec2(41.5,4.),vec2(41.5,4.),vec2(36.,8.),vec2(28.5,9.4),vec2(21.,8.))),1.);
    lay(stroke(v,vec2[](vec2(15.,12.),vec2(14.,20.),vec2(12.,34.)),.5,1.6,1.6),0.);
    lay(stroke(v,vec2[](vec2(43.,11.),vec2(43.6,17.),vec2(43.,26.)),.5,1.6,.6),0.);
    lay(stroke(v,vec2[](vec2(49.,14.6),vec2(57.,20.),vec2(66.,23.)),.4,1.8,.4),0.);
    lay(stroke(v,vec2[](vec2(69.,24.4),vec2(74.,24.8),vec2(80.,24.2)),.6,1.3,1.3),0.);
    // collar, open on nothing
    lay(shape(v,vec2[](vec2(23.4,6.),vec2(33.6,6.),vec2(31.6,12.),vec2(28.5,16.6),vec2(28.5,16.6),vec2(25.4,12.))),0.);
    lay(stroke(v,vec2[](vec2(20.6,9.),vec2(20.6,14.6),vec2(26.4,15.6)),1.,1.3,1.),0.);
    lay(stroke(v,vec2[](vec2(36.4,9.),vec2(36.4,14.6),vec2(30.6,15.6)),1.,1.3,1.),0.);
    lay(sdSeg(v,vec2(28.5,15.),vec2(28.5,26.))-.55,0.);
    if(sdBox(v-vec2(32.,20.),vec2(1.))<0.){INKED=0.;SPECK=1.;}
    // the clothesline, and two split pegs astride it
    float peg=abs(abs(v.x-28.5)-13.);
    if(max(peg-2.5,abs(v.y-7.5)-2.5)<0.)INKED=0.;
    lay(stroke(v,vec2[](vec2(-6.,2.),vec2(15.,3.5),vec2(42.,3.5),vec2(136.,.4)),1.2,1.2,1.2),1.);
    lay(max(peg-1.5,abs(v.y-4.5)-4.5),1.);lay(max(peg-.5,abs(v.y-7.)-2.),0.);
    // her face, bent over it, and her hair drawn back to a knot
    vec2 f=rot(.10)*(v-vec2(101.,15.))+vec2(98.,15.5);
    lay(shape(f,vec2[](vec2(97.,-5.),vec2(104.,-6.),vec2(116.,-2.),vec2(118.,8.),vec2(113.,18.),vec2(106.,22.),vec2(100.,10.))),0.);
    lay(shape(f,vec2[](vec2(100.,-4.),vec2(95.,1.),vec2(91.8,7.),vec2(91.4,10.4),vec2(89.8,14.),vec2(87.4,18.),vec2(87.8,19.8),vec2(90.6,20.4),vec2(90.,22.4),vec2(91.,24.),vec2(90.8,26.4),vec2(94.,29.8),vec2(99.,29.4),vec2(104.,25.),vec2(106.4,18.),vec2(105.,11.),vec2(104.,5.),vec2(102.,1.))),1.);
    lay(stroke(f,vec2[](vec2(93.6,12.6),vec2(96.,14.4),vec2(99.4,14.8),vec2(102.6,13.)),.8,2.,.7),0.);
    lay(stroke(f,vec2[](vec2(94.,7.4),vec2(97.4,6.4),vec2(102.,8.4)),1.2,1.5,.5),0.);
    lay(stroke(f,vec2[](vec2(90.,20.),vec2(92.,18.6)),1.,1.,.4),0.);
    lay(stroke(f,vec2[](vec2(104.,-3.),vec2(107.6,2.),vec2(109.4,9.),vec2(112.,13.)),.8,2.2,.8),1.);
    lay(stroke(f,vec2[](vec2(107.,-4.),vec2(112.6,1.),vec2(114.4,8.)),.8,2.3,.8),1.);
    lay(stroke(f,vec2[](vec2(108.4,20.6),vec2(110.4,17.6),vec2(114.,16.4)),.8,2.2,1.4),1.);
    lay(egg(f,vec2(116.6,13.6),vec2(4.6,4.),.4),1.,1.);
    lay(stroke(f,vec2[](vec2(113.,13.4),vec2(116.6,11.8),vec2(120.,14.4)),.5,1.5,.5),0.);
    // the cuff: a flat band, and the button she sewed on
    lay(sdBox(v-vec2(86.5-.06*(23.5-v.y),23.5),vec2(6.,5.5)),1.,1.);
    if(sdBox(v-vec2(84.,23.),vec2(1.))<0.){INKED=0.;SPECK=1.;}
    // her fingers round it
    lay(shape(v,vec2[](vec2(93.,23.6),vec2(98.,24.),vec2(102.,27.6),vec2(105.,36.),vec2(96.,36.),vec2(93.,29.4))),1.,1.);
    lay(stroke(v,vec2[](vec2(96.,24.4),vec2(92.,23.),vec2(88.8,23.4)),3.,2.8,2.4),1.,.8);
    lay(stroke(v,vec2[](vec2(96.,27.8),vec2(92.,26.6),vec2(88.8,26.8)),3.,2.8,2.4),1.,.8);
    lay(shape(v,vec2[](vec2(94.6,24.6),vec2(98.,25.),vec2(100.,29.),vec2(96.,31.),vec2(94.,28.))),1.);
    INK=INKED;
}

// ---- 14 Blue Mountains. The cold wakes him up ----------------------------
void scene5(vec3 p){
    // a small cross, a small mound, a quilt with his whole life in it
    vec3 q=p-vec3(-3.95,-.72,4.0);q.xy=rot(.07)*q.xy;
    float d=min(sdBox(q-vec3(0,-.6,0),vec3(.15,1.25,.14)),sdBox(q-vec3(.03,.10,-.05),vec3(.70,.14,.13)))-.05;
    put(d,LINEN,p);
    q=p-vec3(-2.2,-2.1,1.8);
    float h=sdEll(q-vec3(-1.4,.05,0),vec3(1.9,1.35,1.7));
    h=smin(h,sdEll(q-vec3(1.2,-.1,-.1),vec3(3.0,1.15,1.7)),.7);
    vec2 k=vec2(q.x+.10*sin(q.z*2.),atan(q.z,q.y+.6)*1.7+.1*sin(q.x*1.7))/.78+vec2(.3,.45);
    vec2 c=floor(k),f=abs(fract(k)-.5);
    bool dark=mod(c.x+c.y,2.)>.5;float e=hash(c+5.);
    if(e>.45)dark=dark!=(f.x+f.y<.36);
    if(q.x>.62)dark=true;                                                        // the dark hem, so the hand can be seen on it
    h+=.05*smoothstep(.38,.5,max(f.x,f.y));                                       // every patch is stuffed
    put(h*.8,dark?SOOT:LINEN,p);
    put((p.y+2.5-.15*noise(p.xz*.6))*.8,PAPER,p);
    HANDS_IN()
    put(cloth(p,HA[0].at+vec3(.05,.0,.0),HA[0].at+vec3(2.7,-.85,.6),.46,.56,.20,3.),SOOT,p);
}
void plate5(){
    HANDS=1;HA[0]=hand(vec3(.80,-.68,-.6),vec3(-.93,.20,-.20),vec3(-.15,1.,-1.2),1.,1.15,1.2,vec4(.15,.15,.2,.25),vec4(.3,.35,.4,.5),vec4(.20,.05,-.12,-.30),vec3(.50,-.16,.56),vec3(.74,-.24,.80),vec3(.92,-.32,.96));
    LAMP=vec3(-.5,.9,-4.5);REACH=9.;
    set(vec3(0,-.2,0),vec2(64,16),vec3(0,-.30,1.),8.,19.);
}

void draw5(vec2 v){                                                             // the mother, over what the lens saw
    INKED=v.x<84.?INK:0.;
    // her face in near profile, bent over the quilt: brow, cheek and nose one lit plane
    vec2 f=rot(.13)*(v-vec2(98.,16.))+vec2(98.,15.5);
    lay(shape(f,vec2[](vec2(100.,-4.),vec2(95.,1.),vec2(91.8,7.),vec2(91.4,10.4),vec2(89.8,14.),vec2(87.4,18.),vec2(87.8,19.8),vec2(90.6,20.4),vec2(90.,22.4),vec2(91.,24.),vec2(90.8,26.4),vec2(94.,29.8),vec2(99.,29.4),vec2(104.,25.),vec2(106.4,18.),vec2(105.6,10.),vec2(109.,2.),vec2(108.,-4.))),1.);
    // one lowered lid, and the brow over it
    lay(stroke(f,vec2[](vec2(93.6,12.6),vec2(96.,14.4),vec2(99.4,14.8),vec2(102.6,13.)),.8,1.9,.7),0.);
    lay(stroke(f,vec2[](vec2(94.,7.4),vec2(97.4,6.4),vec2(102.6,8.4)),1.2,1.5,.5),0.);
    // mouth
    lay(stroke(f,vec2[](vec2(90.,22.8),vec2(93.4,23.),vec2(96.4,24.6)),1.2,1.3,.4),0.);
    // nostril
    lay(stroke(f,vec2[](vec2(90.,20.),vec2(92.,18.6)),1.,1.,.4),0.);
    // the shawl over her head, and how it falls
    lay(shape(v,vec2[](vec2(110.,-3.),vec2(112.6,5.),vec2(112.6,12.),vec2(109.4,19.),vec2(107.4,25.),vec2(108.,34.),vec2(116.,34.),vec2(113.4,27.),vec2(114.4,20.),vec2(117.,13.),vec2(116.6,5.),vec2(114.,-3.))),1.);
    lay(stroke(v,vec2[](vec2(120.,8.),vec2(119.4,17.),vec2(117.6,24.),vec2(120.,33.)),.3,1.8,2.4),1.);
    INK=INKED;
}

// ---- 13 Fort Boise. He kisses it before he folds it ------------------------------
const vec3 PAGE=vec3(-1.02,-.66,-.10);const float SLOPE=-.20;
void scene4(vec3 p){
    vec3 q=p-PAGE;q.xy=rot(SLOPE)*q.xy;
    q.z+=.10*sin(q.x*1.5+.6)+.05*sin(q.y*2.+q.x);
    put((max(abs(q.z)-.02,sdBox(q.xy,vec2(1.72,.80))))*.7,PAPER,q);
    vec3 c=p-vec3(-3.02,-1.0,-.2);                                                 // the candle, close to its end
    put(max(length(c.xz)-.20-.02*sin(c.y*9.),abs(c.y)-.72),LINEN,p);
    put(sdEll(c-vec3(.02*sin(c.y*5.),1.12,0),vec3(.105,.30,.105)),BLAZE,p);
    someone(faceTurn(p-AT,TURN),F,CLERK);
    HANDS_IN()
    put(sdEll(p-AT-vec3(1.2,-3.2,.4),vec3(1.8,1.7,1.7)),WOOL,p);
}
bool letters(){
    vec2 p=Q.xy+vec2(1.32,-.36);float s=.57;vec2 q=p/s;float d=9.;q.x+=.12*q.y;
    #define S_(a,b,c,e) d=min(d,sdSeg(q,vec2(a,b),vec2(c,e)))
    vec2 k=(q-vec2(.42,.02))*vec2(1.25,1.);float a=atan(k.y,k.x);                                                  // C
    d=min(d,abs(a)>.80?abs(length(k)-.50)*.9:min(length(q-vec2(.70,.40)),length(q-vec2(.72,-.33))));
    k=(q-vec2(1.42,.0))*vec2(1.15,1.);d=min(d,abs(length(k)-.50)*.9);                                              // O
    S_(2.08,-.5,2.20,.5);S_(2.20,.5,2.54,-.18);S_(2.54,-.18,2.88,.5);S_(2.88,.5,3.02,-.5);                         // M
    S_(3.40,-.5,3.42,.5);S_(3.42,.5,3.98,.46);S_(3.41,.02,3.86,.04);S_(3.40,-.5,4.02,-.46);                        // E
    return d<.085+.03*noise(q*3.);
}
void plate4(){
    WORD=true;
    F=face();F.lid=1.;F.brow=.6;F.mouth=.1;F.pitch=.10;
    AT=vec3(1.70,.34,0.);TURN=.38;HANDS=0;
    LAMP=normalize(vec3(-.45,.45,-.75));
    set(vec3(0,0,0),vec2(64,16),vec3(0,-.02,1.),10.,18.5);

}

// ---- 15 Fort Walla Walla. The twins inspect our tongues ---------------------------
void draw6(vec2 v){
    INKED=0.;
    girl(rot(-.06)*(v-vec2(17.,14.5)),vec2(1.6,.7),-.2);
    plait(v,vec2(3.6,17.),vec2(1.,34.),2.8);
    girl(rot(.10)*(v-vec2(49.,15.)),vec2(1.6,.8),1.2);
    plait(v,vec2(35.,18.),vec2(32.,34.),2.8);
    // the customer
    lay(shape(v,vec2[](vec2(100.,-3.),vec2(97.,1.),vec2(94.6,4.),vec2(96.,6.5),vec2(92.6,9.),vec2(87.6,11.6),vec2(87.4,13.8),vec2(92.6,14.6),vec2(91.4,16.6),vec2(93.,18.6),vec2(94.,22.6),vec2(95.4,24.6),vec2(93.4,28.),vec2(97.,31.5),vec2(106.,33.),vec2(111.,28.),vec2(113.,20.),vec2(110.6,14.),vec2(112.,6.),vec2(110.,-3.))),1.);
    lay(shape(v,vec2[](vec2(115.,5.6),vec2(118.6,4.6),vec2(122.,7.),vec2(121.6,12.),vec2(118.,16.4),vec2(115.6,15.))),1.);
    lay(stroke(v,vec2[](vec2(117.,8.6),vec2(119.4,8.),vec2(119.,11.4),vec2(117.4,12.8)),.6,1.3,.6),0.);
    lay(stroke(v,vec2[](vec2(113.6,-2.),vec2(117.,1.6),vec2(124.,3.6)),.6,2.,.4),1.);
    lay(stroke(v,vec2[](vec2(119.,-3.),vec2(122.,-.2),vec2(128.,2.)),.6,2.,.4),1.);
    lay(shape(v,vec2[](vec2(88.,16.6),vec2(94.,16.2),vec2(102.6,16.8),vec2(103.6,19.4),vec2(100.,23.4),vec2(94.,25.6),vec2(88.,25.))),0.);
    lay(stroke(v,vec2[](vec2(100.,21.4),vec2(93.,21.4),vec2(87.6,22.8),vec2(85.4,27.)),2.4,4.4,5.),1.);
    lay(stroke(v,vec2[](vec2(97.4,7.4),vec2(101.4,9.6),vec2(106.,8.)),1.,2.2,1.),0.);
    lay(stroke(v,vec2[](vec2(97.,3.),vec2(102.,1.4),vec2(108.,3.6)),1.4,1.9,.6),0.);
    lay(stroke(v,vec2[](vec2(99.6,13.),vec2(104.4,15.6),vec2(105.,20.4)),.6,1.7,.5),0.);
    INK=INKED;
}

// ---- 16 The Dalles. Where are they headed ----------------------------------------
// A boy of eight, face as his sister's in girl(), hair cut round a bowl, eyes down on
// his work. q from between his eyes, he faces right.
void boy(vec2 q){
    lay(shape(q,vec2[](vec2(-14.,3.),vec2(-15.,-6.),vec2(-10.,-13.),vec2(-1.,-16.5),vec2(8.,-15.),vec2(13.,-8.),vec2(13.,-1.),vec2(9.,6.),vec2(-9.,8.))),0.);
    // ear
    lay(shape(q,vec2[](vec2(-12.,-1.),vec2(-15.4,-2.6),vec2(-17.4,.6),vec2(-16.,4.6),vec2(-12.6,6.4))),1.);
    lay(stroke(q,vec2[](vec2(-15.6,-.4),vec2(-14.2,1.4),vec2(-13.8,4.)),1.1,1.3,.8),0.);
    // face
    lay(shape(q,vec2[](vec2(-11.6,-5.),vec2(-9.,-9.4),vec2(2.2,-10.6),vec2(9.,-8.4),vec2(10.4,-1.),vec2(12.2,4.),vec2(11.4,9.),vec2(7.6,12.6),vec2(2.4,14.4),vec2(-3.6,13.8),vec2(-9.8,10.4),vec2(-13.,5.),vec2(-12.4,-1.4))),1.);
    // the fringe, cut with a kitchen knife
    lay(shape(q,vec2[](vec2(-13.,-9.),vec2(-13.,-9.),vec2(-11.6,-4.4),vec2(-11.6,-4.4),vec2(-8.6,-8.6),vec2(-8.6,-8.6),vec2(-5.4,-6.8),vec2(-5.4,-6.8),vec2(-2.8,-9.2),vec2(-2.8,-9.2),vec2(.6,-7.2),vec2(.6,-7.2),vec2(3.4,-9.2),vec2(3.4,-9.2),vec2(6.4,-7.2),vec2(6.4,-7.2),vec2(9.8,-9.),vec2(9.8,-9.),vec2(6.,-12.6),vec2(-6.,-13.))),0.);
    // light on the crown
    lay(stroke(q,vec2[](vec2(-2.,-15.6),vec2(-8.,-13.),vec2(-12.6,-6.4)),.8,2.4,.6),1.);
    lay(stroke(q,vec2[](vec2(-1.,-16.6),vec2(-3.,-13.),vec2(-6.,-9.6)),.6,1.8,.5),1.);
    lay(stroke(q,vec2[](vec2(1.,-16.6),vec2(7.,-14.4),vec2(11.6,-8.)),.8,2.2,.6),1.);
    lay(stroke(q,vec2[](vec2(0.,-16.),vec2(3.,-13.),vec2(5.4,-10.)),.6,1.6,.5),1.);
    // eyes, looking down
    lay(stroke(q,vec2[](vec2(-9.8,.4),vec2(-5.2,3.6),vec2(-.8,1.4)),1.2,2.4,1.),0.);
    lay(stroke(q,vec2[](vec2(3.4,1.4),vec2(7.2,3.6),vec2(11.,.6)),1.,2.3,1.),0.);
    lay(stroke(q,vec2[](vec2(-9.2,-3.8),vec2(-5.4,-4.6),vec2(-1.8,-3.4)),.8,1.6,.9),0.);
    lay(stroke(q,vec2[](vec2(4.4,-3.4),vec2(7.2,-4.4),vec2(9.8,-3.4)),.9,1.5,.8),0.);
    // brows, nose, mouth
    float m=stroke(q,vec2[](vec2(2.,7.4),vec2(3.4,8.),vec2(4.8,7.2)),1.1,1.4,1.1);
    m=min(m,stroke(q,vec2[](vec2(-.2,10.6),vec2(3.,11.4),vec2(5.8,10.2)),1.,1.4,1.));
    if(m<0.){INKED=0.;SPECK=1.;}
    lay(shape(q,vec2[](vec2(-14.,2.),vec2(-11.6,4.),vec2(-9.4,7.),vec2(-7.4,10.),vec2(-2.6,12.8),vec2(3.,13.8),vec2(3.,16.),vec2(-8.,16.),vec2(-14.,9.))),0.);
}
void draw7(vec2 v){
    INKED=0.;
    // his father, bent over it: brow, nose and cheek one lit plane, the rest hair and beard
    vec2 f=rot(-.13)*(v-vec2(28.,15.))+vec2(28.,15.);
    lay(shape(f,vec2[](vec2(16.,12.),vec2(18.6,9.4),vec2(21.4,11.),vec2(21.,15.),vec2(18.8,18.),vec2(16.6,16.))),1.);
    lay(stroke(f,vec2[](vec2(17.6,12.2),vec2(19.8,12.4),vec2(18.8,15.6)),1.2,1.6,1.),0.);
    lay(stroke(f,vec2[](vec2(28.,-3.),vec2(18.,0.),vec2(13.,6.),vec2(12.4,13.)),.6,2.2,.5),1.);
    lay(stroke(f,vec2[](vec2(27.,0.),vec2(21.,3.),vec2(18.,7.6)),.6,1.9,.5),1.);
    lay(shape(f,vec2[](vec2(31.,-3.),vec2(36.,-1.),vec2(38.8,4.),vec2(39.4,9.),vec2(42.,13.4),vec2(44.8,17.2),vec2(44.,19.4),vec2(40.6,20.),vec2(34.,20.4),vec2(28.,19.4),vec2(24.4,16.),vec2(24.,9.),vec2(27.,3.))),1.);
    lay(stroke(f,vec2[](vec2(28.6,12.6),vec2(31.8,14.4),vec2(35.2,14.2),vec2(38.,12.4)),1.,2.1,1.),0.);
    lay(stroke(f,vec2[](vec2(27.6,7.6),vec2(33.,5.6),vec2(38.6,7.2)),.8,2.2,1.4),0.);
    lay(stroke(f,vec2[](vec2(38.,18.),vec2(40.4,18.4),vec2(41.,20.)),.6,1.2,1.),0.);
    lay(stroke(f,vec2[](vec2(42.4,22.),vec2(37.,22.),vec2(32.,24.6)),1.,2.4,.8),1.);
    lay(stroke(f,vec2[](vec2(41.6,25.),vec2(40.,29.4),vec2(35.,33.)),1.6,3.,1.),1.);
    lay(stroke(f,vec2[](vec2(36.,26.4),vec2(34.,30.),vec2(29.,34.)),1.2,2.8,1.),1.);
    lay(stroke(f,vec2[](vec2(30.6,23.),vec2(29.,28.),vec2(24.,32.)),.8,2.8,1.),1.);
    lay(stroke(f,vec2[](vec2(25.4,20.),vec2(24.,25.),vec2(19.,29.)),.8,2.6,.8),1.);
    // the raft: five logs end on, a bar to hold them, a mast and a shirt tail for a sail
    for(int i=0;i<5;i++)lay(length(v-vec2(54.5+6.*float(i),28.5))-2.6,1.,.6);
    lay(sdBox(v-vec2(66.5,24.),vec2(15.5,1.)),1.);
    lay(sdBox(v-vec2(70.,12.),vec2(1.,11.)),1.);
    lay(shape(v,vec2[](vec2(67.,2.),vec2(67.,2.),vec2(67.4,12.),vec2(67.,21.),vec2(67.,21.),vec2(59.,20.4),vec2(51.6,21.),vec2(51.6,21.),vec2(58.4,12.))),1.);
    // his fingers on the mast
    lay(shape(v,vec2[](vec2(76.,13.6),vec2(81.,14.6),vec2(86.,19.),vec2(90.6,25.),vec2(96.,34.),vec2(87.6,34.),vec2(84.6,27.),vec2(80.,22.4),vec2(76.,20.))),1.,1.);
    lay(stroke(v,vec2[](vec2(78.,15.6),vec2(74.6,13.6),vec2(69.8,13.4)),3.6,3.,2.6),1.,.8);
    lay(stroke(v,vec2[](vec2(80.,19.6),vec2(75.6,18.4),vec2(70.,17.5)),3.6,3.2,2.6),1.,.8);
    lay(shape(v,vec2[](vec2(77.,14.6),vec2(81.,15.4),vec2(85.,19.),vec2(83.,22.4),vec2(79.4,20.8))),1.);
    // and the boy
    vec2 q=rot(-.12)*(v-vec2(105.,16.4))/.88;q.x=-q.x;boy(q);
    INK=INKED;
}

// ---- 17 Oregon City. Somebody is coming down the hill -------------------------------
float sdEll2(vec2 p,vec2 r){float k=length(p/r);return k*(k-1.)/length(p/(r*r)+1e-5);}
bool dusk(vec2 v){                                                                      // the window, drawn in pixels
    if(v.x<75.||abs(v.x-91.)<1.)return false;
    float r=26.5-.29*(v.x-75.)+1.1*sin(v.x*.17+.6)+.5*sin(v.x*.5);
    vec2 w=v-vec2(109.,18.);                                                               // a woman in a hood and a long shawl
    float d=sdEll2(w-vec2(-.7,-13.6),vec2(1.9,2.3));
    d=min(d,length(w-vec2(.5,-13.0))-1.8);
    float y=w.y+10.8;                                                                      // from the neck down
    d=min(d,max(abs(w.x-.3-.04*y)-1.5-1.5*smoothstep(0.,2.6,y)-.17*max(y,0.),max(-y,w.y-2.))*.8);
    d=min(d,sdSeg(w,vec2(-1.4,-7.4),vec2(-6.2,-6.4))-.80);
    vec2 u=w-vec2(-6.6,-2.2);                                                              // her lantern
    d=min(d,min(sdBox(u,vec2(1.7,2.2))-.5,sdSeg(u,vec2(0,-4.4),vec2(0,-2.4))-.5));
    if(sdBox(u,vec2(.75,1.25))<.3)return true;
    return d>0.&&v.y<r;
}
void scene8(vec3 p){
    vec3 j=p-vec3(-.13,-.78,-.5);                                                          // the jar
    float r=length(j.xz);put(max(r-.27+.07*smoothstep(.44,.56,j.y),abs(j.y-.33)-.33)-.03,LINEN,p);
    vec3 at=vec3(-.07,.30,-.65);
    put(sdBez(p,vec3(-.13,-.2,-.5),vec3(-.19,.1,-.5),at,.045,.04),LINEN,p);
    vec3 q=p-at;q.xz=rot(-.35)*q.xz;q.yz=rot(-.3)*q.yz;float l=length(q.xy),g=atan(q.y,q.x)+.2,k=TAU/7.;float c=(fract(g/k)-.5)*k;vec2 e=l*vec2(cos(c),sin(c));
    put(max(length(vec2(max(abs(e.x-.27)-.09,0.),e.y))-.095,abs(q.z+.3*l*l)-.05)*.8,PAPER,p);
    put(sdEll(q,vec3(.12,.12,.12)),SOOT,p);
    put(abs(p.z-3.)-.1,dusk(px)?BLAZE:SOOT,p);
}
void plate8(){
    LAMP=vec3(2.6,1.2,-4.6);REACH=20.;
    set(vec3(0,0,0),vec2(64,16),vec3(0,-.05,1.),9.,23.);
}

void draw8(vec2 v){                                                                      // the girl, over what the lens saw
    INKED=v.x<50.?0.:INK;
    girl(v-vec2(37.,13.),vec2(1.4,-.2),.6);
    plait(v,vec2(23.,15.),vec2(19.,34.),2.8);
    INK=INKED;
}

// ---- press ---------------------------------------------------------------
void scene(vec3 p){
    if(PLATE(2))scene2(p);
    if(PLATE(5))scene5(p);
    if(PLATE(4))scene4(p);
    if(PLATE(8))scene8(p);
}
vec3 normal1(vec3 p,float e){
    int m=M;vec3 q=Q,n=vec3(0);
    for(int i=0;i<4;i++){vec3 k=.5773*(2.*vec3((((i+3)>>1)&1),((i>>1)&1),(i&1))-1.);n+=k*map(p+k*e);}
    M=m;Q=q;return normalize(n);
}
float paint(vec3 n,vec3 rd,vec3 l,float sh,float px){
    if(M>=20&&M<30)return paintFace(n,rd,l,sh,px,.02);
    if(M>=30&&M<40)return paintBeast(n,rd,l,sh,px*.1,.02);
    if(M==LOCKS)return dry(.95*pow(sat(dot(n,l)),16.)*sh,strokes(vec2(Q.y+.4*Q.x,Q.z*1.3+Q.x),px,2.6,6.),.5);
    if(M==SOOT)return 0.;if(M==PAPER&&WORD)return letters()?0.:step(.30,dot(n,l)*sh);if(M==BLAZE)return 1.;
    float k=sat(dot(n,l)),v=M==SKIN?1.4:M==LINEN?1.9:M==PAPER?2.2:M==DEAL?1.05:M==ROCK?.12:M==SERGE?.60:.72;
    float b=strokes(vec2(Q.y+Q.x*.4,Q.z+Q.x),px,2.4,5.);
    return dry(v*k*sh,b,.25);
}
void engrave(vec2 uv){
    px=vec2(64.+uv.x*64.,16.-uv.y*64.);
    if(PLATE(0)){draw0(px);return;}
    if(PLATE(1)){draw1(px);return;}
    if(PLATE(3)){draw3(px);return;}
    if(PLATE(6)){draw6(px);return;}
    if(PLATE(7)){draw7(px);return;}
    if(PLATE(2))plate2();
    if(PLATE(5))plate5();
    if(PLATE(4))plate4();
    if(PLATE(8))plate8();
    vec3 rd=ray(CAM,uv);float t=march(CAM.ro,rd,2.,60.);
    INK=SKY;if(t<0.)return;
    vec3 p=CAM.ro+rd*t,n=normal1(p,.006),l=LAMP;float fall=1.;
    if(REACH>0.){l=LAMP-p;float r=length(l);l/=r;fall=1./(1.+r*r/(REACH*REACH));}
    INK=paint(n,rd,l,fall*faceShadow(p,n,l,14.)*faceCrease(p,n,.16),footprint(t));DEPTH=t;
}
void shoot(vec2 uv){
    engrave(uv);
    if(PLATE(5))draw5(px);
    if(PLATE(8))draw8(px);
    // type stands close under these: one dark row at the foot keeps the glow off it
    if(px.y>31.&&(PLATE(0)||PLATE(1)||PLATE(3)||PLATE(4)||PLATE(5)||PLATE(6)||PLATE(7)||PLATE(8))){INK=0.;SPECK=0.;}
}
#include "head.glsl"
