// FIRE, smoke, light and weather. Needs march.glsl (the hearth, the lantern and
// the cloth strip are solids). Everything else is drawn in the picture plane or
// on a card standing in the set, so it costs next to nothing.
//
// HOW TO USE IT
// Most effects take p, a point measured from the effect's own root with y up,
// and px, the size of one OLED pixel in the same units. Two ways to get them:
//   on screen:   p=uv-at, px=PIX. Sizes are then in uv (the frame is 2 by 1).
//   in the set:  float z,px; vec2 p=fxCard(c,worldPoint,uv,z,px); sizes in metres.
// To put a screen effect at another scale divide both: f(q/.16, PIX/.16, ...).
//
// They return one of two things.
//   vec2 (tone, cover)  a solid thing. Lay it over with fxOver(e, z).
//   float light         something bright. fxLight(v, z) for shapes, fxSpeck(v, z)
//                       for sparks, drops, flakes and stars (it sets SPECK).
// z is the distance from fxCard(), or 0. to put it in front of everything. Both
// respect DEPTH, so draw the set first, then the effects from far to near.
// Rain goes on last with fxScratch(), white on black and black on white.
//
// l is a light direction, x right, y up, z towards us: vec3(-.7,.6,.3) models a
// form from the upper left, z below 0 leaves only a burning edge. lo and hi are
// the tones of the dark and the lit side, 0. and 1. unless you want one flat.
// t is time in seconds, normally T. seed is any number, a new one is a new take.
// FXKEY=1.2 before a call puts a black keyline round flames and cloth where they
// cross something white. Set it back to 0. afterwards.
// FXLOOP=SEC (7.68 for the title) makes everything repeat exactly in that many
// seconds, except thunderhead, motes and caustics.
//
// WHAT THERE IS
// signals   flicker(seed)  flicker(t,seed)       about .65 to 1.05, multiply any firelight by it
//           fxFireSway(t,seed)                   -1..1 wander of the flame, moves the shadows
//           flash(t,t0)                          lightning at t0: three strokes in .8 s
//           fxSwing(t,amp,seed)                  angle of something hanging
// fire      fxFlame  fxBlaze  fxHearthFire       8 pixels tall to filling the frame
//           fxHearth(p,s,seed)                   SOLID. logs, embers, ring of stones
//           fxFirelight  fxLamp  fxGlow  fxGlare
//           fxSparks  fxEmberStars
//           fxLantern(p,swing)                   SOLID. hangs from its ring at the origin
// smoke     fxPlume  fxWisp  fxPuff  fxBreath  fxDust  fxMuzzle
// weather   fxRain  fxScratch  fxRainHits  fxDrips  fxSnow  fxSpindrift
//           fxBolt  fxThunderhead  fxTornado
// water     fxSplash  fxSpray  fxPour  fxRings   in metres, they fall at 9.8
// light     fxThrough  fxBeam  fxGodRays  fxDeepLight  fxCaustics  fxMotes
// lab       fxIris  fxInkFade  fxFlashFrame  fxNegative
// cloth     fxRag  fxTatters  fxStrip (SOLID)
//
// Paint for the solids is paintFire(n,rd,l,sh,px,amb). l is the direction to the
// flame from the point being painted, normalize(at-p). RIM=0 suits all of them,
// they carry their own light. See tests/fire*.glsl for every one in use.
const int FX_LOG=60,FX_STONE=61,FX_COALS=62,FX_TIN=63,FX_GLASS=64,FX_RAG=66;
float FXLOOP=0.;       // seconds in the loop, 0 runs for ever
float FXKEY=0.;        // black keyline in OLED pixels

float fxRate(float r){return FXLOOP>0.?max(1.,round(r*FXLOOP))/FXLOOP:r;}
// Value noise climbing at v cells a second. Every living edge below rides on it.
float fxRise(vec2 p,float v,float t,float seed){
    float per=FXLOOP>0.?max(2.,round(abs(v)*FXLOOP)):4096.;
    if(FXLOOP>0.)v=sign(v)*per/FXLOOP;
    p.y-=v*t;p.x+=floor(seed*57.3);
    vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
    float a=mod(i.y,per),b=mod(i.y+1.,per);
    return mix(mix(hash(vec2(i.x,a)),hash(vec2(i.x+1.,a)),f.x),mix(hash(vec2(i.x,b)),hash(vec2(i.x+1.,b)),f.x),f.y);
}
float fxRise3(vec2 p,float v,float t,float seed){
    return .56*fxRise(p,v,t,seed)+.29*fxRise(p*2.,v*2.,t,seed+3.)+.15*fxRise(p*4.,v*4.,t,seed+7.);
}
// A smooth -1..1 wander, `rate` changes of mind a second.
float fxWander(float t,float rate,float seed){return fxRise(vec2(.5,.0),-rate,t,seed)*2.-1.;}
// Inside of a distance.
float fxIn(float d,float px){return sat(.5-d/(px*.3));}

// ---- compositing -------------------------------------------------------
// Metres from the world point `at` on a card that faces the lens. t is its
// distance along this ray, ready to compare with march(). px as footprint().
vec2 fxCard(Cam c,vec3 at,vec2 uv,out float t,out float px){
    vec3 s=toScreen(c,at);px=max(s.z,1e-3)*PIX/c.foc;
    if(s.z<.05){t=1e5;return vec2(1e5);}
    t=s.z*length(vec3(uv,c.foc))/c.foc;return (uv-s.xy)*s.z/c.foc;
}
void fxOver(vec2 e,float t){if(t<DEPTH){INK=mix(INK,e.x,sat(e.y));if(e.y>.5)RIM=0.;}}
void fxLight(float v,float t){if(t<DEPTH){INK=max(INK,v);if(v>.5)RIM=0.;}}
// The same for sparks, drops, flakes and stars. SPECK tells the lab they are
// meant to be small, or it sweeps them up as crumbs.
void fxSpeck(float v,float t){if(t<DEPTH&&v>.5){INK=1.;SPECK=1.;RIM=0.;}}

// ---- fire --------------------------------------------------------------
// The pulse of a fire. Share one seed between the flame and all it lights.
float flicker(float t,float seed){
    float a=fxWander(t,2.1,seed),b=fxWander(t,5.3,seed+11.),c=fxWander(t,.9,seed+23.);
    return .87+.09*a+.05*b-.16*smoothstep(.35,.9,c);
}
float flicker(float seed){return flicker(T,seed);}
// Add .06 to .12 of this to the light position and the shadows breathe.
vec3 fxFireSway(float t,float seed){return vec3(fxWander(t,1.7,seed+31.),.5*fxWander(t,2.3,seed+37.),fxWander(t,1.4,seed+41.));}
// Light of a fire at `at` on a surface, half gone at `reach` metres. Flicker is in it.
float fxFirelight(vec3 p,vec3 n,vec3 at,float reach,float t,float seed){
    vec3 v=at+fxFireSway(t,seed)*.12*reach*.3-p;float d2=dot(v,v);
    return sat(dot(n,v)/sqrt(d2)*.85+.15)*flicker(t,seed)*1.5/(1.+d2/(reach*reach));
}
// A pool of glare round a lamp. It prints as a hard white disc about r+.6*reach
// across that swells with k (use flicker). Cut the lamp itself out of it in black.
float fxGlow(vec2 uv,vec2 at,float r,float reach,float k){return k*.92*exp(-max(length(uv-at)-r,0.)/reach);}

// Living flame, rooted at the origin, w wide and h tall on average (the tips
// and torn-off licks reach 1.4 h). lean is drift to the right at the top, in
// heights. Tongues surge, whip, let go; dark hollows sit where the gas has not
// caught. Under 18 pixels tall it drops the hollows and keeps the silhouette.
vec2 fxFlame(vec2 p,float px,float t,float w,float h,float lean,float seed){
    if(p.y<-.1*h||p.y>1.7*h||abs(p.x-lean*p.y)>w+.6*h)return vec2(0);
    float s=h,a=w/h,hp=h/px;                           // hp: height in OLED pixels
    p/=s;px/=s;
    float y=max(p.y,0.);
    float x=p.x-lean*y*y;
    x-=(fxRise(vec2(.3,y*1.3),1.9,t,seed)-.5)*.40*y;
    int n=int(clamp(2.+a*3.4+hp*.035,3.,11.));
    float slant=sqrt(1.+4.*lean*lean*y*y);             // a leaning tongue keeps its girth
    float d=1e3,hollow=1e3,draw=min(1.,.65/a);           // a narrow fire draws itself to a point, a wide one cannot
    for(int i=0;i<n;i++){
        vec2 r=hash2(vec2(float(i)+.5,seed)),r2=hash2(vec2(float(i)+40.5,seed));
        float u=(float(i)+.5+(r.x-.5)*.8)/float(n)*2.-1.;
        float f=fract(t*fxRate(.7+.7*r2.x)+r.y);
        float surge=ease(0.,.4,f)*(1.-ease(.5,1.,f));
        float H=(1.-.5*u*u)*(.42+.58*r2.y)*(.60+.40*surge);
        if(i==n/2)H=max(H,.8+.2*surge);
        float v=y/H,bx=u*a*.40;
        float w0=min(a*1.0/float(n)+.035,.2)*(.75+.5*r.x);
        // each tongue whips on its own, the wave running up and off the tip
        float whip=(fxRise(vec2(.5,v*2.1),2.5,t,seed+float(i)*1.7)-.5)*.46*v*sqrt(H)
                  +(fxRise(vec2(.5,v*4.3),5.3,t,seed+float(i)*1.7+9.)-.5)*.13*v*step(20.,hp);
        float cx=bx*(1.-draw*(.45*min(v,1.)-.35*v*v))+whip;
        float ww=w0*1.9*(.35+.65*smoothstep(-.08,.26,v))*pow(max(1.-v,0.),1.35)*slant;
        float e=v<1.?abs(x-cx)-ww+px*.35:length(vec2(x-cx,y-H))+px*.35;
        d=smin(d,e,.018);
        // the dark heart of the tongue, where the gas has not caught yet
        float v2=(v-.10-.10*r2.y)/(.24+.26*surge);
        if(v2>0.&&v2<1.&&r2.x>.35)hollow=min(hollow,abs(x-cx-.02*sin(v*11.+r.x*9.))-ww*(.40+.12*draw)*pow(1.-v2,.7)*smoothstep(0.,.3,v2));
        // the tip lets go and climbs away
        float g=remap(.46,1.,f);
        if(g>0.&&g<1.){
            float len=.15*(1.-.7*g)*(.7+.6*r.y),yc=H+g*(.28+.22*r2.x),q=(y-yc)/len;
            float cx2=bx*.9+(fxRise(vec2(.5,2.1),2.5,t,seed+float(i)*1.7)-.5)*.42+.035*sin(q*1.8+r.y*9.+g*3.);
            float e2=abs(q)<1.?abs(x-cx2)-.075*slant*(1.-g)*sqrt(1.-q*q)*(1.-.6*q):1e3;
            d=min(d,e2);
        }
    }
    float c=fxIn(d-FXKEY*px,px),tone=fxIn(d,px);
    if(hp>18.)tone*=1.-fxIn(hollow,px);
    return vec2(tone,c*step(.05*(fxRise(vec2(x*9.,0.),1.,t,seed+4.)-.2),p.y));
}

// Sparks climbing h from the origin on one shared draught, wandering `spread`
// to either side, blown `wind` to the right by the top. n 15 to 40.
float fxSparks(vec2 p,float px,float t,float h,float spread,float wind,int n,float seed){
    if(p.y<-.1*h||p.y>1.1*h)return 0.;
    float g=0.;
    for(int i=0;i<n;i++){
        float id=float(i)+seed*41.,rate=fxRate(.22+.34*hash(id)),c=t*rate+hash(id+.37);
        float k=floor(c),f=c-k;if(FXLOOP>0.)k=mod(k,round(rate*FXLOOP));
        vec2 r=hash2(vec2(id,k)),r2=hash2(vec2(id+.5,k+9.));
        float life=.35+.65*r.x;if(f>life)continue;
        vec2 q[2];
        for(int j=0;j<2;j++){
            float a=f-float(j)*.05*rate*(1.+r2.x),y=1.-pow(1.-max(a,0.),1.5);
            float roll=(fxRise(vec2(.5,y*3.2),1.1,t-float(j)*.05,seed)-.5)*1.3+(noise(a*7.+r.y*50.)-.5)*.9;
            q[j]=vec2((r.y-.5)*.35*spread+spread*roll*y+wind*y*y,h*y);
        }
        float w=px*(.95-.25*f/life)*(r2.y>.8?1.35:1.);
        float on=smoothstep(.12,.3,fxRise(vec2(.5,0.),7.,t,id*.37)+.25*(1.-f));
        g=max(g,on*sat(.5-(sdSeg(p,q[0],q[1])-w)/(px*.4)));
    }
    return g;
}
// Sparks that become the stars. k 0 leaves them in the fire at `from` (uv, may
// be below the frame), 1 has every one at rest on its own pixel, twinkling.
// n 50 to 90. Tilt the set down while k runs and nobody sees the join.
float fxEmberStars(vec2 uv,vec2 from,float k,float t,int n,float seed){
    float g=0.;
    for(int i=0;i<n;i++){
        vec2 r=hash2(vec2(float(i)+.5,seed)),r2=hash2(vec2(float(i)+60.5,seed));
        vec2 to=(floor(vec2(r.x*2.-1.,r.y-.5)/PIX)+.5)*PIX;     // a star owns one pixel
        vec2 q[2];
        for(int j=0;j<2;j++){
            float a=glide((k-.42*r2.x-float(j)*.011)/(.98-.42*r2.x));
            vec2 e=vec2(noise(a*2.6+r.x*40.)-.5,noise(a*2.+r.y*40.)-.5)*a*(1.-a)*2.6;
            q[j]=mix(from+vec2((r.x-.5)*.12,0.),to,vec2(a*a*(1.5-.5*a),a))+e*vec2(1.,.4);
        }
        float big=step(.86,r2.y),tw=step(.18,hash(float(i)*3.1+seed)+.3*sin(t*(1.+2.*r.x)+r.y*40.));
        float d=sdSeg(uv,q[0],q[1])-PIX*.62;
        float st=k>=1.?tw:1.;
        g=max(g,st*sat(.5-d/(PIX*.4)));
        if(big>0.&&k>.98)g=max(g,st*step(min(abs(uv.x-to.x),abs(uv.y-to.y)),PIX*.5)*step(max(abs(uv.x-to.x),abs(uv.y-to.y)),PIX*1.5));
    }
    return g;
}

// ---- the hearth --------------------------------------------------------
// One split log from a to b. Used by the hearth, free to use elsewhere.
void fxLog(vec3 p,vec3 a,vec3 b,float r,float seed){
    vec3 u=normalize(b-a),q=p-a;float L=length(b-a),s=dot(q,u);
    vec3 v=q-u*s,e1=normalize(cross(u,vec3(.13,.31,.94))),e2=cross(u,e1);
    float an=atan(dot(v,e2),dot(v,e1));
    float rr=r*(1.+.16*(noise(vec2(s*7.,seed))-.5)*2.);
    float d=length(vec2(max(length(v)-rr,0.),max(abs(s-L*.5)-L*.5,0.)))+min(max(length(v)-rr,abs(s-L*.5)-L*.5),0.);
    d+=r*.16*(noise(vec2(an*2.6+seed,s*4.))-.5);
    put(d*.8,FX_LOG,vec3(s,an*r,seed));
}
// Firewood burning in a ring of stones. s is the radius of the ring, .5 to .7 m.
void fxHearth(vec3 p,float s,float seed){
    float bound=length(p-vec3(-.1,.1,0)*s)-1.15*s;
    if(bound>.35*s){put(bound,FX_STONE,p);return;}
    p/=s;float D0=D/s;float keep=D;D=D0;
    fxLog(p,vec3(-.66,.08,-.20),vec3(.46,.15,-.10),.10,seed+1.);
    fxLog(p,vec3(-.40,.08,.34),vec3(.50,.10,.20),.10,seed+2.);
    fxLog(p,vec3(.70,.07,-.24),vec3(-.22,.27,.06),.085,seed+3.);
    fxLog(p,vec3(-.58,.08,.16),vec3(.16,.33,-.02),.075,seed+4.);
    fxLog(p,vec3(.10,.05,.60),vec3(-.06,.26,.06),.08,seed+5.);
    fxLog(p,vec3(-1.12,.16,-.34),vec3(.02,.17,.02),.085,seed+6.);   // the long one, fed in as it burns
    put(sdEll(p-vec3(0,-.01,0),vec3(.42,.09+.03*noise(p.xz*14.),.42)),FX_COALS,p);
    float an=atan(p.z,p.x),n=11.,i=floor(an/TAU*n);
    for(int j=0;j<2;j++){
        float id=mod(i+float(j)*(fract(an/TAU*n)>.5?1.:-1.),n);vec2 r=hash2(vec2(id,seed+7.));
        float b=(id+.5+(r.x-.5)*.35)*TAU/n;
        vec3 q=p-vec3(cos(b),.0,sin(b))*(.80+.07*r.y)-vec3(0,.05,0);
        q.xz=rot(b+r.x*2.)*q.xz;
        put(sdEll(q,vec3(.15+.05*r.y,.08+.05*r.x,.17+.05*r.x))+.03*(noise(q*9.+id)-.5),FX_STONE,q+id);
    }
    D=D<D0?D*s:keep;
}
// A big fire with the wind in it: a wagon, a barn, a prairie. w wide, h high,
// lean in heights of drift at the top. A solid rolling wall with tongues out of
// the top of it, dark pits climbing through, wads of flame torn off downwind.
vec2 fxBlaze(vec2 p,float px,float t,float w,float h,float lean,float seed){
    vec2 q=p;q.x-=.22*h*(fxRise(vec2(.5,p.y/h*1.6),1.3,t,seed)-.5)*sat(p.y/h*1.5);
    float loop=FXLOOP;FXLOOP*=.66;                       // big fires move slower than small ones
    vec2 o=fxFlame(q,px,t*.66,w,h,lean,seed);FXLOOP=loop;
    // the solid heart of it, a rolling wall with dark pits climbing through
    float x=(q.x-lean*q.y*q.y/h)/w*2.,y=q.y/h;
    if(abs(x)<1.2&&y>-.03&&y<1.){
        float top=(.30+.55*fxRise3(vec2(x*w/h*1.7,y*.9),1.1,t,seed+3.))*sqrt(sat(1.12-x*x));
        float d=(y-top)*.7*h,pit=fxRise3(vec2(x*w/h*2.3+y*lean,y*1.5),1.9,t,seed+8.);
        float body=fxIn(d,px),e=fxIn(d-FXKEY*px,px);
        float dark=smoothstep(.60,.66,pit)*smoothstep(0.,-.07*h,d)*smoothstep(.0,.12,y);
        o.x=max(o.x*o.y,body*(1.-dark));o.y=max(o.y,e);
    }
    return o;
}
// The fire that belongs in fxHearth(p-at,s,seed): a tall sheet behind the wood
// and low tongues licking over the front of it. Call after the set is drawn.
void fxHearthFire(Cam c,vec2 uv,vec3 at,float s,float h,float lean,float t,float seed){
    vec3 to=normalize((c.ro-at)*vec3(1,0,1));float z,px;
    vec2 p=fxCard(c,at+vec3(0,.10*s,0)-to*.1*s,uv,z,px);
    fxOver(fxFlame(p,px,t,1.0*s,h,lean,seed),z);
    p=fxCard(c,at+vec3(.07*s,.14*s,0)+to*.32*s,uv,z,px);
    fxOver(fxFlame(p,px,t,.72*s,h*.46,lean,seed+5.),z);
}
// ---- the lantern -------------------------------------------------------
// Angle of a lantern on its hook. amp .05 at rest, .2 carried, .4 on a wagon.
float fxSwing(float t,float amp,float seed){return amp*(sin(t*TAU*fxRate(.62)+seed)+.35*fxWander(t,.5,seed));}
// A tin barn lantern hanging from its ring at the origin, .62 m to the foot.
void fxLantern(vec3 p,float swing){
    p.xy=rot(-swing)*p.xy;
    float bound=length(p-vec3(0,-.33,0))-.40;
    if(bound>.35){put(bound,FX_TIN,p);return;}
    vec3 r=p-vec3(0,-.075,0);put(length(vec2(length(r.xy)-.072,r.z))-.013,FX_TIN,p);       // ring
    float y=p.y+.15,rr=length(p.xz);                                                     // the roof
    float cone=max((rr-.045-.52*max(-y,0.))*.82,abs(y+.075)-.085);
    put(min(cone,sdCyl(p-vec3(0,-.145,0),.042,.018))-.004,FX_TIN,p);
    put(sdCyl(p-vec3(0,-.245,0),.150,.010)-.006,FX_TIN,p);
    float an=atan(p.z,p.x),b=(fract(an/TAU*4.+.12)-.5)*TAU/4.;vec2 s=rr*vec2(cos(b),sin(b));
    put(max(length(s-vec2(.118,0))-.013,abs(p.y+.40)-.16),FX_TIN,p);                       // four wires
    put(sdCyl(p-vec3(0,-.40,0),.098,.150),FX_GLASS,p-vec3(0,-.42,0));
    put(sdCyl(p-vec3(0,-.585,0),.140,.032)-.008,FX_TIN,p);
}
// Where the flame is, for lights and glows.
vec3 fxLanternFlame(vec3 hook,float swing){vec3 q=vec3(0,-.42,0);q.xy=rot(swing)*q.xy;return hook+q;}
// Light from a small lamp on a surface. reach is where it has fallen to half.
float fxLamp(vec3 p,vec3 n,vec3 at,float reach,float k){
    vec3 v=at-p;float d2=dot(v,v);return k*1.25*sat(dot(n,v)/sqrt(d2)*.8+.2)/(1.+d2/(reach*reach));
}
// Spokes of glare round a naked light, slowly turning over. For close lamps only.
float fxGlare(vec2 uv,vec2 at,float len,float t,float seed){
    vec2 d=uv-at;float a=atan(d.y,d.x),r=length(d);
    float n=fxRise(vec2(a*2.2+50.,0.),.5,t,seed)*fxRise(vec2(a*5.+50.,.5),.8,t,seed+2.);
    return smoothstep(len*(.25+2.2*n),0.,r)*.9;
}

// Paint for everything solid in this file.
float paintFire(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    float k=sat(dot(n,l));
    if(M==FX_LOG){
        float a=Q.x*26.+Q.z,heat=smoothstep(.62,.40,abs(Q.x-.45)*1.1);
        // checked char: bright seams breathe between black scales
        float seam=1.-abs(2.*noise(vec2(Q.x*13.,Q.y*24.)+Q.z*5.)-1.);
        float ember=smoothstep(.74,.86,seam+.10*sin(T*1.7+Q.x*8.+Q.z*3.))*heat;
        return max(sat(amb*.4+1.05*pow(k,1.5)*sh),ember);
    }
    if(M==FX_COALS){float c=noise(Q.xz*19.);return sat(.15+1.3*smoothstep(.42,.6,c+.12*sin(T*2.+Q.x*19.+Q.z*13.)));}
    if(M==FX_GLASS){
        // the flame, its bright chimney, and soot at the shoulders
        vec2 f=vec2(length(Q.xz)*sign(Q.x+.001)-Q.x*.2,Q.y);
        return sat(1.25-smoothstep(.06,.15,Q.y)*.9-smoothstep(-.07,-.14,Q.y)*.8)*flicker(3.);
    }
    if(M==FX_RAG){float b=strokes(Q.xy,px,1.4,5.);return dry(sat(.05+amb+1.0*max(k,.45*sat(-dot(n,l)))*sh),b,.5);}
    if(M==FX_TIN)return sat(.03+amb*.5+.9*pow(sat(dot(reflect(rd,n),l)),5.)*sh+.35*k*sh);
    float b=strokes(Q.xy+Q.z,px,1.4,3.);
    return dry(sat(.02+amb*.5+1.0*k*sh),b,.5);
}

// ---- smoke, steam, breath, dust ----------------------------------------
// Clear the plate, heap up fxBall()s, then shade the lot with fxBillow(). The
// plume, the puff, the dust and the thunderhead are nothing more than this, and
// so is any foam, avalanche or cloud a film needs.
float fxH,fxPx=0.;vec3 fxN;                            // the billow being modelled
void fxClear(float px){fxH=-1e3;fxN=vec3(0,0,1);fxPx=px;}
// A head of smoke with its cauliflower lobes. big is the way the whole cloud
// faces here, so the lobes only roughen its terminator.
void fxBall(vec2 p,vec2 c,float r,float id,float turn){
    vec2 o=p-c;if(r<=0.||dot(o,o)>2.4*r*r)return;
    vec2 q=o/r;float d=dot(q,q);
    vec3 big=normalize(vec3(q,.55));
    if(d<1.){float z=sqrt(1.-d);if(z*r>fxH){fxH=z*r;fxN=vec3(q,z);}}
    for(int j=0;j<6;j++){
        vec2 h=hash2(vec2(id+float(j)*3.7,float(j)));
        float a=(float(j)+h.x*.7)*1.0472+turn,s=r*(.36+.24*h.y);if(s<fxPx*1.7)continue;           // too small to print
        vec2 e=(o-vec2(cos(a),sin(a))*r*(.62+.22*h.x))/s;float k=dot(e,e);
        if(k<1.){float z=sqrt(1.-k),y=z*s+r*.42;if(y>fxH){fxH=y;fxN=normalize(vec3(e,z)*.75+big*.45);}}
    }
}
vec2 fxBillow(vec3 l,float lo,float hi){
    if(fxH<0.)return vec2(0);
    return vec2(mix(lo,hi,smoothstep(.10,.34,dot(fxN,normalize(l)))),1.);
}
// Chimney smoke. Straight up out of the pot, then it loses its way. h tall,
// r0 across at the pot, r1 at the top, wind metres of drift over the climb.
vec2 fxPlume(vec2 p,float px,float t,float h,float r0,float r1,float wind,vec3 l,float lo,float hi,float seed){
    if(p.y<-r0*2.||p.y>h*1.1+r1||abs(p.x-wind*sat(p.y/h))>h*.35+r1*2.5)return vec2(0);
    const int N=34;
    float rate=fxRate(float(N)/9.),c=t*rate,k=floor(c),fr=c-k,v=h/9.;
    vec2 w=vec2(fxRise(p/r1*1.3,v/r1*1.3,t,seed)-.5,fxRise(p/r1*1.3+7.7,v/r1*1.3,t,seed+3.)-.5);
    vec2 q=p+w*mix(0.,r1*.6,sat(p.y/h));
    fxClear(px);
    for(int i=0;i<N;i++){
        float f=(float(i)+fr)/float(N),id=float(i)-k;if(FXLOOP>0.)id=mod(id,round(rate*FXLOOP));
        vec2 r=hash2(vec2(id,seed));
        float loose=ease(.18,.8,f),rad=mix(r0,r1,pow(f,1.3))*(.75+.5*r.x)*ease(0.,.02,f)*(1.-ease(.80,1.,f));
        float x=wind*f*f+loose*r1*(1.3*sin(f*9.-t*TAU*fxRate(.10)+seed)+1.5*(r.y-.5)*(.5+f));
        fxBall(q,vec2(x,h*f),rad,id,(r.y-.5)*3.*f*6.);
    }
    return fxBillow(l,lo,hi);
}
// Ribbons of steam that turn as they climb, thick, edge on, thick again.
float fxWisp(vec2 p,float px,float t,float h,float w,float wind,float seed){
    float y=p.y/h;if(y<0.||y>1.)return 0.;
    float g=0.;
    for(int i=0;i<3;i++){
        float s=seed+float(i)*5.3,up=y*2.4;
        float x=wind*y*y*h+h*.42*(fxRise(vec2(.5,up),.9,t,s)-.5)*sat(y*2.)+h*.17*(fxRise(vec2(.5,up*2.6),2.1,t,s+1.)-.5)*sat(y*4.);
        float turn=abs(fxRise(vec2(.5,up*2.2+3.),1.7,t,s+2.)*2.-1.);
        float ww=w*(.4+1.1*y)*(.16+1.1*turn)*smoothstep(1.,.45,y)*smoothstep(0.,.05,y);
        ww*=smoothstep(.22,.5,fxRise(vec2(.5,up*1.3+9.),1.3,t,s+3.)+.5*(1.-y));
        g=max(g,fxIn(abs(p.x-x)-max(ww,px*.55),px)*step(px*.22,ww));
    }
    return g;
}
// Thrown smoke: a gun, a breath, a hoof strike. age in seconds, dur its life,
// v how far it is thrown and which way.
vec2 fxPuff(vec2 p,float px,float age,float dur,vec2 v,float size,vec3 l,float lo,float hi,float seed){
    float f=age/dur;if(f<=0.||f>=1.||length(p)>length(v)+size*3.5)return vec2(0);
    float go=1.-pow(1.-f,3.2);vec2 side=vec2(-v.y,v.x)/(length(v)+1e-4);
    vec2 w=vec2(noise(p/size*1.7+vec2(seed,-f*2.))-.5,noise(p/size*1.7+vec2(9.,seed-f*2.))-.5);
    vec2 q=p+w*size*.6*sat(f*4.);
    fxClear(px);
    for(int i=0;i<14;i++){
        vec2 r=hash2(vec2(float(i)+.5,seed)),r2=hash2(vec2(float(i)+30.5,seed));
        float a=.1+.9*sqrt((float(i)+r.x)/14.);
        vec2 c=v*go*a+side*(r.y-.5)*size*1.7*go*(.2+a)+vec2(0,size*.7*f*f*(.3+r2.x));
        float rad=size*(.30+.36*r2.y)*(.45+.75*a)*pow(go,.55)*(1.-ease(.40+.4*r2.x,1.,f));
        fxBall(q,c,rad,float(i)+seed,f*(r.x-.5)*3.);
    }
    return fxBillow(l,lo,hi);
}
// Breath on cold air. d points out of the mouth and is as long as the breath
// carries. One breath every `period` seconds, out for the first third of it.
// A solid white shape that leaves the lips narrow, rolls over and tears apart.
float fxBreath(vec2 p,float px,float t,float period,vec2 d,float seed){
    float L=length(d);vec2 e=d/L,o=vec2(-e.y,e.x);
    if(length(p)>L*2.)return 0.;
    float b=t/period,id=floor(b),f=fract(b);if(FXLOOP>0.)id=0.;
    vec2 q=p+(vec2(noise(p/L*7.+vec2(-f*4.,seed)),noise(p/L*7.+vec2(9.-f*4.,seed)))-.5)*L*.22*sat(length(p)/L*1.5);
    fxClear(px);
    for(int i=0;i<12;i++){
        float born=float(i)/12.*.26,a=(f-born)/(.42+.26*hash(float(i)+seed));if(a<=0.||a>=1.)continue;
        vec2 r=hash2(vec2(float(i)+id*17.,seed));
        float go=1.-pow(1.-a,2.6);
        vec2 c=e*L*go*(1.05-.45*born/.26)+o*(r.x-.5)*L*.36*go+vec2(0,L*.36*a*a);
        fxBall(q,c,L*(.035+.17*go)*(.75+.5*r.y)*ease(0.,.05,a)*(1.-ease(.38,1.,a)),float(i)+seed,a*2.*(r.x-.5)+float(i));
    }
    return fxBillow(vec3(-.35*e.x,.70,.42),0.,1.).x;
}
// Dust streaming back from a wheel or a team. Rooted where the wheel bites,
// thrown towards +x for len metres, h high.
vec2 fxDust(vec2 p,float px,float t,float len,float h,vec3 l,float lo,float hi,float seed){
    if(p.x<-h*.7||p.x>len*1.1+h||p.y>h*2.||p.y<h*.07*fxRise(vec2(.5,p.x/h*5.),0.,t,seed))return vec2(0);
    const int N=26;
    float rate=fxRate(float(N)/2.6),c=t*rate,k=floor(c),fr=c-k,v=len/2.6;
    vec2 w=vec2(fxRise(p.yx/h*2.,v/h*2.,t,seed)-.5,fxRise(p.yx/h*2.+5.5,v/h*2.,t,seed+3.)-.5);
    vec2 q=p+w*h*.35*sat(p.x/h+.3);
    fxClear(px);
    for(int i=0;i<N;i++){
        float f=(float(i)+fr)/float(N),id=float(i)-k;if(FXLOOP>0.)id=mod(id,round(rate*FXLOOP));
        vec2 r=hash2(vec2(id,seed));
        float rad=h*(.10+.30*sqrt(f))*(.6+.7*r.x)*ease(0.,.05,f)*(1.-ease(.45+.3*r.y,1.,f));
        fxBall(q,vec2(len*(1.-pow(1.-f,1.5)),h*(.05+.85*r.y*pow(f,.6))),rad,id,-f*4.);
    }
    return fxBillow(l,lo,hi);
}
// A gun. Muzzle flash, on for three or four frames. d is the way the barrel points.
float fxMuzzle(vec2 p,float px,float age,vec2 d,float size,float seed){
    if(age<0.||age>.13)return 0.;
    d=normalize(d);vec2 q=vec2(dot(p,d),dot(p,vec2(-d.y,d.x)));
    float k=1.-age/.13,g=0.;
    for(int i=0;i<7;i++){
        vec2 r=hash2(vec2(float(i),seed+floor(age*31.)));
        float a=i==0?0.:(r.x-.5)*2.6,L=size*(i==0?1.:.25+.5*r.y)*k;
        vec2 e=vec2(cos(a),sin(a));float s=dot(q,e)/L;
        if(s>0.&&s<1.)g=max(g,fxIn(abs(dot(q,vec2(-e.y,e.x)))-L*.13*sin(PI*pow(s,.6)),px));
    }
    return g;
}

// ---- rain and snow -----------------------------------------------------
// One sheet of rain in the picture plane. gap between columns, len of a
// streak, speed in uv a second, w its half width in OLED pixels.
float fxRainSheet(vec2 uv,float t,float lean,float gap,float len,float speed,float w,float amount,float seed){
    float x=(uv.x+uv.y*lean)/gap,i=floor(x);vec2 h=hash2(vec2(i,seed));
    float cell=len*(2.4+2.*h.x),rate=fxRate(speed*(.85+.3*h.y)/cell);
    float s=-uv.y/cell-t*rate+h.x*7.,k=floor(s),f=s-k;
    if(FXLOOP>0.)k=mod(k,round(rate*FXLOOP));
    vec2 r=hash2(vec2(i*3.1+seed,k));
    if(r.x>amount)return 0.;
    float L=len/cell*(.6+.8*r.y),d=abs(x-i-.5-(r.y-.5)*.5)*gap/sqrt(1.+lean*lean);
    return sat(.5-(d-w*PIX*(.45+.55*sat(f/L)))/(PIX*.3))*step(f,L);
}
// Rain at three depths. lean .2 is a downpour, .9 a gale, sign is the way it
// drives. amount 0..1. Gusts march through it as darker and lighter curtains.
float fxRain(vec2 uv,float t,float lean,float amount,float seed){
    float g=fxRise(vec2(uv.y*.8,uv.x*1.3),sign(lean+1e-3)*1.6,t,seed);
    float a=amount*(.35+1.1*smoothstep(.25,.75,g));
    float r=fxRainSheet(uv,t,lean*1.15,PIX*3.,PIX*5.,2.4,.62,a*.55,seed);
    r=max(r,fxRainSheet(uv,t,lean,PIX*6.,PIX*10.,4.6,.66,a*.60,seed+3.));
    return max(r,fxRainSheet(uv,t,lean*.86,PIX*17.,PIX*21.,9.,.85,a*.55,seed+7.));
}
// Rain is scratched white into black and black into white. r is the rain.
void fxScratch(float r){if(r>.5){INK=INK>.5?0.:1.;SPECK=1.;RIM=0.;}}
// Drops striking the ground between y1 (far) and y0 (near), y0<y1. Each one is
// a little crown that opens and is gone, over a flat dash of wet.
float fxRainHits(vec2 uv,float t,float y0,float y1,float amount,float seed){
    if(uv.y>y1+PIX*6.||uv.y<y0-PIX*4.)return 0.;
    float g=0.;
    for(int k=0;k<5;k++){
        float u=(float(k)+.6)/5.,y=mix(y1,y0,u*u),s=mix(3.6,8.5,u)*PIX,gap=s*3.6;
        float x=uv.x/gap+hash(float(k)+seed)*9.,i=floor(x);vec2 h=hash2(vec2(i,seed+float(k)*3.));
        float rate=fxRate(2.2+1.2*h.x),c=t*rate+h.y,n=floor(c),a=c-n;if(FXLOOP>0.)n=mod(n,round(rate*FXLOOP));
        vec2 r=hash2(vec2(i+n*7.3,seed+float(k)));if(r.x>amount||a>.72)continue;
        a/=.72;vec2 q=vec2((x-i-.5-(r.y-.5)*.4)*gap,uv.y-y-(h.x-.5)*s*.6);
        float up=s*(.35+2.4*a*(1.-a)),out1=s*(.18+.55*a),w=PIX*.62;
        float d=min(sdLimb(q,vec2(out1*.45,up*.25*a),vec2(out1,up*.85),w,w),sdLimb(q,vec2(-out1*.45,up*.25*a),vec2(-out1*.9,up),w,w));
        d=min(d,sdBox(q,vec2(s*(.20+.42*a),PIX*.25))-PIX*.30);
        g=max(g,sat(.5-d/(PIX*.3)));
    }
    return g;
}
// Water swelling along an edge from a to b that sags, dropping off it bead by
// bead. fall is how far a drop is followed, w its radius in OLED pixels (1 far
// off, 1.5 to 2 in a close-up). A hat brim, an eave, a yoke.
float fxDrips(vec2 p,float px,float t,vec2 a,vec2 b,float sag,float fall,float w,int n,float seed){
    float g=0.;
    for(int i=0;i<n;i++){
        vec2 r=hash2(vec2(float(i)+.5,seed));float u=(float(i)+.2+.6*r.x)/float(n);
        vec2 at=mix(a,b,u)-vec2(0,sag*4.*u*(1.-u));
        float rate=fxRate(.9+.9*r.y),f=fract(t*rate+r.x*7.);vec2 q=p-at;
        float R=px*w*(.7+.5*r.y);
        if(abs(q.x)>R*4.||q.y>R*2.||q.y<-fall-R*4.)continue;
        float s=remap(0.,.4,f),d;
        if(f<.4)d=length(q-vec2(0,-R*1.1*s*s))-R*s;               // it swells, and hangs
        else{
            float tau=(f-.4)/.6,y=fall*tau*tau,l=min(y*.35,R*3.5);
            d=sdLimb(q,vec2(0,-R-y),vec2(0,-R-y+l),R*.86,px*.45);       // a tear, tail up
        }
        g=max(g,fxIn(d,px));
    }
    return g;
}
// Driving snow. wind in uv a second (sign is direction), amount 0..1.
float fxSnow(vec2 uv,float t,float wind,float amount,float seed){
    float g=0.;t+=FXLOOP>0.?0.:.22*sin(t*1.7+seed)+.1*sin(t*3.9);     // it comes in gusts
    for(int k=0;k<4;k++){
        float z=float(k)/3.,gap=PIX*mix(7.,34.,z*z),near=mix(.45,2.2,z*z);
        vec2 v=vec2(wind,-.42-.12*abs(wind))*near;
        vec2 per=vec2(1e5);if(FXLOOP>0.){per=max(vec2(1),round(abs(v)*FXLOOP/gap));v=sign(v)*per*gap/FXLOOP;}
        vec2 q=(uv-v*t)/gap+seed*3.1+float(k)*7.7;
        vec2 dir=normalize(v),I=floor(q);
        for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
            vec2 c=I+vec2(x,y),w=mod(c,per);vec2 r=hash2(w+seed*19.+float(k)*5.),r2=hash2(w+seed*7.+float(k)*3.+50.);
            if(r2.x>amount*(k==0?.55:1.-.35*z))continue;
            float wob=.22*sin(t*TAU*fxRate(.5+.5*r2.y)+r.x*20.);
            vec2 d=(q-c-.5-(r-.5)*.55-vec2(-dir.y,dir.x)*wob)*gap;
            float rad=PIX*mix(.58,1.15,z*z)*(.8+.5*r2.y),l=min(length(v)*.018,rad*4.);
            d-=dir*clamp(dot(d,dir),-l,l);
            g=max(g,sat(.5-(length(d)-rad)/(PIX*.3)));
        }
    }
    return g;
}
// Snow or sand streaming off a crest at the origin towards +x. Returns light.
float fxSpindrift(vec2 p,float px,float t,float len,float h,float seed){
    float x=p.x/len;if(x<-.05||x>1.1)return 0.;
    float lift=h*(.25*sqrt(sat(x))+.5*x*x),y=(p.y-lift)/(h*(.18+.8*x));
    float n=fxRise3(vec2(p.y/h*2.6+x*1.5,-p.x/h*.9),-2.2,t,seed);
    return smoothstep(.46,.54,exp(-y*y*2.2)*(1.15-x)*smoothstep(-.05,.06,x)*(.35+1.35*smoothstep(.32,.66,n)));
}

// ---- lightning ---------------------------------------------------------
// 0..1. Full in a single frame, again at .16 s, again at .35, dark by .6. Light
// the whole set with it. Above .5 is a frame of daylight.
float flash(float t,float t0){
    float x=t-t0;if(x<0.)return 0.;
    float a=exp(-x*9.),b=x>.16?.95*exp(-(x-.16)*8.):0.,c=x>.35?.80*exp(-(x-.35)*4.2):0.;
    return max(a,max(b,c));
}
vec2 fxKink(vec2 a,vec2 b,float s,float seed){
    float o=0.,m=.34,n=3.;vec2 d=b-a;
    for(int k=0;k<4;k++){float x=s*n,i=floor(x);o+=m*(mix(hash(i+seed*7.1+float(k)*31.),hash(i+1.+seed*7.1+float(k)*31.),x-i)-.5);m*=.60;n*=2.;}
    return a+d*s+vec2(-d.y,d.x)*o*min(1.,s*8.);
}
// A stroke from a down to b. Within two frames it has reached the ground, its
// branches burn for the first stroke only. age is seconds since it struck.
float fxBolt(vec2 uv,vec2 a,vec2 b,float px,float age,float seed){
    if(age<0.||age>.75)return 0.;
    float reach=age<.03?.55:1.,k=flash(age,0.),g=0.,L=length(b-a);
    float wide=px*(.60+.62*k);
    vec2 u=a;
    for(int j=1;j<=24;j++){                                       // the channel
        float s=float(j)/24.;vec2 v=fxKink(a,b,s,seed);
        float bead=age>.45?step(remap(.45,.75,age),hash(float(j)+seed)):1.;
        if(s<=reach)g=max(g,bead*sat(.5-(sdSeg(uv,u,v)-wide*(1.15-.4*s))/(px*.3)));
        u=v;
    }
    if(age<.34)for(int i=0;i<8;i++){
        vec2 r=hash2(vec2(float(i)+.5,seed)),r2=hash2(vec2(float(i)+20.5,seed));
        float s=floor((.06+.80*(float(i)+r.x)/8.)*24.)/24.;if(s>reach)continue;
        vec2 root=fxKink(a,b,s,seed),d=normalize(b-a);d=rot((r.y>.5?1.:-1.)*(.45+.55*r2.x))*d;
        float l=L*(.14+.30*r2.y)*(1.-.45*s);vec2 e=root+d*l;
        if(length(uv-root)>l*1.4)continue;
        float w=px*(.74-.26*remap(.0,.34,age));vec2 o=root;
        for(int j=1;j<=8;j++){
            vec2 v=fxKink(root,e,float(j)/8.,seed+float(i)*3.3);
            g=max(g,sat(.5-(sdSeg(uv,o,v)-w*(1.-.05*float(j)))/(px*.3)));
            if(j==3||j==5){                                      // and a twig off the branch
                vec2 y=v+rot(r2.x>.5?.7:-.7)*d*l*.30,m=mix(v,y,.5)+vec2(-d.y,d.x)*l*.05*(r.x-.5);
                g=max(g,sat(.5-(min(sdSeg(uv,v,m),sdSeg(uv,m,y))-w*.72)/(px*.3)));
            }
            o=v;
        }
    }
    return g;
}
// A thunderhead built like smoke and lit from inside. at is where the stroke
// is, k how bright. y0 is the ragged foot of the cloud, y1 its top (.6 fills
// the frame). With k 0 it is solid black, and still blots out the stars.
vec2 fxThunderhead(vec2 uv,vec2 at,float k,float y0,float y1,float t,float seed){
    if(uv.y<y0-.12||uv.y>y1+.2)return vec2(0);
    vec2 q=uv+(vec2(noise(uv*5.+seed+t*.10),noise(uv*5.+seed+9.-t*.10))-.5)*.10;
    q+=(vec2(noise(uv*13.+seed),noise(uv*13.+seed+9.))-.5)*.030;
    fxClear(PIX);
    for(int i=0;i<54;i++){
        vec2 r=hash2(vec2(float(i)+.5,seed)),r2=hash2(vec2(float(i)+70.5,seed));
        float v=(float(i/9)+.1+.8*r.y)/6.,x=(float(i%9)+.5+(r.x-.5)*1.1+.5*float((i/9)&1))/9.*2.5-1.25;
        x+=.05*sin(t*.23+r2.x*9.)+t*.012*(1.+r2.x);
        float s=(.075+.11*r2.y*r2.y)*(.8+.5*v);
        fxBall(q,vec2(x,mix(y0+.03,y1,v)),s,float(i)+seed,r2.x*6.+t*.05*(r.x-.5));
    }
    if(fxH<0.)return vec2(0);
    vec2 d=at-uv;float r=length(d*vec2(1.,1.35));
    float lam=dot(fxN,normalize(vec3(d,.10))),fall=k*1.25*exp(-max(r-.10,0.)*2.);
    return vec2(sat(fall*smoothstep(.10,.45,lam)*smoothstep(.22,.50,fxN.z)),1.);
}

// ---- the tornado -------------------------------------------------------
// Stands on the origin, h tall to the cloud base, w across at the top of the
// funnel. shape 0 is a rope, 1 a wedge. l lights it. Units are the caller's.
// Give it a black cloud deck to hang from. By day set hi to 0. and stand it black
// against a pale band of sky; by night light one side, l.x near 1, l.z near 0.
float fxAxis(float y,float t,float lean,float shape,float seed){
    float s=1.-y;return lean*y*y+(.10-.05*shape)*(sin(y*5.5-t*TAU*fxRate(.17)+seed)+.5*sin(y*11.-t*TAU*fxRate(.31)))*(.35+s*.65)*smoothstep(0.,.12,y+.05);
}
vec2 fxTornado(vec2 p,float px,float t,float h,float w,float lean,float shape,vec3 l,float lo,float hi,float seed){
    float y=p.y/h;if(y<-.08||y>1.12)return vec2(0);
    p/=h;px/=h;w/=h;l=normalize(l);
    vec2 o=vec2(0);
    if(y>0.){
        float r=w*.5*(mix(.13,.36,shape)+(1.-.36*shape)*pow(y,mix(1.8,1.1,shape)))+w*1.5*pow(smoothstep(.70,1.12,y),2.);
        float x=p.x-fxAxis(y,t,lean,shape,seed);
        r*=1.+.16*(fxRise(vec2(y*9.,.5),1.7,t,seed)-.5)+.10*(fxRise(vec2(y*21.,.5),3.1,t,seed+2.)-.5);
        float u=x/r;
        if(abs(u)<1.02){
            float a=asin(clamp(u,-1.,1.)),z=cos(a);
            // cloud wrapped round it in rising turns, the front of it running to the right
            float b=.62*fxRise(vec2(y*10.-a*1.1,-a*1.1),-2.1,t,seed+4.)+.38*fxRise(vec2(y*23.-a*2.2,-a*2.3),-4.3,t,seed+6.);
            float lam=dot(vec3(u,.10,z),l);
            float m=smoothstep(.30,.52,lam*.95+(b-.5)*(1.15-.35*shape)+.10-.22*shape)*(1.-smoothstep(.80,1.05,y));
            o=vec2(mix(lo,hi,m),fxIn((abs(u)-1.)*r,px));
        }
    }
    // the skirt of earth it is tearing up, turning with it
    float base=fxAxis(0.,t,lean,shape,seed);
    if(p.y<.30&&abs(p.x-base)<.42){
        vec2 q=p-vec2(base,0);q+=(vec2(fxRise(q*11.,1.6,t,seed),fxRise(q*11.+5.,1.6,t,seed+1.))-.5)*.05;
        fxClear(px);float R=.04+w*.14*(.5+shape);
        for(int i=0;i<18;i++){
            vec2 r=hash2(vec2(float(i)+.5,seed+9.));float an=t*TAU*fxRate(.42)*(r.y>.5?1.:1.)+float(i)*2.4,up=r.x*r.x;
            float s=max(.050+.035*r.y+.030*(1.-up),px*(3.+2.5*r.y));
            fxBall(q,vec2(cos(an)*(R*(1.+1.6*up)+.03*r.y),.012+.13*up+.01*sin(an)),s,float(i),an);
        }
        if(fxH>0.){                                              // one big form, lit down one side
            float side=dot(vec2(q.x/(R*2.2),q.y*6.-.5),normalize(l.xy+1e-4))+(fxRise(q*13.,1.6,t,seed+5.)-.5)*1.1;
            o=vec2(mix(lo,hi,smoothstep(.10,.22,side)),1.);
        }
    }
    for(int i=0;i<16;i++){                                        // barn boards, fence rails, a cow
        vec2 r=hash2(vec2(float(i)+.5,seed+3.));float up=.03+.34*r.x*r.x,an=t*TAU*fxRate(.55+.25*r.y)+r.y*40.;
        vec2 c=vec2(fxAxis(up,t,lean,shape,seed)+cos(an)*(.09+w*.3+.12*r.y),up+.012*sin(an*2.));
        if(sin(an)>0.||abs(cos(an))>.62){float a=an*2.;vec2 d=vec2(cos(a),sin(a))*px*(.4+1.1*r.y);
            float f=sat(.5-(sdSeg(p,c-d,c+d)-px*.55)/(px*.3));o=mix(o,vec2(o.y>.5&&o.x<.5?hi:lo,1.),f);}
    }
    return o;
}

// ---- water in the air --------------------------------------------------
// Everything here is in metres and falls at 9.8. Use fxCard().
// A drop near enough to show as a drop is a lens, dark through the middle.
float fxDrop(vec2 p,vec2 a,vec2 b,float r,float px){
    float d=sdLimb(p,a,b,r,r*.35),g=fxIn(d,px);
    if(r>px*2.)g*=1.-fxIn(length(p-a-vec2(.22,-.18)*r)-r*.48,px);
    return g;
}
// Something heavy goes in at the origin. size is how high the crown is thrown.
float fxSplash(vec2 p,float px,float age,float size,float seed){
    if(age<=0.||p.y<-px*2.||p.y>size*2.2||abs(p.x)>size*2.6)return 0.;
    float T1=sqrt(2.*size/9.8),s=age/(2.*T1);if(s>1.4)return 0.;
    float g=0.;
    if(s<1.){                                                    // the crown, a torn wall leaning out
        float R=size*(.30+.62*s),H=size*.75*4.*s*(1.-s),y=p.y/max(H,1e-3);
        float flare=R*(1.+.45*y),x=p.x/flare;
        if(abs(x)<1.&&y<1.3){
            float a=asin(x)*3.2,fing=.42+.58*noise(vec2(a*1.6+seed*7.,3.))*1.25;
            float d=(y-fing)*H,rib=noise(vec2(a*3.2+seed*3.,y*1.2-s*3.));
            float wall=fxIn(d,px),lit=max(smoothstep(.46,.58,rib+.45*pow(abs(x),4.)+.25*(1.-s)-.12),fxIn(abs(d+px*.6)-px*.55,px));
            g=max(g,wall*lit);
        }
    }
    for(int i=0;i<30;i++){                                       // tongues first, then drops
        vec2 r=hash2(vec2(float(i)+.5,seed)),r2=hash2(vec2(float(i)+30.5,seed));
        float an=(float(i)+r.x)/30.*TAU*2.,out1=cos(an),up=sqrt(2.*9.8*size*(.35+.95*r.y*r.y));
        vec2 v=vec2(out1*size*(.45+.6*r2.x)/T1,up),o=vec2(out1*size*.28,0);
        float a=age-.05*r2.y;if(a<=0.)continue;
        float b=max(a-.045-.05*r2.x*step(a,T1*.8),0.);
        vec2 q=o+v*a-vec2(0,4.9*a*a),q2=o+v*b-vec2(0,4.9*b*b);if(q.y<-.02)continue;
        float w=max(size*(.018+.045*r2.y*r2.y)*(1.-.4*s),px*.62);
        g=max(g,fxDrop(p,q,q2,w,px));
    }
    float j=age-T1*1.1;                                          // and the pool throws one back
    if(j>0.){float y=sqrt(2.*9.8*size*.55)*j-4.9*j*j;if(y>0.){g=max(g,fxIn(sdLimb(p,vec2(0),vec2(.02*size,y),size*.075,size*.030),px));g=max(g,fxIn(length(p-vec2(.02*size,y+size*.05))-size*.060,px));}}
    return g;
}
// Spray thrown without end from the origin: a bow, a paddle, hooves in a ford.
// v is the throw in metres a second, wild 0..1 its spread, n up to 60 drops.
float fxSpray(vec2 p,float px,float t,vec2 v,float wild,float size,int n,float seed){
    float g=0.,life=max(v.y,1.)/9.8*2.1+.12;
    if(length(p)>length(v)*life+1.)return 0.;
    for(int i=0;i<n;i++){
        float rate=fxRate(1./(life*(.8+.5*hash(float(i)*1.7+seed)))),c=t*rate+hash(float(i)+seed*9.),k=floor(c),f=c-k;
        if(FXLOOP>0.)k=mod(k,round(rate*FXLOOP));
        vec2 r=hash2(vec2(float(i)+k*13.7,seed)),r2=hash2(vec2(float(i)+k*7.1+.5,seed+4.));
        float surge=.62+.55*fxWander((t*rate-f)/rate,1.6,seed+3.);        // it comes in slaps
        vec2 u=rot((r.x-.5)*2.2*wild)*v*(.45+.75*r.y)*surge;
        float a=f/rate,b=max(a-.055,0.);
        vec2 q=u*a-vec2(0,4.9*a*a),q2=u*b-vec2(0,4.9*b*b);
        float w=max(size*(.25+.75*r2.x*r2.x)*(1.-.5*f),px*.70);
        g=max(g,fxDrop(p,q,q2,w,px)*step(q.y,1e3));
    }
    return g;
}
// Water running off an edge, from x 0 to w along y 0, for fall metres. Threads
// at the lip, beads further down because the water is speeding up. n strands.
// wet 1 is a sheet coming off, .3 the last of it.
float fxPour(vec2 p,float px,float t,float w,float fall,float wet,int n,float seed){
    if(p.y>px||p.y<-fall||p.x<-.1*w-px*3.||p.x>w*1.1+px*3.)return 0.;
    float y=max(-p.y,0.),tau=sqrt(2.*y/9.8),g=0.;
    for(int i=0;i<n;i++){
        vec2 r=hash2(vec2(float(i)+.5,seed)),r2=hash2(vec2(float(i)+40.5,seed));
        float x=(float(i)+.15+.7*r.x)/float(n)*w+(r2.x-.5)*.10*tau,rate=5.+5.*r.y;
        float e=fxRise(vec2(.5,tau*rate),rate,t,seed+float(i)*1.3)+.35*(fxRise(vec2(.5,tau*.9),.9,t,seed+float(i)*2.1)-.5);
        float need=mix(.95-1.15*wet,.80-.35*wet,sat(y/fall*1.5));
        float on=smoothstep(need,need+.08,e);
        float d=abs(p.x-x)-px*min(.25+4.5*max(e-need,0.),.52+.60*r2.y*wet)*(1.-.25*y/fall);
        g=max(g,on*fxIn(d,px));
    }
    return g*step(p.y,0.);
}
// Rings on the water plane from a drop at the origin (pass world xz). size is
// how far they get in dur seconds. Broken arcs, brightest towards the light l.
float fxRings(vec2 x,float px,float age,float dur,float size,vec2 l,float seed){
    float f=age/dur;if(f<=0.||f>=1.)return 0.;
    float r=length(x),g=0.;vec2 n=x/(r+1e-4);float a=atan(x.y,x.x);
    r*=1.+.05*(noise(vec2(a*2.,seed))-.5);
    for(int i=0;i<3;i++){
        float R=size*(1.-pow(1.-f,1.8))*(1.-.27*float(i)),w=px*(1.5-.25*float(i))*(1.-.4*f);
        if(R<px)continue;
        float gap=noise(vec2(a*3.2+float(i)*5.,seed+f*1.5))+.45*dot(n,normalize(l));
        g=max(g,fxIn(abs(r-R)-w,px)*smoothstep(.18+.5*f,.30+.5*f,gap));
    }
    return g;
}

// ---- light you can see -------------------------------------------------
// How much of a lamp behind an opening reaches the point p. c is the middle of
// the sill, n points out of the door, half and high size the opening.
float fxThrough(vec3 p,vec3 c,vec3 n,float halfw,float high,vec3 lamp){
    vec3 r=normalize(cross(vec3(0,1,0),n));float dp=dot(p-c,n),dl=dot(lamp-c,n);
    if(dp<0.)return 0.;
    vec3 q=lamp+(p-lamp)*(-dl)/(dp-dl)-c;float s=.012+.02*dp/(1.-dl);
    return smoothstep(s,-s,max(abs(dot(q,r))-halfw,max(q.y-high,-q.y-.05)));
}
// The same light hanging in dusty air along a view ray, 0..1.
float fxBeam(vec3 ro,vec3 rd,float tmax,vec3 c,vec3 n,float halfw,float high,vec3 lamp,float dust,float t){
    float g=0.,far=min(tmax,length(c-ro)+3.),dt=far/44.;
    for(int i=0;i<44;i++){
        vec3 p=ro+rd*(float(i)+.5)*dt;float v=fxThrough(p,c,n,halfw,high,lamp);if(v<=0.)continue;
        float d=length(p-lamp),m=fxRise(vec2(p.x*1.1+p.z*.7,p.y*1.6),.18,t,2.);
        g+=v*(.35+1.3*m)/(1.+d*d*.10)*dt;
    }
    return sat(g*dust);
}
// Shafts through a forest canopy from a light at `at` (it can be off screen).
// Whole bars of light, each with its own length. n around 5..12.
float fxGodRays(vec2 uv,vec2 at,float n,float len,float t,float seed){
    vec2 d=uv-at;float a=atan(d.x,-d.y),r=length(d);
    float w=.62*fxRise(vec2(a*n+50.,0.),.16,t,seed)+.38*fxRise(vec2(a*n*2.7+50.,.5),.23,t,seed+2.);
    float own=len*(.45+1.1*fxRise(vec2(a*n*.9+50.,0.),.10,t,seed+4.)),e=r/own;
    float cut=.47+.22*e*e*e;                                     // each bar narrows to a point
    return smoothstep(cut,cut+.05,w)*step(e,1.25)*smoothstep(.0,.05,r);
}
// Sunlight standing in water. The surface is at y=top, shafts lean by slant
// and wander with the swell.
float fxDeepLight(vec2 uv,float top,float slant,float depth,float t,float seed){
    float y=top-uv.y;if(y<0.)return 0.;
    float x=(uv.x-slant*y)/(1.+.35*y);
    x+=.05*sin(x*5.+t*TAU*fxRate(.11))+.03*sin(x*11.-t*TAU*fxRate(.18));
    float w=.52*fxRise(vec2(x*6.5+50.,0.),.35,t,seed)+.48*fxRise(vec2(x*15.+50.,.5),.5,t,seed+2.);
    float own=depth*(.45+1.1*fxRise(vec2(x*3.1+50.,0.),.25,t,seed+4.)),e=y/own;
    float cut=.52+.20*e*e;
    return smoothstep(cut,cut+.05,w)*step(e,1.3);
}
// The underside of the surface: a silver net that stretches towards the lens.
// q.x across, q.y metres away from us along it.
float fxCaustics(vec2 q,float t){
    q+=.35*vec2(noise(q*.9+t*.5),noise(q*.9+9.-t*.45));
    float a=1.-abs(2.*noise(q*1.5+vec2(t*.35,-t*.2))-1.),b=1.-abs(2.*noise(q*1.9+vec2(-t*.3,t*.28)+17.)-1.);
    return smoothstep(.62,.92,min(a,b)*.55+max(a,b)*.45);
}
// Dust or midges turning over in a beam. Multiply by the beam. dens .1 to .3,
// a dozen in the frame at most. More than that is a screen of dots.
float fxMotes(vec2 uv,float t,float dens,float seed){
    float g=0.,gap=PIX*6.;vec2 q=uv/gap+vec2(.25*t,.12*t);vec2 I=floor(q);
    for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
        vec2 c=I+vec2(x,y),r=hash2(c+seed*13.);if(hash(c+seed*3.)>dens)continue;
        vec2 o=c+.5+.38*vec2(sin(t*(.5+r.x)+r.y*20.),cos(t*(.4+.6*r.y)+r.x*20.));
        g=max(g,sat(.5-(length(q-o)*gap-PIX*.62)/(PIX*.3))*step(-.25,sin(t*(1.1+r.x*1.3)+r.y*30.)));
    }
    return g;
}

// ---- in the camera and in the lab --------------------------------------
// Iris out on a point. k 0 is open, 1 is closed. Multiply INK by it.
float fxIris(vec2 uv,vec2 at,float k,float seed){
    vec2 d=uv-at;float a=atan(d.y,d.x),R=1.75*pow(1.-sat(k),1.25);
    float r=length(d)*(1.+.05*(noise(vec2(a*2.5+seed,k*3.))-.5)+.03*(noise(vec2(a*9.+seed,k*4.))-.5));
    return fxIn(r-R+PIX*.5*step(1.,k),PIX)*step(k,.999);
}
// Ink bleeds in from the edges and closes over the picture. 1 where the
// picture is still dry. Leaves `keep` for last, so put that on the lit window.
float fxInkFade(vec2 uv,vec2 keep,float k,float seed){
    if(k<=0.)return 1.;
    float d=length((uv-keep)*vec2(.80,1.15));                    // 0 where it dries last
    vec2 q=uv*3.1+seed*4.7;q+=.8*vec2(noise(q*1.3),noise(q*1.3+6.));
    float vein=ridged(q,4),blot=fbm(q*.8+3.,3);
    float when=1.08-d*.74-.55*(vein-.35)-.34*(blot-.5);          // the k at which the ink gets here
    return sat(.5+(when*.92+.04-k*1.05)*28.)*step(k,.999);
}
// A flash frame. Everything that had any light in it burns out, true black
// stays. k is flash(). fxNegative is the same thing with the print reversed.
float fxFlashFrame(float ink,float k){return mix(ink,smoothstep(.02,.07,ink)*1.1,sat(k*1.6));}
float fxNegative(float ink,float k){return mix(ink,1.-ink,step(.5,k));}

// ---- cloth in a wind ---------------------------------------------------
// A strip nailed at the origin and streaming towards +x. w is its width at the
// nail, wind 0 hangs it, 1 snaps it flat. Folds run down it as black and white.
vec2 fxRag(vec2 p,float px,float t,float len,float w,float wind,float seed){
    if(length(p)>len*1.25+w)return vec2(0);
    float droop=(1.-wind)*1.5;p=rot(-droop*.85)*p;                // swing the whole strip down
    float u=p.x/len;if(u<-.03||u>1.1)return vec2(0);
    float sp=1.2+2.2*wind,A=len*(.06+.085*wind)*pow(sat(u),.8);
    float ph=u*(5.2+2.*wind)-t*TAU*fxRate(sp*.58)+seed;
    float ph2=u*(9.9+3.8*wind)-t*TAU*fxRate(sp*1.1)+seed*1.9,ph3=u*(6.8+2.6*wind)-t*TAU*fxRate(sp*.75)+seed*1.3;
    float y=p.y+droop*.15*len*u*u-A*(sin(ph)+.45*sin(ph2+1.3+.6*sin(t*TAU*fxRate(.33))));
    float hw=w*.5*(1.-.45*u*u+.12*sin(ph3+2.))*(.85+.3*noise(vec2(u*7.,seed+step(0.,y)*3.)));
    float v=y/hw;
    // the end is torn into tongues, the slits run back a third of the way
    float fray=noise(vec2(v*2.6+seed*3.,1.))*.6+noise(vec2(v*6.+seed,4.))*.4;
    float d=max(abs(y)-hw,(u-(.40+1.0*fray+.03*sin(ph*2.+v*3.)))*len*.3);
    float cover=fxIn(d-FXKEY*px,px);
    float slope=cos(ph+v*.55)+.35*cos(ph2+1.3-v*.9);          // the fold leans across the strip
    float tone=smoothstep(-.86,-.55,slope+.5*(noise(vec2(u*16.,v*2.5+seed))-.5))*fxIn(d+px*.2,px);
    return vec2(tone,cover);
}
// Torn canvas: tatters along an edge from the origin to x=w, all in one gale.
vec2 fxTatters(vec2 p,float px,float t,float w,float len,float wind,float seed){
    vec2 o=vec2(0);float keep=FXKEY;
    for(int i=0;i<5;i++){
        vec2 r=hash2(vec2(float(i)+.5,seed));FXKEY=i==0?keep:max(keep,1.1);
        vec2 e=fxRag(p-vec2((float(i)+.5)/5.*w,.0),px,t+r.x*3.,len*(.55+.7*r.y),w*.30,wind*(.75+.35*r.x),seed+float(i)*1.9);
        o=mix(o,e,e.y);o.y=max(o.y,e.y);
    }
    FXKEY=keep;return o;
}
// The same strip as a solid for the set. Nailed along x=0 from y 0 down to -w,
// streaming towards +x with the folds in z.
void fxStrip(vec3 p,float t,float len,float w,float wind,float seed){
    float b=sdBox(p-vec3(len*.5,-w*.5-.2*len*(1.-wind),0),vec3(len*.55,w*.6+.3*len*(1.-wind),len*.22));
    if(b>.4){put(b,FX_RAG,p);return;}
    float u=p.x/len,s=sat(u),ph=s*7.-t*TAU*fxRate(1.1+1.4*wind)+seed;
    float y=p.y+(1.-wind)*.55*len*s*s-.05*len*s*sin(ph+1.);
    float z=p.z-len*.13*pow(s,.8)*(sin(ph+y/w*.8)+.4*sin(ph*2.+1.-y/w*1.4));
    float fray=noise(vec2(y/w*5.+seed*3.,1.));
    float d=max(abs(z)-.012,max(max(y,-y-w*(1.-.15*u)),max(p.x-len*(.68+.42*fray),-p.x)));
    put(d*.55,FX_RAG,vec3(p.x,y,z));
}
