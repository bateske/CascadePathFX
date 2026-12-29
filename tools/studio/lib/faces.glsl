// FACES. Close-up heads that fill 45 to 64 pixels. Include after march.glsl.
//
//   void jonah (vec3 p,Face f)   the father. Felt hat, beard, neckerchief, coat collar
//   void ida   (vec3 p,Face f)   seven years old. Parted hair, two plaits, white collar
//   void ada   (vec3 p,Face f)   the mother. Slat bonnet tied under the jaw, shawl
//   void rider (vec3 p,Face f)   hat low, bandanna over the nose, collar up
//   void hunter(vec3 p,Face f)   Jonah sighting a rifle that runs out along +x
//
// SIZE. The origin is the middle of the head, level with the eyes. +x is forward,
// y is up. One unit is TEN CENTIMETRES, so a head is about 2.4 units and shadows
// have room to work. HEADS=.1 puts the same head on a set built in metres (then
// also divide camera distances and normal()'s epsilon by ten).
//
// FACING. Call them through faceTurn(p,a): a=0 is a profile looking screen left,
// .5 to 1.1 three-quarter, 1.57 straight into a lens standing on -z. For someone
// looking right, flip p.x first. Face.yaw turns the head on its shoulders on top.
//
//   Face f=face();               at rest, looking ahead
//   f.yaw  f.pitch  f.roll       radians. +yaw to the lens (from profile), +pitch up
//   f.gaze                       radians. x the same way as yaw, y up. Move it BEFORE the head
//   f.lid                        0 open, .5 heavy, 1 asleep. Add blink(T,when). Pass through .5
//                                quickly, or with brow .3: held there with a flat brow it sulks
//   f.brow                       -1 knit .. +1 raised. On Ada + is grief
//   f.mouth                      -1 set .. 0 rest .. +1 parted (Ida: wonder)
//   f.breath                     0..1, .5+.5*sin(T*2.1)
//   f.wind                       plaits, strays and ribbons
//   f.wet                        Jonah, 0..1: water dripping off the front of the brim
//   f.tear                       Ada, 0..1: how far it has run
//   f.wink                       Jonah and the hunter, 0..1: shuts the far eye only
//
// LIGHT. float lightFace(p,rd,l,t,crease,amb) does normal, shadow, folds and paint.
// crease .16 for Jonah, Ada and the rider, .09 for Ida (deeper ages her).
// Or take it apart: paintFace(n,rd,l,faceShadow(p,n,l,14.)*faceCrease(p,n,.16),px,amb).
// Use faceShadow(), not shadow(): its steps are small enough for a nose.
// Multiply your own gobo into sh: a door edge, a slit of moon.
//   az = angle of the lamp round the head, l=vec3(-cos az, h, -sin az): 0 screen
//   left, 1.57 at the lens, 3.14 screen right.
//   Sunrise profile  a=.12, h .05, az 3.05 easing to 2.42, white sky, DRAB=0, RIM=-1
//   Low sun, 3/4     a=.5..1.1, az 2.2, h .1
//   Fire             a=.9..1.1, az .9..1.2, h -.25..-.5, move l a little with noise(T*4)
//   Lightning        a=1.3, az .9, h .1, lamp on for 3 frames, off, on for 10
//   The bonnet       a=1.0, az .6, h .15, CLOTHGLOW=.9
//   Two lamps            paint twice and take the max. For the second one skip M==FEYE
// RIMS. ID=1. for the whole head. RIM=1. with the key up and behind catches brim and
// shoulders on a black ground. RIM=-1. keeps a lit nose off a white sky. For the storm
// give M==FFELT its own ID and key=.1,-1: a wet line along the under edge of the brim.
// Lamps beyond az 2.6 or under .4 leave only slivers. Good for an entrance, not for acting.
//
// LENS. Camera 9 units away. foc 3.6 frames hat brim to beard, 3.9 a child's head,
// 8.6 at y=.10 is eyes only, 9 at (.27,-.03) the hunter's eye behind his sight.
// Up close the iris opens into a ring, a pupil and a bright crescent by itself.
const int FSKIN=20,FSOFT=21,FEYE=22,FHAIR=23,FFELT=24,FCLOTH=25,FSCARF=26,FINK=27,FBONNET=28,FSTEEL=29;
// Set these in shoot() before painting.
float HEADS=1.;                // world units per head unit
float EYELIGHT=.6;             // whites of the eyes in shadow. 0 leaves only the catchlight
vec2  GLINT=vec2(.15,.16);     // catchlight on the iris: side (+ towards the near side), up
float CLOTHGLOW=.0;            // sun coming through white cotton, .9 for a bonnet against the light
float DRAB=1.;                 // light taken by felt and coat. 0 keeps them ink against a white sky

struct Face{float yaw,pitch,roll;vec2 gaze;float lid,brow,mouth,breath,wind,wet,tear,wink;};
Face face(){return Face(0.,0.,0.,vec2(0),0.,0.,0.,.5,.3,0.,0.,0.);}
const vec3 FDARK=vec3(10,0,0),FWATER=vec3(0,0,90),FWOOD=vec3(0,90,0);   // Q offsets: dark hair, wet glint, oiled walnut
vec3 faceTurn(vec3 p,float a){float c=cos(a),s=sin(a);return vec3(-c*p.x-s*p.z,p.y,s*p.x-c*p.z);}
// Lids fall in three frames and rise in six.
float blink(float t,float at){return bump(0.,.10,.14,.34,t-at);}
// Put the catchlight on the lamp's side of the eye. a is the angle given to faceTurn.
void faceLamp(vec3 l,float a){GLINT.x=clamp((l.x*sin(a)-l.z*cos(a))*.3,-.16,.16);}

void fcPut(float d,int m,vec3 q){put(d*HEADS,m,q);}
vec3 fcHead(vec3 p,Face f,vec3 pivot){
    p-=pivot;
    p.xz=rot(f.yaw)*p.xz;p.xy=rot(f.pitch)*p.xy;p.yz=rot(f.roll)*p.yz;
    return p+pivot;
}
vec3 fcMir(vec3 p,float k){return vec3(p.x,p.y,sqrt(p.z*p.z+k));}

// Eye socket hole, ball and lids. e: from the ball's centre with z out to the side.
float fcLids(float d,vec3 e,float r,float up,float lo,float k){
    float b=length(e);
    d=smax(d,-(b-r*1.05),.03);
    float u=smax(b-r*1.17,-dot(e.xy,vec2(-sin(up),cos(up))),.02);
    float w=smax(b-r*1.12, dot(e.xy,vec2(-sin(lo),cos(lo))),.02);
    return smin(smin(d,u,k),w,k);
}
void fcBall(vec3 e,float r,vec2 g,float side,float up,float lo,float ink,float lid){
    vec3 q=e;q.xz=rot(g.x*side)*q.xz;q.xy=rot(g.y)*q.xy;
    fcPut(length(e)-r,FEYE,normalize(q)*r);
    // lash line
    vec2 n=vec2(-sin(up),cos(up));
    float h=dot(e.xy,n),a=dot(e.xy,vec2(n.y,-n.x));
    fcPut(max(length(vec2(length(vec2(a,e.z))-r*(1.13+.09*lid),h))-ink*(.45+.65*smoothstep(-r,r*.35,e.z)-.9*lid*smoothstep(-r*.2,-r,e.z)-.7*lid*smoothstep(r*.6,r*1.1,e.z)),-a),FINK,e);
    n=vec2(-sin(lo),cos(lo));h=dot(e.xy,n);a=dot(e.xy,vec2(n.y,-n.x));
    fcPut(max(length(vec2(length(vec2(a,e.z))-r*1.10,h+ink*.5))-ink*.72*(1.-lid)*smoothstep(-r*.6,r*.8,e.z),-a),FINK,e);
}

// ------------------------------------------------------------------ Jonah
float fcBrimY(vec3 q,float droop){
    float side=q.z/1.4,fore=smoothstep(.55,1.75,q.x);
    return .20*side*side*smoothstep(1.5,.2,q.x)-(.17+droop)*fore+.05*sin(q.x*2.3+q.z*1.7)-.07*smoothstep(.2,1.4,q.z)*smoothstep(0.,1.2,q.x);
}
float fcFelt(vec3 p,out vec3 q,float lean,float droop){
    q=p-vec3(-.06,.50,0);q.xy=rot(lean)*q.xy;q.yz=rot(.05)*q.yz;
    float e=length(q.xz/vec2(1.74,1.40));
    float y=fcBrimY(q,droop);
    float brim=smax(abs(q.y-y)-.032,(e-1.)*1.3,.03)*.7;
    float h=sat(q.y);
    vec2 rad=mix(vec2(.97,.83),vec2(.80,.60),h*h*.5+h*.5);
    float c=(length(q.xz/rad)-1.)*.62;
    float top=1.02-.10*q.x-.26*exp(-q.z*q.z*18.)*smoothstep(-.95,.2,q.x);
    c=smax(c,(q.y-top)*.8,.16);
    c=smax(c,-(length((q-vec3(.72,.86,.56))*vec3(.8,1.,1.))-.30),.16);
    c=smax(c,-(length((q-vec3(.72,.86,-.56))*vec3(.8,1.,1.))-.30),.16);
    c=max(c,-q.y-.1);
    return smin(brim,c,.10);
}
// Rain gathers along the front of the brim, swells, lets go.
void fcDrips(vec3 q,float droop,float wet){
    if(wet<=0.||q.x<.2||q.y<-2.4)return;
    for(int i=0;i<7;i++){
        float k=float(i),a=(k-3.)*.27+.11*sin(k*7.),t=T*(.8+.9*hash(k+3.))+hash(k*3.1)*3.,c=fract(t);
        vec3 at=vec3(1.73*cos(a),0,1.39*sin(a));at.y=fcBrimY(at,droop)-.022;
        float hang=ease(0.,.6,c),fall=max(c-.6,0.);
        vec3 b=at-vec3(0,.045*hang+11.*fall*fall,0);
        float r=(.010+.013*hang+.006*hash(k+floor(t)))*wet;
        fcPut(sdLimb(q,b+vec3(0,.045*hang+1.1*fall,0),b,r*.35,r),FSTEEL,FWATER);
    }
}
float fcJonahSkin(vec3 p,Face f){
    vec3 a=fcMir(p,.0012);
    float d=sdEll(p-vec3(-.12,.42,0),vec3(.98,.76,.74));
    d=smin(d,sdEll(p-vec3(.22,-.28,0),vec3(.62,.72,.60)),.2);
    d=smin(d,sdLimb(a,vec3(.0,-.50,.52),vec3(.64,-.98,.16),.17,.18),.18);
    d=smin(d,sdEll(p-vec3(.80,-1.0,0),vec3(.17,.17,.2)),.14);
    d=smin(d,sdEll(p-vec3(.60,-.36,0),vec3(.36,.38,.42)),.14);                   // upper jaw
    d=smin(d,sdLimb(a,vec3(.72,-.23,.39),vec3(.40,-.14,.60),.135,.115),.18);     // cheekbone
    d=smin(d,sdLimb(a,vec3(.40,-.13,.60),vec3(-.02,-.03,.70),.115,.07),.14);     // and its arch
    d=smin(d,sdLimb(a,vec3(.88,.21+.05*f.brow,.10),vec3(.66,.22+.03*f.brow,.56),.12,.09),.12);  // brow
    d=smax(d,-sdEll(a-vec3(.98,.02,.34),vec3(.24,.13,.19)),.09);                 // orbit
    d=smin(d,sdEll(a-vec3(.10,-.34,.44),vec3(.40,.46,.265)),.12);                // side of the jaw
    d=smax(d,-sdEll(a-vec3(.66,-.58,.70),vec3(.26,.24,.17)),.18);                // hollow cheek
    d=smax(d,-sdEll(a-vec3(.60,.38,.82),vec3(.30,.22,.13)),.18);                 // temple
    d=smin(d,sdLimb(p,vec3(-.15,-.6,0),vec3(-.32,-2.,0),.50,.56),.2);            // neck
    d=smin(d,sdLimb(a,vec3(-.22,-.42,.62),vec3(.22,-1.7,.16),.10,.10),.12);      // its cord
    // nose: one long wedge, a broken bridge, wings
    float n=sdLimb(a,vec3(.93,.10,.0),vec3(1.19,-.27,.0),.065,.095);
    n=smin(n,sdLimb(a,vec3(.86,.12,.03),vec3(1.0,-.33,.12),.06,.115),.16);
    n=smin(n,length(p-vec3(1.06,-.035,.01))-.085,.08);
    n=smin(n,sdEll(p-vec3(1.20,-.325,0),vec3(.12,.095,.11)),.07);
    n=smin(n,length(a-vec3(1.03,-.37,.15))-.085,.08);
    n=smax(n,-sdEll(a-vec3(1.12,-.47,.08),vec3(.085,.06,.045)),.02);
    d=smin(d,n,.09);
    // muzzle and lips
    d=smin(d,sdEll(p-vec3(.78,-.66,0),vec3(.22,.25,.33)),.1);
    float o=.05*max(f.mouth,0.);
    d=smin(d,sdLimb(a,vec3(1.0,-.63,.0),vec3(.90,-.68,.22),.05,.02),.04);
    d=smin(d,sdLimb(a,vec3(.99,-.755-o,.0),vec3(.88,-.72-o*.5,.2),.06,.02),.04);
    d=smax(d,-sdLimb(a,vec3(1.04,-.69-o*.5,.0),vec3(.90,-.70,.24),.018+o,.012),.02);
    // fold from the nose round the mouth
    d=smax(d,-sdBez(a,vec3(1.00,-.28,.24),vec3(1.0,-.46,.40),vec3(.82,-.80,.42),.03,.03),.07);
    // crow's feet, and the furrow a frown cuts
    if(length(a-vec3(.5,.0,.64))<.35){
        d=smax(d,-sdLimb(a,vec3(.60,.05,.575),vec3(.38,.17,.70),.014,.005),.015);
        d=smax(d,-sdLimb(a,vec3(.60,-.01,.59),vec3(.36,.02,.73),.015,.005),.015);
        d=smax(d,-sdLimb(a,vec3(.61,-.07,.575),vec3(.42,-.13,.70),.014,.005),.015);
    }
    d=smax(d,-sdLimb(a,vec3(1.03,.10,.055),vec3(1.02,.30,.075),.012+.02*max(-f.brow,0.),.010),.03);
    // bags under the eyes
    d=smax(d,-sdBez(a,vec3(.98,-.12,.18),vec3(1.0,-.21,.34),vec3(.78,-.13,.54),.016,.012),.03);
    // ear
    vec3 e=a-vec3(-.06,-.06,.75);e.xz=rot(.35)*e.xz;e.xy=rot(.15)*e.xy;
    float ear=sdEll(e,vec3(.16+.05*e.y,.27,.07));
    ear=smax(ear,-sdEll(e-vec3(.03,.04,.07),vec3(.10,.16,.06)),.03);
    d=smin(d,ear,.05);
    return d;
}
// Partings between locks of hair: long tapering cuts. u runs across, v along.
float fcPart(vec2 q){return smoothstep(.70,1.,1.-abs(2.*noise(q)-1.));}
float fcBeard(vec3 p,float mo){
    vec3 a=fcMir(p,.002);
    float d=sdLimb(a,vec3(.04,-.10,.70),vec3(.12,-.62,.62),.04,.12);
    d=smin(d,sdLimb(a,vec3(.12,-.66,.52),vec3(.70,-1.08,.20),.19,.27),.16);
    d=smin(d,sdBez(p,vec3(.80,-1.02,.01),vec3(.98,-1.35,.02),vec3(.70,-1.82,.05),.31,.13),.14);
    d=smin(d,sdLimb(a,vec3(.86,-.78,.32),vec3(.80,-1.1,.2),.09,.16),.12);
    d=smax(d,-sdEll(p-vec3(1.12,-.80-.05*max(mo,0.),0),vec3(.15,.05+.05*max(mo,0.),.15)),.04);
    // moustache, combed down over the lip
    float m=sdBez(a,vec3(1.01,-.52,.05),vec3(1.03,-.60,.28),vec3(.84,-.88,.42),.095,.075);
    m=smin(m,sdEll(p-vec3(.99,-.58,0),vec3(.10,.10,.17)),.06);
    if(m<.15)m+=.035*fcPart(vec2(a.z*5.+a.y*3.,a.y*1.2+1.));
    if(d<.2){
        float th=atan(p.z,p.x-.25);
        d+=.085*fcPart(vec2(abs(th)*2.4-p.y*mix(.6,3.2,smoothstep(.2,1.1,abs(th)))+3.3+step(0.,th)*2.,p.y*.7+p.x*.5))*smoothstep(-.25,-.7,p.y)*smoothstep(.22,.42,length(p-vec3(1.05,-.76,0)));
        d*=.75;
    }
    return smin(d,m,.06);
}
float fcJonahHair(vec3 h,vec3 a){
    float d=sdEll(h-vec3(-.22,.25,0),vec3(.96,.80,.80));
    d=smin(d,sdEll(h-vec3(-.66,-.42,0),vec3(.42,.62,.64)),.25);          // down over the collar
    d=smin(d,sdLimb(a,vec3(-.02,.30,.74),vec3(-.16,-.10,.80),.10,.07),.1); // over the top of the ear
    d=smax(d,dot(h.xy-vec2(.12,.0),normalize(vec2(1.,.25))),.05);
    d=smax(d,-(length((a-vec3(.04,-.20,.80))*vec3(1.,.8,1.))-.17),.06);
    if(d<.2)d+=.09*fcPart(vec2(h.x*3.8+h.y*1.9+h.z*1.5,h.y*.6-h.x*.3+5.));
    return d*.75;
}
void jonah(vec3 p,Face f){
    p/=HEADS;
    float bd=sdEll(p-vec3(-.1,-.6,0),vec3(2.0,2.4,2.6));
    if(bd>.6){fcPut(bd,FFELT,p);return;}
    vec3 h=fcHead(p,f,vec3(-.28,-1.05,0));
    float s=h.z<0.?-1.:1.;
    vec3 a=vec3(h.xy,abs(h.z));
    // skin and eyes
    float d=fcJonahSkin(h,f);
    vec3 e=a-vec3(.705,.0,.335);e.xz=rot(-.22)*e.xz;e.yz=rot(-.10)*e.yz;
    float shut=s<0.?max(f.lid,f.wink):f.lid;
    float up=mix(.44+.5*f.gaze.y+.1*max(f.brow,0.)+.1*min(f.brow,0.),-.22,shut),lo=-.36+.35*f.gaze.y*(1.-shut);
    d=fcLids(d,e,.205,up,min(lo,up+.02),.04);
    fcPut(d*.9,FSKIN,h);
    fcBall(e,.205,f.gaze,s,up,min(lo,up+.02),.030,shut);
    // brows
    float b=sdBez(a,vec3(.96,.17+.05*f.brow,.12),vec3(.97,.29+.07*f.brow,.34),vec3(.74,.17+.04*f.brow,.60),.055,.03);
    if(b<.1)b-=.04*(noise(vec3(h.xy*9.+h.z*4.,h.z*13.))-.5);
    fcPut(b*.8,FHAIR,h);
    fcPut(fcBeard(h,f.mouth),FHAIR,h);
    fcPut(fcJonahHair(h,a),FHAIR,h);
    vec3 q;float t=fcFelt(h,q,.05,0.);fcPut(t,FFELT,q);
    fcDrips(q,0.,f.wet);
    // body
    vec3 c=p;c.y-=.05*f.breath;
    float w=sdEll(c-vec3(-.35,-2.75,0),vec3(1.05,1.0,2.1));
    w=smin(w,sdLimb(c,vec3(-.3,-1.6,0),vec3(-.35,-2.4,0),.62,.9),.3);
    w+=.03*sin(c.x*4.+c.z*3.+3.*c.y);
    fcPut(w*.8,FCLOTH,c);
    float col=abs(length((c.xz-vec2(-.28,0))/vec2(1.,1.05))-(.66+.32*(c.y+1.35)*.6))-.05;
    col=smax(col,abs(c.y+1.45+.18*c.x)-.32,.05);
    col=max(col,(c.x-.25)-abs(c.z)*1.1);
    fcPut(col*.7,FCLOTH,c);
    float th=atan(c.z,c.x+.2);
    float kf=length(vec2(length(c.xz-vec2(-.22,0))-.60,(c.y+1.32+.22*c.x)*.75))-.15;
    kf+=.05*fcPart(vec2(th*2.2+c.y*2.4,th*.8+c.y));
    fcPut(kf*.7,FSCARF,c);
}

// ------------------------------------------------------------------ Ida
float fcIdaSkin(vec3 p,Face f){
    vec3 a=fcMir(p,.002);
    float o=max(f.mouth,0.);
    float d=sdEll(p-vec3(-.10,.33,0),vec3(.92,.80,.80));
    d=smin(d,sdEll(p-vec3(.20,-.20,0),vec3(.60,.62,.64)),.2);
    d=smin(d,length(a-vec3(.47,-.35,.38))-.31,.22);                             // cheeks
    d=smin(d,sdLimb(p,vec3(.42,-.52,0),vec3(.67,-.62-.05*o,0),.27,.155),.24);  // small chin
    d=smin(d,sdLimb(p,vec3(-.14,-.5,0),vec3(-.24,-1.6,0),.29,.32),.16);         // neck
    d=smax(d,-sdEll(a-vec3(.92,-.0,.39),vec3(.19,.19,.22)),.12);                // orbit
    float n=sdLimb(p,vec3(.80,-.02,0),vec3(.90,-.19,0),.045,.06);
    n=smin(n,length(p-vec3(.925,-.215,0))-.074,.06);
    n=smin(n,length(a-vec3(.865,-.245,.08))-.050,.05);
    d=smin(d,n,.12);
    // mouth: a cupid's bow and a full lower lip
    d=smin(d,sdEll(p-vec3(.74,-.48,0),vec3(.13,.15,.20)),.08);
    d=smin(d,sdBez(a,vec3(.875,-.425,.0),vec3(.885,-.415,.08),vec3(.79,-.475+.03*f.mouth,.18),.030,.012),.035);
    d=smin(d,sdLimb(a,vec3(.865,-.545-.06*o,.0),vec3(.80,-.515-.03*o,.12),.042,.02),.035);
    d=smax(d,-sdBez(a,vec3(.91,-.485-.03*o,0),vec3(.89,-.49-.03*o,.10),vec3(.78,-.475+.035*f.mouth,.21),.018+.035*o,.012),.015);
    d=smax(d,-(length(p-vec3(.94,-.355,0))-.035),.04);                          // philtrum
    // ear
    vec3 e=a-vec3(-.04,-.08,.80);e.xz=rot(.45)*e.xz;
    float ear=smax(sdEll(e,vec3(.13,.21,.06)),-sdEll(e-vec3(.02,.02,.06),vec3(.08,.13,.05)),.03);
    return smin(d,ear,.05);
}
// A plait: strands folding over each other in a V, all the way down. lat: the
// direction across it as the lens sees it.
float fcBraid(vec3 p,vec3 a,vec3 b,vec3 c,float r0,float r1,vec2 lat){
    float d=sdBez(p,a,b,c,r0,r1);
    if(d>.15)return d;
    float t=sat((a.y-p.y)/(a.y-c.y));vec3 m=mix(mix(a,b,t),mix(b,c,t),t);
    float x=dot(p.xz-m.xz,lat)/r0,v=p.y*3.6-abs(x)*.55+step(0.,x)*.5;
    float k=smoothstep(.30,.5,abs(fract(v)-.5))+.7*smoothstep(.22,.0,abs(x));
    return (d+.075*min(k,1.))*.7;
}
void ida(vec3 p,Face f){
    p/=HEADS;
    float bd=sdEll(p-vec3(-.1,-.5,0),vec3(1.6,2.1,1.9));
    if(bd>.6){put(bd*HEADS,FHAIR,p);return;}
    vec3 h=fcHead(p,f,vec3(-.22,-.85,0));
    float s=h.z<0.?-1.:1.;
    vec3 a=vec3(h.xy,abs(h.z));
    float d=fcIdaSkin(h,f);
    vec3 e=a-vec3(.620,-.03,.345);e.xz=rot(-.25)*e.xz;e.yz=rot(.06+.22*f.lid)*e.yz;
    float up=mix(.62+.45*f.gaze.y+.12*f.brow,-.62,f.lid),lo=mix(-.44+.25*f.gaze.y,-.62,f.lid*f.lid);
    d=fcLids(d,e,.240,up,min(lo,up+.02),.07);
    fcPut(d*.9,FSOFT,h);
    fcBall(e,.240,f.gaze,s,up,min(lo,up+.02),mix(.027,.050,f.lid),f.lid);
    float o=max(f.mouth,0.);
    fcPut(sdBez(a,vec3(.865,-.485-.03*o,0),vec3(.865,-.495-.03*o,.09),vec3(.785,-.462+.035*f.mouth,.175),.024+.03*o,.010),FINK,h);
    // brows, light as a pencil
    float b=sdBez(a,vec3(.84,.36+.06*f.brow,.17),vec3(.86,.48+.09*f.brow,.36),vec3(.66,.38+.05*f.brow,.56),.018,.010);
    fcPut(b,FINK,h);
    // hair: a cap parted down the middle, drawn back over the ears
    vec3 q=h-vec3(-.12,.34,0);
    float c=sdEll(q,vec3(.99,.88,.90));
    c=smin(c,sdEll(h-vec3(-.45,-.20,0),vec3(.55,.55,.72)),.2);
    float line=length((h-vec3(1.02,-.20,0))/vec3(.86,.92,.80))-1.;
    c=smax(c,-line*.8,.07);
    c=smax(c,-(length((a-vec3(.10,-.18,.88))*vec3(1.,.8,1.))-.22),.06);
    if(c<.2){
        c+=.10*smoothstep(.06,.0,abs(h.z+.05+.03*sin(h.x*5.)))*smoothstep(.2,.5,h.y);  // the parting
        vec2 r=h.xy-vec2(-.22,-.45);                                       // every strand runs to the plait
        c+=.07*fcPart(vec2(atan(r.y,r.x)*3.3+a.z*.8+s,length(r)*.8))*smoothstep(.04,.2,a.z);
    }
    vec3 dark=vec3(10,0,0);
    fcPut(c*.75,FHAIR,h-dark);
    // plaits follow the head late and swing a little
    float w=f.wind*.12*sin(T*1.7+s);
    vec3 r=vec3(h.xy,abs(h.z));
    fcPut(fcBraid(mix(r,vec3(p.xy,abs(p.z)),smoothstep(-.5,-1.3,p.y)),vec3(-.22,-.36,.76),vec3(-.30+w,-1.0,1.02),vec3(.18+w*2.,-1.75,.74),.21,.15,normalize(vec2(1.,-s))),FHAIR,h-dark);
    // strays
    if(f.wind>=0.){
        float g=f.wind*(.10*sin(T*2.3)+.06*sin(T*3.9+1.));
        fcPut(sdBez(h,vec3(.52,.60,.42),vec3(.86,.30+g,.62),vec3(.56+g,-.22,.72+g),.020,.012),FINK,h);
        fcPut(sdBez(h,vec3(.56,.66,-.30),vec3(.92,.42,-.52),vec3(.62+g,-.05,-.74-g),.020,.012),FINK,h);
    }
    // dress and a white collar
    vec3 u=p;u.y-=.04*f.breath;
    float w2=sdEll(u-vec3(-.25,-2.05,0),vec3(.75,.85,1.35));
    w2=smin(w2,sdLimb(u,vec3(-.22,-1.18,0),vec3(-.25,-2.,0),.36,.6),.3);
    w2+=.05*fcPart(vec2(u.z*2.4,u.y*.8));
    fcPut(w2*.8,FCLOTH,u);
    float k=length(vec2(length(u.xz-vec2(-.2,0))-.47-.35*(-1.12-u.y),(u.y+1.22+.16*u.x)*.6))-.085;
    k=smax(k,.03-abs(u.z)-max(-u.x,0.)-.25*max(-1.1-u.y,0.),.04);
    fcPut(k*.8,FBONNET,u);
}

// ------------------------------------------------------------------ Ada
float fcAdaSkin(vec3 p,Face f){
    vec3 a=fcMir(p,.0015);
    float d=sdEll(p-vec3(-.10,.40,0),vec3(.95,.76,.72));
    d=smin(d,sdEll(p-vec3(.20,-.24,0),vec3(.60,.68,.57)),.2);
    d=smin(d,sdLimb(a,vec3(.02,-.46,.46),vec3(.60,-.88,.12),.13,.14),.2);
    d=smin(d,length(p-vec3(.74,-.90,0))-.14,.13);
    d=smin(d,sdLimb(a,vec3(.67,-.21,.36),vec3(.34,-.15,.58),.135,.10),.2);        // cheekbone
    d=smin(d,sdLimb(a,vec3(.83,.23,.10),vec3(.60,.25,.52),.10,.07),.15);          // brow
    d=smax(d,-sdEll(a-vec3(.95,.02,.36),vec3(.20,.13,.19)),.10);                  // orbit
    d=smax(d,-sdEll(a-vec3(.54,-.56,.68),vec3(.30,.24,.13)),.2);                  // hollow of the cheek
    d=smin(d,sdLimb(p,vec3(-.15,-.6,0),vec3(-.28,-1.9,0),.35,.40),.18);
    float n=sdLimb(p,vec3(.88,.10,0),vec3(1.08,-.25,0),.052,.066);
    n=smin(n,sdLimb(a,vec3(.82,.08,.03),vec3(.94,-.30,.09),.05,.08),.12);
    n=smin(n,length(p-vec3(1.09,-.28,0))-.082,.06);
    n=smin(n,length(a-vec3(.96,-.325,.10))-.060,.05);
    n=smax(n,-sdEll(a-vec3(1.03,-.385,.06),vec3(.06,.045,.032)),.02);
    d=smin(d,n,.09);
    d=smin(d,sdEll(p-vec3(.76,-.58,0),vec3(.17,.20,.25)),.09);
    d=smin(d,sdBez(a,vec3(.955,-.535,0),vec3(.955,-.53,.09),vec3(.83,-.60+.03*f.mouth,.20),.034,.012),.035);
    d=smin(d,sdLimb(a,vec3(.935,-.665,0),vec3(.86,-.635,.12),.048,.02),.035);
    d=smax(d,-sdBez(a,vec3(.98,-.27,.20),vec3(.97,-.42,.33),vec3(.84,-.62,.32),.018,.014),.06);
    return d;
}
void ada(vec3 p,Face f){
    p/=HEADS;
    float bd=sdEll(p-vec3(.0,-.6,0),vec3(2.0,2.4,2.4));
    if(bd>.6){put(bd*HEADS,FBONNET,p);return;}
    vec3 h=fcHead(p,f,vec3(-.26,-1.0,0));
    float s=h.z<0.?-1.:1.;
    vec3 a=vec3(h.xy,abs(h.z));
    float d=fcAdaSkin(h,f);
    vec3 e=a-vec3(.675,.0,.330);e.xz=rot(-.22)*e.xz;e.yz=rot(.05+.16*f.lid)*e.yz;
    float up=mix(.42+.5*f.gaze.y,-.72,f.lid),lo=mix(-.36+.3*f.gaze.y,-.70,f.lid*f.lid);
    d=fcLids(d,e,.205,up,min(lo,up+.02),.05);
    fcPut(d*.9,FSOFT,h);
    fcBall(e,.205,f.gaze,s,up,min(lo,up+.02),mix(.026,.036,f.lid),f.lid);
    float o=max(f.mouth,0.);
    fcPut(sdBez(a,vec3(.945,-.60-.02*o,0),vec3(.945,-.61-.02*o,.11),vec3(.82,-.605+.03*f.mouth,.21),.020+.02*o,.010),FINK,h);
    fcPut(sdBez(a,vec3(.91,.23+.10*f.brow,.12),vec3(.92,.36+.05*f.brow,.36),vec3(.68,.24-.02*f.brow,.58),.026,.012),FINK,h);
    if(f.tear>0.){
        vec3 t0=vec3(.80,-.13,.34),t2=mix(t0,vec3(.68,-.72,.36),f.tear);
        fcPut(sdBez(a,t0,mix(t0,t2,.5)+vec3(.06,0,.03),t2,.012,.026),FSTEEL,FWATER);
    }
    // hair, parted and drawn down over the temples
    float c=sdEll(h-vec3(-.10,.36,0),vec3(.99,.84,.80));
    float line=length((h-vec3(1.02,-.26,0))/vec3(.80,.92,.68))-1.;
    c=smax(c,-line*.7,.06);c=max(c,-.55-h.y);
    if(c<.2)c+=.08*smoothstep(.05,.0,abs(h.z))+.06*fcPart(vec2(h.y*2.+a.z*3.4,h.x*1.2+s))*smoothstep(.04,.2,a.z);
    fcPut(c*.75,FHAIR,h-FDARK);
    // the bonnet: a deep stiff hood, gathered crown, a frill over the neck
    vec3 b=h-vec3(0,.12,0);
    float an=atan(b.z,b.y);
    vec2 w=vec2(b.y/1.12,b.z/(.99+.10*smoothstep(.2,-.8,b.y)));
    float rr=length(w);
    float lip=1.06+.24*smoothstep(-.7,1.,b.y)-.36*smoothstep(.0,-.9,b.y)+.03*sin(an*5.+1.);
    float hood=abs((rr-1.)*.98-.05*smoothstep(.4,1.5,h.x)+.012*cos(an*14.))-.040;
    hood-=.032*smoothstep(lip-.16,lip-.05,h.x);                                  // corded edge
    hood=smax(hood,max(h.x-lip,-.25-h.x),.05);
    hood=smax(hood,-.78-b.y+.25*h.x,.05);
    fcPut(hood*.8,FBONNET,h);
    float cr=sdEll(h-vec3(-.42,.18,0),vec3(.86,.98,1.0));
    cr=max(cr,h.x+.12);
    if(cr<.2)cr+=.07*fcPart(vec2(atan(h.z,h.y-.1)*2.6,h.x*1.2));
    fcPut(cr*.75,FBONNET,h);
    float band=length(vec2(length(vec2((h.y-.14)/1.03,h.z/.97))-1.03,h.x+.20))-.075;
    fcPut(max(band,-.75-h.y)*.8,FBONNET,h);
    vec3 g=h-vec3(-.38,-.95,0);
    float fr=abs(length(g.xz/vec2(1.,1.1))-(.72-.36*g.y)+.05*sin(atan(g.z,g.x)*9.))-.035;
    fr=smax(fr,abs(g.y)-.34,.04);fr=max(fr,g.x-.12);
    fcPut(fr*.7,FBONNET,h);
    // ribbons, tied under the jaw
    fcPut(sdBez(a,vec3(.42,-.66,.86),vec3(.60,-1.0,.50),vec3(.66,-1.10,.04),.050,.045),FBONNET,h);
    fcPut(sdBez(p,vec3(.66,-1.12,.02),vec3(.98,-1.0,.36),vec3(.70,-1.26,.30),.065,.05),FBONNET,p);
    fcPut(sdBez(p,vec3(.66,-1.12,-.02),vec3(.95,-1.0,-.34),vec3(.70,-1.28,-.28),.065,.05),FBONNET,p);
    fcPut(sdBez(p,vec3(.66,-1.12,.0),vec3(.86,-1.35,.10),vec3(.76+.05*f.wind*sin(T*2.),-1.85,.16),.055,.075),FBONNET,p);
    // shawl
    vec3 u=p;u.y-=.04*f.breath;
    float v=sdEll(u-vec3(-.30,-2.45,0),vec3(1.0,1.0,1.75));
    v=smin(v,sdLimb(u,vec3(-.28,-1.35,0),vec3(-.3,-2.2,0),.44,.8),.35);
    v+=.07*fcPart(vec2(abs(u.z)*1.9+u.y*1.5,u.y*.6+s));
    fcPut(v*.75,FCLOTH,u);
}

// ------------------------------------------------------------------ the rider
void rider(vec3 p,Face f){
    p/=HEADS;
    float bd=sdEll(p-vec3(-.1,-.6,0),vec3(2.0,2.4,2.6));
    if(bd>.6){put(bd*HEADS,FFELT,p);return;}
    vec3 h=fcHead(p,f,vec3(-.28,-1.05,0));
    float s=h.z<0.?-1.:1.;
    vec3 a=vec3(h.xy,abs(h.z));
    float d=fcJonahSkin(h,f);
    vec3 e=a-vec3(.705,-.02,.335);e.xz=rot(-.22)*e.xz;e.yz=rot(-.14)*e.yz;
    float up=mix(.50+.5*f.gaze.y,-.2,f.lid),lo=-.38+.35*f.gaze.y*(1.-f.lid);
    d=fcLids(d,e,.22,up,min(lo,up+.02),.04);
    fcPut(d*.9,FSKIN,h);
    fcBall(e,.22,f.gaze,s,up,min(lo,up+.02),.026,f.lid);
    fcPut(sdBez(a,vec3(1.0,.17,.09),vec3(1.0,.28,.32),vec3(.76,.32,.60),.050,.03),FINK,h);
    // bandanna: tented on the nose, tied behind, sucked in and blown out
    float puff=.035*f.breath;
    float k=sdEll(h-vec3(.18,-.42,0),vec3(.80,.62,.76));
    k=smin(k,sdLimb(h,vec3(1.13,-.27,0),vec3(.92+puff,-.85,0),.195,.24),.28);
    k=smin(k,sdLimb(h,vec3(.72+puff,-.9,0),vec3(.55,-1.75,.05),.36,.10),.25);
    float cut=h.y+.13+.10*a.z-.10*smoothstep(.35,.0,a.z)+.03*h.z;
    if(k<.2){
        vec2 r=vec2(h.x+.25,h.y+.12);
        k+=.075*fcPart(vec2(atan(r.y,r.x)*3.2+h.z*1.6,length(r)*.9+h.z*.7));
    }
    k=smax(k,cut,.04);
    fcPut(k*.75,FSCARF,h);
    // hat pulled down to the brows
    vec3 q,m=h+vec3(0,.03,0);
    float t=fcFelt(m,q,.03,.02);fcPut(t,FFELT,q);
    fcPut(fcJonahHair(h,a),FHAIR,h-FDARK);
    // coat, collar up
    vec3 c=p;c.y-=.05*f.breath;
    float w=sdEll(c-vec3(-.35,-2.7,0),vec3(1.05,1.0,2.1));
    w=smin(w,sdLimb(c,vec3(-.3,-1.6,0),vec3(-.35,-2.4,0),.62,.9),.3);
    fcPut(w*.8,FCLOTH,c);
    float col=abs(length((c.xz-vec2(-.28,0))/vec2(1.,1.1))-(.72+.40*(c.y+1.2)*.6))-.05;
    col=smax(col,abs(c.y+1.25+.12*c.x)-.42,.05);
    col=max(col,(c.x-.05)-abs(c.z)*.9);
    fcPut(col*.7,FCLOTH,c);
}

// ------------------------------------------------------------------ the hunter
// Jonah with his cheek on the stock. The barrel runs out along +x under his eye.
void hunter(vec3 p,Face f){
    jonah(p,f);
    p/=HEADS;
    vec3 q=p-vec3(0,-.335,.335);
    float bd=max(max(q.x-5.2,-q.x),length(q.yz)-.7);
    if(bd>.4){put(bd*HEADS,FSTEEL,q);return;}
    vec2 y=abs(q.yz);
    float b=max(max(y.x,y.y),(y.x+y.y)*.7071)-.125;
    fcPut(max(b,abs(q.x-3.0)-1.75),FSTEEL,q);
    fcPut(max(length(q.yz)-.062,abs(q.x-4.72)-.05),FINK,q);
    fcPut(sdBox(q-vec3(4.55,.17,0),vec3(.10,.075,.020))-.006,FSTEEL,q);          // front blade
    float r=sdBox(q-vec3(1.75,.17,0),vec3(.035,.11,.17))-.01;                    // rear leaf
    r=max(r,-(length(vec2(max(.24-q.y,0.)*1.,q.z))-.065));
    fcPut(r,FSTEEL,q-FWOOD);
    fcPut(sdLimb(q,vec3(3.6,-.13,0),vec3(1.2,-.16,0),.13,.17),FSTEEL,q-FWOOD);   // fore-stock
    fcPut(sdLimb(q,vec3(1.3,-.12,.02),vec3(.0,-.52,.10),.17,.22),FSTEEL,q-FWOOD);// wrist and butt
    fcPut(sdLimb(q,vec3(1.12,.0,.15),vec3(1.02,.20,.17),.05,.04),FSTEEL,q-FWOOD);// hammer
}

// Folds, lids and lips stay inked even in full light. Multiply it into sh.
float faceCrease(vec3 p,vec3 n,float s){
    int m=M;vec3 q=Q;float o=0.;s*=HEADS;
    for(int i=1;i<=4;i++){float h=s*float(i)*.25;o+=max(h-map(p+n*h),0.)/h;}
    M=m;Q=q;return smoothstep(.62,.22,o*.25);
}
// Shadow with steps small enough for a nose.
float faceShadow(vec3 p,vec3 n,vec3 l,float k){
    int m=M;vec3 q=Q;float r=1.,t=.03*HEADS;p+=n*.015*HEADS;
    for(int i=0;i<80;i++){float d=map(p+l*t);r=min(r,k*d/t);if(r<.004||t>5.*HEADS)break;t+=clamp(d,.012*HEADS,.5*HEADS);}
    M=m;Q=q;r=sat(r);return r*r*(3.-2.*r);
}
// Half a woodcut: an S curve around the terminator, brush marks only inside it.
float fcInk(float x,float b,float hard,float reach){return dry(noir(x,hard),b,reach);}
float paintFace(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    px/=HEADS;
    float k=sat(dot(n,l)*1.05+.12),b;
    if(M==FINK)return 0.;
    if(M==FSTEEL){
        if(Q.z>50.){SPECK=1.;return 1.;}
        if(Q.y<-50.)return sat(.28*k*sh+.9*pow(sat(dot(reflect(rd,n),l)),9.)*sh);
        return sat(amb*.5+.5*k*sh+1.1*pow(sat(dot(reflect(rd,n),l)),5.)*sh);
    }
    if(M==FEYE){
        SPECK=1.;                                        // the lab must not sweep up a catchlight
        float r=length(Q);vec3 q=Q/r;
        float a=length(q.yz)+step(q.x,0.)*9.;
        float iris=r>.21?.62:.47;
        float t=.08+amb+EYELIGHT*sat(2.4*dot(n,-rd)-.7)+1.1*k*sh;
        float in_=smoothstep(iris+.05,iris-.05,a);
        // Close enough to see into it: a bright crescent under a black pupil.
        float deep=smoothstep(4.,6.,iris*r/px),fan=a/iris;
        float ring=smoothstep(.42,.50,fan)*smoothstep(.84,.76,fan)*smoothstep(.20,-.15,dot(q.zy,GLINT)/length(GLINT)+.05*sin(atan(q.y,q.z)*17.));
        t=mix(t,ring*deep,in_);
        float g=length(q.zy-GLINT)*r+step(q.x,0.);
        return max(t,1.25*smoothstep(1.25,.95,g/max(px,r*.10)));
    }
    if(M==FSKIN||M==FSOFT){
        if(M==FSOFT)k*=mix(.42,1.,smoothstep(-1.0,-.86,Q.y+.3*Q.x-.12));   // throat, under the chin
        b=strokes(vec2(Q.y+.5*Q.x,Q.z*1.4-Q.x),px,1.1,5.);
        return fcInk(amb+k*sh,b,1.7,.45);
    }
    if(M==FHAIR){
        if(Q.x<-5.){                                     // dark and brushed: one bright band
            b=strokes(vec2(Q.y+.4*Q.x,Q.z*1.3+Q.x),px,3.,6.);
            float g=max(dot(n,l),0.);
            return fcInk(amb*.3+1.05*pow(g,2.4)*sh,b,1.4,.7);
        }
        b=strokes(vec2(Q.y+.35*Q.x,Q.z*1.2+Q.x),px,1.1,6.);
        return fcInk(amb*.6+mix(.40,.9,smoothstep(-.15,.25,Q.x))*k*sh,b,1.3,.6);
    }
    if(M==FFELT){
        b=strokes(vec2(atan(Q.z,Q.x)*1.2,Q.y),px,1.4,5.);
        return fcInk(amb*.3+.62*k*sh*DRAB,b,1.6,.6);
    }
    b=strokes(vec2(Q.y,Q.z+Q.x),px,3.,6.);
    if(M==FBONNET){
        // Sun through thin cotton outside, a black cave inside.
        float an=atan(Q.z,Q.y-.12);
        float cave=step((length(vec2((Q.y-.12)/1.12,Q.z/(.99+.10*smoothstep(.2,-.8,Q.y-.12))))-1.)*.98
            -.05*smoothstep(.4,1.5,Q.x)+.012*cos(an*14.),.0)*step(-.2,Q.x)*step(-.80,Q.y)*step(Q.x,.96+.24*smoothstep(-.7,1.,Q.y)-.36*smoothstep(.12,-.78,Q.y));
        return fcInk(amb+k*sh*mix(1.,.38,cave)+CLOTHGLOW*(.3+.7*sat(-dot(n,l)*1.5))*(1.-cave),b,1.5,.6);
    }
    return fcInk(amb*.3+.6*k*sh*DRAB,b,1.5,.7);
}
// Everything at once for a hit at p: normal, cast shadow, folds, paint.
float lightFace(vec3 p,vec3 rd,vec3 l,float t,float crease,float amb){
    vec3 n=normal(p,.004*HEADS);
    return paintFace(n,rd,l,faceShadow(p,n,l,14.)*faceCrease(p,n,crease),footprint(t),amb);
}
