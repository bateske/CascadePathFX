// BEASTS. Oxen, yokes and chain, saddle horses and the men on them. Needs march.glsl.
//
// Everything stands on y=0 at the origin and faces +x. Metres. Feet grip the
// ground: pass the metres travelled and move the prop by the same amount.
//
//   void ox(vec3 p,float walk,int act,float k,float seed)
//        1.5 m at the shoulder, x -1.1 to 1.7, horns 1.2 m across and 2.1 m up.
//        walk metres travelled. act one of OX_WALK, OX_STRAIN head down and
//        shoving, OX_STAND chewing, OX_WADE nose lifted, OX_REAR panic. k 0..1
//        eases from the walk into the act. seed picks step, hide and temper.
//   void yoke(vec3 p,vec3 a,vec3 b)      beam and two bows. a, b the necks, from oxNeck()
//   void chain(vec3 p,vec3 a,vec3 b,float pull)      pull 0 slack, 1 drawn tight
//   void teamAndTongue(vec3 p,float dist,int n)
//   void teamAndTongue(vec3 p,float dist,int n,int act,float k)
//        n yoke (1 to 3) hitched to wagon(). Same p, same dist, that is all.
//        Yokes at x 4.2, 7.3, 10.3. The lead noses reach 5.1+3.05*(n-1).
//   void horse(vec3 p,float dist,int gait,float k,float seed)
//        1.6 m at the withers, saddled and bridled. gait one of HORSE_STAND, WALK,
//        CANTER, GALLOP, REAR (all HORSE_). k 0..1 eases out of the stand.
//        Real speeds: walk 1.6 m/s, canter 5.5, gallop 10. Stride horseStride(gait).
//   void horseman(vec3 p,float dist,int gait,float k,float seed,int carry)
//        The horse with a man in hat and duster. carry BARE, RIFLE or TORCH.
//        Up to 2.8 m tall, the torch to 3.3. Duster and tail stream to x -2.
//   float paintBeast(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb)
//        Tone for every material here. amb .02 at night, .08 by day.
//   bool beastRim()          is this a contour worth a rim? Shins, chain and reins scribble
//   vec3 oxMuzzle(walk,act,k,seed)       where the breath leaves, in the ox's space
//   vec3 torchAt(dist,gait,k,seed)       the heart of the flame, in the horseman's space
//   float breath(vec2 uv,vec2 at,vec2 to,float size,float age)     one puff, 0 or 1, on screen
//   float oxSeed(int yoke,int side)      the seed teamAndTongue() gives each ox. side 0 is -z
//
// Knobs. Plain globals, set them in shoot() before march(). bsPx matters most.
//   bsPx     footprint() at the animal. Thickens shins, horns, tails and the
//            rifle so they hold on the panel, and drops straps too thin to print
//   bsHead   extra yaw, pitch, roll of every head, radians. +yaw looks to +z
//   bsCoat   -1 by seed, 0 pale, 1 dark, 2 pied. The rider dresses to contrast
//
// For a seamless loop let the team travel a whole number of 4*OXSTRIDE (4.96 m)
// and a horse 2*horseStride(). Walking, wading and galloping use nothing but dist.
//
// Light that works. Silhouette: white sky, INK=0 for the hide, camera below the
// knee and ground that falls away behind, or the legs drown. Close head: key in
// front, high and a little to camera's side, (.7,.6,-.35) for a camera at +x -z.
// Night: key behind, ID on, RIM=beastRim()?1.:0. Lightning: white sky, key in
// front, RIM=-1 for a black keyline. Water: clip at y 1.05 side on, 1.37 for
// heads coming at camera. Moon behind the horns only if the horns stay unlit.
const int OXHIDE=30,HORN=31,BEASTEYE=32,YOKE=33,CHAIN=34,HORSEHIDE=35,MANE=36,TACK=37,RIDER=38,FLAME=39;
const int OX_WALK=0,OX_STRAIN=1,OX_STAND=2,OX_WADE=3,OX_REAR=4;
const float OXSTRIDE=1.24;
float bsPx=.03,bsCoat=-1.;
vec3 bsHead=vec3(0);
float bThick(float r,float k){return max(r,k*bsPx);}
float bCoat(float seed){return 8.*(bsCoat>=0.?bsCoat:floor(fract(seed*.6180+.05)*3.));}

// ---- shared bones ------------------------------------------------------
float bD;vec3 bQ;                                   // private accumulator, so hide never melts into the ground
void bAdd(float d,vec3 q,float k){float s=smin(bD,d,k);if(d<bD)bQ=q;bD=s;}
vec2 bPiv,bOff;float bPit;                          // the trunk turns about bPiv
vec2 bOut(vec2 v){return bPiv+bOff+rot(-bPit)*(v-bPiv);}
vec2 bIn(vec2 v){return bPiv+rot(bPit)*(v-bPiv-bOff);}
// One foot against the trunk: x along the ground, y lift, z how folded.
vec3 bFoot(float ph,float reach,float duty,float lift,float over){
    ph=fract(ph);
    if(ph<duty)return vec3(reach*(.5-ph/duty),0,0);
    float s=(ph-duty)/(1.-duty),e=s*s*(3.-2.*s);
    return vec3(reach*(e-.5)-over*sin(TAU*s),lift*pow(sin(PI*s),.8),sin(PI*pow(s,.75)));
}
// Texture space that runs along a bone.
vec3 bBone(vec3 p,vec3 a,vec3 b,float z){vec3 d=normalize(b-a);float x=dot(p-a,d);return vec3(40.+x,length(p-a-d*x)*sign(p.x-a.x-d.x*x),z);}

// ---- ox ----------------------------------------------------------------
vec2 bPoll;float bHp,bYaw,bRol,bChew,bEar,bPh,bPaw,bPush,bStep,bWade;
void oxPose(float walk,int act,float k,float seed){
    k=sat(k);
    float st=act==OX_STRAIN?k:0.,sd=act==OX_STAND?k:0.,wd=act==OX_WADE?k:0.,rr=act==OX_REAR?k:0.;
    bPh=walk/OXSTRIDE+seed*.37;
    float w=TAU*bPh,go=1.-max(sd,rr);
    float t=T+seed*3.7;
    bPiv=vec2(-.55,1.02);
    bOff=vec2(0,.018*cos(2.*w+.6)*go-.07*st+.008*sin(t*1.9)*sd-.10*rr);
    bPit=.018*sin(2.*w)*go-.07*st+.06*wd+rr*(.72+.07*sin(t*5.3));
    bPoll=vec2(1.10,1.31)+vec2(.02*sin(2.*w+.9),.045*sin(2.*w))*go;
    bHp=-.88+.07*sin(2.*w-.7)*go;
    bPoll=mix(bPoll,vec2(1.17,1.06)+vec2(.03,.05)*sin(2.*w)*go,st);bHp=mix(bHp,-1.02+.06*sin(2.*w-.5),st);
    bPoll=mix(bPoll,vec2(1.12,1.24+.012*sin(t*1.9)),sd);           bHp=mix(bHp,-.92,sd);
    bPoll=mix(bPoll,vec2(1.09,1.60)+vec2(.02,.03)*sin(2.*w),wd);   bHp=mix(bHp,-.16+.05*sin(2.*w-.7),wd);
    bPoll=mix(bPoll,vec2(1.00,1.52),rr);                           bHp=mix(bHp,.12+.16*sin(t*4.1),rr);
    bYaw=.10*sin(w*.5+seed)*go+rr*.35*sin(t*3.1)+sd*.10*sin(t*.5)+bsHead.x;
    bHp+=bsHead.y;bRol=.05*sin(w+seed)*go+rr*.15*sin(t*2.7)+bsHead.z;
    bChew=sd*(.5+.5*sin(t*5.))*.022;
    float f=noise(t*2.3);bEar=sd*smoothstep(.72,.9,f)*sin(t*38.)*.5+.10*sin(w)*go;
    bPaw=rr;bPush=st;bStep=go;bWade=wd;
}
void ox(vec3 p,float walk,int act,float k,float seed){
    vec3 c=p-vec3(.24,.98,0);
    float bound=sdBox(c,vec3(1.45,1.0,.56)+(act==OX_REAR?vec3(.0,.9*k,.1):vec3(0)));
    if(bound>.5){put(bound,OXHIDE,p);return;}
    oxPose(walk,act,k,seed);
    float coat=bCoat(seed);
    vec3 b=vec3(bIn(p.xy),p.z);
    b.z+=.018*sin(TAU*bPh)*bStep;                            // weight rolls from side to side
    vec3 a=vec3(b.xy,abs(b.z));
    vec3 q=vec3(b.xy,b.z+coat);
    // Trunk: barrel, chest, the slab of the rump and the bones that hold it up.
    bD=1e4;bQ=q;
    bAdd(sdEll(b-vec3(-.08,.97,0),vec3(.70,.45,.39)),q,.05);
    bAdd(sdEll(b-vec3(.40,1.09,0),vec3(.40,.46,.31)),q,.14);
    bAdd(sdEll(b-vec3(-.58,1.13,0),vec3(.35,.31,.28)),q,.12);
    bAdd(sdCap(b,vec3(-.84,1.35,0),vec3(.10,1.40,0),.05),q,.12);  // spine
    bAdd(sdEll(b-vec3(.38,1.42,0),vec3(.26,.13,.13)),q,.14);      // hump
    bAdd(sdEll(a-vec3(-.46,1.33,.19),vec3(.13,.075,.085)),q,.15);              // hook bones
    bAdd(sdSphere(a-vec3(-.86,1.27,.10),.06),q,.09);              // pins
    bD=smax(bD,-sdEll(a-vec3(-.36,1.12,.42),vec3(.14,.17,.10)),.14); // hollow flank
    float rb=sat(1.-len2((b.xy-vec2(-.10,1.00))/vec2(.46,.34)));
    bD+=.0045*rb*sin(b.x*26.+b.y*6.);                                // ribs
    // Neck, crest and the dewlap swinging under it.
    vec2 poll=bOut(bPoll);
    vec3 pl=vec3(bPoll,0.);
    bAdd(sdLimb(b*vec3(1,1,1.15),vec3(.52,1.18,0),pl-vec3(.04,.06,0),.29,.165),q,.16);
    float sw=.05*sin(TAU*bPh*2.-1.)*bStep;
    vec3 dw=b;dw.z-=sw*sat((1.1-b.y)*2.);
    vec2 da=vec2(.56,.74),db=mix(da,bPoll,.72)-vec2(0,.20);
    float lap=sdLimb(dw.xy,da,db,.15,.07);
    bAdd(max(lap,abs(dw.z)-.03)-.025+.008*(1.-bWade)*step(bsPx,.025)*sin(b.x*46.+b.y*20.),q,.12);
    // Legs.
    for(int i=0;i<4;i++){
        bool hind=i<2;float s=(i&1)==0?1.:-1.;
        float off=(hind?0.:.25)+(s>0.?0.:.5);
        vec3 f=bFoot(bPh-off,OXSTRIDE*.64,.64,hind?.13:.15,.03)*bStep;
        vec3 foot,up,mid,end;vec2 v;
        float z=s*(hind?.165:.175);
        foot=vec3((hind?-.68:.54)+f.x,f.y,z*.92);
        foot.x+=bStep<.5?(1.-bStep)*(hind?.07*s:.05*s):0.;
        foot.x-=bPush*(hind?.13:.10);
        float flex=f.z;
        if(hind){
            v=bOut(vec2(-.60+.10*f.x,1.14));up=vec3(v,z*.9);
            v=bOut(vec2(-.42+.28*f.x,.83));mid=vec3(v,z*1.12);
            foot.x=mix(foot.x,-.42+.10*s,bPaw);
        }else{
            v=bOut(vec2(.36-.26*f.x,1.29+.03*cos(TAU*(bPh-off-.3))*bStep));up=vec3(v,z*1.02);
            v=bOut(vec2(.45+.34*f.x,.82));mid=vec3(v,z*1.05);
            float w=T*7.+s*1.3;
            vec2 paw=bOut(vec2(.92+.12*sin(w),.72+.13*cos(w)));
            foot.xy=mix(foot.xy,paw,bPaw);flex=mix(flex,.9,bPaw);
        }
        float tip=-.9*flex;                                    // the toe drops as it leaves the ground
        end=foot+vec3(rot(-tip)*vec2(-.035,.135),0);
        vec3 j=joint(mid,end,hind?.42:.37,hind?.42:.34,vec3(hind?-1.:1.,.0,.0));
        float d=sdLimb(p,up,mid,hind?.19:.115,hind?.135:.115);
        bAdd(d,q,hind?.14:.16);
        float cn=bThick(.062,.60);
        bAdd(sdLimb(p,mid,j,hind?.135:.115,max(.072,cn)),bBone(p,mid,j,coat),.09);
        bAdd(sdSphere(p-j,.071),bBone(p,mid,j,coat),.03);
        bAdd(sdLimb(p,j,end,cn,cn*.92),bBone(p,j,end,coat),.03);
        bAdd(sdSphere(p-end,.061),bBone(p,j,end,coat),.04);
        vec3 h=p-foot;h.xy=rot(tip)*h.xy;h.z=abs(h.z)-.034;    // cloven
        float hf=smax(sdLimb(h,vec3(-.025,.095,0),vec3(.035,.035,0),.045,.055),-h.y,.02);
        put(hf,HORN,vec3(h.xy+vec2(0,-5.),coat));
    }
    // Head.
    vec3 h=p-vec3(poll,p.z-b.z);
    h.xz=rot(bYaw)*h.xz;h.xy=rot(bHp)*h.xy;h.yz=rot(bRol)*h.yz;
    const float HS=1.24;h/=HS;                               // heads carry the picture, so they are big
    vec3 m=vec3(h.xy,abs(h.z)),hq=vec3(20.+h.x,h.y,h.z+coat);
    float hd=sdEll(h-vec3(.09,-.03,0),vec3(.18,.15,.145));
    hd=smin(hd,sdLimb(h*vec3(1,1,.94),vec3(.10,-.05,0),vec3(.46,-.075,0),.135,.092),.08);
    hd=smin(hd,sdEll(h-vec3(.50,-.07,0),vec3(.085,.088,.112)),.06);
    hd=smin(hd,sdLimb(h,vec3(.06,-.13,0),vec3(.42,-.15-bChew,0),.085,.05),.05);
    hd=smin(hd,sdEll(m-vec3(.16,.05,.105),vec3(.075,.04,.045)),.05);        // brow
    hd=smin(hd,sdEll(h-vec3(-.01,.10,0),vec3(.10,.07,.11)),.06);            // poll tuft
    hd=smax(hd,-sdEll(m-vec3(.578,-.040,.060),vec3(.030,.016,.024)),.015);   // nostrils
    hd=smin(hd,sdEll(m-vec3(.13,-.12,.07),vec3(.13,.075,.06)),.05);         // cheek
    hd=smax(hd,-sdSphere(m-vec3(.215,.003,.156),.040),.03);                 // socket
    bAdd(hd*HS,hq,.10);
    vec3 e=m-vec3(-.03,-.03,.12);e.xz=rot(.10+bEar)*e.xz;e.yz=rot(.42+bEar*.6)*e.yz;
    bAdd(sdEll(e-vec3(0,0,.15),vec3(.078,.028,.165))*HS,hq,.04);
    put(bD*.9,OXHIDE,bQ);
    put(sdSphere(m-vec3(.20,.020,.126),.037)*HS,BEASTEYE,h);
    // Horns leave the poll sideways, dip forward and climb. A crescent from any side.
    float hn=smin(sdBez(m,vec3(-.02,.07,.06),vec3(.05,.09,.37),vec3(.10,.24,.46),bThick(.066,.78),bThick(.052,.66)),
                  sdBez(m,vec3(.10,.24,.46),vec3(.14,.38,.54),vec3(-.12,.52,.45),bThick(.052,.66),bThick(.015,.36)),.015);
    put(hn*HS,HORN,h);
    // Tail and switch.
    float ts=sin(TAU*bPh*.5+1.)*bStep+(1.-bStep)*sin(T*2.1+seed*4.)*.8;
    vec2 ta=bOut(vec2(-.90,1.32));
    vec3 t0=vec3(ta,0),t1=t0+vec3(-.17-.2*bPaw,-.25,.05*ts),t2=t0+vec3(-.08-.35*bPaw,-.72+.4*bPaw,.20*ts);
    float td=sdBez(p,t0,t1,t2,bThick(.036,.55),bThick(.026,.5));
    put(td,OXHIDE,vec3(b.xy,coat));
    put(sdLimb(p,t2+vec3(0,.05,0),t2+vec3(-.02-.05*bPaw,-.20,.05*ts),bThick(.035,.5),bThick(.055,.75)),MANE,p);
}

// ---- yokes and chain ---------------------------------------------------
// Where the beam rests on an ox posed by oxPose().
vec2 oxNeck(){return bOut(mix(vec2(.52,1.18),bPoll-vec2(.04,.06),.42)+vec2(-.03,.27));}
// A carved beam over two necks and a hickory bow round each. a and b are the necks.
void yoke(vec3 p,vec3 a,vec3 b){
    vec3 c=mix(a,b,.5);
    if(sdBox(p-c+vec3(0,.2,0),vec3(.25,.5,.95))>.4){put(sdBox(p-c+vec3(0,.2,0),vec3(.25,.5,.95)),YOKE,p);return;}
    vec3 d=normalize(b-a),e=a-d*.34,f=b+d*.34;
    float g=abs(abs(p.z-c.z)-abs(b.z-a.z)*.5);                 // distance to the nearest neck
    float beam=sdBez(p,e,c-vec3(0,.05,0),f,bThick(.068,.7),bThick(.068,.7))-.022*smoothstep(.30,.12,g);
    beam=smin(beam,sdBox(p-c+vec3(0,.06,0),vec3(.06,.10,.09))-.02,.06);
    put(beam,YOKE,p.zyx);
    for(int i=0;i<2;i++){
        vec3 q=p-(i==0?a:b);q.y+=.34;q.x+=.10*q.y;
        float r=q.y>0.?abs(abs(q.z)-.235):abs(length(q.zy)-.235);
        r=q.y>.44?length(vec2(r,q.y-.44)):r;
        put(length(vec2(r,q.x))-.030,YOKE,q.zyx);
    }
    put(sdTorus((p-c+vec3(0,.22,0)).xzy,.075,.024),CHAIN,p);
}
// Links drawn as a beaded line. It hangs, and jerks tight with `pull` 0..1.
void chain(vec3 p,vec3 a,vec3 b,float pull){
    vec3 m=mix(a,b,.5)-vec3(0,mix(.34,.04,pull),0);
    float w=bThick(.030,.5),d=sdBez(p,a,m,b,w,w);
    if(d<.2)d+=.010*sin(dot(p-a,normalize(b-a))*62.);
    put(d,CHAIN,p);
}
// The seed that gives an ox of a team its step, hide and temper. Yokemates walk
// half a stride apart, so from the side their eight legs print as a clean four.
float oxSeed(int yoke,int side){return float(yoke)*2.31+float(side)*1.29;}
const float TEAMX=3.45,TEAMGAP=3.05;
// n yoke of oxen and the tongue, sharing the origin of wagon().
void teamAndTongue(vec3 p,float dist,int n,int act,float k){
    float len=TEAMX+TEAMGAP*float(n-1)+1.7;
    float bound=sdBox(p-vec3((len+1.2)*.5,1.05,0),vec3((len-1.2)*.5,1.15,1.25)+(act==OX_REAR?vec3(0,.8*k,0):vec3(0)));
    if(bound>1.){put(bound,OXHIDE,p);return;}
    vec3 last;
    for(int i=0;i<n;i++){
        float x=TEAMX+TEAMGAP*float(i);vec3 nk[2];
        for(int s=0;s<2;s++){
            float sd=oxSeed(i,s),z=s==0?-.52:.52,dx=.07*sin(TAU*dist/(4.*OXSTRIDE)+sd*2.),kk=act==OX_REAR?k*(.55+.45*hash(sd+3.)):k;
            ox(p-vec3(x+dx,0,z),dist,act,kk,sd);
            oxPose(dist,act,kk,sd);
            nk[s]=vec3(oxNeck()+vec2(x+dx,0),z);
        }
        yoke(p,nk[0],nk[1]);
        vec3 ring=mix(nk[0],nk[1],.5)-vec3(0,.30,0);
        if(i==0){                                              // the pole, on the line wagon() draws it
            vec3 tip=vec3(4.40,.56,0);
            put(sdLimb(p,vec3(1.2,.55,0),tip,.060,.048),YOKE,p);
            chain(p,tip,ring,1.);
        }else chain(p,last,ring,.55+.45*sin(2.*TAU*dist/OXSTRIDE+float(i)));
        last=ring;
    }
}
void teamAndTongue(vec3 p,float dist,int n){teamAndTongue(p,dist,n,OX_WALK,1.);}

// Where the breath comes out, in the prop's own space. Call after oxPose() or
// horsePose(); len is .56 for an ox, .60 for a horse.
vec3 beastMuzzle(float len){
    vec3 h=vec3(rot(-bHp)*vec2(len*1.22,-.07),0);h.xz=rot(-bYaw)*h.xz;
    return vec3(bOut(bPoll),0)+h;
}
vec3 oxMuzzle(float walk,int act,float k,float seed){oxPose(walk,act,k,seed);return beastMuzzle(.56);}
// Steam on a cold morning, drawn on the screen as one solid carved puff. at is
// the nostril in uv, to the drift, size its final radius, age 0..1. Returns 0 or 1.
float breath(vec2 uv,vec2 at,vec2 to,float size,float age){
    if(age<=0.||age>=1.)return 0.;
    float d=9.,g=1.-pow(1.-age,2.),let=smoothstep(.30,.95,age);     // it lets go of the nostril
    vec2 up=vec2(-to.y,to.x)/length(to);
    for(int i=0;i<6;i++){
        float s=float(i)/5.,o=hash(float(i)*3.1+floor(size*900.))-.5,a=mix(s,.30+.70*s,let);
        vec2 c=at+to*g*a+up*size*g*(o*.6*s+.35*sin(s*5.-age*4.)*s)+vec2(0,size*a*a*age);
        d=smin(d,length(uv-c)-size*mix(.10,.50+.3*o,s)*sqrt(g),size*.30);
    }
    vec2 q=(uv-at-to*g*.6)/size;
    float n=.62*noise(q*1.9+size*311.)+.38*noise(q*4.3+7.-age*2.);
    d+=size*(.40*(n-.45)+1.1*smoothstep(.55,1.,age)*n);            // carved, then eaten by the air
    return step(d,0.);
}

// ---- horse -------------------------------------------------------------
const int HORSE_STAND=0,HORSE_WALK=1,HORSE_CANTER=2,HORSE_GALLOP=3,HORSE_REAR=4;
float horseStride(int gait){return gait==HORSE_WALK?1.75:gait==HORSE_CANTER?3.1:4.7;}
float bFlow,bFlex,bGal,bEars;vec2 bBit;
void horsePose(float dist,int gait,float k,float seed){
    k=sat(k);
    float wa=gait==HORSE_WALK?k:0.,ca=gait==HORSE_CANTER?k:0.,ga=gait==HORSE_GALLOP?k:0.,rr=gait==HORSE_REAR?k:0.;
    float sd=1.-wa-ca-ga-rr,t=T+seed*3.7;
    bPh=dist/horseStride(gait)+seed*.37;
    float w=TAU*bPh,up=cos(w-TAU*.87);                       // +1 while all four feet are gathered
    bPiv=mix(vec2(-.10,1.25),vec2(-.55,1.15),rr);
    bOff=vec2(0,wa*.015*cos(2.*w)+ca*(.05*up-.02)+ga*(.075*up-.05)-.16*rr+sd*.006*sin(t*1.7));
    bPit=wa*.012*sin(2.*w)+ca*.10*cos(w-.6)+ga*.125*cos(w-.7)+rr*(.70+.07*sin(t*4.7));
    bFlex=ga*.055*up+ca*.03*up;
    bPoll=vec2(1.08,2.04+.01*sin(t*1.3))*sd
         +(vec2(1.17,1.90)+vec2(.02*sin(2.*w+.9),.035*sin(2.*w)))*wa
         +(vec2(1.17,1.96)+vec2(-.05,.06)*cos(w-.4))*ca
         +(vec2(1.40,1.84)+vec2(-.09,.085)*cos(w-.5))*ga
         +vec2(1.28,1.86)*rr;
    bHp=-1.02*sd+(-.86+.05*sin(2.*w-.7))*wa+(-.86+.07*cos(w))*ca+(-.55+.08*cos(w+.3))*ga+(-.20+.14*sin(t*4.1))*rr;
    bYaw=.05*sin(w*.5+seed)*(1.-sd)+sd*.12*sin(t*.6)+rr*.2*sin(t*3.)+bsHead.x;
    bHp+=bsHead.y;bRol=bsHead.z;
    bFlow=sat(ga+.55*ca+.45*rr);bGal=ga;bPaw=rr;bStep=1.-max(sd,rr);bEars=max(ga,rr);
}
void horse(vec3 p,float dist,int gait,float k,float seed){
    vec3 c=p-vec3(-.05,1.18,0);
    float bound=sdBox(c,vec3(1.95,1.05,.36)+(gait==HORSE_REAR?vec3(0,.9*k,.1):vec3(0)));
    if(bound>.5){put(bound,HORSEHIDE,p);return;}
    horsePose(dist,gait,k,seed);
    float coat=bCoat(bsCoat<0.?seed+1.7:seed);
    vec3 b=vec3(bIn(p.xy),p.z);
    b.y-=bFlex*(1.-b.x*b.x*1.7);                             // the back rounds and hollows
    vec3 a=vec3(b.xy,abs(b.z)),q=vec3(b.xy,b.z+coat);
    // Trunk.
    bD=1e4;bQ=q;
    vec3 u=b-vec3(-.08,1.22,0);u.xy=rot(-.07)*u.xy;
    bAdd(sdEll(u,vec3(.66,.315,.285)),q,.05);
    bAdd(sdEll(b-vec3(.42,1.24,0),vec3(.31,.36,.245)),q,.12);
    bAdd(sdEll(b-vec3(-.60,1.32,0),vec3(.33,.27,.255)),q,.14);
    bAdd(sdEll(b-vec3(.30,1.52,0),vec3(.26,.09,.09)),q,.14);      // withers
    bAdd(sdEll(a-vec3(.66,1.16,.09),vec3(.13,.17,.11)),q,.06);    // breast
    bD=smax(bD,-sdEll(a-vec3(-.36,1.20,.36),vec3(.10,.18,.09)),.10);
    float trunk=bD;
    // Neck, a deep wedge that arches to the poll.
    vec3 A=vec3(.46,1.33,0),C=vec3(bPoll-vec2(.03,.03),0),B=mix(A,C,.52)+vec3(-.09,.12,0)*(1.-.7*bGal);
    bAdd(sdBez(b*vec3(1,1,1.5),A,B,C,.27,.125),q,.12);
    // Legs.
    for(int i=0;i<4;i++){
        bool hind=i<2;float s=(i&1)==0?1.:-1.,left=s>0.?0.:1.;
        float off=gait==HORSE_GALLOP?(hind?.12*left:.43+.13*left):
                  gait==HORSE_CANTER?(hind?.30*left:.30+.26*left):(hind?0.:.25)+.5*left;
        float duty=gait==HORSE_GALLOP?.21:gait==HORSE_CANTER?.34:.62;
        float lift=gait==HORSE_GALLOP?(hind?.46:.56):gait==HORSE_CANTER?(hind?.28:.36):.15;
        float over=gait==HORSE_GALLOP?.25:gait==HORSE_CANTER?.12:.03;
        vec3 f=bFoot(bPh-off,horseStride(gait)*duty,duty,lift,over)*bStep;
        float z=s*(hind?.135:.13),flex=f.z;vec2 v;
        vec3 foot=vec3((hind?-.66:.50)+f.x+(1.-bStep)*(hind?.07:-.10)*s,f.y,z*.85),up,mid,end;
        if(hind){
            v=bOut(vec2(-.62+.10*f.x,1.32));up=vec3(v,z*.8);
            v=bOut(vec2(-.42+.40*f.x,1.02));mid=vec3(v,z*1.1);
            foot.x=mix(foot.x,-.36+.12*s,bPaw);
        }else{
            v=bOut(vec2(.34-.16*f.x,1.42));up=vec3(v,z*.95);
            v=bOut(vec2(.43+.30*f.x,1.00+.06*flex*bGal));mid=vec3(v,z*1.05);
            float w=T*8.+s*1.4;
            foot.xy=mix(foot.xy,bOut(vec2(1.06+.14*sin(w),.86+.16*cos(w))),bPaw);flex=mix(flex,.95,bPaw);
        }
        float tip=-1.25*flex;
        vec2 ps=rot(-tip)*vec2(-.055,.165);
        end=foot+vec3(ps,0);
        float l1=hind?.44:.42,l2=hind?.38:.31;                // never stretch a leg past its bones
        vec3 r=end-mid;float L=length(r),mx=(l1+l2)*mix(1.12,1.02,sat(flex*3.));
        if(L>mx){end=mid+r*mx/L;foot=end-vec3(ps,0);}
        vec3 j=joint(mid,end,l1,l2,vec3(hind?-1.:1.,0,0));
        bAdd(sdLimb(p,up,mid,hind?.19:.12,hind?.135:.095),q,hind?.12:.09);
        float cn=bThick(.047,.72);
        bAdd(sdLimb(p,mid,j,hind?.115:.088,max(.052,cn)),bBone(p,mid,j,coat),.07);
        bAdd(sdSphere(p-j,hind?.060:.058),bBone(p,mid,j,coat),.03);
        bAdd(sdLimb(p,j,end,cn,cn*.92),bBone(p,j,end,coat),.03);
        bAdd(sdSphere(p-end,.050),bBone(p,j,end,coat),.03);
        vec3 h=p-foot;h.xy=rot(tip)*h.xy;
        bAdd(sdLimb(h,vec3(-.055,.165,0),vec3(.005,.07,0),.042,.046),bBone(p,j,end,coat),.03);
        put(smax(sdLimb(h,vec3(-.005,.085,0),vec3(.03,.02,0),.046,.068),-h.y,.015),HORN,vec3(h.xy+vec2(0,-5.),coat));
    }
    // Head.
    const float HS=1.16;
    vec3 h=p-vec3(bOut(bPoll),0);
    h.xz=rot(bYaw)*h.xz;h.xy=rot(bHp)*h.xy;h.yz=rot(bRol)*h.yz;h/=HS;
    vec3 m=vec3(h.xy,abs(h.z)),hq=vec3(20.+h.x,h.y,h.z+coat);
    float hd=sdEll(h-vec3(.08,-.03,0),vec3(.15,.115,.095));
    hd=smin(hd,sdLimb(h*vec3(1,1,1.1),vec3(.09,-.03,0),vec3(.47,-.07,0),.105,.060),.06);
    hd=smin(hd,sdEll(m-vec3(.12,-.12,.03),vec3(.135,.105,.055)),.04);       // round cheek
    hd=smin(hd,sdEll(h-vec3(.50,-.085,0),vec3(.080,.072,.066)),.05);        // muzzle
    hd=smin(hd,sdEll(m-vec3(.17,.035,.065),vec3(.05,.03,.03)),.03);
    hd=smax(hd,-sdEll(m-vec3(.54,-.065,.052),vec3(.032,.018,.020)),.015);
    bAdd(hd*HS,hq,.08);
    vec3 er=mix(vec3(-.045,.195,.070),vec3(-.15,.14,.065),bEars);
    bAdd(sdLimb(m,vec3(-.02,.06,.05),er,.048,.014)*HS,hq,.03);
    put(bD*.9,HORSEHIDE,bQ);
    put(sdSphere(m-vec3(.18,.012,.080),.026)*HS,BEASTEYE,h);
    // Mane. Locks lifted off the crest by speed, hanging when it stands.
    float mn=1e4;
    for(int i=0;i<6;i++){
        float t=(float(i)+.3)/5.6,g=1.-t;
        vec3 r=mix(mix(C,B,t),mix(B,A,t),t);                 // down the crest from poll to withers
        vec3 nr=normalize(vec3(A.y-C.y,C.x-A.x,0));
        r+=nr*mix(.085,.20,t);
        float wv=sin(TAU*bPh*2.+float(i)*1.3)*bStep+sin(T*3.+float(i))*(1.-bStep)*.25;
        float ln=.85+.3*hash(float(i)*7.3+1.);
        vec3 e1=mix(vec3(-.08,-.05,-.11),vec3(-.22,.13,.0),bFlow),e2=mix(vec3(-.07,-.30*ln,-.16),vec3(-.52*ln,.07+.12*wv,.07*wv),bFlow);
        mn=smin(mn,sdBez(b,r,r+e1,r+e2,.074,.020),.07);
    }
    mn=min(mn,sdBez(h,vec3(-.05,.10,0),vec3(.05,.15,0),mix(vec3(.17,.06,.02),vec3(-.16,.24,.02),bFlow),.038,.012)*HS);
    put(mn*.9,MANE,b);
    // Tail.
    float wv=sin(TAU*bPh-1.)*bStep+(1.-bStep)*sin(T*1.7+seed)*.6,wv2=sin(TAU*bPh-2.4)*bStep;
    vec3 t0=vec3(bOut(vec2(-.89,1.42)),0);
    vec3 t1=t0+mix(vec3(-.20,-.06,.03*wv),vec3(-.30,.22,0),bFlow),t2=t0+mix(vec3(-.13,-.62,.10*wv),vec3(-.70,.02+.14*wv,.08*wv),bFlow);
    vec3 t3=t2+mix(vec3(.02,-.24,.03*wv),vec3(-.46,.02+.20*wv2,.05*wv2),bFlow),tm=t2+(t2-t1)*.42;
    float tl=smin(sdBez(p,t0,t1,t2,.045,.100),sdBez(p,t2,tm,t3,.100,.018),.03);
    vec3 t4=t2+mix(vec3(-.05,-.16,0),vec3(-.24,-.14+.12*wv2,.05),bFlow);     // a stray hank
    put(smin(tl,sdLimb(p,mix(t1,t2,.6),t4,.07,.015),.05),MANE,p-t0);
    // Saddle, blanket, girth and bridle are cut from the hide they sit on.
    float seat=smin(sdEll(b-vec3(-.06,1.57,0),vec3(.27,.055,.20)),sdEll(b-vec3(-.30,1.62,0),vec3(.05,.10,.17)),.06);
    seat=smin(seat,sdLimb(b,vec3(.17,1.58,0),vec3(.21,1.70,0),.065,.040),.05);
    put(seat,TACK,b);
    put(max(trunk-.026,sdBox(b.xy-vec2(-.10,1.44),vec2(.32,.21))-.03),TACK,b);
    put(max(trunk-.022,abs(b.x-.10+.1*(b.y-1.2))-.040),TACK,b);
    if(bsPx<.035){                                           // straps this thin are only for close work
    put(max(hd-.010,abs(h.x-.34)-.018)*HS,TACK,h);
    put(max(hd-.010,abs(h.x-.05-.35*h.y)-.018)*HS,TACK,h);
    }
    vec3 bt=vec3(.45,-.105,.065)*HS;                          // the bit, in the prop's space
    bt.xy=rot(-bHp)*bt.xy;bt.xz=rot(-bYaw)*bt.xz;
    bBit=bOut(bPoll)+bt.xy;
}

// ---- rider -------------------------------------------------------------
const int BARE=0,RIFLE=1,TORCH=2;
vec2 rRoot,rChest,rNeck,rHead;vec3 rHand;float rWind;     // the man, in the prop's space
void riderPose(int gait,float k,int carry){                // after horsePose()
    float w=TAU*bPh,ca=gait==HORSE_CANTER?sat(k):0.,ga=bGal,rr=bPaw;
    rWind=sat(ga+.6*ca+.35*rr);
    float lean=.10+.30*ca+.88*ga-.02*rr+.05*cos(w-1.)*ga;
    // He floats over the saddle while the horse works underneath him.
    rRoot=bOut(vec2(-.08-.08*rr,1.68))+vec2(0,.05*cos(w-3.6))*(ga+.5*ca);
    vec2 d=vec2(sin(lean),cos(lean));
    rChest=rRoot+d*.50;rNeck=rChest+d*.13+vec2(.02,.03);
    rHead=rNeck+mix(vec2(.03,.13),vec2(.10,.10),ga);
    rHand=vec3(bOut(mix(vec2(.36,1.74),vec2(.62,1.72),ga)),-.07);
    if(carry==RIFLE)rHand=vec3(rChest+vec2(-.14,.53)+.04*vec2(cos(w-1.),sin(w-1.)),-.32);   // brandished overhead
    if(carry==TORCH)rHand=vec3(rChest+vec2(-.16,.50)+.03*vec2(cos(w),sin(w)),-.34);
}
// The heart of the flame, in the horseman's space. Aim the key at it.
vec3 torchAt(float dist,int gait,float k,float seed){horsePose(dist,gait,k,seed);riderPose(gait,k,TORCH);return rHand+vec3(-.20,.52,0);}
void horseman(vec3 p,float dist,int gait,float k,float seed,int carry){
    horse(p,dist,gait,k,seed);
    vec3 bc=p-vec3(-.15,2.0+(gait==HORSE_REAR?.35*k:0.),0);
    float bound=sdBox(bc,vec3(1.45,1.15,.55));
    if(bound>.5){put(bound,RIDER,p);return;}
    horsePose(dist,gait,k,seed);riderPose(gait,k,carry);
    float w=TAU*bPh,ga=bGal,rr=bPaw,wind=rWind;
    vec2 root=rRoot,chest=rChest,neck=rNeck,head=rHead,d=normalize(chest-root),nrm=vec2(d.y,-d.x);
    vec3 a=vec3(p.xy,abs(p.z)),q=p-vec3(root,0);
    if(bCoat(bsCoat<0.?seed+1.7:seed)<4.)q.x+=20.;               // a dark coat on a pale horse, and the other way about
    bD=1e4;bQ=q;
    bAdd(sdLimb(p*vec3(1,1,.86),vec3(root,0),vec3(chest-d*.06,0),.165,.185),q,.02);
    bAdd(sdLimb(a,vec3(chest-d*.02,0),vec3(chest-d*.05-nrm*.02,.20),.13,.095),q,.08);
    bAdd(sdLimb(p,vec3(chest,0),vec3(neck,0),.10,.085),q,.05);    // collar
    // Thigh, shin and boot, gripping.
    vec2 kn=bOut(vec2(.20,1.42)),an=bOut(vec2(.02-.06*ga,1.02)),to=an+vec2(.17,.0-.03*ga);
    bAdd(sdLimb(a,vec3(root,.10),vec3(kn,.31),.130,.090),q,.06);
    bAdd(sdLimb(a,vec3(kn,.31),vec3(an,.32),.085,.062),q,.03);
    bAdd(sdLimb(a,vec3(an+vec2(0,-.02),.32),vec3(to,.34),.062,.045),q,.02);
    // Duster. Two tails of cloth that crack behind him, or hang to the stirrup.
    for(int s=-1;s<=1;s+=2){
        float fs=float(s),wv=sin(w*2.-1.5+fs*.7),wx=sin(w*2.-3.2+fs*.7);
        float wd=mix(.15*sin(T*2.+fs),1.,wind);
        vec2 s0=root+vec2(-.04,-.03),s1=s0+mix(vec2(-.22,-.30),vec2(-.46,.10+.06*wv*wd+.05*fs),wind),
             s2=s1+mix(vec2(-.08,-.34),vec2(-.56,.02+.20*wx*wd-.07*fs),wind);
        float fl=smin(sdLimb(p.xy,s0,s1,.17,.18),sdLimb(p.xy,s1,s2,.18,.05),.06);
        fl=smin(fl,sdLimb(p.xy,s1,s1+mix(vec2(-.10,-.28),vec2(-.34,-.20+.10*wx*wd),wind),.13,.03),.04); // the torn corner
        float back=sat((s0.x-p.x)*1.4);
        float zz=fs*(.20+.10*back)+.05*sin(p.x*7.+w*2.+fs)*back;
        bAdd(max(fl,abs(p.z-zz)-.028)*.8,q,.05);
    }
    // Rein hand low on the crest, the other as told.
    vec2 rein=bOut(mix(vec2(.36,1.74),vec2(.62,1.72),ga));
    vec3 sh=vec3(chest-d*.05,.23),hr=vec3(rein,.07),el=joint(sh,hr,.31,.29,vec3(-.5,-1.,.6));
    bAdd(sdLimb(p,sh,el,.085,.070),q,.04);bAdd(sdLimb(p,el,hr,.072,.050),q,.03);
    vec3 sf=vec3(sh.xy,-.23),hf=rHand;
    el=joint(sf,hf,.31,.29,carry>BARE?vec3(-.6,-.4,-1.):vec3(-.5,-1.,-.6));
    bAdd(sdLimb(p,sf,el,.085,.070),q,.04);bAdd(sdLimb(p,el,hf,.072,.052),q,.03);
    // Face and bandanna.
    bAdd(sdEll(p-vec3(head,0),vec3(.105,.125,.092)),q,.04);
    bAdd(sdLimb(p,vec3(head+vec2(.05,-.04),0),vec3(head+vec2(.03,-.13),0),.075,.055),q,.03);
    put(bD*.92,RIDER,bQ);
    // Hat, pulled down hard. The brim is wide so that it survives the panel.
    vec3 h=p-vec3(head+vec2(-.01,.085),0);h.xy=rot(-.10-.12*ga)*h.xy;
    vec3 br=h;br.y-=1.5*br.z*br.z-.10*br.x*br.x*sign(br.x);
    float hat=sdEll(br,vec3(.265,.030,.215));
    float cr=sdLimb(h*vec3(1,1,1.1),vec3(-.005,.03,0),vec3(-.01,.15,0),.125,.095);
    cr=smax(cr,-sdLimb(h,vec3(-.14,.275,0),vec3(.14,.255,0),.05,.06),.05);   // the crease
    put(smin(hat,cr,.03)*.9,RIDER,h+vec3(0,9.,0));
    // What he carries.
    if(carry==RIFLE){
        vec2 r=normalize(vec2(.80,.42+.10*sin(w-1.4)));vec3 g=hf;
        put(sdLimb(p,g-vec3(r*.34,.0),g-vec3(r*.04,0),bThick(.055,1.05),bThick(.036,.85)),TACK,p);
        put(sdLimb(p,g-vec3(r*.04,0),g+vec3(r*.80,0),bThick(.030,.85),bThick(.022,.74)),CHAIN,p);
    }
    if(carry==TORCH){
        vec3 g=hf,e=g+vec3(-.10,.40,0);
        put(sdLimb(p,g-vec3(-.05,.18,0),e,.026,.034),TACK,p);
        vec3 f=p-e;f.y-=.05*sin(f.x*9.+T*16.)*sat(-f.x*3.);
        float fr=sdLimb(f,vec3(0,.05,0),mix(vec3(-.04,.36,0),vec3(-.52,.20,0),wind),.115,.02);
        put((fr+.035*sin(f.x*15.+T*21.)*sin(f.y*17.-T*18.))*.7,FLAME,f);
    }
    // Reins.
    if(bsPx<.05)for(int s=-1;s<=1;s+=2){
        vec3 r0=vec3(bBit,.07*float(s)),r1=vec3(rein,.07*float(s));
        put(sdBez(p,r0,mix(r0,r1,.5)-vec3(0,.12-.05*ga,-.06*float(s)),r1,bThick(.014,.5),bThick(.014,.5)),TACK,p);
    }
}

// Rims drawn on shins, reins and chain come out as scribble. This is true for
// the big contours only: back, neck, head, horns, mane, hat and coat.
bool beastRim(){return M>=30&&M<=39&&M!=CHAIN&&!((M==OXHIDE||M==HORSEHIDE)&&Q.x>=30.);}
float paintBeast(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    float k=sat(dot(n,l)),b;
    if(M==OXHIDE||M==HORSEHIDE){
        float coat=floor((Q.z+4.)/8.),z=Q.z-coat*8.,part=floor((Q.x+10.)/20.);
        vec2 s=vec2(Q.x-20.*part,Q.y);
        b=strokes(part==0.?vec2(s.x+.5*s.y,s.y-.35*s.x):s,px,1.4,5.);
        if(part==1.){                                          // nostrils stay black in any light
            vec3 v=M==OXHIDE?vec3(.578,-.036,.058):vec3(.545,-.062,.050),e=M==OXHIDE?vec3(.045,.024,.034):vec3(.034,.022,.024);
            e=max(e,vec3(1.,.55,.75)*px*.75);
            if(length((vec3(s,abs(z))-v)/e)<1.)return 0.;
            vec2 y=rot(M==OXHIDE?.12:-.15)*(s-(M==OXHIDE?vec2(.205,.016):vec2(.185,.008)));       // and so do the lids
            if(abs(z)>.045&&length(y/max(M==OXHIDE?vec2(.066,.043):vec2(.056,.035),vec2(1.2,.85)*px))<1.)return 0.;
        }
        float alb=coat==1.?.84:1.28;
        if(coat==2.&&bsPx<.05){
            if(part==1.)alb=abs(z)<.030+.05*smoothstep(.12,.0,s.x)?1.28:.80;    // blaze down a dark face
            else if(part==0.)alb=noise(s*2.6+vec2(3.1,z>0.?7.:1.7))>.50?1.28:.66;
        }
        return dry(sat(amb+alb*k*sh),b,.5);
    }
    if(M==HORN)return sat(.25+amb+.9*k*sh);
    if(M==BEASTEYE)return step(.86,dot(n,normalize(vec3(0,.55,0)-rd)));   // a wet glint that never dies
    if(M==FLAME)return 1.;
    if(M==MANE)return dry(sat(amb+.88*k*sh),strokes(Q.xy,px,1.4,4.),.6);
    if(M==TACK)return sat(amb+.45*k*sh);
    if(M==RIDER)return sat(amb+(Q.x>10.?.78:1.25)*k*sh);
    return sat(amb+1.25*k*sh);
}
