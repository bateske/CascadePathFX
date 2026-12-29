// PEOPLE. The company, full figure, for medium and wide shots (14 to 60 pixels tall).
// Needs march.glsl. Materials 10..19. For a face over 20 pixels use faces.glsl.
//
//   Body B=stage(WHO_ADA,poseWalk(gait(WHO_ADA,X,.58),.58),vec3(-X,0,0),PI);
//
// shoot() poses and stages everybody ONCE per pixel into globals, scene() only draws
// them. Never call a pose, solve() or stage() inside scene(): it runs for every step.
//
//   WHO    WHO_JONAH 2.1 m with hat, WHO_ADA 1.8, WHO_IDA 1.2, WHO_NELL 1.7,
//          WHO_EMMET 1.55, WHO_RIDER 2.0 (also the hunter and anyone at a fort gate)
//   SPACE  Metres, soles on y=0, facing +x, their left hand towards +z. West on screen
//          is turn=PI. Pose lengths are body units (1 = about a metre on Jonah), so one
//          pose fits everybody.
//
// MAKING A FIGURE
//   Body solve(int who,Pose a)                       standing at the origin facing +x
//   Body stage(int who,Pose a,vec3 at,float turn)    standing on the set. 0 +x, PI -x
//   void person(vec3 p,Body r)                       draw one
//   CAST[0..5], CASTN, void company(vec3 p)          draw a crowd in one loop. Use this
//                                                    for two or more: it compiles once. Six
//                                                    at most, more needs #define PEOPLE_MAX 8
//                                                    before the include and costs double
//   void castFor(vec3 o,vec3 d)                      optional, halves the cost. Call it
//                                                    before march() with the ray and again
//                                                    before shadow() with p and l, or set
//                                                    CASTMASK=-1 to have everyone back
//   vec3 into(Body,vec3 world)  outof(Body,vec3 own) between the set and a figure's space
//   vec3 handR(Body) handL(Body) headOf(Body)        in the figure's space. outof() them
//                                                    to hang a prop or a light there
//   PEOPLE_PX=footprint(distance)                    set it before march(). Limbs, brims,
//                                                    braids and props never get thinner than
//                                                    the panel can show. Folds and coat
//                                                    fronts are cut only when there is room
//
// POSES    t seconds, ph cycles, everything already breathes and overlaps
//   poseStand(t)          weight on the left hip       poseSit(t,low)      .52 a log, 1 the ground
//   poseWalk(ph,stride)   stride .55 to .72            poseKneel(t)        one knee
//   gait(who,metres,stride)  the ph that plants feet   poseLayFlower(t,k)  k 0..1 to the ground
//   poseRun(ph)           ph=T*1.75, 2 m/s for Ida     poseCrouch(t)       low, rifle ready
//   poseHaul(ph)          line over the shoulder       poseSweep(t,x)      x -1..1 weight thrown in
//   poseRide(ph)          2.1 bounds a second. The seat is at y .97*1.02, put it on the saddle
//   poseAsleep(t,lying)   the child, see doCradle
// BUSINESS  takes a pose, gives it back with something for the arms. k 0..1 plays it.
//   doWave(a,k,t) right hand      doHat(a,k) off and over the heart   doFiddle(a,t)
//   doLantern(a,k) right hand     doAim(a,k) rifle to the shoulder    doCarry(a) at port
//   doAkimbo(a) fist on the hip   doCradle(a,t,lying) 1 across the lap, 0 on the shoulder
//   doReach(a,hand,left)          one hand to a place. hand.w says what xyz means:
//        0 from the shoulder in the chest's frame   1 metres in the figure's space
//        2 body units in the figure's space         3 from the middle of the head
//   Two people holding hands: pick a point in the world, doReach() both to
//   vec4(into(body,point),1). See shot 1 of tests/people.glsl.
//   Then nudge anything: a.look.x (left) .y (up) .z (tilt), a.lag, a.blink=1., a.wind.
//   Body inArms(Body adult,int who,Pose child,float lying)   puts the child in her arms
//
// IN THE HAND   p is the world point, r whoever holds it
//   goad(p,r,dir)      dir in his own space, vec3(.8,.52,0) is up and forward
//   rifle(p,r)         lies from right hand to left     rifleAt(p,grip,dir,up)
//   lantern(p,r,swing) lanternAt(p,at,swing)            light: outof(r,handR(r))-vec3(0,.28,0)
//   fiddle(p,r)        with doFiddle, bow included
//   wildflower(p,at,dir,face,r)   r is the radius of the head. Keep r over 2.5 footprints
//   sweepOar(p,grip,blade)  rope(p,a,b,sag)
//   The hat follows Pose.hat by itself. For Ida hat=1 means she has put hers down.
//
// LIGHT    float paintPerson(n,rd,l,sh,px,amb)
//   Every garment is solid black or white, and turns at its own angle to the light: linen
//   (Ada's bonnet, Ida's dress, Nell's and Emmet's shirts) early, skin, calico, hats, then
//   wool late, boots and hair only a glint. amb .03 to .06.
//   * Silhouette on paper or sun: INK=0. Best at 14 to 30 pixels. Works for everybody.
//   * Paper ground with form: key from the side and a little in front, RIM=-.8.
//   * Night: key low from a fire or lamp, RIM=.9 towards the moon. Leave the lantern out
//     of scene() while shadow() runs or its base blacks out the floor.
//   * GAIN 1.2 opens up dark coats. A key straight behind the lens flattens everyone.
const int PCOAT=10,PHAT=11,PSKIN=12,PHAIR=13,PLINEN=14,PCALICO=15,PLEATHER=16,PWOOD=17,PGLOW=18,PPITCH=19;
const int WHO_JONAH=0,WHO_ADA=1,WHO_IDA=2,WHO_NELL=3,WHO_EMMET=4,WHO_RIDER=5;
float PEOPLE_PX=0.;

struct Pose{
    vec3 hip;                 // pelvis, moved from where it stands. Body units
    float low;                // 0 standing, .5 on a log or one knee, 1 on the ground
    float yaw,roll;           // pelvis turned to his left, dropped on his left
    float lean,side,twist;    // spine forward, to his left, shoulders against hips
    vec3 look;                // head turned left, up, tipped left. Absolute
    vec4 hr,hl;               // hands, see the header for w
    vec3 fr,fl;               // soles of the feet
    vec2 toe;                 // + heel up, - toes up. right, left
    vec3 kr,kl;               // where the knees point
    float elbow;              // 0 at the ribs, 1 out like wings
    vec3 lag;                 // hems, braids and tails are left behind by this much
    float breath,blink,hat,wind;
};
struct Body{
    int who;float s,hk,blink,wind,hat;
    vec3 at;vec2 way;         // where it stands and which way it faces, as cos and sin
    vec3 P,C,N,H;mat3 B,K,W;
    vec3 sr,er,hr,sl,el,hl;
    vec3 ur,kr,ar,ul,kl,al;vec2 toe;vec3 fwd;
    vec3 wa,wb;vec2 w0,w1;    // waist and hem
    vec3 hatAt,lag;float seat;
    vec3 lo,hi;               // box round everything, metres
    // the tailor's card: what each part is cut from and how full
    ivec4 cut;                // skirt, torso, sleeve, forearm
    int hose;                 // legs
    vec4 bell;                // curve, fold, slit, thigh showing through
    vec3 trunk;               // chest, waist, depth
    vec4 arm;                 // radius, cuff, puff radius, how far down the puff goes
    vec3 leg;                 // radius, boot size, neck
    vec2 face;                // nose, cheek
};

// ---- skeleton ----------------------------------------------------------
mat3 ppFrame(float yaw,float lean,float side){
    vec3 x=vec3(cos(yaw),0,sin(yaw)),z=vec3(-x.z,0,x.x);
    vec3 y=normalize(vec3(0,cos(lean)*cos(side),0)+x*sin(lean)+z*sin(side));
    x=normalize(x-y*dot(x,y));return mat3(x,y,cross(x,y));
}
// scale, hip height, back, half shoulders, head scale
void ppBuild(int who,out float s,out float hip,out float back,out float sh,out float hk){
    if(who==WHO_JONAH){s=1.03;hip=.96;back=.47;sh=.205;hk=1.20;}
    else if(who==WHO_ADA){s=.95;hip=.95;back=.43;sh=.15;hk=1.18;}
    else if(who==WHO_IDA){s=.71;hip=.80;back=.39;sh=.135;hk=1.50;}
    else if(who==WHO_NELL){s=.93;hip=.96;back=.43;sh=.15;hk=1.16;}
    else if(who==WHO_EMMET){s=.82;hip=.94;back=.41;sh=.165;hk=1.38;}
    else {s=1.02;hip=.97;back=.47;sh=.215;hk=1.16;}
}
vec3 ppLegAt(vec3 u,vec3 k,vec3 a,float y){
    return y>k.y?mix(k,u,sat((y-k.y)/max(u.y-k.y,.02))):mix(a,k,sat((y-a.y)/max(k.y-a.y,.02)));
}
vec3 ppAnkle(vec3 f,float toe,vec3 fwd,float boot){
    vec3 a=f+vec3(0,.085*boot,0);
    if(toe>0.)a+=fwd*.13*(1.-cos(toe))+vec3(0,.13*sin(toe),0);else a+=vec3(0,.05*sin(-toe),0);
    return a;
}
vec3 ppHand(vec4 h,vec3 sh,mat3 B,vec3 H,mat3 K,float hk,float s){
    return h.w<.5?sh+B*h.xyz:h.w<1.5?h.xyz/s:h.w<2.5?h.xyz:H+K*h.xyz*hk;
}
void ppTailor(inout Body r){
    if(r.who==WHO_JONAH){r.cut=ivec4(PCOAT,PCOAT,PCOAT,PCOAT);r.hose=PLEATHER;r.bell=vec4(.7,.09,.13,0);r.trunk=vec3(.145,.130,.70);r.arm=vec4(.070,.014,0,0);r.leg=vec3(.072,1.12,.050);r.face=vec2(1.1,0);}
    else if(r.who==WHO_ADA){r.cut=ivec4(PCALICO,PCALICO,PCALICO,PCALICO);r.hose=PLEATHER;r.bell=vec4(.58,.10,0,.115);r.trunk=vec3(.115,.095,.76);r.arm=vec4(.054,0,0,0);r.leg=vec3(.05,.9,.042);r.face=vec2(.75,.35);}
    else if(r.who==WHO_IDA){r.cut=ivec4(PLINEN,PLINEN,PLINEN,PSKIN);r.hose=PLEATHER;r.bell=vec4(.7,.11,0,.09);r.trunk=vec3(.115,.105,.80);r.arm=vec4(.047,0,.088,.45);r.leg=vec3(.048,1.5,.045);r.face=vec2(.35,1.);}
    else if(r.who==WHO_NELL){r.cut=ivec4(PCOAT,PLINEN,PLINEN,PSKIN);r.hose=PLEATHER;r.bell=vec4(.5,.10,0,.095);r.trunk=vec3(.108,.072,.76);r.arm=vec4(.045,0,.072,.95);r.leg=vec3(.05,.95,.040);r.face=vec2(.65,.5);}
    else if(r.who==WHO_EMMET){r.cut=ivec4(PCOAT,PLINEN,PLINEN,PSKIN);r.hose=PCOAT;r.bell=vec4(0);r.trunk=vec3(.118,.10,.74);r.arm=vec4(.050,0,.070,1.);r.leg=vec3(.066,1.25,.045);r.face=vec2(.6,.6);}
    else{r.cut=ivec4(PCOAT,PCOAT,PCOAT,PCOAT);r.hose=PLEATHER;r.bell=vec4(.7,.12,.20,0);r.trunk=vec3(.145,.120,.68);r.arm=vec4(.070,.012,0,0);r.leg=vec3(.070,1.10,.050);r.face=vec2(1,0);}
}
Body solve(int who,Pose a){
    Body r;float s,hip,back,sh,hk;ppBuild(who,s,hip,back,sh,hk);
    r.who=who;r.s=s;r.hk=hk;r.blink=a.blink;r.wind=a.wind;r.hat=a.hat;r.lag=a.lag;
    r.P=vec3(0,mix(hip,.13,a.low),0)+a.hip;
    mat3 G=ppFrame(a.yaw,a.lean*.3,a.roll);
    r.B=ppFrame(a.yaw+a.twist,a.lean,a.side);
    r.C=r.P+normalize(G[1]*.7+r.B[1])*(back+.012*a.breath);
    r.N=r.C+r.B[1]*.07+r.B[0]*.01;
    r.K=ppFrame(a.look.x,-a.look.y,a.look.z);
    r.H=r.N+normalize(r.B[1]+r.K[1])*(who==WHO_JONAH||who==WHO_RIDER?.112:.124)*hk+r.K[0]*.025*hk;
    r.sr=r.C-r.B[2]*sh+r.B[1]*.010*a.breath;r.sl=r.C+r.B[2]*sh+r.B[1]*.010*a.breath;
    vec3 tr=ppHand(a.hr,r.sr,r.B,r.H,r.K,hk,s),tl=ppHand(a.hl,r.sl,r.B,r.H,r.K,hk,s);
    r.sr+=r.B[1]*.08*sat((tr.y-r.sr.y)*2.5);r.sl+=r.B[1]*.08*sat((tl.y-r.sl.y)*2.5);   // shoulders shrug
    const float U=.285,F=.275;
    tr=r.sr+(tr-r.sr)*min(1.,(U+F-.004)/max(length(tr-r.sr),1e-3));
    tl=r.sl+(tl-r.sl)*min(1.,(U+F-.004)/max(length(tl-r.sl),1e-3));
    r.er=joint(r.sr,tr,U,F,r.B*vec3(-.7,-.55,-.25-1.4*a.elbow));r.hr=tr;
    r.el=joint(r.sl,tl,U,F,r.B*vec3(-.7,-.55,.25+1.4*a.elbow));r.hl=tl;
    r.fwd=vec3(cos(a.yaw*.5),0,sin(a.yaw*.5));r.toe=a.toe;
    r.ur=r.P-G[2]*.085-G[1]*.03;r.ul=r.P+G[2]*.085-G[1]*.03;
    float L=(hip-.115)*.507,boot=who==WHO_IDA?1.25:who==WHO_EMMET?1.12:1.;
    r.ar=ppAnkle(a.fr,a.toe.x,r.fwd,boot);r.al=ppAnkle(a.fl,a.toe.y,r.fwd,boot);
    vec3 d=r.ar-r.ur;r.ar=r.ur+d*min(1.,(2.*L-.002)/length(d));
    d=r.al-r.ul;r.al=r.ul+d*min(1.,(2.*L-.002)/length(d));
    r.kr=joint(r.ur,r.ar,L,L,a.kr-G[2]*.12);r.kl=joint(r.ul,r.al,L,L,a.kl+G[2]*.12);
    r.kr.y=max(r.kr.y,.07);r.kl.y=max(r.kl.y,.07);
    // Cloth hung from the hips. It has to go round the legs and it arrives late.
    float len=who==WHO_JONAH?.47:who==WHO_ADA?.90:who==WHO_IDA?.31:who==WHO_NELL?.80:who==WHO_RIDER?.70:.0;
    vec2 w1=who==WHO_JONAH?vec2(.25,.27):who==WHO_ADA?vec2(.40,.42):who==WHO_IDA?vec2(.30,.32):who==WHO_NELL?vec2(.30,.32):vec2(.33,.35);
    r.w0=who==WHO_JONAH||who==WHO_RIDER?vec2(.140,.175):who==WHO_ADA?vec2(.12,.14):who==WHO_IDA?vec2(.12,.13):vec2(.092,.112);
    r.wa=r.P+G[1]*.10;
    float y=max(r.P.y-len,.025);
    vec3 g0=ppLegAt(r.ur,r.kr,r.ar,y),g1=ppLegAt(r.ul,r.kl,r.al,y);
    float seat=smoothstep(.25,.8,1.+((r.kr.y+r.kl.y)*.5-r.P.y)/L);r.seat=seat;   // how far the thighs have come up
    float lo=min(g0.x,g1.x),hi=max(g0.x,g1.x);
    if(who==WHO_ADA||who==WHO_NELL||who==WHO_IDA){          // skirts cover folded legs
        lo=mix(lo,min(min(lo,r.P.x),min(r.ar.x,r.al.x)),seat);hi=mix(hi,max(max(r.kr.x,r.kl.x),hi),seat);
    }else{lo=mix(lo,r.P.x-.16,seat);hi=mix(hi,r.P.x+.08,seat);}
    r.w1=max(w1,vec2((hi-lo)*.5+.13,abs(g0.z-g1.z)*.5+.14));
    r.wb=vec3(mix(r.P.x,(lo+hi)*.5,.85),y,mix(r.P.z,(g0.z+g1.z)*.5,.6))+vec3(a.lag.x,max(a.lag.y,0.),a.lag.z);
    // The hat leaves the head with the right hand and ends crown out on the chest.
    float k=smoothstep(.36,.62,a.hat);
    vec3 up=normalize(mix(r.K[1],r.B[0]*.8+r.B[1]*.45-r.B[2]*.15,k)),fx=normalize(mix(r.K[0],-r.B[1],k));
    fx=normalize(fx-up*dot(fx,up));r.W=mat3(fx,up,cross(fx,up));
    r.hatAt=mix(r.H+r.K*vec3(-.008,.078,0)*hk,r.hr+r.B*vec3(.05,.02,.07),k);
    // Box
    vec3 a0=min(min(min(r.ar,r.al),min(r.kr,r.kl)),min(min(r.hr,r.hl),min(r.er,r.el)));
    vec3 a1=max(max(max(r.ar,r.al),max(r.kr,r.kl)),max(max(r.hr,r.hl),max(r.er,r.el)));
    a0=min(a0,r.P-.22);a1=max(a1,r.P+.22);
    if(len>0.){a0=min(a0,r.wb-vec3(r.w1.x+.10,.05,r.w1.y+.10));a1=max(a1,vec3(r.wb.x+r.w1.x+.10,0,r.wb.z+r.w1.y+.10));}
    a0=min(a0,r.H-vec3(.30,.34,.30)*hk);a1=max(a1,r.H+vec3(.32,.36,.30)*hk);
    if(a.hat>.3){a0=min(a0,r.hatAt-.32*hk);a1=max(a1,r.hatAt+.32*hk);}
    r.lo=(a0-.13)*s;r.hi=(a1+.13)*s;
    ppTailor(r);r.at=vec3(0);r.way=vec2(1,0);
    return r;
}
// The same, standing at `at` in the world and turned. 0 faces +x, PI faces -x, PI/2 faces +z.
Body stage(int who,Pose a,vec3 at,float turn){Body r=solve(who,a);r.at=at;r.way=vec2(cos(turn),sin(turn));return r;}
vec3 into(Body r,vec3 p){p-=r.at;return vec3(p.x*r.way.x+p.z*r.way.y,p.y,p.z*r.way.x-p.x*r.way.y);}   // world to figure
vec3 outof(Body r,vec3 q){return r.at+vec3(q.x*r.way.x-q.z*r.way.y,q.y,q.z*r.way.x+q.x*r.way.y);}     // figure to world
// Useful places on a finished figure, in metres in its own space.
vec3 handR(Body r){return (r.hr+normalize(r.hr-r.er)*.03)*r.s;}
vec3 handL(Body r){return (r.hl+normalize(r.hl-r.el)*.03)*r.s;}
vec3 headOf(Body r){return r.H*r.s;}

// ---- sewing ------------------------------------------------------------
float PS=1.;                                           // metres per unit of the piece being built
void ppPut(float d,int m,vec3 q){put(d*PS,m,q*PS);}
void ppMeld(float d,int m,vec3 q,float k){meld(d*PS,m,q*PS,k*PS);}
float ppR(float r){return max(r,.62*PEOPLE_PX/PS);}    // never thinner than the panel can show
// Cloth from a waist to a hem, folds deepening as it falls. Leaves ppCut above
// zero in the bottom of the deepest folds, for a tapering black cut.
float ppCut=-1.;
int ppFold(int m){return ppCut>0.&&PEOPLE_PX<.055*PS?PPITCH:m;}
float ppBell(vec3 p,vec3 a,vec3 b,vec2 r0,vec2 r1,float curve,float fold,float seed,float tilt){
    float k=sat((a.y-p.y)/max(a.y-b.y,.05));
    vec2 c=mix(a.xz,b.xz,k*(.55+.45*k)),r=mix(r0,r1,pow(k,curve)),q=p.xz-c;
    float e=length(q/r),g=atan(q.y*r.x,q.x*r.y);
    float f=.62*sin(g*5.+seed+.6*sin(k*3.+seed))+.38*sin(g*8.-seed*1.7+k*2.);
    ppCut=-f-1.02+.42*k*smoothstep(.12,.5,k);f*=fold*sqrt(k);
    float d=length(q)*(1.-(1.+f)/max(e,.03));
    float hem=b.y+tilt*q.x+.022*sin(g*3.+seed*1.3)-p.y;
    return smax(d*.8,max(hem,p.y-a.y),.05);
}
void ppArm(vec3 p,vec3 s,vec3 e,vec3 h,float r,int sleeve,int fore,float cuff){
    ppMeld(sdLimb(p,s,e,ppR(r*1.18),ppR(r)),sleeve,p-s,.06);
    vec3 w=mix(e,h,.84),u=normalize(h-e);
    ppMeld(sdLimb(p,e,w,ppR(r),ppR(r*.8)+cuff),fore,p-e,.03);
    ppMeld(sdLimb(p,h-u*.02,h+u*.05,ppR(.040),ppR(.050)),PSKIN,p-h,.012);
}
void ppBoot(vec3 p,vec3 k,vec3 a,float toe,vec3 fwd,float b){
    vec3 f=fwd*cos(toe)-vec3(0,sin(toe),0),u=fwd*sin(toe)+vec3(0,cos(toe),0);
    ppPut(sdLimb(p,mix(a,k,.42*b),a,ppR(.070*b),ppR(.060*b)),PLEATHER,p-a);
    float d=sdLimb(p,a-f*.045*b-u*.03*b,a+f*.16*b-u*.040*b,.058*b,.046*b);
    ppMeld(smax(d,-dot(p-a,u)-.083*b,.02),PLEATHER,p-a,.04);
}
void ppLeg(vec3 p,vec3 u,vec3 k,vec3 a,float r,int m){
    ppPut(smin(sdLimb(p,u,k,ppR(r*1.3),ppR(r)),sdLimb(p,k,mix(k,a,.85),ppR(r),ppR(r*.82)),.04),m,p-k);
}
// Bare head facing +x, about .25 tall. Cheeks fill it out for the young.
void ppFace(vec3 q,float blink,float nose,float cheek){
    float z=abs(q.z);vec3 a=vec3(q.xy,z);
    float d=sdEll(q-vec3(-.005,.024,0),vec3(.106,.116,.090));
    d=smin(d,sdEll(q-vec3(.036,-.060,0),vec3(.064,.064,.056+.018*cheek)),.05);
    d=smin(d,length(a-vec3(.062,-.040,.040))-.030-.014*cheek,.03);
    d=smin(d,sdLimb(q,vec3(.092,.018,0),vec3(.100+.030*nose,-.020,0),.010,.015+.003*nose),.022);
    ppPut(d,PSKIN,q);
    float e=max(.013,.52*PEOPLE_PX/PS);
    if(blink<.5)ppPut(length((a-vec3(.091,.002,.038))*vec3(1,1,.7))-e,PPITCH,q);
    if(PEOPLE_PX<.018*PS)ppPut(sdEll(q-vec3(.098,-.070,0),vec3(.012,.0045,.024)),PPITCH,q);
}
// Felt hat, y=0 is the brim. droop pulls front and back down, tall lifts the crown.
void ppFelt(vec3 q,float big,float tall,float droop){
    float a=atan(q.z,q.x),l=length(q.xz);
    float R=(.248+.030*cos(2.*a)+.012*sin(3.*a+1.))*big,e=l/R;
    float y=q.y-e*e*e*(-droop*(.5+.5*cos(2.*a))+.034*(.5-.5*cos(2.*a))+.010*sin(3.*a+.6));
    float h=max(.010,.45*PEOPLE_PX/PS);
    ppPut(length(vec2(max(l-R+h,0.),y))*.8-h*.8,PHAT,q);
    vec3 c=q-vec3(-.01,.0,0);c.x+=c.y*.10;
    float d=sdLimb(c*vec3(.86,1.,1.02),vec3(0,.02,0),vec3(0,.108*tall,0),.104,.092);
    float top=.108*tall+.092;
    d=smax(d,.052-length(vec2(c.y-top-.022-c.x*.30,c.z*.85)),.03);      // creased from above
    d=smax(d,.060-length(vec3(c.x+.005,c.y-top-.024,c.z*.3)),.04);      // and dented in the middle
    ppMeld(d,PHAT,q,.02);
}

// ---- the company -------------------------------------------------------
// Straw or felt laid on its side needs a brim that never thins out.
float ppBrim(float r){return max(r,.45*PEOPLE_PX/PS);}
void ppBodyParts(vec3 p,Body r){
    float dark=max(.012,.5*PEOPLE_PX/PS);
    // legs, boots
    ppLeg(p,r.ur,r.kr,r.ar,r.leg.x,r.hose);ppLeg(p,r.ul,r.kl,r.al,r.leg.x,r.hose);
    ppBoot(p,r.kr,r.ar,r.toe.x,r.fwd,r.leg.y);ppBoot(p,r.kl,r.al,r.toe.y,r.fwd,r.leg.y);
    // skirt, coat or duster
    if(r.bell.x>0.){
        float d=ppBell(p,r.wa,r.wb,r.w0,r.w1,r.bell.x,r.bell.y,r.lag.z*22.+r.wind*.6+float(r.who)*2.,.08);
        int m=ppFold(r.cut.x);
        if(r.bell.z>0.){                                     // split up the front
            float k=sat((r.wa.y-p.y)/max(r.wa.y-r.wb.y,.05));
            vec2 q=p.xz-mix(r.P.xz,r.wb.xz,k);
            d=smax(d,-max(abs(q.y+.01)-r.bell.z*k*k-.004,-q.x),.02);
        }else{                                               // thighs and knees push through a skirt
            float w=r.bell.w,k=.08+.05*r.seat,y=min(r.wb.y+.05,min(r.kr.y,r.kl.y)-.02);
            d=smin(smin(d,sdLimb(p,r.ur,mix(r.ur,r.kr,.95),w*1.05,w*.95),k),sdLimb(p,r.ul,mix(r.ul,r.kl,.95),w*1.05,w*.95),k);
            if(r.seat>.1){                                   // and it hangs from them when she sits
                vec3 a=(r.kr+r.kl)*.5,e=p-a;e.z=sign(e.z)*max(abs(e.z)-abs(r.kr.z-r.kl.z)*.5,0.);
                float drop=a.y-y,v=sat((a.y-p.y)/max(drop,.05)),sag=.045*sin(p.z*17.+r.wind*.5+1.3*sin(p.z*7.))*v;
                if(sag>.045*(1.25-.45*v)&&PEOPLE_PX<.055*PS&&p.x>a.x)m=PPITCH;   // the deepest fold in front
                d=smin(d,max(sdLimb(e,vec3(0),vec3(.02,-drop,0),w*.95,w*1.2)+sag,r.wb.y-.01-p.y)*.85+(1.-r.seat)*.1,.10);
            }
        }
        ppPut(d,m,p-r.P);
    }else ppMeld(sdLimb((p-r.P)*r.B*vec3(1,1,.8),vec3(0,-.03,0),vec3(0,.12,0),.105,.10),r.cut.x,p-r.P,.05);
    // trunk
    vec3 c=(p-r.C)*r.B,w=(r.wa-r.C)*r.B,v=vec3(1,1,r.trunk.z);
    int m=r.cut.y;
    if(r.who==WHO_EMMET){float x=c.x<0.?abs(c.z)-.10-.45*c.y:abs(c.z)-.080;if(abs(x)<dark*1.3)m=PPITCH;}   // braces, crossed behind
    if(r.who==WHO_JONAH&&PEOPLE_PX<.05&&c.x>0.&&abs(c.z+.02)<.012-.03*c.y)m=PPITCH;                          // coat front
    ppMeld(sdLimb(c*v,vec3(-.005,-.09,0),w*v,r.trunk.x,r.trunk.y),m,c,.04);
    ppMeld(sdLimb(p,r.sr,r.sl,.072,.072),m,c,.09);
    // arms
    ppArm(p,r.sr,r.er,r.hr,r.arm.x,r.cut.z,r.cut.w,r.arm.y);ppArm(p,r.sl,r.el,r.hl,r.arm.x,r.cut.z,r.cut.w,r.arm.y);
    if(r.arm.z>0.){
        ppMeld(sdLimb(p,mix(r.sr,r.er,.2),mix(r.sr,r.er,r.arm.w),r.arm.z,r.arm.z*1.05),r.cut.z,p-r.sr,.03);
        ppMeld(sdLimb(p,mix(r.sl,r.el,.2),mix(r.sl,r.el,r.arm.w),r.arm.z,r.arm.z*1.05),r.cut.z,p-r.sl,.03);
    }
    ppMeld(sdLimb(p,r.C,mix(r.N,r.H,.6),r.leg.z*1.3,r.leg.z),PSKIN,p-r.N,.03);
    // what they wear on their shoulders
    if(r.who==WHO_JONAH)
        ppMeld(max(sdLimb(c,vec3(-.01,.03,0),vec3(-.02,.105,0),.095,.088),c.x*.7+c.y*.3-.055),PCOAT,c,.03);
    else if(r.who==WHO_ADA||r.who==WHO_RIDER){               // shawl to a point behind, or a cape
        bool shawl=r.who==WHO_ADA;
        float s=ppBell(c,vec3(-.01,.085,0),vec3(-.03+r.lag.x*.35,shawl?-.32:-.21,r.lag.z*.4),vec2(.07,.08),shawl?vec2(.165,.25):vec2(.17,.29),.6,.07,1.+r.wind*.6,shawl?0.:.12);
        if(shawl){
            s=smin(s,sdLimb(p,r.sr,mix(r.sr,r.er,.8),.078,.080),.05);s=smin(s,sdLimb(p,r.sl,mix(r.sl,r.el,.8),.078,.080),.05);
            s=smax(s,-.21+.60*c.x+.45*abs(c.z)+.012*sin(c.z*60.)-c.y,.02);
        }
        ppMeld(s*.9,PCOAT,c,.015);
    }else if(r.who==WHO_IDA&&r.hat<.5){                      // straw hat hung down her back on its ribbon
        vec3 h=c-vec3(-.245+r.lag.x*.5,-.215,r.lag.z*.5);
        h.xy=rot(1.02+r.lag.x*2.)*h.xy;h.x=-h.x;
        float l=length(h.xz),t=ppBrim(.013),y=h.y-.03*sin(atan(h.z,h.x)*2.+1.)*l/.25;
        ppPut((length(vec2(max(l-.235+t,0.),y))-t)*.85,PLINEN,h.xzy+vec3(0,0,3.));
        ppMeld(sdLimb(h,vec3(0,.02,0),vec3(0,.055,0),.112,.092),PLINEN,h.xzy+vec3(0,0,3.),.02);
    }
}
void ppHeadParts(vec3 q,Body r){                             // q in head units, 0 at the middle of the skull
    ppFace(q,r.blink,r.face.x,r.face.y);
    float t=ppBrim(.011);
    if(r.who==WHO_JONAH){
        float b=sdLimb(q,vec3(.050,-.080,0),vec3(.100,-.190,0),.076,.028);
        b=smin(b,sdEll(q-vec3(.0,-.03,0),vec3(.085,.085,.094)),.03);
        b=smax(b,-sdEll(q-vec3(.135,.004,0),vec3(.085,.046,.066)),.015);
        b=min(b,sdLimb(vec3(q.xy,abs(q.z)),vec3(.106,-.040,.008),vec3(.074,-.066,.052),.020,.014));   // moustache
        ppPut(b,PHAIR,q);
        ppPut(sdEll(q-vec3(-.024,.040,0),vec3(.108,.106,.098)),PHAIR,q);
    }else if(r.who==WHO_ADA){
        ppPut(sdEll(q-vec3(-.03,.03,0),vec3(.10,.105,.094)),PHAIR,q);
        // Slat bonnet. A scoop for the face, gathered round behind, a curtain on the neck.
        const float big=1.12;
        vec3 o=(q-vec3(-.012,.020,0))/big;
        float R=1.+.20*smoothstep(-.02,.24,o.x);
        float tube=(length(o.yz/vec2(.138,.126)/R)-1.)*.126;
        tube=mix(tube,sdEll(o-vec3(-.005,0,0),vec3(.142,.138,.126)),smoothstep(.02,-.02,o.x));
        float lip=o.x-.200-.42*o.y+1.1*o.z*o.z;               // the top reaches further than the chin
        ppPut(smax(max(abs(tube)-t,lip),-o.y-.112-.10*o.x,.01)*.85*big,PLINEN,q);
        ppPut(max(max(tube+t*.5,.03-o.x),max(o.x-.085,-o.y-.10))*big,PPITCH,q);
        float cu=ppBell(q,vec3(-.040,-.060,0),vec3(-.085+r.lag.x*.5,-.225,r.lag.z*.4),vec2(.098,.105),vec2(.120,.150),.8,.12,2.+r.wind,.25);
        ppPut(smax(cu,q.x-.02,.02),PLINEN,q);
    }else if(r.who==WHO_IDA){
        float hair=sdEll(q-vec3(-.024,.036,0),vec3(.112,.116,.104));
        ppPut(smax(hair,-sdEll(q-vec3(.125,-.050,0),vec3(.080,.090,.092)),.015),PHAIR,q);
        for(int i=-1;i<=1;i+=2){                              // braids that will not lie down
            float f=float(i);
            vec3 a=vec3(-.075,.020,.075*f),e=vec3(-.232,-.125-.02*f,.150*f)+r.lag*vec3(1.4,1.6,1.4)/r.hk,b=vec3(-.18,.085,.15*f);
            ppPut((sdBez(q,a,b,e,ppR(.026),ppR(.021))+.006*sin((q.x-q.y)*75.))*.85,PHAIR,q);
            ppPut(length(q-e)-ppR(.024),PLINEN,q);
        }
    }else if(r.who==WHO_NELL){
        float hair=sdEll(q-vec3(-.026,.036,0),vec3(.112,.114,.100));
        hair=smax(hair,-sdEll(q-vec3(.125,-.045,0),vec3(.078,.095,.092)),.015);
        ppPut(smin(hair,sdEll(q-vec3(-.120,.090,0),vec3(.060,.056,.056)),.02),PHAIR,q);
        // Bonnet shoved back, a scoop hanging at the nape.
        vec3 c=q-vec3(-.135+r.lag.x*.4,-.135,r.lag.z*.4);c.xy=rot(.75)*c.xy;
        ppPut(max(abs(sdEll(c,vec3(.105,.115,.135)))-t,c.y-.045)*.9,PLINEN,c+vec3(0,0,3.));
    }else if(r.who==WHO_EMMET){
        ppPut(smax(sdEll(q-vec3(-.026,.015,0),vec3(.108,.112,.099)),q.x-.03,.02),PHAIR,q);
        vec3 h=q-vec3(-.02,.082,0);h.xy=rot(-.10)*h.xy;      // cap, a soft bag and a stub of a peak
        ppPut(sdEll(h-vec3(-.025,.040,.012),vec3(.150,.072,.145)),PHAT,q);
        vec3 k=h-vec3(.120,-.010,0);
        ppPut(length(vec2(max(length(k.xz*vec2(1.,.82))-.092,0.),k.y+.35*k.x+1.6*k.z*k.z))-t,PHAT,q);
    }else{
        ppPut(sdEll(q-vec3(-.022,.030,0),vec3(.108,.108,.098)),PHAIR,q);
        float b=sdLimb(q*vec3(1,1,.92),vec3(.035,-.045,0),vec3(.070,-.18,0),.098,.030);   // bandanna
        ppPut(smax(b,q.y+.022-.10*q.x,.01),PCALICO,q);
    }
}
// Anyone. p in world space if the body was staged, else already moved to stand at the origin.
void person(vec3 p,Body r){
    p=into(r,p);
    float b=sdBox(p-(r.lo+r.hi)*.5,(r.hi-r.lo)*.5);
    if(b>.35){put(b,PCOAT,p);return;}
    float d0=D;int m0=M;vec3 q0=Q;D=1e4;PS=r.s;p/=r.s;
    ppBodyParts(p,r);
    PS=r.s*r.hk;
    vec3 q=(p-r.H)*r.K/r.hk;
    float far=length(q-vec3(-.02,-.01,0))-.33;
    if(far>.10)ppPut(far,PHAIR,q);else ppHeadParts(q,r);
    if(r.who==WHO_JONAH||r.who==WHO_RIDER){
        q=(p-r.hatAt)*r.W/r.hk;
        far=length(q-vec3(0,.08,0))-.37;
        if(far>.10)ppPut(far,PHAT,q);
        else{q.xy=rot(-.07)*q.xy;if(r.who==WHO_JONAH)ppFelt(q,1.18,1.55,.040);else ppFelt(q+vec3(0,.012,0),1.22,.90,.010);}
    }
    if(d0<D){D=d0;M=m0;Q=q0;}
}

// The whole cast in one go. Fill CAST in shoot(), call company() in scene(). One
// loop compiles once, so five people cost the compiler no more than one.
// Six is the most the card keeps close at hand: at seven everything takes twice as long.
#ifndef PEOPLE_MAX
#define PEOPLE_MAX 6
#endif
Body CAST[PEOPLE_MAX];int CASTN=0,CASTMASK=-1;
void company(vec3 p){for(int i=0;i<CASTN;i++)if((CASTMASK>>i&1)!=0)person(p,CAST[i]);}
// Leave out everyone this ray cannot touch. Call it before march(), and again with
// the light direction before shadow(). Halves the cost of a crowd. Optional.
void castFor(vec3 o,vec3 d){
    CASTMASK=0;
    for(int i=0;i<CASTN;i++){
        vec3 a=into(CAST[i],o),b=into(CAST[i],o+d)-a;b+=vec3(lessThan(abs(b),vec3(1e-5)))*2e-5;
        vec3 u=(CAST[i].lo-.04-a)/b,v=(CAST[i].hi+.04-a)/b,s=min(u,v),e=max(u,v);
        if(max(max(s.x,s.y),max(s.z,0.))<=min(e.x,min(e.y,e.z)))CASTMASK|=1<<i;
    }
}

// ---- in the hand -------------------------------------------------------
float ppT(float r){return max(r,.60*PEOPLE_PX);}
// Ox goad, 2.4 m, crooked like the branch it was. dir points at the business end.
void goad(vec3 p,Body r,vec3 dir){
    p=into(r,p);    vec3 h=handR(r),b=p-h;float a=dot(b,dir);
    if(abs(a-.6)>1.7||length(b-dir*a)>.5){put(max(max(abs(a-.6)-1.3,length(b-dir*a)-.15),.2),PWOOD,b);return;}
    vec3 bend=cross(dir,vec3(0,0,1))*.05;
    put(min(sdBez(p,h-dir*.50,h-dir*.2-bend*.6,h,ppT(.021),ppT(.020)),sdBez(p,h,h+dir*.8+bend*1.6,h+dir*1.7-bend,ppT(.020),ppT(.013))),PWOOD,vec3(b.z,a,b.x));
}
// Long half-stock rifle. It lies along the line from the right hand to the left.
void rifleAt(vec3 p,vec3 grip,vec3 dir,vec3 up){
    vec3 b=p-grip;
    if(length(b-dir*.35)>1.35){put(length(b-dir*.35)-1.,PWOOD,b);return;}
    up=normalize(up-dir*dot(up,dir));vec3 q=vec3(dot(b,dir),dot(b,up),dot(b,cross(dir,up)));
    float d=sdLimb(q,vec3(.02,.030,0),vec3(1.12,.045,0),ppT(.018),ppT(.015));              // barrel
    d=min(d,sdLimb(q,vec3(.06,.012,0),vec3(.62,.020,0),ppT(.024),ppT(.018)));              // half stock
    float s=sdLimb(q,vec3(.06,.010,0),vec3(-.10,-.020,0),ppT(.026),ppT(.024));             // wrist
    s=smin(s,sdLimb(q,vec3(-.11,-.030,0),vec3(-.29,-.085,0),ppT(.028),ppT(.056)),.04);     // butt
    s=smax(s,.10-length(q.xy-vec2(-.415,-.075)),.01);
    put(min(d,s),PWOOD,q.yxz);
    put(sdLimb(q,vec3(.0,.045,.0),vec3(-.035,.085,0),ppT(.012),ppT(.012)),PLEATHER,q);     // hammer
    put(max(abs(length(q.xy-vec2(.0,-.035))-.034)-.007,abs(q.z)-.01),PLEATHER,q);          // guard
}
void rifle(vec3 p,Body r){p=into(r,p);vec3 a=handR(r),d=normalize(handL(r)-a);rifleAt(p,a+vec3(0,.02,0),d,vec3(0,1,0));}
// Storm lantern hanging from the right hand. swing in radians.
void lanternAt(vec3 p,vec3 at,float swing){
    vec3 q=p-at;
    if(length(q+vec3(0,.2,0))>.6){put(length(q+vec3(0,.2,0))-.35,PLEATHER,q);return;}
    q.xy=rot(swing)*q.xy;q.y+=.27;
    float t=ppT(.010);
    put(length(vec2(length(q.xy-vec2(0,.12))-.125,q.z))-t+step(q.y,.12),PLEATHER,q);       // bail
    put(sdLimb(q,vec3(0,.135,0),vec3(0,.115,0),.035,.080),PLEATHER,q);                      // cap
    put(sdEll(q,vec3(.084,.108,.084)),PGLOW,q);
    put(sdCyl(q+vec3(0,.120,0),.082,.028)-.008,PLEATHER,q);
    if(PEOPLE_PX<.014)for(int i=0;i<3;i++){float a=float(i)*2.094+.4;vec2 c=vec2(cos(a),sin(a))*.092;put(sdSeg(q,vec3(c.x,-.11,c.y),vec3(c.x,.11,c.y))-t*.55,PLEATHER,q);}
}
void lantern(vec3 p,Body r,float swing){lanternAt(into(r,p),handR(r),swing);}
// Fiddle under the chin, neck in the left hand, bow in the right. A quarter over
// life size and rolled to show its face, so the waist reads.
vec3 ppChin(Body r){return (r.C+r.B*vec3(.06,.095,.09))*r.s;}
void fiddle(vec3 p,Body r){
    p=into(r,p);
    vec3 a=ppChin(r),b=handL(r),d=normalize(b-a);float L=length(b-a);
    if(length(p-mix(a,b,.6))>1.3){put(length(p-mix(a,b,.6))-.9,PWOOD,p);return;}
    vec3 up=normalize(r.B[1]*.75-r.B[2]*.75+r.B[0]*.2);up=normalize(up-d*dot(up,d));
    vec3 q=p-a;q=vec3(dot(q,d),dot(q,up),dot(q,cross(d,up)));
    float w=mix(.128,.104,smoothstep(.10,.36,q.x))-.034*smoothstep(.075,.0,abs(q.x-.225));   // two bouts and a waist
    float t=max(.030,.55*PEOPLE_PX);
    float bd=max(length(vec2(max(abs(q.x-.21)-.105,0.),q.z))-w,abs(q.y)-t)*.8;
    bool hole=q.y>0.&&abs(abs(q.z)-.052-.02*(q.x-.2)*5.)<max(.007,.3*PEOPLE_PX)&&abs(q.x-.23)<.055&&PEOPLE_PX<.03;
    put(bd,hole?PPITCH:PWOOD,q);
    put(sdLimb(q,vec3(.20,t+.012,0),vec3(L+.07,t+.006,0),ppT(.017),ppT(.015)),PLEATHER,q);    // fingerboard, neck
    put(length((q-vec3(L+.10,t,0))*vec3(.8,1,1))-ppT(.030),PLEATHER,q);                       // scroll
    vec3 s=a+d*.29+up*(t+.030),h=handR(r),e=normalize(s-h);
    put(sdLimb(p,h-e*.04,h+e*.74,ppT(.013),ppT(.010)),PGLOW,p);
}
// Daisy on a stem. at is where it is held, dir the way it grows, face where it looks.
void wildflower(vec3 p,vec3 at,vec3 dir,vec3 face,float r){
    vec3 b=p-at;float L=r*3.6;
    if(length(b-dir*L*.5)>L+.15){put(length(b-dir*L*.5)-L*.9,PLEATHER,b);return;}
    vec3 top=at+dir*L;
    put(sdBez(p,at-dir*L*.35,at+dir*L*.6-face*r*.5,top,ppT(r*.09),ppT(r*.07)),PLEATHER,b);
    put(sdLimb(p,at+dir*L*.30,at+dir*L*.52+normalize(cross(dir,face)+dir*.4)*r*1.0,ppT(r*.06),ppT(r*.14)),PLEATHER,b);
    face=normalize(face);vec3 u=normalize(cross(face,vec3(.13,1,.07))),v=cross(u,face),q=p-top;
    q=vec3(dot(q,u),dot(q,v),dot(q,face));
    float l=length(q.xy),g=atan(q.y,q.x),k=TAU/8.,c=(fract(g/k)-.5)*k,n=hash(floor(g/k)+3.);
    vec2 e=l*vec2(cos(c),sin(c));
    float pe=length(vec2(max(abs(e.x-r*.58)-r*(.26+.10*n),0.),e.y))-r*.17;                // petals, none alike
    put(max(pe,abs(q.z+.18*l*l/r-.02*r)-max(r*.07,.35*PEOPLE_PX))*.8,PGLOW,q);
    put(sdEll(q-vec3(0,0,r*.05),vec3(r*.27,r*.27,r*.16)),PPITCH,q);
}
// A long oar for a raft. grip end, blade end.
void sweepOar(vec3 p,vec3 a,vec3 b){
    float d=sdLimb(p,a,b,ppT(.045),ppT(.05));vec3 u=normalize(b-a);
    vec3 q=p-b;float x=dot(q,u);q-=u*x;q.z*=.4;
    put(d,PWOOD,p);put(max(length(q)-.11,abs(x+.35)-.55)*.6,PWOOD,p);
}
void rope(vec3 p,vec3 a,vec3 b,float sag){put(sdBez(p,a,(a+b)*.5-vec3(0,sag*2.,0),b,ppT(.022),ppT(.022)),PCALICO,p);}

// A child held by a grown-up who has done doCradle(). Stages the child in the arms.
Body inArms(Body a,int who,Pose child,float lying){
    vec3 lap=mix(a.P,mix(a.kr,a.kl,.5),.55)+vec3(-.01,.150,-.10);        // across the knees, head on the left arm
    vec3 hip=a.C+a.B*vec3(.20,-.50,.12);                                // or chest to chest, head on the left shoulder
    Body c=solve(who,child);
    vec3 at=outof(a,mix(hip,lap,lying)*a.s-c.P*c.s);
    float t=atan(a.way.y,a.way.x)+mix(PI-.12,-1.35,lying);
    c.way=vec2(cos(t),sin(t));c.at=at;return c;
}

// ---- acting ------------------------------------------------------------
Pose poseStand(float t){
    Pose a;float b=sin(t*1.75);
    a.hip=vec3(.0,-.012,.045+.012*sin(t*.55));a.low=0.;a.yaw=-.06;a.roll=-.09;a.lean=.03+.012*b;a.side=.05;a.twist=.12;
    a.look=vec3(.08*sin(t*.37),.02*sin(t*.61),.03);
    a.hr=vec4(.05,-.535,-.05,0);a.hl=vec4(.0,-.54,.05,0);
    a.fr=vec3(.15,0,-.16);a.fl=vec3(-.08,0,.10);a.toe=vec2(0);a.kr=a.kl=vec3(1,0,0);a.elbow=.15;
    a.lag=vec3(-.012*b,0,.012*sin(t*.55-.8));a.breath=b;a.blink=step(.965,fract(t*.29+.1));a.hat=0.;a.wind=t*.6;
    return a;
}
// One foot. c 0..1, the heel lands at 0, leaves at .6.
vec4 ppStep(float c,float L){
    c=fract(c);
    if(c<.6){float u=c/.6;return vec4(L*(.5-u),0,0,-.42*(1.-ease(0.,.16,u))+.85*pow(ease(.55,1.,u),1.4));}
    float u=(c-.6)/.4;
    return vec4(L*(-.5+mix(u,ease(u),.6)),.075*sin(PI*u)*(1.2-.5*u),0,mix(.95,-.42,ease(.05,.85,u)));
}
Pose poseWalk(float ph,float L){
    Pose a=poseStand(0.);float w=TAU*ph,e=L/.62;
    vec4 r=ppStep(ph,L),l=ppStep(ph+.5,L);
    a.fr=r.xyz+vec3(0,0,-.075);a.fl=l.xyz+vec3(0,0,.075);a.toe=vec2(r.w,l.w);
    a.hip=vec3(.01*sin(2.*w),-.040*e-.024*e*cos(2.*(w-.42)),-.030*cos(w-1.9));
    a.yaw=.17*e*cos(w-.1);a.roll=.075*cos(w-1.5);
    a.lean=.075+.02*cos(2.*w-1.6);a.side=.055*cos(w-1.5);a.twist=-2.1*a.yaw;
    a.look=vec3(.03*sin(w),-.03+.035*cos(2.*w-2.2),.03*cos(w-2.));
    float sr=-.62*e*cos(w-.22),sl=-sr;
    a.hr=vec4(sin(sr)*.53+.04+.05*max(sr,0.),-cos(sr)*.53+.07*max(sr,0.),-.055,0);
    a.hl=vec4(sin(sl)*.53+.04+.05*max(sl,0.),-cos(sl)*.53+.07*max(sl,0.),.055,0);
    a.elbow=.1;a.lag=vec3(-.045*e+.03*cos(2.*w-2.6),.012*sin(2.*w-1.),.055*cos(w-2.9));
    a.breath=sin(w);a.blink=0.;a.wind=.8*sin(w);
    return a;
}
// Phase of the walk after so many metres, so feet stay where they are put.
float gait(int who,float metres,float L){float s,h,b,w,k;ppBuild(who,s,h,b,w,k);return metres*.6/(L*s);}
// Running child. Both feet leave the ground. ph in strides, about 1.7 a second.
Pose poseRun(float ph){
    Pose a=poseStand(0.);float w=TAU*ph;
    for(int i=0;i<2;i++){
        float c=fract(ph+.5*float(i));vec4 f;
        if(c<.36){float u=c/.36;f=vec4(mix(.30,-.40,u),0,0,.9*u*u-.2*(1.-u));}
        else{float u=(c-.36)/.64;f=vec4(mix(-.40,.30,ease(u)),.34*sin(PI*pow(u,.75))*(1.-.45*u),0,mix(1.25,-.25,ease(u)));}
        if(i==0){a.fr=f.xyz+vec3(0,0,-.07);a.toe.x=f.w;}else{a.fl=f.xyz+vec3(0,0,.07);a.toe.y=f.w;}
    }
    a.hip=vec3(0,-.035-.055*cos(2.*w-2.3),-.02*cos(w-1.1));
    a.yaw=.26*cos(w);a.twist=-2.2*a.yaw;a.roll=.08*cos(w-1.);a.lean=.26+.04*cos(2.*w);a.side=.05*cos(w-1.);
    a.look=vec3(.0,.02+.05*cos(2.*w-1.5),.05*cos(w-1.5));
    float s=-1.05*cos(w-.1);
    a.hr=vec4(.12+.30*s,-.30+.10*abs(s),-.10,0);a.hl=vec4(.12-.30*s,-.30+.10*abs(s),.10,0);
    a.elbow=.35;a.lag=vec3(-.10,.05*sin(2.*w-2.6)+.03,.05*cos(w-2.2));a.breath=sin(w);a.wind=2.*sin(w);
    return a;
}
// On a log or box (low=.55) or flat on the ground (low=1).
Pose poseSit(float t,float low){
    Pose a=poseStand(t);float b=sin(t*1.6);
    a.low=low;a.hip=vec3(-.08,0,0);a.roll=0.;a.yaw=0.;a.twist=.05*sin(t*.4);a.lean=.16+.012*b;a.side=.02*sin(t*.5);
    a.fr=vec3(.36,0,-.13);a.fl=vec3(.27,0,.14);a.kr=a.kl=vec3(.5,1,0);
    a.hr=vec4(.27,-.36,.03,0);a.hl=vec4(.27,-.37,-.03,0);a.elbow=.45;a.look=vec3(.06*sin(t*.33),-.06,.03);
    return a;
}
// Left foot forward, right knee down.
Pose poseKneel(float t){
    Pose a=poseStand(t);
    a.low=.52;a.hip=vec3(-.02,0,0);a.roll=0.;a.yaw=0.;a.lean=.16;a.side=0.;a.twist=0.;
    a.fr=vec3(-.40,.02,-.09);a.toe=vec2(1.25,0);a.fl=vec3(.30,0,.11);a.kr=vec3(1,-1.,0);a.kl=vec3(1,1,0);
    a.hr=vec4(.16,-.46,-.02,0);a.hl=vec4(.33,-.36,.0,0);a.look=vec3(0,-.22,0);
    return a;
}
// Both knees down, reaching to lay something on the ground in front. k 0..1.
Pose poseLayFlower(float t,float k){
    Pose a=poseStand(t);float e=glide(k);
    a.low=.66;a.hip=vec3(-.10+.05*e,.03*e,0);a.roll=0.;a.yaw=0.;a.side=-.05*e;a.twist=.22*e;
    a.lean=mix(.12,.88,e)+.012*sin(t*1.7);
    a.fr=vec3(-.34,.03,-.09);a.fl=vec3(-.36,.03,.09);a.toe=vec2(1.45);a.kr=a.kl=vec3(1,-.7,0);
    a.hr=mix(vec4(.30,1.0,-.02,2.),vec4(.52,.10,-.02,2.),e);a.hr.w=2.;a.hr.y+=.05*sin(PI*e);
    a.hl=vec4(.24,-.40,-.02,0);a.elbow=.2;
    a.look=vec3(0,mix(-.2,-.62,e),.05);a.lag=vec3(.05*e,0,0);
    return a;
}
// Rifle across the knees, ready to move.
Pose poseCrouch(float t){
    Pose a=poseStand(t);float b=sin(t*1.5);
    a.low=.42;a.hip=vec3(-.08,.008*b,.0);a.roll=0.;a.yaw=-.35;a.twist=-.10;a.lean=.46+.015*b;a.side=0.;
    a.fr=vec3(-.26,0,-.13);a.toe=vec2(.75,0);a.fl=vec3(.26,0,.12);a.kr=vec3(1,.1,-.3);a.kl=vec3(1,1,.2);
    a.hr=vec4(.18,-.36,.05,0);a.hl=vec4(.46,-.20,-.10,0);a.elbow=.5;a.look=vec3(.12*sin(t*.5),.03,0);
    return a;
}
// Leaning on a raft's sweep. x -1..1 is how far the weight has gone in.
Pose poseSweep(float t,float x){
    Pose a=poseStand(t);float e=.5+.5*x;
    a.hip=vec3(mix(-.20,.18,e),-.10-.05*sin(PI*e),0);a.roll=0.;a.yaw=.10*x;a.twist=.12*x;
    a.lean=mix(-.10,.62,e);a.side=0.;
    a.fr=vec3(-.46,0,-.12);a.fl=vec3(.20,0,.14);a.toe=vec2(mix(-.1,.75,e),mix(-.30,0.,e));
    float hx=mix(.30,.74,e);
    a.hr=vec4(hx,1.16-.10*e,-.17,2.);a.hl=vec4(hx,1.20-.10*e,.17,2.);a.elbow=.6;
    a.look=vec3(0,.10-.10*e,0);a.lag=vec3(-.14*cos(PI*e)-.03,0,0);
    return a;
}
// Hauling a line over the shoulder. A slow, heavy walk.
Pose poseHaul(float ph){
    Pose a=poseWalk(ph,.52);float w=TAU*ph;
    a.lean=.60+.07*cos(2.*w-1.2);a.hip+=vec3(-.05,-.09,0);a.look.y=-.05+.08*cos(2.*w-1.8);
    a.hr=vec4(.17,-.02,.08,0);a.hl=vec4(.26,-.12,-.10,0);a.elbow=.3;a.twist=-.7*a.yaw;
    return a;
}
// In the saddle. The pelvis stays at standing height, put that on the horse. ph 0..1 per bound.
Pose poseRide(float ph){
    Pose a=poseStand(0.);float w=TAU*ph,c=cos(w);
    a.hip=vec3(.05*sin(w),.05*c,0);a.roll=0.;a.yaw=0.;a.twist=.05*c;a.side=0.;
    a.lean=.42+.12*cos(w-.9);a.look=vec3(0,.04*cos(w-1.4),0);
    a.fr=vec3(.06,.23,-.30);a.fl=vec3(.06,.23,.30);a.toe=vec2(-.15);a.kr=vec3(1,.4,-.5);a.kl=vec3(1,.4,.5);
    a.hr=vec4(.38,-.26+.05*cos(w-.6),.10,0);a.hl=vec4(.40,-.24+.05*cos(w-.6),-.08,0);a.elbow=.5;
    a.lag=vec3(-.42,.20+.12*cos(w-2.),.03*sin(w));a.wind=1.6*sin(w);
    return a;
}

// Business for the arms. Each takes a pose and gives it back with something to do.
Pose doWave(Pose a,float k,float t){                       // right hand, slowly up, then side to side
    float e=glide(k),w=sin(t*5.2)*smoothstep(.75,1.,k);
    a.hr=vec4(mix(a.hr.xyz,vec3(.12,.40,-.34-.11*w),e)+vec3(.20,0,-.06)*sin(PI*e),0);
    a.side+=.05*e;a.elbow=mix(a.elbow,.5,e);a.look.y+=.06*e;return a;
}
Pose doHat(Pose a,float k){                                // up to the brim, lift, down over the heart
    float up=glide(0.,.36,k),dn=glide(.40,1.,k);
    vec3 brim=vec3(.20,.06,-.12);
    a.hr=k<.40?vec4(mix(a.hr.xyz,vec3(.24,.32,.09),up)+vec3(.10,0,-.10)*sin(PI*up),0):vec4(mix(vec3(.24,.32,.09),vec3(.22,-.16,.17),dn)+vec3(.12,.06,-.02)*sin(PI*dn),0);
    a.hat=k;a.elbow=mix(a.elbow,.55,up);a.look.y=mix(a.look.y,-.42,ease(.45,1.,k));a.lean+=.07*dn;return a;
}
Pose doFiddle(Pose a,float t){
    float s=sin(t*5.4+.8*sin(t*1.3)),x=.33+.19*s*(.8+.2*sin(t*.9));
    a.hl=vec4(.44,.05,.07,0);
    a.hr=vec4(vec3(.28,.14,.40)+normalize(vec3(.10,-.42,-.9))*x,0);
    a.elbow=.75+.15*s;a.look=vec3(.42,-.16+.03*sin(t*2.7),.26);
    a.side+=.05*sin(t*1.35);a.twist+=.10*sin(t*1.35-.4);a.lean+=.03*sin(t*2.7);return a;
}
Pose doLantern(Pose a,float k){                            // right hand up in front, looking under it
    float e=glide(k);a.hr=vec4(mix(a.hr.xyz,vec3(.42,.30,-.16),e),0);a.elbow=mix(a.elbow,.5,e);a.lean+=.05*e;a.look.y-=.04*e;return a;
}
Pose doAim(Pose a,float k){                                // butt to the shoulder, cheek to the stock
    float e=glide(k);
    a.yaw=mix(a.yaw,-.75,e);a.twist=mix(a.twist,-.10,e);a.lean=mix(a.lean,.16,e);
    a.hr=vec4(mix(vec3(.24,-.30,.10),vec3(.36,.045,.10),e),0);a.hl=vec4(mix(vec3(.42,-.16,-.10),vec3(.47,.055,-.20),e),0);
    a.elbow=mix(.3,.8,e);a.look=mix(a.look,vec3(0,-.02,-.20),e);
    a.fr=mix(a.fr,vec3(-.24,a.fr.y,-.12),e);a.fl=mix(a.fl,vec3(.22,a.fl.y,.10),e);return a;
}
Pose doCarry(Pose a){                                      // rifle at port, or anything across the body
    a.hr=vec4(.20,-.38,.06,0);a.hl=vec4(.30,-.10,-.02,0);a.elbow=.35;return a;
}
Pose doAkimbo(Pose a){                                     // left fist on the hip, for Nell and for impatience
    a.hl=vec4(.06,-.36,-.03,0);a.elbow=1.;return a;
}
Pose doReach(Pose a,vec4 hand,bool left){                  // hold a hand, a rail, a yoke
    if(left)a.hl=hand;else a.hr=hand;return a;
}
// Arms round a child. lying 1 across the lap of a seated figure, 0 upright on the shoulder.
Pose doCradle(Pose a,float t,float lying){
    a.hl=vec4(mix(vec3(.30,-.34,-.12),vec3(.30,-.27,-.02),lying),0);
    a.hr=vec4(mix(vec3(.33,-.20,.20),vec3(.36,-.36,.06),lying),0);a.elbow=mix(.45,.8,lying);
    a.side+=.03*sin(t*.8);a.lean+=.05*lying;a.blink=max(a.blink,step(.5,lying));
    a.look=mix(vec3(.30,-.16,.24),vec3(.34+.05*sin(t*.5),-.46+.03*sin(t*.8),.12),lying);return a;
}
Pose poseAsleep(float t,float lying){                       // the child. hat=1, she has put it down
    Pose a=poseStand(t);float b=sin(t*1.3);
    a.blink=1.;a.breath=b;a.hat=1.;a.hip=vec3(0);a.roll=0.;a.yaw=0.;a.twist=0.;a.side=0.;a.lag=vec3(0);
    a.lean=mix(.08,-1.30+.02*b,lying);
    a.fr=mix(vec3(.12,.26,-.16),vec3(.52,.36,-.07),lying);a.fl=mix(vec3(.14,.23,.16),vec3(.47,.31,.09),lying);
    a.toe=mix(vec2(.7,.8),vec2(.35,.5),lying);a.kr=a.kl=mix(vec3(1,0,0),vec3(.4,1,0),lying);
    a.hr=vec4(mix(vec3(.28,.06,-.02),vec3(.03,-.42,.12),lying),0);a.hl=vec4(mix(vec3(.28,.03,.02),vec3(.17,-.36,-.10),lying),0);
    a.elbow=.4;a.look=mix(vec3(.75,-.10,.40),vec3(.62,.42,.10),lying);
    return a;
}

// ---- paint -------------------------------------------------------------
// Solid black or solid white. What tells cloth from cloth is how square to the
// light it must be before it turns: linen early, wool late, boots only a glint.
float paintPerson(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    if(M==PPITCH)return 0.;
    if(M==PGLOW)return 1.1;
    float v=M==PSKIN?1.35:M==PLINEN?1.60:M==PCALICO?1.05:M==PHAT?.78:M==PCOAT?.72:M==PWOOD?1.1:M==PHAIR?.44:.50;
    float k=sat(dot(n,l)),b=strokes(vec2(Q.y,atan(Q.z,Q.x)*.16),px,2.4,5.);
    float shine=M==PLEATHER||M==PHAIR?.75*pow(sat(dot(reflect(rd,n),l)),5.):0.;
    return dry((v*k+shine)*sh+amb,b,.35);
}
