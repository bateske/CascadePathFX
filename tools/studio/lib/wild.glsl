// WILD. Everything out there that is not ours. Needs core and march.
//
// Pose first, once per pixel, at the top of shoot(). Then draw it in scene().
//
//     Beast A;                                   // a global, so scene() can see it
//     void scene(vec3 p){deer(p-vec3(X,0,0),A);} // stands on y=0, faces +x
//     ... A=wildStand(BUCK,T,.5,0.,0.,footprint(3.7));
//
// px     The last argument of every pose is footprint(distance to the animal).
//        Legs, antlers, ears, horns and wings are never drawn thinner than the
//        panel can hold, and racks grow a little when he is small. Get it right
//        and he survives at 24 pixels wide. Hold it still during a shot.
// left   To walk west, mirror the point: p.x=-p.x before subtracting X.
// near   -z is the near side. look, turn and curl are + towards -z.
//
// FOUR LEGS     kind: BUCK DOE ELK PRONG draw with deer(p,A). BISON with bison(p,A).
//   wildStand(kind,t,look,alarm,graze,px)  breathes, shifts its weight, flicks an ear, blinks
//   wildWalk(kind,d,px)                    d metres travelled. Move it by the same d
//   wildRun(kind,ph,px)                    ph strides, about 1.6 a second. Move it 3.6 m a stride
//                                          (bison 3.4) and the hind feet hold the ground
//   wildLeap(kind,u,high,px)               one jump, u 0..1, over something about `high` tall
//   After posing you may set A.ear, A.tail (0 down, 1 flag), A.jaw, A.wink, A.rack.
//   A.poll+A.H*vec3(.36,-.05,0) is the nose, for breath. Multiply by A.s for an elk.
// HARE          hareSit(t,up,px), hareRun(ph,px), draw with hare(p,H).
// TROUT         troutSwim(t,speed,px), troutLeap(t,px), draw with trout(p*R,F). .6 m, centred.
//               Add to F.curl to turn it. Spots appear once it is 45 pixels long.
// BIRDS         birdSoar, birdFlap, birdLand, birdPerch for EAGLE RAVEN GOOSE. bird(p*R,B).
//               birdLand and birdPerch have their feet at the origin, the others their body.
// wildAim(yaw,pitch,roll) builds R. Use (p-P)*R. + yaw turns towards -z, + roll away from it.
// FAR SKY       farBird, geese, crows, farEagle return coverage in uv. No marching.
// wildBreath    a carved puff in uv.
//
// LIGHT. paintWild(n,rd,l,sh,px,amb) is hard black or white, ready for INK.
//   * On white mist or sky draw them flat black, INK=0. Nothing reads better.
//     For the eagle leave WPALE and WBILL white and set RIM=-1.35.
//   * On black, key from the near side and above: vec3(-.6,.6,-.5) for a body,
//     vec3(1,.5,-.6) for a face. Pale hair catches early, wool late. No RIM needed.
//   * A light straight behind leaves only a hairline. Bring it round, or use RIM=1.
//   * shadow(p,l,.02,2.,14.) is right for all of them. normal() step about .0012*t.
const int WHIDE=40,WPALE=41,WHORN=42,WDARK=43,WEYE=44,WSCALE=45,WFIN=46,WPLUME=47,WSHAG=48,WBILL=49;
const int BUCK=0,DOE=1,ELK=2,PRONG=3,BISON=4;
const int EAGLE=0,RAVEN=1,GOOSE=2;

// ---- four legs ---------------------------------------------------------
// Heading for things that swim and fly: (p-P)*wildAim(...) is the point in its frame.
mat3 wildAim(float yaw,float pitch,float roll){
    vec3 f=vec3(cos(pitch)*cos(yaw),sin(pitch),-cos(pitch)*sin(yaw)),z=normalize(cross(f,vec3(0,1,0))),y=cross(z,f);
    return mat3(f,y*cos(roll)+z*sin(roll),z*cos(roll)-y*sin(roll));
}
struct WLeg{vec3 a,b,c,d,e;};      // hip, stifle, hock, fetlock, toe (or shoulder, elbow, knee...)
struct Beast{
    int kind;float s,px,air;       // size, pixel in rig units, breath 0..1
    vec3 pel,che;vec2 rp,rc;       // hips and chest, with cos/sin of their pitch
    WLeg fn,ff,hn,hf;              // near legs are the -z ones
    vec3 neck,poll;mat3 H;         // neck root, top of the neck, head frame (forward, up, side)
    vec2 ear;float tail,jaw,rack,wink;
};
vec2 wTurn(vec2 p,vec2 cs){return vec2(cs.x*p.x-cs.y*p.y,cs.y*p.x+cs.x*p.y);}    // by +angle
vec2 wBack(vec2 p,vec2 cs){return vec2(cs.x*p.x+cs.y*p.y,-cs.y*p.x+cs.x*p.y);}   // and undone

struct WSpec{vec2 pel,che,hip,elb,neck;float zf,zh,thigh,shank,hcan,fore,fcan,past,neckL,ffx,hfx;};
WSpec wSpec(int k){
    if(k==BISON)return WSpec(vec2(-.80,1.04),vec2(.34,1.08),vec2(-.04,.06),vec2(.14,-.36),vec2(.34,.06),.20,.19,.40,.38,.33,.35,.27,.10,.36,.50,-.92);
    if(k==PRONG)return WSpec(vec2(-.40,.88),vec2(.24,.84),vec2(-.04,.02),vec2(.13,-.16),vec2(.18,.08),.10,.10,.28,.34,.36,.32,.28,.09,.46,.40,-.50);
    return WSpec(vec2(-.42,.88),vec2(.26,.83),vec2(-.04,.03),vec2(.12,-.17),vec2(.19,.07),.10,.10,.29,.34,.36,.31,.27,.10,.56,.41,-.50);
}
WLeg wHind(WSpec s,vec3 hip,vec3 toe,float fold){
    WLeg L;L.a=hip;L.e=toe;
    L.d=toe+s.past*vec3(normalize(mix(vec2(-.42,.9),vec2(.75,.66),fold)),0);
    vec3 h=hip-L.d;float len=length(h),slack=sat(1.-len/(s.thigh+s.shank+s.hcan));
    float a=.10+min(1.75*slack,.62);
    vec2 u=normalize(h.xy);u=wTurn(u,vec2(cos(a),sin(a)));
    L.c=L.d+s.hcan*normalize(vec3(u,h.z/len*.6));
    L.b=joint(L.a,L.c,s.thigh,s.shank,vec3(1,.25,0));
    return L;
}
WLeg wFore(WSpec s,vec3 sho,vec3 elb,vec3 toe,float fold){
    WLeg L;L.a=sho;L.b=elb;L.e=toe;
    L.d=toe+s.past*vec3(normalize(mix(vec2(-.42,.9),vec2(.85,.52),fold)),0);
    L.c=joint(L.b,L.d,s.fore,s.fcan,vec3(1,.1,0));
    vec3 v=L.d-L.c;float l=length(v);                     // out of reach: keep the bones, let the toe follow
    if(l>s.fcan*1.02){vec3 o=L.e-L.d;L.d=L.c+v/l*s.fcan;L.e=L.d+o;}
    return L;
}
// body: rise, pitch (nose up), arch of the back. feet: x from the resting place, y height, fold of the toe.
Beast wRig(int kind,vec3 body,vec3 fn,vec3 ff,vec3 hn,vec3 hf,float neckA,float headA,float yaw,float headYaw,float px){
    Beast b;WSpec s=wSpec(kind);
    b.kind=kind;b.s=kind==ELK?1.36:kind==PRONG?.88:1.;b.px=px/b.s;
    b.air=0.;b.ear=vec2(0);b.tail=0.;b.jaw=0.;b.wink=0.;
    b.rack=1.+sat((b.px-.030)*9.)*.35;
    vec2 mid=(s.pel+s.che)*.5,cs=vec2(cos(body.y),sin(body.y));
    float sh=1.-.16*max(body.z,0.);
    b.pel=vec3(mid+vec2(0,body.x)+wTurn((s.pel-mid)*vec2(sh,1.),cs),0);
    b.che=vec3(mid+vec2(0,body.x)+wTurn((s.che-mid)*vec2(sh,1.),cs),0);
    float ap=body.y+body.z*.75,ac=body.y-body.z*.45;
    b.rp=vec2(cos(ap),sin(ap));b.rc=vec2(cos(ac),sin(ac));
    vec3 hip=vec3(b.pel.xy+wTurn(s.hip,b.rp),0);
    vec2 E=b.che.xy+wTurn(s.elb,b.rc),S=b.che.xy+wTurn(s.elb*vec2(.55,-.55),b.rc);
    b.hn=wHind(s,hip+vec3(0,0,-s.zh),vec3(s.hfx+hn.x,hn.y,-s.zh),hn.z);
    b.hf=wHind(s,hip+vec3(0,0, s.zh),vec3(s.hfx+hf.x,hf.y, s.zh),hf.z);
    b.fn=wFore(s,vec3(S,-s.zf*.8),vec3(E+vec2(.16*fn.x,.10*abs(fn.x)),-s.zf),vec3(s.ffx+fn.x,fn.y,-s.zf*.9),fn.z);
    b.ff=wFore(s,vec3(S, s.zf*.8),vec3(E+vec2(.16*ff.x,.10*abs(ff.x)), s.zf),vec3(s.ffx+ff.x,ff.y, s.zf*.9),ff.z);
    b.neck=vec3(b.che.xy+wTurn(s.neck,b.rc),0);
    b.poll=b.neck+s.neckL*vec3(cos(neckA)*cos(yaw),sin(neckA),-cos(neckA)*sin(yaw));
    float y=yaw+headYaw;
    vec3 f=vec3(cos(headA)*cos(y),sin(headA),-cos(headA)*sin(y)),z=normalize(cross(f,vec3(0,1,0)));
    b.H=mat3(f,cross(z,f),z);
    return b;
}
// Standing. look: head yaw, + is towards -z. alarm 0..1 throws the head up. graze 0..1 lowers it.
Beast wildStand(int kind,float t,float look,float alarm,float graze,float px){
    float br=.5+.5*sin(t*1.7),sw=noise(t*.35)-.5;
    float nA=mix(mix(.92,1.18,alarm),-.62,graze),hA=mix(mix(-.52,-.30,alarm),-1.15,graze);
    if(kind==BISON){nA=mix(-.10+.12*alarm,-.75,graze);hA=mix(-1.0+.25*alarm,-1.25,graze);}
    nA+=.03*sin(t*.9);hA+=.025*sin(t*1.3+1.);
    vec3 body=vec3(.004*br-.02*graze,.02*alarm-.03*graze,.03);
    float weight=smoothstep(.35,.65,noise(t*.22+3.));        // rests one hind foot, then the other
    Beast b=wRig(kind,body,vec3(-.05,0,0),vec3(.13-.05*alarm,0,0),vec3(-.12,0,0),vec3(.10,.015*weight,.25*weight),nA,hA,look*.55,look*.45,px);
    b.air=br;
    float f1=noise(t*.8),f2=noise(t*.65+40.);
    b.ear=vec2(.9*(smoothstep(.55,.75,f1)-smoothstep(.45,.2,f1)),.9*(smoothstep(.55,.75,f2)-smoothstep(.45,.2,f2)))*(1.-.7*alarm);
    b.wink=step(.965,sin(t*1.9+2.*sin(t*.7)));
    b.tail=.12+.5*alarm+.35*smoothstep(.68,.8,noise(t*1.3+9.))*sin(t*17.);
    return b;
}
// One foot of a walk. Stance slides back at ground speed, swing lifts and reaches.
vec3 wStep(float ph,float duty,float stride,float lift){
    ph=fract(ph);
    if(ph<duty){float u=ph/duty;return vec3(stride*duty*(.5-u),0,.35*smoothstep(.8,1.,u));}
    float u=(ph-duty)/(1.-duty),e=u*u*(3.-2.*u);
    return vec3(stride*duty*(e-.5),lift*sin(PI*pow(u,.8)),mix(.35,1.,smoothstep(0.,.25,u))*(1.-smoothstep(.55,.95,u)));
}
// Walking. d is metres travelled, so the feet never skate.
Beast wildWalk(int kind,float d,float px){
    float sc=kind==ELK?1.36:kind==PRONG?.88:1.,st=kind==BISON?1.75:1.30,ph=d/(st*sc),du=.63;
    float li=kind==BISON?.13:.17;
    vec3 hn=wStep(ph,du,st,li),fn=wStep(ph-.24,du,st,li*1.1),hf=wStep(ph+.5,du,st,li),ff=wStep(ph+.26,du,st,li*1.1);
    float bob=sin(TAU*ph*2.);
    float nA=kind==BISON?-.12:.66,hA=kind==BISON?-1.02:-.56;
    Beast b=wRig(kind,vec3(.012*bob-.012,.014*sin(TAU*ph*2.+1.6),.03),fn,ff,hn,hf,nA+.055*sin(TAU*ph*2.+.6),hA-.04*sin(TAU*ph*2.+1.4),0.,.06*sin(TAU*ph),px);
    b.air=.5;b.ear=vec2(.25*sin(TAU*ph),-.25*sin(TAU*ph+1.));b.tail=.12+.10*sin(TAU*ph*2.);
    return b;
}
// Periodic Catmull-Rom through six keys.
vec3 wKey(vec3 a,vec3 b,vec3 c,vec3 d,vec3 e,vec3 f,float ph){
    float x=fract(ph)*6.;int i=int(x);float u=x-float(i);
    vec3 p0,p1,p2,p3;
    if(i==0){p0=f;p1=a;p2=b;p3=c;}else if(i==1){p0=a;p1=b;p2=c;p3=d;}else if(i==2){p0=b;p1=c;p2=d;p3=e;}
    else if(i==3){p0=c;p1=d;p2=e;p3=f;}else if(i==4){p0=d;p1=e;p2=f;p3=a;}else{p0=e;p1=f;p2=a;p3=b;}
    return p1+.5*u*(p2-p0+u*(2.*p0-5.*p1+4.*p2-p3+u*(3.*(p1-p2)+p3-p0)));
}
// Bounding. ph counts strides: .00 gathered in the air, .17 hind feet strike, .33 push,
// .50 stretched out in the air, .67 fore feet land, .83 they push back.
Beast wildRun(int kind,float ph,float px){
    float k=kind==BISON?.55:1.;
    #define WB(o) wKey(vec3(.10,.00,.42),vec3(.00,.10,.30),vec3(.10,.24,-.04),vec3(.26,.05,-.16),vec3(.08,-.12,-.05),vec3(.00,-.12,.24),ph+(o))
    #define WF(o) wKey(vec3(-.34,.30,.9),vec3(-.05,.44,1.),vec3(.34,.52,.55),vec3(.56,.52,.10),vec3(.24,.00,.0),vec3(-.32,.02,.35),ph+(o))
    #define WH(o) wKey(vec3(.52,.16,.2),vec3(.42,.0,.0),vec3(-.16,.0,.2),vec3(-.66,.36,.8),vec3(-.58,.42,1.),vec3(-.02,.30,.9),ph+(o))
    vec3 body=WB(0.)*vec3(1.,k,1.),fn=WF(.05),ff=WF(-.05),hn=WH(.03),hf=WH(-.04);
    if(kind==BISON){fn*=vec3(.95,.62,1);ff*=vec3(.95,.62,1);hn*=vec3(.95,.62,1);hf*=vec3(.95,.62,1);body.x*=.75;body.z*=.6;}
    float nA=kind==BISON?-.18:.60,hA=kind==BISON?-.80:-.36;
    Beast b=wRig(kind,body,fn,ff,hn,hf,nA+.45*body.y+.05*sin(TAU*ph),hA+.35*body.y,0.,.10,px);
    b.air=.5+.5*sin(TAU*ph);b.ear=vec2(-.8);b.tail=kind==BISON?1.:1.+.25*sin(TAU*ph+2.);
    return b;
}
#undef WB
#undef WF
#undef WH
// One great leap over something, u 0..1: crouch, launch, clear it with the forelegs folded,
// reach, land, recover. high is how far the body rises. The film moves p.x along.
Beast wildLeap(int kind,float u,float high,float px){
    #define WS(a,b) smoothstep(a,b,u)
    float arc=sat((u-.16)/.62);arc=4.*arc*(1.-arc);
    float crouch=WS(0.,.10)*(1.-WS(.12,.24)),land=WS(.74,.84)*(1.-WS(.86,1.));
    vec3 body=vec3(high*arc-.13*crouch-.08*land,-.05*crouch+.42*bump(.10,.26,.34,.60,u)-.34*bump(.54,.72,.80,.94,u),.35*crouch-.22*bump(.2,.32,.44,.6,u)+.30*bump(.62,.80,.84,1.,u));
    float y=high*arc;
    float tk=bump(.12,.26,.44,.60,u),re=bump(.46,.64,.72,.82,u);
    vec3 f=vec3(.05*crouch+.22*tk+.42*re-.25*WS(.82,.95)*(1.-WS(.95,1.)),y+.34*tk+.10*re*(1.-WS(.70,.78)),.95*tk+.05*re);
    float pu=bump(.10,.26,.36,.50,u),hk=bump(.46,.62,.74,.92,u);
    vec3 h=vec3(.22*crouch-.55*pu-.30*hk+.18*WS(.86,.95)*(1.-WS(.95,1.)),(y+.05*pu)*WS(.22,.34)+.36*hk,.75*WS(.2,.34)*(1.-WS(.84,.94)));
    float l=.05*WS(.1,.3)*(1.-WS(.8,.95));
    Beast b=wRig(kind,body,f+vec3(.10,l,0),f+vec3(-.06,-l,0),h+vec3(.05,l,0),h+vec3(-.06,-l,0),.72+.32*body.y-.2*crouch,-.40+.4*body.y,0.,.12,px);
    b.ear=vec2(-.7);b.tail=.3+1.*WS(.1,.3);b.air=.6;
    return b;
}

#undef WS
// A leg with muscle at the top and bone at the bottom.
float wShank(vec3 p,WLeg L,vec4 r,float px,float k){
    float m=.72*px,d=sdLimb(p,L.a,L.b,r.x,r.y);
    d=smin(d,sdLimb(p,L.b,L.c,r.y*.92,max(r.z,m)),k);
    d=smin(d,sdLimb(p,L.c,L.d,max(r.z*.95,m),max(r.w,m)),k*.35);
    return smin(d,sdLimb(p,L.d,mix(L.d,L.e,.7),max(r.w*1.12,m),max(r.w,m)),.02);
}
float wHoof(vec3 p,WLeg L,float r,float px){r=max(r,.8*px);return sdLimb(p,mix(L.d,L.e,.62),L.e+vec3(r*.35,r*.7,0),r*.8,r);}
// A leaf: ears and small fins. x runs along it, y across, z through.
float wLeaf(vec3 q,float len,float wid,float th){
    float u=sat(q.x/len),w=wid*sin(PI*pow(u,.62))*.98+.012;
    q.z+=.5*q.y*q.y/wid;
    vec3 e=vec3(max(abs(q.x-len*.5)-len*.5,0.),max(abs(q.y)-w,0.),max(abs(q.z)-th,0.));
    return length(e)-.008;
}
float wTri(vec2 p,vec2 a,vec2 b,vec2 c){          // corners clockwise
    vec2 e=normalize(b-a),f=normalize(c-b),g=normalize(a-c);
    return max(dot(p-a,vec2(-e.y,e.x)),max(dot(p-b,vec2(-f.y,f.x)),dot(p-c,vec2(-g.y,g.x))));
}
// A flat fin from a along `ax`, its face turned to `face`.
float wFlat(vec3 p,vec3 a,vec3 ax,vec3 face,float len,float wid,float th){
    ax=normalize(ax);face=normalize(face-ax*dot(ax,face));p-=a;
    vec3 q=vec3(dot(p,ax),dot(p,cross(ax,face)),dot(p,face));
    float u=sat(q.x/len);
    return max(length(vec2(max(abs(q.x-len*.5)-len*.5,0.),max(abs(q.y)-wid*(.35-.28*u+.65*sin(PI*pow(u,.8))),0.))),abs(q.z)-th)-.004;
}
// Antlers of a mule deer in the head frame, folded on z. Y climbs, X leans to the nose.
float wRack(vec3 q,float px){
    float m=.70*px,sd=q.z<0.?-1.:1.;
    q.z=abs(q.z);q.x+=sd*(.03*q.y-.01);q.y*=1.+.035*sd;
    vec3 p=vec3(q.x*.86+q.y*.50,-q.x*.50+q.y*.86,q.z);
    #define WT(a,b,ra,rb) d=min(d,sdLimb(p,a,b,max(ra,m),max(rb,m*.8)))
    vec3 F=vec3(-.10,.30,.19);
    float d=sdBez(p,vec3(0,0,.035),vec3(-.12,.12,.09),F,max(.036,m),max(.031,m));
    d=smin(d,sdEll(p-vec3(.0,.015,.038),vec3(.048,.022,.044)),.02);
    d=min(d,sdBez(p,F,vec3(.02,.33,.27),vec3(.15,.60,.23),max(.030,m),max(.013,m*.8)));
    d=min(d,sdBez(p,F,vec3(-.26,.36,.27),vec3(-.31,.68,.22),max(.030,m),max(.013,m*.8)));
    WT(vec3(.03,.41,.25),vec3(-.03,.66,.27),.024,.012);
    WT(vec3(-.23,.44,.25),vec3(-.16,.73,.27),.024,.012);
    d=min(d,sdBez(p,vec3(-.02,.05,.045),vec3(.055,.05,.06),vec3(.075,.17,.065),max(.022,m),max(.010,m*.8)));
    return d;
}
// A bull elk's: long beams swept back with the tines standing up in front.
float wElkRack(vec3 q,float px){
    float m=.70*px,sd=q.z<0.?-1.:1.;
    q.z=abs(q.z);q.x+=sd*(.03*q.y-.01);
    vec3 p=vec3(q.x*.86+q.y*.50,-q.x*.50+q.y*.86,q.z);
    vec3 A=vec3(0,0,.04),B=vec3(-.20,.42,.26),C=vec3(-.62,.86,.24);
    float d=sdBez(p,A,B,C,max(.040,m),max(.014,m*.8));
    WT(vec3(-.01,.05,.05),vec3(.24,.16,.08),.026,.012);
    WT(vec3(-.05,.14,.09),vec3(.20,.34,.14),.025,.012);
    WT(vec3(-.14,.33,.17),vec3(.06,.60,.21),.025,.012);
    WT(vec3(-.27,.52,.21),vec3(-.10,.88,.25),.026,.012);
    WT(vec3(-.42,.68,.23),vec3(-.36,1.00,.27),.022,.012);
    return d;
}
#undef WT
float wProng(vec3 q,float px){
    float m=.72*px;q.z=abs(q.z);
    vec3 p=vec3(q.x*.90+q.y*.42,-q.x*.42+q.y*.90,q.z);
    float d=sdBez(p,vec3(0,-.02,.035),vec3(.05,.20,.06),vec3(-.05,.33,.07),max(.034,m),max(.012,m*.7));
    return min(d,sdLimb(p,vec3(.02,.13,.05),vec3(.10,.20,.055),max(.024,m),max(.012,m*.7)));
}
// Buck, doe, elk, pronghorn. Pose first with wildStand/Walk/Run/Leap, once per pixel.
void deer(vec3 p,Beast b){
    p/=b.s;
    vec3 c=(b.pel+b.che)*.5;
    float far=min(sdSeg(p,b.pel,b.che)-1.05,length(p-b.poll)-(b.kind==ELK?1.45:1.15));
    if(far>.4){put(far*b.s,WHIDE,p*b.s);return;}
    float px=b.px,S=b.s,m=.72*px;
    vec3 cp=p-b.che;cp.xy=wBack(cp.xy,b.rc);
    vec3 pp=p-b.pel;pp.xy=wBack(pp.xy,b.rp);
    bool pr=b.kind==PRONG;
    // Trunk: barrel, brisket, withers, loin, quarters.
    float rib=sdEll(cp-vec3(-.03,.0,0),vec3(.36,.235+.012*b.air,.175+.014*b.air));
    rib=smin(rib,sdEll(cp-vec3(.17,-.03,0),vec3(.17,.20,.135)),.10);
    rib=smin(rib,sdEll(cp-vec3(.05,.15,0),vec3(.22,.09,.07)),.10);
    float loin=sdLimb(p,b.che+vec3(wTurn(vec2(-.16,.045),b.rc),0),b.pel+vec3(wTurn(vec2(.04,.040),b.rp),0),.172,.145);
    float rump=sdEll(pp-vec3(-.02,.0,0),vec3(.245,.195,.155));
    float nk=.03*noise(cp.xy*9.);
    float d=smin(smin(rib,loin,.12),rump,.12);
    vec3 q=rib<rump?cp+vec3(.26,.83,0):pp+vec3(-.42,.88,0);
    int mt=(cp.y<-.165-nk&&rib<rump&&cp.x<.16)||(rump<rib&&(pp.x<-.155+nk-.25*max(-pp.y-.02,0.)))?WPALE:WHIDE;
    if(pr&&rib<rump&&cp.y<-.045-nk&&cp.x<.13)mt=WPALE;
    if(pr&&rump<rib&&pp.x<-.10+nk)mt=WPALE;
    put(d*S,mt,q*S);
    // Neck, thick with the rut in a buck.
    float r0=b.kind==DOE?.125:pr?.135:.165,r1=b.kind==DOE?.060:pr?.068:.082;
    vec3 sag=(b.neck+b.poll)*.5+vec3(.045,-.05,0);
    float ne=sdBez(p,b.neck-vec3(.03,.02,0),sag,b.poll-b.H[0]*.015,r0,r1);
    vec3 np=p-b.poll;
    bool throat=dot(np,b.H[0])>-.02&&dot(p-sag,b.H[0])>.02&&abs(length(np)-.20)<.09+nk;
    if(pr)throat=dot(p-sag,b.H[0])>.0&&(abs(length(np)-.17)<.055||abs(length(np)-.36)<.06);
    if(b.kind==ELK)ne-=.018*noise(p*vec3(16,9,16));
    meld(ne*S,throat?WPALE:WHIDE,vec3(length(np),dot(np,b.H[2]),dot(np,b.H[0]))*S,.13*S);
    // Legs.
    vec4 rh=vec4(.150,.088,.040,.027),rf=vec4(.120,.066,.036,.025);
    float l=min(wShank(p,b.hn,rh,px,.09),wShank(p,b.hf,rh,px,.09));
    l=min(l,min(wShank(p,b.fn,rf,px,.06),wShank(p,b.ff,rf,px,.06)));
    meld(l*S,WHIDE,p*S,.05*S);
    float ho=min(min(wHoof(p,b.hn,.030,px),wHoof(p,b.hf,.030,px)),min(wHoof(p,b.fn,.030,px),wHoof(p,b.ff,.030,px)));
    put(ho*S,WDARK,p*S);
    // Tail. Hangs, or goes up like a flag.
    vec3 tr=b.pel+vec3(wTurn(vec2(-.235,.10),b.rp),0);
    float ta=-1.75-b.tail*1.55;
    vec3 te=tr+.21*vec3(cos(ta)*(1.-.0),sin(ta),0);
    put(sdLimb(p,tr,te,max(.030,m),max(.040,m))*S,WPALE,(p-tr)*S);
    // Head. A little large for the body, so the panel can find it.
    const float hs=1.14;float H=hs*S;px/=hs;
    vec3 h=np*b.H/hs;                                   // into the head frame
    if(length(h-vec3(.05,.2,0))<1.05){
        float az=abs(h.z);vec3 hz=vec3(h.xy,az);
        float sk=sdEll(h-vec3(.030,-.005,0),vec3(.112,.086,.070));
        sk=smin(sk,sdLimb(h,vec3(.09,-.008,0),vec3(.205,-.036,0),.064,.046),.05);
        sk=smin(sk,sdLimb(h,vec3(.20,-.036,0),vec3(.292,-.050,0),.044,.040),.04);
        sk=smin(sk,sdEll(hz-vec3(.055,-.052,.034),vec3(.075,.052,.034)),.03);   // cheek
        sk=smin(sk,sdEll(hz-vec3(.108,.044,.042),vec3(.046,.022,.026)),.025);   // brow
        vec3 j=h-vec3(.02,-.05,0);j.xy=rot(b.jaw)*j.xy;
        sk=smin(sk,sdLimb(j,vec3(0),vec3(.240,-.046,0),.050,.022),.02);
        vec3 ey=hz-vec3(.118,.016,.056);
        float re=length(ey.xy*vec2(.8,1.));
        bool pale=(h.x>.205&&h.x<.300)||h.y<-.060-.10*(h.x-.1)||(re<.047&&az>.03);
        meld(sk*H,pale?WPALE:WHIDE,h*H,.045*H);
        put(smax(sdEll(h-vec3(.318,-.040,0),vec3(.026,.030,.034)),-sdEll(hz-vec3(.338,-.036,.022),vec3(.016,.012,.010)),.008)*H,WDARK,h*H);
        put((length(ey*vec3(.86,1.1,1.))-.024)*H,b.wink>.5?WHIDE:WEYE,ey*vec3(1,1,h.z<0.?-1.:1.)/.024);
        // Ears, a hand's breadth of them, each with a mind of its own.
        for(int i=0;i<2;i++){
            float z=i==0?-1.:1.,tw=i==0?b.ear.x:b.ear.y;
            vec3 e=h-vec3(-.030,.050,.060*z);e.z*=z;
            e.xz=rot(-tw*.8)*e.xz;
            vec3 ax=normalize(vec3(-.42,.62,.72)),fr=normalize(vec3(.8,.05,.42));
            fr=normalize(fr-ax*dot(ax,fr));vec3 sd=cross(ax,fr);
            vec3 el=vec3(dot(e,ax),dot(e,sd),dot(e,fr));
            float big=pr?.16:.215,wd=max(pr?.034:.050,1.05*px);
            put(wLeaf(el,big*(1.+2.*px),wd,max(.010,.45*px))*H*.85,el.z>.002&&abs(el.y)<wd*.62?WPALE:WHIDE,el*H);
        }
        if(b.kind==BUCK)put(wRack((h-vec3(.015,.066,0))/b.rack,px/b.rack)*b.rack*H,WHORN,h*H);
        else if(b.kind==ELK)put(wElkRack((h-vec3(.015,.066,0))/b.rack,px/b.rack)*b.rack*H,WHORN,h*H);
        else if(pr)put(wProng((h-vec3(.05,.066,0))/b.rack,px/b.rack)*b.rack*H,WHORN,h*H);
    }
}

// A bull bison, 1.9 m at the hump. Pose with wildStand/Walk/Run(BISON,...).
void bison(vec3 p,Beast b){
    float far=min(sdSeg(p,b.pel,b.che+vec3(0,.15,0))-1.25,length(p-b.poll-b.H[0]*.25)-.75);
    if(far>.4){put(far,WSHAG,p);return;}
    float px=b.px,m=.75*px;
    vec3 cp=p-b.che;cp.xy=wBack(cp.xy,b.rc);
    vec3 pp=p-b.pel;pp.xy=wBack(pp.xy,b.rp);
    // Wool hangs in clumps, long in front, none behind the ribs.
    vec3 wq=vec3(cp.x*5.5+1.3*sin(cp.y*3.),cp.y*2.6,p.z*5.5);
    float wool=noise(wq)+.5*noise(wq*vec3(2.1,1.7,2.1)+5.)-.75,front=smoothstep(-.35,.10,cp.x)*smoothstep(.75,.1,cp.y);
    float hump=sdEll(cp-vec3(-.02,.30,0),vec3(.52,.47,.27));
    hump=smin(hump,sdEll(cp-vec3(.08,-.07,0),vec3(.47,.46,.34)),.18);
    float rib=sdEll(cp-vec3(-.44,-.06,0),vec3(.64,.41+.015*b.air,.35+.012*b.air));
    float loin=sdLimb(p,b.che+vec3(wTurn(vec2(-.35,.10),b.rc),0),b.pel+vec3(wTurn(vec2(.02,.05),b.rp),0),.36,.27);
    float rump=sdEll(pp-vec3(-.02,.02,0),vec3(.35,.31,.24));
    float hind=smin(smin(rib,loin,.15),rump,.15);
    float fore=hump-.17*wool*front;
    put(smin(hind,fore,.16)*.85,fore<hind?WSHAG:WHIDE,fore<hind?cp+vec3(0,0,9):pp);
    // Neck and shoulders pour into the head.
    const float hs=1.16;px/=hs;m/=hs;
    vec3 h=(p-b.poll)*b.H/hs;float az=abs(h.z);vec3 hz=vec3(h.xy,az);
    float ne=sdLimb(p,b.neck-vec3(.16,-.04,0),b.poll-b.H[0]*.02,.38,.25);
    float sk=sdEll(h-vec3(.10,.01,0),vec3(.215,.205,.185));
    sk=smin(sk,sdLimb(h,vec3(.14,.015,0),vec3(.43,-.025,0),.150,.088),.07);
    float crown=sdEll(h-vec3(-.03,.115,0),vec3(.17,.13,.175));                   // the mop between the horns
    vec3 hw=vec3(h.x*3.,h.y*8.,h.z*8.);float mop=noise(hw+7.)-.5;
    float shag=smin(ne-.15*wool,(crown-.10*mop)*hs,.10);
    // The beard swings from the chin and points at the ground.
    vec3 ch=b.poll+b.H*vec3(.26,-.15,0)*hs,bt=ch+vec3(-.10-.05*b.tail*sin(b.air*3.),-.42,0);
    float beard=sdLimb(p,ch,bt,.150,.035)-.09*(noise(vec3(p.x*11.,p.y*3.5,p.z*11.))-.5);
    float bib=sdLimb(p,b.neck+vec3(.06,-.26,0),b.neck+vec3(.06,-.56,0),.22,.06)-.14*wool;
    shag=smin(shag,smin(beard,bib,.12),.09);
    meld(shag*.8,WSHAG,vec3(p.xy-b.poll.xy,p.z),.10);
    meld(sk*hs,WHIDE,h*hs,.05);
    put(sdEll(h-vec3(.500,-.035,0),vec3(.040,.068,.075))*hs,WDARK,h);
    put(length((hz-vec3(.185,.045,.158))*vec3(.9,1.1,1.))*hs-.026,WEYE,(hz-vec3(.185,.045,.158))/.026);
    put(sdLimb(hz,vec3(.0,.03,.18),vec3(-.05,-.05,.30),max(.040,m),max(.022,m))*hs,WSHAG,h);
    // Horns: out, then up in a tight hook.
    vec3 up=vec3(0,1,0)*b.H;
    vec3 a=vec3(.02,.075,.14),o=a+vec3(0,0,.17)-.02*up,t=a+vec3(0,0,.17)+.27*vec3(up.xy,0);
    put(sdBez(hz,a,o,t,max(.056,m),max(.016,m*.8))*hs,WHORN,h);
    px*=hs;m*=hs;
    // Legs. The front pair wear wool to the knee.
    vec4 rh=vec4(.225,.140,.062,.046),rf=vec4(.17,.110,.055,.044);
    meld(min(wShank(p,b.hn,rh,px,.11),wShank(p,b.hf,rh,px,.11)),WHIDE,p,.09);
    float ff=min(wShank(p,b.fn,rf,px,.08),wShank(p,b.ff,rf,px,.08));
    float pants=min(sdLimb(p,b.fn.b,mix(b.fn.b,b.fn.c,.95),.175,.115),sdLimb(p,b.ff.b,mix(b.ff.b,b.ff.c,.95),.175,.115));
    meld(smin(ff,pants-.07*(noise(vec3(p.x*10.,p.y*4.,p.z*10.))-.5),.04)*.85,WSHAG,p,.07);
    put(min(min(wHoof(p,b.hn,.055,px),wHoof(p,b.hf,.055,px)),min(wHoof(p,b.fn,.058,px),wHoof(p,b.ff,.058,px))),WDARK,p);
    // Tail, a rope with a tassel. Up means trouble.
    vec3 tr=b.pel+vec3(wTurn(vec2(-.34,.14),b.rp),0);
    float ta=-1.62-b.tail*1.7;
    vec3 tm=tr+.24*vec3(cos(ta+.35),sin(ta+.35),.0),te=tm+.24*vec3(cos(ta-.25),sin(ta-.25),.05);
    put(min(sdBez(p,tr,tm,te,max(.028,m),max(.024,m)),sdLimb(p,te,te+(te-tm)*.55,max(.045,m),max(.020,m))),WSHAG,p-tr);
}

// ---- jackrabbit --------------------------------------------------------
// .5 m of nerves, ears nearly half of it. Faces +x on y=0.
struct Hare{float px;vec3 pel,che,head;vec4 fore,hind;vec2 heel;float nose,lay;vec2 ear;float puff;};   // fore, hind: near xy, far xy
// up 0..1 rises on the haunches to look about.
Hare hareSit(float t,float up,float px){
    float br=sin(t*5.)*.003,tw=smoothstep(.62,.72,noise(t*1.4)),tz=smoothstep(.6,.7,noise(t*1.1+20.));
    Hare h;h.px=px;h.pel=vec3(-.095,.125+.01*up,0);h.che=vec3(mix(.085,.035,up),mix(.180,.265,up)+br,0);
    h.head=h.che+vec3(.075,mix(.115,.130,up),0)+.006*vec3(noise(t*.8)-.5,noise(t*.7+4.)-.5,0);
    h.fore=vec4(mix(vec2(.115,.0),vec2(.115,.155),up),mix(vec2(.090,.0),vec2(.100,.150),up));
    h.hind=vec4(.050,.0,.035,.0);h.heel=vec2(-1.,.10);
    h.nose=-.18+.12*up+.05*sin(t*11.)*tw;h.lay=.10;h.ear=vec2(.30*tw,-.35*tz);h.puff=0.;
    return h;
}
// Flat out. ph counts bounds, .0 bunched in the air, .5 at full stretch.
Hare hareRun(float ph,float px){
    vec3 b=wKey(vec3(.055,.02,.075),vec3(.0,.22,.050),vec3(.040,.34,.0),vec3(.105,.06,-.015),vec3(.050,-.24,.010),vec3(.015,-.22,.060),ph);
    vec3 f=wKey(vec3(-.13,.07,0),vec3(.02,.14,0),vec3(.13,.21,0),vec3(.17,.14,0),vec3(.06,.0,0),vec3(-.13,.0,0),ph);
    vec3 k=wKey(vec3(.20,.05,.2),vec3(.14,.0,.45),vec3(-.12,.0,.75),vec3(-.25,.13,1.),vec3(-.17,.21,1.),vec3(.10,.15,.6),ph);
    Hare h;h.px=px;vec2 cs=vec2(cos(b.y),sin(b.y));
    float L=.115-.35*max(b.z,0.);
    h.pel=vec3(wTurn(vec2(-L,0),cs)+vec2(-.01,.155+b.x),0);h.che=vec3(wTurn(vec2(L,.01),cs)+vec2(-.01,.155+b.x),0);
    h.pel.z=b.z;                                                    // the arch rides in z until it is used
    h.head=vec3(h.che.xy+vec2(.115,.060-.02*b.y),0);
    h.fore=vec4(h.che.x+f.x,f.y,h.che.x+f.x-.035,f.y+.012);
    h.hind=vec4(h.pel.x+k.x,k.y,h.pel.x+k.x+.03,k.y+.01);
    h.heel=normalize(mix(vec2(-1.,.15),vec2(.62,.78),k.z));
    h.nose=-.10+.4*b.y;h.lay=.95+.25*sin(TAU*ph);h.ear=vec2(0);h.puff=1.;
    return h;
}
void hare(vec3 p,Hare h){
    float far=length(p-vec3(0,.24,0))-.52;
    if(far>.25){put(far,WHIDE,p);return;}
    float px=h.px,m=.72*px,arch=h.puff>.5?h.pel.z:.055;
    vec3 P=vec3(h.pel.xy,0),C=h.che,az=vec3(p.xy,abs(p.z));
    float d=sdBez(p,P,(P+C)*.5+vec3(0,arch*1.7,0),C,.092,.068);
    d=smin(d,sdEll(az-P-vec3(.012,-.018+.012*h.puff,.035),mix(vec3(.095,.088,.050),vec3(.082,.066,.048),h.puff)),.03);      // haunch
    int mt=p.y<min(P.y,C.y)-.045&&p.x>P.x+.03?WPALE:WHIDE;
    put(d,mt,p);
    meld(sdLimb(p,C,h.head-vec3(.02,.01,0),.058,.040),WHIDE,p,.04);
    // Legs. Hind feet as long as snowshoes.
    vec2 T0=h.hind.xy,T1=h.hind.zw;
    for(int i=0;i<2;i++){
        float z=i==0?-.052:.052;
        vec3 toe=vec3(i==0?T0:T1,z),hk=toe+.125*vec3(h.heel,0),kn=joint(vec3(P.xy,z),hk,.085,.115,vec3(1,.4,0));
        float g=min(sdLimb(p,kn,hk,.044,max(.021,m)),sdLimb(p,hk,toe,max(.021,m),max(.019,m)));
        g=smin(g,sdLimb(p,vec3(P.xy,z),kn,.070,.046),.03);
        meld(g,WHIDE,p,.02);
        vec3 ft=vec3(i==0?h.fore.xy:h.fore.zw,z*.62),el=vec3(C.xy+vec2(-.012,-.050),z*.7);
        vec3 wr=joint(el,ft,.075,.085,vec3(-.4,.0,0)*(h.puff>.5?-1.:1.));
        meld(min(sdLimb(p,el,wr,.032,max(.019,m)),sdLimb(p,wr,ft,max(.018,m),max(.017,m))),WHIDE,p,.015);
    }
    put(length(p-vec3(P.xy,0)-vec3(-.088,.012+.045*h.puff,0))-max(.036,1.1*px),WPALE,p*1.);
    // Head.
    vec3 q=p-h.head;q.xy=wBack(q.xy,vec2(cos(h.nose),sin(h.nose)));vec3 qz=vec3(q.xy,abs(q.z));
    float sk=sdEll(q-vec3(.005,0,0),vec3(.062,.050,.042));
    sk=smin(sk,sdEll(q-vec3(.048,-.014,0),vec3(.040,.032,.030)),.02);
    meld(sk,q.y<-.022?WPALE:WHIDE,q,.02);
    put(length(qz-vec3(.024,.010,.035))-.0135,WEYE,(qz-vec3(.024,.010,.035))*vec3(1,1,q.z<0.?-1.:1.)/.0135);
    for(int i=0;i<2;i++){
        float z=i==0?-1.:1.,a=1.66+h.lay*.95+.17*z,tw=i==0?h.ear.x:h.ear.y;
        vec3 ax=normalize(vec3(cos(a),sin(a),.20*z+.1*tw)),fr=normalize(vec3(cos(tw+1.05*z),.1,sin(tw+1.05*z)));
        put(wFlat(q,vec3(-.022,.034,.018*z),ax,fr,.190+.9*px,max(.027,.95*px),max(.005,.45*px))*.9,WHIDE,q);
    }
}

// ---- trout -------------------------------------------------------------
// .6 m from lip to tail, swims towards +x, centred on the origin. wave runs the
// swimming S down the body (turns), amp how hard it works (.4 idle, 1 cruising,
// 2 bolting). curl bends the whole fish into a C, + is head and tail towards -z,
// 1 is a quarter turn, 2 is the thrash of a leap. jaw 0..1, fins 0..1 spread.
struct Trout{float wave,amp,curl,jaw,fins,px;};
Trout troutSwim(float t,float speed,float px){
    return Trout(t*(.55+1.1*speed),.35+.75*speed,.18*sin(t*.7),.25+.25*sin(t*2.1),.8-.4*speed+.2*sin(t*1.3),px/.6);
}
// Out of the water, thrashing from one C to the other.
Trout troutLeap(float t,float px){
    float s=sin(t*13.);
    return Trout(t*2.,.5,1.75*s*(1.-.25*s*s),.75+.25*sin(t*9.),1.,px/.6);
}
void wTroutBend(inout vec3 q,Trout f){
    // Bend space the other way round, then the body can be modelled straight.
    float k=f.curl*1.55;
    if(abs(k)>.02){
        float R=1./k;vec2 v=vec2(q.x,(q.z+R)*sign(R));float r=length(v);
        q=vec3(atan(v.x,v.y)*abs(R),q.y,(r-abs(R))*sign(R));
    }
    float e=.010+.19*pow(max(.36-q.x,0.),2.);
    q.z-=f.amp*e*sin(TAU*(q.x*.95+f.wave));
}
void trout(vec3 p,Trout f){
    float far=length(p)-.44;
    if(far>.35){put(far,WSCALE,p);return;}
    vec3 q=p/.6;float px=f.px,m=.55*px;
    wTroutBend(q,f);
    float t=.5-q.x,az=abs(q.z);                                  // 0 at the lip, 1 at the tail
    // Deep at the shoulder, a wrist before the tail. Flattened from side to side.
    float up=.108*pow(sin(PI*pow(sat(t*.95+.004),.60)),.85)+.004*smoothstep(.35,.9,t);
    float dn=.122*pow(sin(PI*pow(sat(t*.95+.004),.66)),.80)+.004*smoothstep(.35,.9,t);
    float h=max(mix(dn,up,smoothstep(-.05,.05,q.y)),.008),w=.60*h+.004;
    float bd=(length(vec2(q.y,q.z*h/w))-h)*.72;
    bd=max(bd,max(t-.90,-t-.004)*.8);
    // Mouth. The lower jaw drops, the dark shows.
    float ja=f.jaw*.55;
    vec2 g=vec2(q.x-.405,q.y+.018);
    float slot=max(max(g.y-.004-.02*g.x,-g.y-tan(ja*.9+.02)*max(g.x,0.)-.002),-g.x);
    float dark=max(slot,az-.055);
    float body=smax(bd,-dark,.006);
    int mt=WSCALE;
    put(body*.6,mt,vec3(t,q.y/max(h,.02),q.z));
    put(max(bd+.012,dark)*.6,WDARK,q);
    vec3 ey=vec3(q.x-.408,q.y-.024,az-.047);
    put((length(ey)-.0215)*.6,WEYE,ey*vec3(1,1,q.z<0.?-1.:1.)/.0215);
    // Fins. Thin plates, never thinner than the panel can show edge on.
    float th=max(.005,.42*px),d;
    float ta=t-.86;                                              // tail: a broad fan with a shallow notch
    float fan=max(max(abs(q.y)-(.034+.74*ta-.55*ta*ta),ta-.185+.07*(1.-sat(abs(q.y)/.12))),-ta);
    d=max(fan,az-th);
    vec2 y=vec2(q.x,q.y-up);                                     // dorsal, a sail leaning back
    d=min(d,max(wTri(y,vec2(-.115,-.02),vec2(-.075,.090*f.fins+.012),vec2(.050,-.03)),az-th));
    d=min(d,sdLimb(q,vec3(-.262,.040,0),vec3(-.305,.078,0),max(.014,m),max(.008,m)));             // adipose
    y=vec2(q.x,q.y+dn);
    d=min(d,max(wTri(vec2(y.x,-y.y),vec2(-.262,-.02),vec2(-.248,.070*f.fins+.012),vec2(-.160,-.03)),az-th));
    vec3 pe=vec3(q.xy,az);float sp=.35+.55*f.fins;               // paired fins, held out like hands
    d=min(d,wFlat(pe,vec3(.262,-.068,.040),vec3(-.12,-.085*sp,.10*sp),vec3(.1,.8,.5),.165,max(.032,m),max(.004,.4*px)));
    d=min(d,wFlat(pe,vec3(-.020,-.098,.022),vec3(-.08,-.060*sp,.055*sp),vec3(.1,.8,.5),.110,max(.024,m),max(.004,.4*px)));
    put(d*.6*.8,WFIN,vec3(t,q.y,q.z));
}

// ---- wings -------------------------------------------------------------
// Faces +x, wings out along z. Eagle 2.1 m across, goose 1.6, raven 1.2.
// arm, hand: angles of the inner and outer wing above level. curl: primaries bent
// up by the air. sweep: hand folded back. fan: tail 0..1. fold 0..1: wings shut.
// legs 0..1 reach down. pitch: chest up. turn, nod: the head. up: body above the origin.
struct Bird{int kind;float px,arm,hand,curl,sweep,fan,fold,legs,pitch,turn,nod,up,gape;};
float wBirdSize(int kind){return kind==EAGLE?1.:kind==GOOSE?.78:.60;}
// Riding the air. Primaries flex and the wings trim a little, never still.
Bird birdSoar(int kind,float t,float px){
    float g=noise(t*.9)-.5,h=noise(t*1.7+30.)-.5;
    return Bird(kind,px/wBirdSize(kind),.10+.10*g,.16+.14*g+.05*h,.55+.35*g,.05+.10*h,.55+.4*h,0.,0.,.02*g,.35*(noise(t*.5+9.)-.5),-.15,0.,0.);
}
// Beating. ph counts wing beats: .0 wings high, .5 wings low. The hand lags the arm,
// opens on the way down and folds on the way up, and the body rides the stroke.
Bird birdFlap(int kind,float ph,float px){
    float a=TAU*ph,arm=.16+.72*cos(a),lag=-.10+.62*cos(a-1.35),up=max(sin(a-PI),0.);
    return Bird(kind,px/wBirdSize(kind),arm,arm+lag,.55*max(sin(a),0.)+.05,.85*up*up,.25+.2*sin(a),0.,0.,.06*sin(a),0.,-.08,.055*cos(a-3.4),0.);
}
// Coming in to land, u 0..1: glide, rear up and brake, touch at .72, shut the wings, settle.
// The origin is the spot where the feet come down. The film brings it there by u=.72.
Bird birdLand(int kind,float u,float px){
    float br=bump(.18,.45,.70,.84,u),f=ease(.76,.93,u),beat=sin(u*TAU*4.5);
    Bird b=Bird(kind,px/wBirdSize(kind),mix(.15,.70+.45*beat,br),mix(.20,.85+.65*sin(u*TAU*4.5-1.2),br),.5*br,.15+.8*f,mix(.3,1.,br)*(1.-f),f,ease(.25,.55,u),0.,0.,0.,0.,0.);
    b.pitch=mix(.05,.95,br);b.pitch=mix(b.pitch,.50,ease(.78,.95,u));
    b.up=.255-.03*bump(.70,.76,.80,.92,u);b.nod=-.25*bump(.74,.82,.88,1.,u);
    return b;
}
// Sitting. Looks about in quick turns, sometimes speaks.
Bird birdPerch(int kind,float t,float px){
    float k=floor(t*1.1),e=ease(sat((t*1.1-k)*7.)),a=hash(k+3.)-.5,b0=hash(k+2.)-.5;
    Bird b=Bird(kind,px/wBirdSize(kind),0.,0.,0.,1.,0.,1.,1.,.50+.02*sin(t*2.),2.2*mix(b0,a,e),.12*sin(t*1.7),.255,0.);
    b.gape=step(.72,hash(floor(t*.8)))*bump(.0,.12,.3,.5,fract(t*.8));
    return b;
}
// One wing, z>0. Returns distance, w gets (chord, span, feather edge).
float wWing(vec3 q,Bird b,out vec3 w){
    bool g=b.kind==GOOSE;
    const float s1=.40;
    float shut=1.-.55*b.fold;q.z/=shut;
    q.zy=wBack(q.zy,vec2(cos(b.arm),sin(b.arm)));
    float be=(b.hand-b.arm)*smoothstep(s1-.14,s1+.12,q.z);             // the wrist bends like cloth, not a hinge
    vec2 r=wBack(vec2(q.z-s1,q.y),vec2(cos(be),sin(be)));q.z=s1+r.x;q.y=r.y;
    float s=q.z,o=max(s-s1-.06,0.);
    q.y-=b.curl*o*o*(1.1+1.2*q.x);
    float ch=g?.70:1.;
    float lead=.10+.11*sin(PI*.5*sat(s/s1))-.05*b.sweep*smoothstep(s1*.7,s1+.2,s);
    float trail=(-.27+.05*smoothstep(.1,.5,s)+.018*abs(fract(s*8.)-.5))*ch;
    float d=max(max(q.x-lead,trail-q.x)*.9,max(s-s1-.13,-s-.05));
    float edge=1.;
    // Primaries spread like fingers.
    int n=g?6:b.kind==RAVEN?6:7;
    for(int i=0;i<7;i++){
        if(i>=n)break;
        float f=float(i)/float(n-1);
        vec2 B=vec2(mix(.165,trail+.05,f),s1+.10-.03*f);
        float th=mix(g?.30:-.04,g?.75:1.02,f)+b.sweep*mix(.75,.45,f);
        float L=(g?mix(.52,.12,pow(f,.7)):.50-.05*f-.20*f*f)*(1.-.12*b.sweep);
        vec2 E=B+L*vec2(-sin(th),cos(th));
        float fw=g?.030:b.kind==RAVEN?.036:.031;
        float e=sdLimb(vec2(q.x,s),B,E,fw*.9,fw);
        if(e<d){d=e;edge=e;}
    }
    w=vec3(q.x,s,edge);
    float in_=sat((lead-q.x)/.24),th=(.030*sqrt(sat(in_*7.))*(1.-in_)+.005)*(1.-.6*sat(o*2.5));   // a thick front edge, a thin back one
    th=max(th,.50*b.px);
    vec2 v=vec2(d,abs(q.y)-th);
    return (min(max(v.x,v.y),0.)+length(max(v,0.)))*shut;
}
void bird(vec3 p,Bird b){
    float S=wBirdSize(b.kind);p/=S;p.y-=b.up;
    float far=length(p)-(b.fold>.5?.75:1.22);
    if(far>.35){put(far*S,WPLUME,p*S);return;}
    float px=b.px,m=.62*px;
    vec3 q=p;q.xy=wBack(q.xy,vec2(cos(b.pitch),sin(b.pitch)));
    bool eg=b.kind==EAGLE,go=b.kind==GOOSE;
    float az=abs(q.z);vec3 qz=vec3(q.xy,az);
    // Body, a keel under it.
    float d=sdLimb(q,vec3(.10,-.005,0),vec3(-.24,.0,0),.092,.040);
    d=smin(d,sdEll(q-vec3(.03,-.028,0),vec3(.17,.085,.080)),.05);
    put(d*S,go?WPALE:WPLUME,vec3(q.x*2.,q.y*2.,q.z)*S);
    // Neck and head look where they like.
    float lvl=-b.pitch+b.nod;
    vec3 nk=vec3(.15,.02,0),hd=go?nk+vec3(.36,.02+.10*sin(b.pitch),0):nk+vec3(.13,.03+.06*sin(b.pitch),0);
    vec3 h=q-hd;h.xy=wBack(h.xy,vec2(cos(lvl),sin(lvl)));h.xz=wBack(h.xz,vec2(cos(b.turn),-sin(b.turn)));
    vec3 hz=vec3(h.xy,abs(h.z));
    float ne=sdLimb(q,nk-vec3(.05,.0,0),hd,go?.070:.080,go?.034:.056);
    int hm=eg?WPALE:go?WDARK:WPLUME;
    meld(ne*S,hm,q*S,.04*S);
    meld(sdEll(h-vec3(.012,.002,0),go?vec3(.055,.042,.034):vec3(.068,.056,.050))*S,hm,h*S,.03*S);
    float bl=eg?.105:go?.10:.125,gp=b.gape*.30;
    vec3 u=h-vec3(.050,.004,0);
    float bk=sdLimb(u,vec3(0),vec3(bl*.72,-.003,0),max(.028,m),max(.018,m*.8));
    bk=smin(bk,sdLimb(u,vec3(bl*.72,-.003,0),vec3(bl*.92,-.030*(eg?1.:.4),0),max(.017,m*.8),max(.006,m*.6)),.008);
    vec3 v=u;v.xy=rot(gp)*v.xy;
    bk=min(bk,sdLimb(v,vec3(0,-.014,0),vec3(bl*.70,-.020,0),max(.014,m*.7),max(.007,m*.6)));
    put(bk*S,b.kind==RAVEN||go?WDARK:WBILL,h*S);
    vec3 ey=hz-vec3(.036,.014,.036);
    put((length(ey)-.0145)*S,WEYE,ey*vec3(1,1,h.z<0.?-1.:1.)/.0145);
    // Tail, five feathers that open like a hand of cards.
    float sp=.09+.34*b.fan,tl=eg?.30:go?.16:.30,td=1e3;
    for(int i=-2;i<=2;i++){
        float a=float(i)*.5*sp;
        td=min(td,sdLimb(q.xz,vec2(-.20,0),vec2(-.24,0)-tl*vec2(cos(a),-sin(a))*(b.kind==RAVEN?1.-.05*float(i*i):1.),.026,.036));
    }
    float ty=abs(q.y-.02*sin(az*20.)*b.fan)-max(.007,.5*px);
    vec2 tv=vec2(td,ty);
    put((min(max(tv.x,tv.y),0.)+length(max(tv,0.)))*S,eg?WPALE:WPLUME,q.zxy*S);
    // Wings, or their folded shape along the flank with the tips crossed.
    if(b.fold<.55){
        vec3 w;float g=wWing(qz-vec3(-.02,.035,.045),b,w);
        put(g*.8*S,WPLUME,vec3(w.y,w.x,w.z));
    }else{
        float g=sdEll(qz-vec3(-.03,.022,.070),vec3(.20,.080,.040));
        g=smin(g,sdLimb(qz,vec3(-.08,.012,.070),vec3(-.44,-.005,.018),.050,.016),.05);
        put(g*S,WPLUME,vec3(q.x,q.y,2.)*S);
    }
    // Feet. World-down however the body is held.
    if(b.legs>.02){
        vec3 r=vec3(p.xy,abs(p.z));
        vec3 a=vec3(wTurn(vec2(-.05,-.06),vec2(cos(b.pitch),sin(b.pitch))),.040);
        vec3 f=mix(a,vec3(a.x+.03+.10*(1.-b.fold),-.255,.055),b.legs);
        float g=sdLimb(r,a,mix(a,f,.5),.045,.026);
        g=min(g,sdLimb(r,mix(a,f,.4),f,max(.013,m*.8),max(.011,m*.8)));
        for(int i=-1;i<=1;i++)g=min(g,sdLimb(r,f,f+vec3(.075,-.0+.03*(1.-b.fold),.035*float(i)),max(.011,m*.7),max(.007,m*.6)));
        g=min(g,sdLimb(r,f,f+vec3(-.05,.0,0),max(.011,m*.7),max(.007,m*.6)));
        put(g*S,eg?WBILL:WDARK,r*S);
    }
}

// ---- far birds, on the picture plane -----------------------------------
// uv coverage, 0 or 1. They set SPECK so the lab does not sweep them up.
// span is wing tip to tip in uv: 5 pixels is .08, 12 is .19. ph wing beats.
// face -1 flies left, +1 right. bank tilts it. The far wing is a little shorter.
float farBird(vec2 uv,vec2 at,float span,float ph,float face,float bank,float glide_){
    vec2 q=uv-at;
    if(dot(q,q)>span*span*.6)return 0.;
    q=rot(bank)*q;q.x*=face;
    float a=TAU*ph,L=span*.27,r0=max(span*.055,.80*PIX),r1=max(span*.026,.55*PIX);
    float arm=mix(.25+.85*cos(a),.16,glide_),hand=arm+mix(-.22+.95*cos(a-1.35),-.10,glide_);
    float up=mix(max(sin(a-PI),0.),0.,glide_);                      // hand pulled in on the way up
    q.y-=mix(span*.055*cos(a-3.4),0.,glide_);
    float d=sdLimb(q,vec2(span*.10,.0),vec2(-span*.13,-span*.01),r0,r1*.8);          // body
    for(int s=-1;s<=1;s+=2){
        float w=s<0?1.:.84,sx=float(s);
        vec2 e=vec2(sx*L*w*cos(arm)-span*.0,L*w*sin(arm)),t=e+L*w*(1.-.38*up)*vec2(sx*cos(hand),sin(hand))-vec2(span*.05*(1.+up),0);
        d=min(d,min(sdLimb(q,vec2(0),e,r0*.95,r0*.80),sdLimb(q,e,t,r0*.80,r1*.75)));
    }
    float c=step(d,0.);if(c>0.)SPECK=1.;
    return c;
}
// A skein of geese. at is the leader. n birds in all, gap apart, slope of the arms.
float geese(vec2 uv,vec2 at,float span,float n,float gap,float face,float t){
    float c=0.;
    for(int i=0;i<15;i++){
        if(float(i)>=n)break;
        float k=ceil(float(i)*.5),side=mod(float(i),2.)*2.-1.;
        if(float(i)>n*.62&&side<0.){k+=0.;}                          // one arm longer than the other
        vec2 r=hash2(vec2(float(i),7.))-.5;
        vec2 p=at+vec2(-face*k*gap*(side>0.?1.:.92),k*gap*(side>0.?.40:-.30))+gap*.22*r+span*.10*vec2(sin(t*.7+r.x*9.),cos(t*.9+r.y*9.));
        vec2 q=uv-p;if(abs(q.x)>span||abs(q.y)>span)continue;
        c=max(c,farBird(uv,p,span,t*2.6+r.x*1.3+k*.13,face,0.,0.));
        q.x*=face;                                                     // the long neck
        if(sdLimb(q-vec2(0,span*.055*cos(TAU*(t*2.6+r.x*1.3+k*.13)-3.4)),vec2(span*.08,0),vec2(span*.27,span*.02),.55*PIX,.55*PIX)<0.){c=1.;SPECK=1.;}
    }
    return c;
}
// Crows wheeling round a point, each on its own errand. Loose, ragged, sinister.
float crows(vec2 uv,vec2 at,vec2 spread,float span,int n,float t){
    float c=0.;
    for(int i=0;i<16;i++){
        if(i>=n)break;
        float k=float(i);vec2 r=hash2(vec2(k,3.7)),r2=hash2(vec2(k,9.1));
        float w=(.35+.35*r.x)*(r.y<.5?-1.:1.),a=t*w+r2.x*TAU,z=.75+.45*r2.y;
        vec2 p=at+spread*vec2(cos(a)*(.4+.7*r.x),sin(a)*(.3+.6*r.y)+.25*sin(t*.9+k));
        float gl=smoothstep(.45,.6,noise(t*.6+k*5.));
        c=max(c,farBird(uv,p,span*z,t*(2.2+r.x)+r.y*5.,-sign(sin(a)*w),.25*cos(a),gl));
    }
    return c;
}
// An eagle far off, wings flat as a plank, fingers just showing. span 10 px and up.
float farEagle(vec2 uv,vec2 at,float span,float bank,float t){
    vec2 q=uv-at;if(dot(q,q)>span*span*.5)return 0.;
    q=rot(bank+.06*sin(t*.8))*q;
    float r0=max(span*.060,.95*PIX),r1=max(span*.042,.70*PIX),fx=.04*sin(t*1.1);
    float d=sdLimb(q,vec2(0,span*.02),vec2(0,-span*.045),r0*1.05,r1);
    for(int s=-1;s<=1;s+=2){
        float x=float(s)*(s<0?1.:.9);
        vec2 e=vec2(x*span*.27,span*(.045+fx*.5)),f=vec2(x*span*.44,span*(.050+fx));
        d=min(d,min(sdLimb(q,vec2(0),e,r0,r0*.95),sdLimb(q,e,f,r0*.95,r1)));
        d=min(d,sdLimb(q,f,f+span*vec2(x*.070,.050),r1*.8,.48*PIX));
        d=min(d,sdLimb(q,f,f+span*vec2(x*.085,-.004),r1*.8,.48*PIX));
    }
    float c=step(d,0.);if(c>0.)SPECK=1.;
    return c;
}

// Breath on a cold morning, in uv from the nostril `at` along dir. A solid carved
// puff that rolls, rises and tears. Returns coverage. Every breath is `every` s apart.
float wildBreath(vec2 uv,vec2 at,vec2 dir,float size,float every,float t){
    float c=0.;
    for(int i=0;i<2;i++){
        float n=floor(t/every)-float(i),a=t-n*every,u=a/(every*1.5);
        if(u>1.||a<0.)continue;
        vec2 ctr=at+dir*size*(.25+1.5*sqrt(u))+vec2(0,size*.9*u*u);
        float r=size*(.16+.55*sqrt(u));
        vec2 q=(uv-ctr)*vec2(1.,1.25)/size;
        float e=noise(q*3.2+vec2(n*7.1,-a*1.4))+.5*noise(q*7.-vec2(a*1.1,n));
        c=max(c,step(length(q)*size/r+.95*(e-.75)+smoothstep(.35,1.,u)*.95,.80));
    }
    return c;
}

// ---- paint -------------------------------------------------------------
// Each hide has its own patience with the light: pale hair turns white early,
// a dark coat only where the lamp hits it square. at is where the border falls.
float wCut(float k,float at,float b,float reach){return dry(.5+(k-at)*1.6,b,reach);}
// n normal, l key direction, sh shadow, px footprint, amb ambient (lifts every
// coat towards white, .1 is a lot). Returns tone, already carved.
float paintWild(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    float k=sat(dot(n,l))*sh+amb,b;
    if(M==WEYE){SPECK=1.;return step(length(Q.xy-vec2(.28,.38)),.52);}
    if(M==WDARK)return step(.55,pow(sat(dot(reflect(rd,n),l)),4.)*sh);
    if(M==WSCALE){
        // Back dark, flank silver, belly white: three bands, a gill, a few bold spots.
        float v=Q.y+.06*sin(Q.x*14.),t=Q.x;
        float pale=mix(.06,.30,smoothstep(-.7,.8,v));
        float c=.5+(k-pale)*1.6;
        float nf=px/.6<.0085?17.:11.;                                                   // fewer and bolder from further off
        vec2 g=vec2(t*nf,Q.y*nf*.14+.5*floor(mod(t*nf,2.)));vec2 i=floor(g),o=(fract(g)-.5+.30*(hash2(i)-.5));
        if(px<.013&&v>-.05&&t>.24&&t<.84&&length(o*vec2(1.,1.15))<.31&&hash(i+3.)>.25)c=0.;
        float gill=length(vec2(t-.125,(Q.y+.12)*.080))-.082;                            // the plate behind the cheek
        if(abs(gill)<max(.006,px*.6/.6)&&t>.16&&abs(Q.y+.12)<.72)c=0.;
        return step(.5,c);
    }
    if(M==WFIN){                                                   // skin over spines, the light comes through
        return 1.;                                                 // always lit: solid shapes, no flicker
    }
    if(M==WSHAG){                                                  // wool: a black cape, only the crowns of the locks lit
        b=strokes(vec2(Q.y,Q.x+Q.z*.6),px,3.2,3.2);
        return wCut(k,.56,b,1.6);
    }
    if(M==WPLUME){                                                 // feathers lie along the wing, split near the tips
        if(Q.z!=2.&&px<.03){                                        // Q is span, chord, 0: cuts that widen to the trailing edge
            float c=abs(fract(Q.x*7.+Q.y*.8)-.5);
            if(Q.x<.50&&c>.5-.15*smoothstep(-.05,-.20,Q.y))return 0.;
        }
        return wCut(k,.40,strokes(Q.yx,px,3.,4.),.5);
    }
    if(M==WBILL)return wCut(k,.10,.5,0.);
    if(M==WHORN)return wCut(k,.22,strokes(vec2(Q.y,Q.x+Q.z),px,2.8,5.),.4);
    if(M==WPALE)return wCut(k,.12,strokes(Q.xy,px,3.,4.),.5);
    return wCut(k,.46,strokes(vec2(Q.x+Q.y*.35,Q.y-Q.x*.2),px,3.,4.),.45);   // the coat lies back and down
}
