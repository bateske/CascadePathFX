// WAGON. The prairie schooner, the sixth member of the family. Needs march.glsl.
//
// Faces +x, stands on y=0 at the origin. About 3.9 m of bed, 2.9 m to the dip
// in the canvas, 3.3 m to the peak of the hood. The brake lever, water barrel
// and bucket hang on the -z side, which a camera at -z sees both as it stands
// and mirrored to face left (p.x=-p.x). The tool box rides on
// +z, the bed roll across the tail. There is no lantern model, only its glow.
//
//   void  wagon(vec3 p,float d,float sway,float wind)
//         d metres travelled, turns the wheels. sway radians of body roll over
//         the axles, + leans to +z, .03 is a road, .1 a rut. wind 0 calm,
//         1 a breeze in the cloth, 3 a gale.
//   void  wagonFar(vec3 p,float d,float sway,float wind)
//         The same wagon caricatured for 10 to 24 pixels of width.
//   void  heroWheel(vec3 p,float turn,float crack,float collapse)
//         One wheel, .74 m radius, in the xy plane, standing on y=0. The dished
//         outside face looks along -z. turn radians, + rolls towards -x.
//         crack 0..1 splits the marked spoke, which points along angle `turn`
//         (0 is +x, PI/2 straight up). collapse 0..1 folds the wheel.
//   float paintWagon(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb)
//         Tone for every material in this file. l the key, sh its shadow term,
//         px footprint(t), amb the fill, .02 at night and .08 by day.
//   vec3  wagonAfloat(vec3 p,float t,float draught,float list)
//         Bends space so the wagon floats: wagon(wagonAfloat(p-at,T,.8,.10),..)
//         draught metres of wheel under y=0, list the lean in radians.
//   float wagonSway(float d)
//         Rocking that belongs to the ground covered. Feed it to `sway`.
//
// Knobs. Plain globals, set them in shoot() before march(). wgPx matters most.
float wgPx=.045;            // footprint() at the wagon. Sets spoke count and line weights
float wgGlow=0.;            // lantern inside the canvas, 1 is bright, 1.6 burns out
vec3  wgLamp=vec3(.1,.55,0);// where it hangs. x along, y above the rail, z across
float wgThru=.55;           // light that soaks through cloth from behind. 1.1 against the sun
float wgTorn=0.;            // 0 sound, 1 the roof ripped open and streaming aft
float wgDrop=0.;            // front wheel lost, 0..1. + drops the +z corner, - the -z corner
float wgWet=0.;             // metres of soaked canvas above the rail
float wgInk=1.;             // weight of the folds drawn on the cloth, .4 by moonlight
float wgInside=0.;          // 1 when the camera rides inside, so daylight shows through the lining
float wgOpen=1.;            // rear drawstring, 1 cinched to .7 m tall, 1.5 let out so we see through
float wgGear=1.;            // light on wheels and boards. 1 on dark ground, 0 inks them for white ground
float wgTongue=1.;          // 0 leaves the pole off, for a parked or wrecked wagon
//
// Light that works.
//   Day      key high, ahead and on the camera's side, amb .06, dark ground.
//            On white ground set wgGear=0. so the wheels turn to ink.
//   Sunset   key behind, wgThru=1.15, amb 0, no rim. The cloth glows and the
//            hoops and edges draw themselves in black.
//   Moon     key nearly overhead, (.25,.93,-.04), wgInk=.35, amb 0. RIM=1 on
//            everything but WG_SPOKE, with a second ID for WG_SPOKE and IRON,
//            burns the tyres as two thin arcs.
//   Lantern  wgGlow 1.1 to 1.4 with a slow flicker, wgGear=0, amb 0, and a pool
//            of light on the ground for the wheels to stand against.
//   Inside   wgInside=1., wgThru=.55, amb 0. Camera about (-.3,1.95,-.1) looking
//            at (-1.9,2.1,0), foc .86, key from above. Cargo prints black.
//   Far      wagonFar() with wgPx=footprint(t), RIM=-1. and wgThru=1.3 against a
//            disc, or plain day light on black.
// Knobs keep their value for the whole frame. Reset them if two wagons differ.

const int CANVAS=1,WOOD=2,IRON=3,HOLLOW=4;             // HOLLOW is the inside of the cloth
const int WG_ROLL=5,WG_KEG=6,WG_SPOKE=7,WG_LAMP=8,WG_DARK=9;

float wgBow(){return wgPx>.10?1.07:.64;}                 // metres between bows: six, or four on a sprite

float wgSq(float x){return x*x;}
float wagonSway(float d){return .055*(noise(d*1.15)-.5)+.03*(noise(d*3.1+40.)-.5);}
vec3 wagonAfloat(vec3 p,float t,float draught,float list){
    p.y+=draught-.05*sin(t*1.7);
    vec3 q=p-vec3(0,.9,0);
    q.yz=rot(list+.045*sin(t*1.25+.6))*q.yz;q.xy=rot(.05*sin(t*1.7+1.))*q.xy;
    return q+vec3(0,.9,0);
}

// ---- the cloth ---------------------------------------------------------
float wgEnd(vec3 c){                                   // where the hood and tail reach to
    float y=c.y+.1;
    return c.x>0.?1.60+.60*ease(-.1,1.55,y):1.62+.36*ease(-.1,1.5,y);
}
// Polar place on an end of the canvas: metres out from the drawstring, angle.
vec2 wgMouth(vec3 c){
    vec2 r=c.x>0.?vec2(.52,.62):vec2(.27,.36)*wgOpen,q=vec2(c.z-.02,c.y-(c.x>0.?.78:.74));
    return vec2((length(q/r)-1.)*r.x,atan(q.x,q.y));
}
float wgPleat(float a,float x){return x>0.?cos(11.*a+1.1*sin(2.*a+1.)+.7*sin(3.*a)):cos(9.*a+1.2*sin(2.*a+.4)+.8*sin(3.*a+2.));}
// Distance to the filled loaf of canvas, sagging between bows, drawn in at both ends.
float wgSkin;                                          // the hoops alone, without the ends
float wgCloth(vec3 c,float wind){
    float x=c.x,y=max(c.y,0.);
    float h=1.32+(x>0.?.098:.066)*x*x,w=.68+.020*x*x+.05*sin(PI*sat(y/1.2));
    float t=fract(x/wgBow()+.5),s=4.*t*(1.-t),top=smoothstep(.2,1.3,y);
    float sag=(.020+.034*top)*s;
    // Pulls that run from the ties at the hem up towards the bows.
    float u=t-.5;sag+=.016*sin(u*15.+y*3.5*sign(u))*smoothstep(1.,.1,y);
    sag+=wind*.012*s*sin(x*2.3+T*6.+y*2.1)+wind*.007*sin(x*5.+T*9.+c.z*3.);
    vec2 a=vec2(abs(c.z)/w,y/h);
    float skin=(pow(pow(a.x,2.7)+pow(a.y,2.35),.4)-1.)*.66+sag;
    wgSkin=skin;
    vec2 m=wgMouth(c);float in_=max(m.x,0.);
    float end=(abs(x)-wgEnd(c)-wind*.018*sin(T*7.+y*4.+c.z*3.))*.9
             +(x>0.?.05:.13)*exp(-in_*7.)+(x>0.?.010:.022)*wgPleat(m.y,x)*exp(-in_*4.);
    return smax(skin,end,x>0.?.14:.30);
}
// A rag still nailed at its forward edge.
float wgRag(vec3 q,float len,float wide,float ph){
    float u=sat(-q.x/len),w=T*13.+ph;
    q.y-=u*(.26*len+.20*sin(5.*u-w));
    q.z-=u*.16*sin(4.*u-w*.7+1.);
    q.yz=rot(1.15+.55*sin(3.5*u-w*.6))*q.yz;              // it twists, so we see its face
    float torn=wide*(1.-.45*u)*(.78+.30*sin(u*9.+ph*3.)*u);
    return sdBox(q+vec3(len*.5,0,0),vec3(len*.5,.010+.25*wgPx,torn))*.5;
}

// ---- wheels ------------------------------------------------------------
// In the xy plane about its hub, +z outside, turned by a. Weights and spoke
// count follow wgPx so that spokes stay separate on the panel.
void wgWheel(vec3 q,float r,float a){
    float rr=length(q.xy),bd=max(rr-r,abs(q.z)-.24);
    if(bd>.3){put(bd,WG_SPOKE,q);return;}
    float w=max(.027,wgPx*.40),n=wgPx>.10?(r>.65?6.:4.):clamp(floor(r*3.3/(wgPx*4.6)),r>.65?8.:7.,r>.65?14.:12.);
    float z=q.z-.10*rr/r+.05;                            // the dish
    vec2 e=rot(a)*q.xy;
    vec3 o=vec3(e,z);
    float f=max(.040,wgPx*.40);
    put(length(max(abs(vec2(rr-r+f+.01,z))-vec2(f,.038)+.012,0.))-.012,WG_SPOKE,o);
    put(length(max(abs(vec2(rr-r+.004,z))-vec2(.010,.044),0.))-.006,IRON,o);
    float k=TAU/n,i=floor(atan(e.y,e.x)/k),b=(fract(atan(e.y,e.x)/k)-.5)*k;
    vec2 s=rr*vec2(cos(b),sin(b));
    float th=w*mix(1.25,.85,sat(rr/r));
    put(length(vec2(max(abs(s.x-r*.5)-r*.45,0.),length(vec2(s.y,z))))-th,WG_SPOKE,vec3(s.x,s.y+i*3.7,z));
    float hub=max(.095,wgPx*1.05);
    put(max(rr-hub+.22*max(abs(q.z)-.03,0.),abs(q.z)-.18)*.9,WG_SPOKE,o);
    put(max(rr-hub*.62,abs(q.z)-.20),IRON,o);
}

// The wheel that carries two scenes. Twelve carved spokes, each its own piece
// of ash, six felloes, a tyre with a thousand miles on it.
void heroWheel(vec3 p,float turn,float crack,float collapse){
    const float R=.74;const int N=12;
    float bd=sdBox(p-vec3(0,.70,0),vec3(1.15,.85,.75));
    if(bd>.35){put(bd,WG_SPOKE,p);return;}
    float k=collapse,k2=k*k,cy=mix(R,.36,k);
    p.z=-p.z;                                            // work with the outside at +z
    // Folding: the hub drops to the dirt, what is left of the ring leans out over it.
    vec2 ax=vec2(1.+.07*k,1.-.05*k)*R;
    vec3 q=p-vec3(-.05*k,cy,0);
    q.yz=rot(.42*k2)*q.yz;
    float ang=atan(q.y,q.x),seg=TAU/6.,fel=(ang-turn)/seg;
    float fi=floor(fel),fu=abs(fract(fel)-.5)*seg*R;      // distance from the middle of a felloe
    float part=k*.10*(hash(mod(fi,6.)+3.)-.35);           // felloes work loose
    float rr=(length(q.xy/ax)-1.)*ax.y-part;
    float z=q.z-.06-k*.14*(hash(mod(fi,6.)+11.)-.5);
    float gone=k>.3?max(.03-p.y,-.2):-1.;                 // nothing stands below the ground
    float joint=smoothstep(.014+.035*k,.0,seg*.5*R-fu);
    float ring=length(max(abs(vec2(rr+.066,z))-vec2(.064,.042)+.016,0.))-.016+.035*joint;
    ring+=.020*smoothstep(.20,.04,abs(fract(fel*2.)-.5))*smoothstep(-.07,-.12,rr);  // chamfer dies at each spoke
    vec3 o=vec3(rot(turn)*q.xy,z);
    put(max(ring,gone)*.8,WG_SPOKE,o);
    float worn=.010*step(.72,noise(vec2((ang-turn)*7.,3.)));
    float tyre=length(max(abs(vec2(rr-.004,z))-vec2(.014,.052),0.))-.008+worn;
    if(k>.02)tyre=max(tyre,.05*k-abs(mod(ang+2.3+PI,TAU)-PI)*R);   // the iron springs open
    put(max(tyre,gone)*.8,IRON,o);
    vec2 bolt=vec2(seg*.5*R-fu-.062,rr+.066);             // a bolt each side of every joint
    put(max(length(vec3(bolt,z-.046))-.017,gone),WG_DARK,o);
    // Two felloes thrown clear, lying where they landed.
    if(k>.25)for(int s=-1;s<=1;s+=2){
        float f=float(s),far=smoothstep(.25,1.,k);
        vec3 g=p-vec3(f*(.52+.22*far),.05+.25*far*(1.-far),.28+.30*far);
        g.xz=rot(f*.7+far*1.5*f)*g.xz;g.yz=rot(.16*f)*g.yz;g.z+=R;
        float ga=atan(g.x,g.z),gr=length(g.xz)-R;
        put(max(length(max(abs(vec2(gr,g.y))-vec2(.052,.040)+.014,0.))-.014,abs(ga+.05*sin(gr*60.))*R-.34)*.8,WG_SPOKE,g);
        put(sdLimb(g,vec3(.1*f,0,R-.05),vec3(.14*f,.05,R-.40),.030,.006),WG_SPOKE,g);
    }
    // Hub.
    vec3 h=p-vec3(-.05*k,mix(R,.17,k),-.02*k);h.yz=rot(.42*k2)*h.yz;
    float hr=length(h.xy);
    vec3 ho=vec3(rot(turn)*h.xy,h.z);
    float turned=.125-.9*wgSq(h.z)-.014*smoothstep(.016,.0,abs(abs(h.z-.02)-.075))+.010*smoothstep(.05,.02,abs(h.z-.02));
    put(max(hr-turned,abs(h.z)-.19)*.85,WG_SPOKE,ho);
    put(max(hr-.100,abs(h.z-.150)-.050),IRON,ho);         // the axle box, a bright disc end on
    put(max(max(hr-.058,.030-hr),abs(h.z-.06)-.146),WG_DARK,ho);   // grease
    vec2 nut=abs(ho.xy);put(max(max(nut.x*.866+nut.y*.5,nut.y)-.036,abs(h.z-.06)-.175),IRON,ho);
    for(int i=0;i<N;i++){
        float f=float(i),a=turn+f*TAU/float(N),r1=hash(f+2.),r2=hash(f+7.7);
        vec2 u=vec2(cos(a),sin(a));
        vec3 A=vec3(-.05*k+u.x*.08,mix(R,.17,k)+u.y*.08,-.01);
        vec3 tip=vec3(u*ax*.90,.06);tip.yz=transpose(rot(.42*k2))*tip.yz;
        vec3 B=vec3(tip.x-.05*k,tip.y+cy,tip.z);
        float snap=smoothstep(.02+.3*r2,.25+.5*r2,k);     // sound ones hold a moment longer
        if(i==0)snap=smoothstep(.0,.10,k);
        vec3 dir=B-A;float L=length(dir);dir/=L;
        vec3 side=normalize(cross(vec3(0,0,1),dir));
        if(snap<=0.){
            vec3 g=p-A;float t=dot(g,dir),v=dot(g,side),w=dot(g,cross(dir,side)),s=sat(t/L);
            float th=.037-.010*smoothstep(.05,.45,s)+.005*smoothstep(.7,1.,s);  // swells at the hub
            bool split=i==0&&crack>0.;
            float jag=0.,gape=0.;
            if(split){
                // The split runs with the grain. The two halves bow apart around it.
                float run=smoothstep(.62*crack+.02,.62*crack-.10,abs(s-.5));
                jag=.030*(abs(fract(t*4.3)-.5)-.25)+.022*(abs(fract(t*9.7+.3)-.5)-.25)+.030*(s-.5);
                gape=crack*(.008+.026*crack)*run;th+=gape*.8;
            }
            float d=max(abs(t-L*.5)-L*.5,length(max(abs(vec2(v,w))-th+.014,0.))-.014);  // carved, not turned
            int m=WG_SPOKE;
            if(split){
                float cut=(abs(v-jag)-gape)*.8;
                if(-cut>d){d=-cut;m=WG_DARK;}
                put(sdLimb(p,A+dir*L*.40+side*th*.8,A+dir*L*.66+side*(th+.02+.09*crack),.013,.003),WG_SPOKE,vec3(t,v,w));
            }
            put(d*.85,m,vec3(t+f*7.3,v,w));
        }else{
            // Broken: a stub in the hub, a stub in the rim, both torn to a point.
            float at=.28+.30*r2,lean=(r1-.5)*1.1*snap;
            vec3 d1=normalize(dir+side*lean+vec3(0,0,.7*snap*(r2-.3))),d2=normalize(-dir+side*(.5-r2)*1.1*snap+vec3(0,0,.4*snap*(r1-.2)));
            vec3 e1=A+d1*L*at,e2=B+d2*L*(.80-at);
            float a1=sdLimb(p,A,e1,.038,.028),a2=sdLimb(p,B,e2,.032,.026);
            a1=min(a1,sdLimb(p,e1-side*.012,e1+d1*.15-side*.02,.027,.004));
            a2=min(a2,sdLimb(p,e2+side*.008,e2+d2*.13-side*.01,.025,.004));
            put(max(a1,gone)*.9,WG_SPOKE,vec3(dot(p-A,d1)+f*7.3,dot(p-A,side),p.z));
            put(max(a2,gone)*.9,WG_SPOKE,vec3(dot(p-B,d2)+f*7.3+3.,dot(p-B,side),p.z));
        }
    }
}

// ---- the wagon ---------------------------------------------------------
float wgStave(vec3 q,float r,float h,float belly){       // a barrel, y up
    float b=r+belly*(1.-wgSq(q.y/h));
    return max(length(q.xz)-b,abs(q.y)-h)*.9;
}
void wagon(vec3 p,float d,float sway,float wind){
    float bound=sdBox(p-vec3(.05,1.62,0),vec3(2.55+.75*wgTorn,1.80+.4*wgTorn,1.15+.35*abs(wgDrop)));
    if(wgTongue>0.)bound=min(bound,sdBox(p-vec3(2.9,.5,0),vec3(1.75,.25,.6)));
    if(bound>.7){put(bound,WOOD,p);return;}
    float drop=abs(wgDrop),side=wgDrop<0.?-1.:1.,w=wgPx;

    // Running gear. The rear axle stays put, the front one can lose a corner.
    for(int s=-1;s<=1;s+=2){
        vec3 q=p-vec3(-1.22,.74,.80*float(s));q.z*=float(s);
        wgWheel(q,.74,-d/.74+(w>.10?0.:.2*float(s)));
    }
    float bar=max(.05,w*.42);
    put(sdBox(p-vec3(-1.22,.74,0),vec3(.06,.07,.72))-.01,WOOD,p);
    vec3 f=p-vec3(0,0,-side*.78);f.yz=rot(side*.27*drop)*f.yz;f.z-=side*.78;
    put(sdBox(f-vec3(1.28,.56,0),vec3(.06,.07,.72))-.01,WOOD,f);
    for(int s=-1;s<=1;s+=2){
        if(drop>0.&&float(s)==side)continue;
        vec3 q=f-vec3(1.28,.56,.78*float(s));q.z*=float(s);
        wgWheel(q,.56,-d/.56+(w>.10?.4:.7*float(s)));
    }
    if(drop>0.){
        // It lets go of the axle and falls back against the box.
        vec3 q=p-vec3(1.28+.62*drop,.0,side*(.78+.52*drop));
        q.y-=mix(.56,.43,drop);
        q.yz=rot(-side*.72*drop)*q.yz;q.xz=rot(side*.25*drop)*q.xz;q.z*=side;
        float rr=length(q.xy)-.56-.04*sin(atan(q.y,q.x)*2.+1.)*drop,k=TAU/9.;
        vec2 e=rot(-d/.56+.7)*q.xy;float id=floor(atan(e.y,e.x)/k),b=(fract(atan(e.y,e.x)/k)-.5)*k;
        vec2 s=length(e)*vec2(cos(b),sin(b));
        float far=mix(.45,.12+.14*hash(id+5.),step(.35,hash(id+1.))*sat(drop*3.));
        put(length(max(abs(vec2(rr+.045,q.z))-vec2(max(.03,w*.4),.03),0.))-.014,WG_SPOKE,vec3(e,q.z));
        put(length(vec2(max(abs(s.x-far*.5-.03)-far*.5,0.),length(vec2(s.y,q.z))))-max(.026,w*.4),WG_SPOKE,vec3(e,q.z));
        put(max(length(q.xy)-.11,abs(q.z)-.16),WG_SPOKE,q);
    }
    if(w<.10)put(sdCap(p,vec3(-1.3,.70,0),vec3(1.25,.60-.2*drop,0),bar),WOOD,p);        // the reach
    if(wgTongue>0.){
        put(sdLimb(f,vec3(1.2,.55,0),vec3(4.45,.56,0),bar,bar*.8),WOOD,f);     // the tongue
        put(sdCap(f,vec3(2.15,.60,-.46),vec3(2.15,.60,.46),max(.035,w*.4)),WOOD,f);
    }

    // Everything above the axles rocks together.
    vec3 b=p-vec3(-1.22,.80,0);
    b.xy=rot(-.125*drop)*b.xy;b.x-=1.22;b.yz=rot(sway+side*.24*drop)*b.yz;b.xy=rot(sway*.3)*b.xy;
    b.y-=.10;
    vec3 q=b;q.y-=.034*b.x*b.x;                          // the bed bows up at both ends
    float bed=sdBox(q-vec3(-.12,.30,-.03),vec3(2.35,.95,.95));
    if(bed>.22)put(bed,WOOD,q);
    else{
        float out_=.53+.07*sat(q.y/.58);                  // the boards flare
        float walls=max(abs(q.z)-out_,sdBox(q.xy-vec2(0,.27),vec2(1.72,.30)));
        walls+=.010*smoothstep(.030,.0,abs(fract(q.y*5.1)-.5)*.196);
        walls=max(walls,-sdBox(q-vec3(0,.52,0),vec3(1.66,.42,out_-.06)));
        put(walls*.95,WOOD,q);
        vec2 rail=abs(vec2(abs(q.z)-.60,q.y-.57));        // rail, heavy enough to hold a line of light
        put(max(length(max(rail-vec2(.022,max(.030,w*.30)),0.))-.012,abs(q.x)-1.76),WOOD,q);
        vec2 sill=abs(vec2(abs(q.z)-.58,q.y+.02));
        put(max(length(max(sill-vec2(.04,w<.10?.035:w*.45),0.))-.01,w<.10?abs(q.x)-1.72:abs(q.x-.12)-.62),w<.10?WOOD:WG_SPOKE,q);
        float sx=clamp(floor((q.x+1.6)/.8+.5),0.,4.),px_=-1.6+.8*sx+.05*sin(sx*2.9);
        put(sdBox(vec3(q.x-px_-.04*(q.y-.3)*sin(sx*5.),q.y-.27,abs(q.z)-out_-.03),vec3(.036,.31,.03)),WOOD,q);
        // Tail: gate, feed trough, two chains, a roll of bedding on top.
        vec3 g=q-vec3(-1.79,.28,0);g.xy=rot(-.10)*g.xy;
        put(sdBox(g,vec3(.03,.33,.53)),WOOD,q);
        vec3 tr=q-vec3(-1.99,.08,0);
        if(w<.10)put(max(sdBox(tr,vec3(.17+.05*tr.y,.13,.46))-.01,-sdBox(tr-vec3(0,.08,0),vec3(.12,.14,.41))),WOOD,q);
        float ch=abs(q.z)-.40;if(w<.10)put(sdSeg(vec3(q.xy,ch),vec3(-1.80,.55,0),vec3(-2.13,.20,0))-max(.012,w*.25),IRON,q);
        vec3 r=q-vec3(-1.98,.40,.02);r.y+=.05*r.z*r.z*3.;
        float lash=.022*(smoothstep(.05,.0,abs(abs(r.z)-.25)));
        put((length(max(vec2(length(r.xy)-.115+lash+.012*sin(atan(r.y,r.x)*3.+r.z*5.),abs(r.z)-.40),0.))-.03)*.85,WG_ROLL,r);
        // Water barrel on its shelf, -z side, between the wheels.
        vec3 k=q-vec3(.10,.17,-.80);
        if(w<.10)put(wgStave(k,.165,.29,.035),WG_KEG,k);
        if(w<.10)put(sdBox(q-vec3(.10,-.15,-.78),vec3(.24,.025,.22)),WOOD,q);
        // Tool box, +z side, with a proud lid.
        put(sdBox(q-vec3(.12,.16,.76),vec3(.36,.17,.14))-.01,WOOD,q);
        put(sdBox(q-vec3(.12,.35,.77),vec3(.40,.025,.17))-.01,WOOD,q);
        if(w<.10){
        // Brake: a long lever at the driver's left hand, a beam and shoes.
        put(sdLimb(q,vec3(-.36,-.12,-.70),vec3(-.60,1.02,-.80),max(.030,w*.36),max(.022,w*.30)),WOOD,q);
        put(sdBox(q-vec3(-.40,-.12,0),vec3(.05,.05,.80)),WOOD,q);
        // Jockey box and footboard.
        put(sdBox(q-vec3(1.93,.20,0),vec3(.17,.17,.44))-.01,WOOD,q);
        put(sdBox(q-vec3(1.66,.66,0),vec3(.17,.03,.56))-.01,WOOD,q);
        // The bucket hangs from the tail and swings a beat behind the wagon.
        vec3 u=b-vec3(-1.86,.0,-.38);float sw=.28*sin(d*2.1+.8)*sat(abs(d))+sway*2.;
        u.xy=rot(sw)*u.xy;
        put(sdCap(u,vec3(0),vec3(0,-.16,0),max(.010,w*.2)),IRON,u);
        vec3 bu=u-vec3(0,-.33,0);
        put(max(max(length(bu.xz)-.125-.12*bu.y,abs(bu.y)-.13),-max(length(bu.xz)-.10-.12*bu.y,-bu.y-.10))*.9,WG_KEG,bu);
        }
        // The load.
        put(sdEll(q-vec3(-.95,.56,.12),vec3(.42,.30,.34)),WG_ROLL,q);
        put(sdBox(q-vec3(.25,.45,-.1),vec3(.45,.34,.30))-.02,WOOD,q);
        put(sdEll(q-vec3(1.05,.50,.16),vec3(.33,.24,.30)),WG_ROLL,q);
    }

    // The bonnet.
    vec3 c=b-vec3(0,.52,0);
    float bb=sdBox(c-vec3(.08,.78,0),vec3(2.32,1.10,.92));
    if(wgTorn>0.){
        vec3 r=c-vec3(-.02,1.33,0);
        put(wgRag(r-vec3(.0,-.08,-.42),1.35*wgTorn,.26,0.),CANVAS,vec3(0,.9,0));
        put(wgRag(r-vec3(.02,.03,.05),2.20*wgTorn,.42,2.1),CANVAS,vec3(0,.9,0));
    }
    if(bb>.2){put(bb,CANVAS,c);return;}
    float solid=wgCloth(c,wind),hoop=wgSkin,thick=max(.016,w*.22);
    vec2 m=wgMouth(c);
    float t=fract(c.x/wgBow()+.5),db=min(t,1.-t)*wgBow();
    float shell=abs(solid+thick)-thick;
    float hem=-.13+.085*(1.-pow(abs(2.*t-1.),2.))+.034*c.x*c.x;   // tied at the bows, lifting between
    shell=max(shell,hem-c.y);
    float hole=max(m.x+(wgInside>0.?.024:.012)*wgPleat(m.y,c.x),1.25-abs(c.x));
    shell=max(shell,-hole);
    if(wgTorn>0.){
        float rip=max(abs(c.x+.62)-.60*wgTorn-.10*(noise(c.yz*6.)-.5),1.40-.85*wgTorn+.22*noise(c.x*5.+3.)-c.y);
        shell=max(shell,-rip);
    }
    put(shell*.78,solid<-thick?HOLLOW:CANVAS,c);
    // Rolled hem round each mouth, and the bows inside.
    if(abs(c.x)>1.25)put((length(vec2(m.x-.01,solid+thick))-(wgInside>0.?.015:max(.026,w*.30)))*.7,CANVAS,c);
    put(max((length(vec2(hoop+.055+thick,db))-max(.022,w*(wgTorn>0.?.42:.25)))*.78,max(abs(c.x)-1.5,-.05-c.y)),WG_SPOKE,c.zyx);
}

// Ten to twenty-four pixels wide. Bigger wheels, a deeper swayback, daylight
// under the bed, and nothing on it that a pixel cannot hold.
void wagonFar(vec3 p,float d,float sway,float wind){
    float bound=sdBox(p-vec3(.1,1.8,0),vec3(2.6,2.0,1.0));
    if(bound>1.){put(bound,WOOD,p);return;}
    float w=max(wgPx,.12),deep=w>.18?.58:.05;             // very small: one deep wheel, so near and far never tangle
    for(int s=-1;s<=1;s+=2)for(int i=0;i<2;i++){
        if(w>.18&&s>0)break;
        float r=i==0?.92:.76;
        vec3 q=p-vec3(i==0?-1.25:1.32,r,w>.18?0.:.60*float(s));
        float rr=length(q.xy);
        vec2 e=rot(-d/r)*q.xy;
        put(length(max(vec2(abs(rr-r+w*.42)-w*.42,abs(q.z)-deep),0.))-.02,WG_SPOKE,vec3(e,q.z));
        e=abs(e);
        if(w<.24)put(max(min(e.x,e.y)-w*.36,max(rr-r,abs(q.z)-deep)),WG_SPOKE,vec3(e,q.z));
    }
    vec3 b=p-vec3(0,1.20,0);b.yz=rot(sway)*b.yz;b.xy=rot(sway*.5)*b.xy;
    vec3 q=b;q.y-=.045*b.x*b.x;
    put(sdBox(q-vec3(0,.24,0),vec3(1.80,max(.14,w*.50),.55))-.03,WOOD,vec3(q.xy,.6));
    vec3 c=b-vec3(0,.42,0);
    float x=c.x,y=max(c.y,0.),h=1.56+(x>0.?.105:.035)*x*x;
    vec2 a=vec2(abs(c.z)/.78,y/h);
    float skin=(pow(pow(a.x,2.6)+pow(a.y,2.4),.41)-1.)*.7+wind*.02*sin(x*2.+T*6.);
    float end=(abs(x)-(x>0.?1.50+.72*ease(-.1,1.7,y):1.62+.22*ease(-.1,1.2,y)))*.85;
    put(max(smax(skin,end,x>0.?.14:.55),-c.y-.05)*.75,CANVAS,c);
}

// ---- paint -------------------------------------------------------------
// Turns light into ink. Q still knows which way the cloth, grain and hoops run.
float paintWagon(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    float k=dot(n,l),b,face=sat(-dot(n,rd));
    if(M==WG_DARK)return .5*pow(sat(dot(reflect(rd,n),l)),12.)*sh;        // grease catches one glint
    if(M==WG_LAMP)return 1.2;
    if(M==CANVAS||M==HOLLOW){
        float t=fract(Q.x/wgBow()+.5),u=(t-.5)*wgBow(),db=min(t,1.-t)*wgBow();
        float i=floor(Q.x/wgBow()+.5),low=smoothstep(.75,.0,Q.y);
        vec2 m=wgMouth(Q);
        float lamp=length((Q-wgLamp)*vec3(.54,.76,.7));
        float glow=wgGlow*1.25*exp(-lamp*lamp*1.15);
        float load=smoothstep(.16,.34,Q.y+.16*sin(Q.x*2.6+1.)+.05*sin(Q.x*7.));  // cargo blocks the light
        float bow=max(step(.16,px),smoothstep(max(.022,px*.35),max(.045,px*1.0),db));
        // A lantern shows the bows from outside; from inside they are wood already.
        glow*=load*mix(.25,1.,bow)*mix(.55,1.,smoothstep(.10,.55,face));
        if(M==HOLLOW){
            float thru;
            // Daylight soaks through between the bows in long arches that thin
            // out as the cloth turns from the sun.
            float sun=sat(dot(-n,l)),taper=smoothstep(.15,.75,sun);
            float bay=step(.32-.26*taper+.05*(noise(vec2(Q.y*3.,i*7.))-.5),db);
            thru=wgInside*wgThru*1.7*step(.18,sun)*bay;
            // Folds cinched by the drawstring: a few tapered strokes, long overhead, lost below.
            float up=.5+.5*cos(m.y-.55),cn=14.,ga=(m.y+PI)/TAU*cn+m.x*1.8*sin(m.y+2.),gi=floor(ga),gr=hash(mod(gi,cn)+4.);
            float across=abs(ga-gi-.5-.5*(gr-.5))/cn*TAU*(m.x+.30),reach=.05+(.10+.30*gr*gr)*up,run=sat((m.x-.03)/reach);
            float ray_=step(across,max(.020,px*.95)*sqrt(run)*(1.-run)*2.4*step(.12,up))*wgInside*step(.1,wgThru);
            float face_=smoothstep(-.34,-.24,abs(Q.x)-wgEnd(Q));
            return sat(amb*.3+mix(thru,ray_,face_)+glow*1.6);
        }
        // Light and dark sides are decided; brushwork lives only where they meet.
        float lit=smoothstep(-.06,.52,k)*sh;
        float thru=wgThru*smoothstep(.05,.75,-k)*smoothstep(.12,.62,face)*mix(.35,1.,bow)*mix(1.,.55,1.-load)
            *smoothstep(.985-px*.4,.955-px*1.2,Q.y/((1.32+(Q.x>0.?.098:.066)*Q.x*Q.x)*(1.-.15*t*(1.-t))))*smoothstep(-.03,-.04-px*1.4,abs(Q.x)-wgEnd(Q));
        b=strokes(vec2(Q.y+abs(Q.z)*.8,Q.x),px,1.5,6.);
        float tone=amb+1.02*lit+max(thru,glow);
        // Ink that follows the hoops. Heavy where the cloth turns away over the
        // top and where it is tied at the hem, lost in the light between.
        float wx=clamp(length(vec2(dFdx(Q.x),dFdy(Q.x)))*RES.x/128.,px,px*2.6);  // hoops seen end on stay bold
        float away=l.x>0.?-1.:1.;                         // the shaded flank of each bow
        float swell=.25+.75*noise(vec2(Q.y*2.3,i*3.1+7.));
        swell*=mix(.45,1.15,max(smoothstep(.55,1.25,Q.y),low));
        float wide=max(.020,wx*(.55+1.5*swell))*wgInk;
        float at=(db*sign(t<.5?1.:-1.))-away*wide*.6;
        float ink=smoothstep(wide*.75,wide*.35,abs(at))*smoothstep(.18,.45,swell)*step(px,.16);
        // Short pulls fanning from every tie.
        float fan=abs(u)-.05-.30*sat(Q.y/.65);
        ink=max(ink,smoothstep(px*.9,px*.3,abs(fan))*smoothstep(.55,.18,Q.y+.25*hash(i+sign(u)*.37))*step(px,.09));
        // Gathers radiate from the drawstring.
        if(abs(Q.x)>1.3){
            float edge=smoothstep(-.32,-.16,abs(Q.x)-wgEnd(Q));      // on the drawn-in face, not the hoops
            float cn=11.,ga=(m.y+PI)/TAU*cn,gi=floor(ga),gr=hash(gi+3.);
            float across=abs(ga-gi-.5-.4*(gr-.5))/cn*TAU*(m.x+.31);
            float reach=.14+.34*gr*gr;
            float g=step(across,max(.014,px*.62)*(1.05-m.x/reach))*edge*step(Q.x,px<.02?9.:0.);
            ink=max(ink*(1.-edge),g);
        }
        // A patch, sewn on by lantern light, when we are close enough to see it.
        vec2 pq=rot(.14)*(vec2(Q.x+.02,Q.y-.66));float patch_=sdBox(pq,vec2(.17,.14)+.012*sin(pq.yx*31.));
        float sew=step(abs(patch_),max(.008,px*.72))*step(.13,fract((pq.x-pq.y)*3.1+.2));
        ink=max(ink,sew*step(px,.042));
        tone*=1.-.88*ink;
        tone*=1.-.55*smoothstep(.10,-.12,Q.y-.10*noise(Q.x*3.))*(1.-.5*wgGlow);  // trail dust
        tone*=1.-.7*smoothstep(.05,-.05,Q.y-wgWet-.08*noise(Q.x*4.));
        return dry(sat(tone),b,.45);
    }
    if(wgInside>0.)return 0.;                            // from inside, everything but cloth is silhouette
    float shine=pow(sat(dot(reflect(rd,n),l)),6.);
    if(M==IRON)return sat(amb*.4+.95*shine*sh+.70*smoothstep(-.05,.8,k)*sh)*wgGear;
    // Thin round things keep a lit side as wide as the panel can hold.
    if(M==WG_SPOKE){
        b=strokes(Q.xy*vec2(1.,1.3),px,1.3,7.);
        return sat(amb*.5+1.05*smoothstep(-.25,.45,k)*sh)*wgGear;
    }
    if(M==WG_KEG){
        b=strokes(vec2(Q.y,atan(Q.x,Q.z)*.2),px,1.2,7.);
        float hoop=min(abs(Q.y-.17),abs(Q.y+.15));
        return sat(amb+1.05*smoothstep(.0,.6,k)*sh+.2*(b-.5))*(1.-.9*smoothstep(max(.03,px*.65),max(.012,px*.3),hoop));
    }
    if(M==WG_ROLL){
        b=strokes(Q.zy,px,1.3,4.);
        float lash=smoothstep(px*.8,px*.3,abs(abs(Q.z)-.25));
        return dry(sat(amb+.95*smoothstep(-.05,.55,k)*sh)*(1.-.8*lash),b,.5);
    }
    // Boards: dark weathered wood with a bright worn rail.
    b=strokes(Q.xy,px,1.3,7.);
    float rail=smoothstep(max(.05,px*.8),.0,abs(Q.y-.58));
    float seam=smoothstep(px*.7,px*.2,abs(fract(Q.y*5.1)-.5)*.196)*step(px,.05);
    float lit=smoothstep(-.05,.60,k)*sh;
    rail=max(rail,step(Q.x,-1.75)*smoothstep(max(.06,px*1.1),max(.03,px*.7),abs(Q.y-.19)));  // lip of the trough
    rail=max(rail,step(1.74,Q.x)*step(Q.y,.55)*smoothstep(max(.06,px*1.1),max(.03,px*.7),abs(Q.y-.37)));   // lid of the jockey box
    float flank=step(Q.x,-1.75)*step(-.1,Q.y)+step(1.74,Q.x)*step(-.1,Q.y)*step(Q.y,.55)+step(.50,abs(Q.z))*step(abs(Q.z),.68)*step(.03,Q.y)*step(abs(Q.x),1.75);  // side boards stay ink
    return dry(sat(amb*.5+mix(.95,.34,flank*(1.-rail))*lit*(1.-.7*seam)),b,.5)*wgGear;
}
