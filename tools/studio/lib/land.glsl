// LAND. Mountains, plain, water, rock, trees and grass.
//
// Everything prints as solid black and solid white. Decide the sky first: snow
// wants a black sky or a cloud behind its dark side, black trees and rock want a
// white one. All paint functions return tone for INK, already near 0 or 1.
// Pulls in march.glsl by itself. Materials 70 to 79 (77 and 78 are nature.glsl).
//
// BACKDROPS march on their own and need nothing in scene().
//   mountains(ro,rd,l,PEAKS|HOOD,mist,rim,t)  tone, distance in t (km). Give it a
//       camera in kilometres: c.ro*.001+vec3(0,.35,0) for true scale, c.ro*.02 if a
//       crane should shift the ranks. Best light vec3(-.9,.42,-.12), low and from
//       the side. From behind (l.z>.3) only the rims and a few slots are left.
//   summit(PEAKS|HOOD,i)      where a peak is, to hang spindrift() or a moon on
//   reachPrairie, prairieNormal, paintPrairie, cloudshade   the rolling plain
//   reachWater, lightroad, ripple, undersurface, caustics   flat water
// SETS go in scene() and are lit by you with march(), normal(), shadow().
//   put(p.y-prairie(p.xz),SOD,p)            paintPrairie
//   put((p.y-rapids(p.xz,1.))*.55,RAPID,p)  paintRapids, and spray() on top
//   chimney(p) independence(p) gorge(p) crag(p)   paintRock
//       Take normals at about .7 of footprint(t), start shadows two pixels out.
//       Silhouettes hold with no light at all: chimney against a sun of radius
//       .4 is the picture. RIM=1. with key towards the sun draws a clean skyline on
//       chimney and independence; on gorge and crag it breaks into dashes, so give
//       those two a side light instead.
// PICTURE PLANE, root at (0,0), sizes in uv, return coverage unless noted.
//   spruce stand forest tree grass grasslit seedheads reeds landBars
//
// A film that brings its own height field still may: define `float ground(vec2)`
// and GROUND before the include for reachGround, groundNormal and groundShadow.
#include "march.glsl"

// Height with slope-damped octaves, so valleys stay smooth and crests stay
// broken, like ground that water has worked on. Returns height, d/dx, d/dz.
vec3 noised(vec2 x){
    vec2 p=floor(x),w=fract(x);
    vec2 u=w*w*w*(w*(w*6.-15.)+10.),du=30.*w*w*(w*(w-2.)+1.);
    float a=hash(p),b=hash(p+vec2(1,0)),c=hash(p+vec2(0,1)),d=hash(p+vec2(1,1));
    float k1=b-a,k2=c-a,k4=a-b-c+d;
    return vec3(-1.+2.*(a+k1*u.x+k2*u.y+k4*u.x*u.y),2.*du*vec2(k1+k4*u.y,k2+k4*u.x));
}
float erode(vec2 p,int n){
    float a=0.,b=1.;vec2 d=vec2(0);
    for(int i=0;i<n;i++){vec3 k=noised(p);d+=k.yz;a+=b*k.x/(1.+dot(d,d));b*=.5;p=M2*p*2.;}
    return a;
}
// March a height field `ground(xz)` that the film defines before including this.
#ifdef GROUND
float reachGround(vec3 ro,vec3 rd,float tmin,float tmax){
    float t=tmin,lh=0.,ly=0.,dt=.01*t;
    for(int i=0;i<260&&t<tmax;i++){
        vec3 p=ro+rd*t;float h=ground(p.xz);
        if(p.y<h){return t-dt+dt*(lh-ly)/(p.y-ly-h+lh);}
        dt=max(.012*t,.34*(p.y-h));lh=h;ly=p.y;t+=dt;
    }
    return -1.;
}
vec3 groundNormal(vec2 p,float e){
    return normalize(vec3(ground(p-vec2(e,0))-ground(p+vec2(e,0)),2.*e,ground(p-vec2(0,e))-ground(p+vec2(0,e))));
}
float groundShadow(vec3 p,vec3 l,float reach){
    float r=1.,t=reach*.006;
    for(int i=0;i<40;i++){vec3 q=p+l*t;float h=q.y-ground(q.xz);r=min(r,14.*h/t);if(r<.01||t>reach)break;t+=max(h*.6,reach*.012);}
    return sat(r);
}
#endif

// ---- mountains ---------------------------------------------------------
// Water has cut the gullies, wind has loaded one side. Units are kilometres,
// so hand in a camera of its own: mountains(c.ro*.001+vec3(0,.3,0),rd,...).
// PEAKS is the great wall: summits near z=6..7, black foothills at z=4, the
// open side towards -z, about 14 km wide. HOOD is one volcano on the origin.
const int PEAKS=0,HOOD=1;
const vec4 HORNS[13]=vec4[13](                         // x, z, height, reach
    vec4(1.0,6.2,3.9,2.5),vec4(-1.5,7.0,3.1,2.1),vec4(-3.7,6.4,3.3,2.2),vec4(3.6,7.0,3.2,2.2),vec4(6.1,6.5,3.3,2.2),
    vec4(-6.3,7.0,3.0,2.1),vec4(-.55,5.1,1.7,1.6),vec4(2.6,5.0,1.6,1.6),vec4(-2.7,4.2,.95,1.6),vec4(.9,3.7,.66,1.4),
    vec4(3.7,3.9,1.05,1.5),vec4(-5.1,4.4,1.15,1.7),vec4(5.9,4.2,.9,1.7));
// Stripes that always run downhill. dir is the slope turned a quarter.
vec3 landGully(vec2 p,vec2 dir){
    vec2 ip=floor(p),fp=p-ip;vec3 v=vec3(0);float wt=0.;
    for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
        vec2 o=vec2(i,j),pp=fp-o-hash2(ip+o)*.9-.05;
        float w=exp(-dot(pp,pp)*3.2),m=dot(pp,dir)*TAU;
        v+=vec3(cos(m),-sin(m)*dir)*w;wt+=w;
    }
    return v/max(wt,1e-4);
}
// A horn. Aretes run out from the summit and leave hollow cirques between them.
float landTip;                                         // distance to the nearest summit
float landHorn(vec2 p,vec2 at,float H,float R,float arms,float ph){
    vec2 q=p-at;float d=length(q),a=atan(q.y,q.x);landTip=min(landTip,d);
    float r=R*(1.+smoothstep(.0,.5,d)*(.34*cos(a*arms+ph)+.16*cos(a*(arms-1.)+ph*2.3)));
    return H*exp(-1.45*d/r-.25*d*d);
}
float landBase(vec2 p,int kind){
    float h;vec2 w=p+.46*(vec2(noise(p*.95+3.),noise(p*.95+37.))-.5);
    if(kind==HOOD){
        h=landHorn(w,vec2(0),3.45,4.3,5.,.7);
        h=smax(h,landHorn(w,vec2(.46,-.2),2.7,2.6,3.,2.),.10);    // the shoulder
        h=smax(h,landHorn(w,vec2(-.9,-.5),1.75,2.6,4.,1.),.10);
        h=smax(h,.52*fbm(p*.55+9.,3),.15);
    }else{
        h=.08*noise(p*1.3);
        for(int i=0;i<13;i++){
            vec4 k=HORNS[i];if(len2(w-k.xy)>10.)continue;
            h=smax(h,landHorn(w,k.xy,k.z,k.w,3.+float(i&1),float(i)*2.4+.9),.12);
        }
    }
    h-=.22;h+=.34*(ridged(p*.8+3.,2)-.4)*smoothstep(.2,1.2,h)*smoothstep(3.6,2.2,h);
    return smax(h,.02+.05*noise(p*2.),.12);
}
// n octaves of gullies. None narrower than the panel can hold: px is a pixel in km.
float massif(vec2 p,int kind,int n,float px){
    p+=.14*(vec2(noise(p*2.3+5.),noise(p*2.3+81.))-.5);
    landTip=9.;
    float h=landBase(p,kind);const float e=.012;
    float f=kind==HOOD?1.5:.95,a=kind==HOOD?.40:.32,up=smoothstep(.0,1.,h)*smoothstep(.02,.45,landTip);
    if(up<=0.)return h;
    vec2 g=(vec2(landBase(p+vec2(e,0),kind),landBase(p+vec2(0,e),kind))-h)/e;
    for(int i=0;i<n;i++){
        float fine=smoothstep(5.,10.,1./(f*px));if(fine<=0.)break;
        vec2 d=vec2(g.y,-g.x);d*=1.2/(.35+length(d));
        vec3 k=landGully(p*f+float(i)*7.3,d);
        h+=a*up*fine*(k.x-.2);g+=a*f*k.yz*up*fine*1.3;
        a*=.40;f*=2.2;
    }
    return h;
}
// Where a summit really is, in km, after the wind and water have moved it. i is
// the row of HORNS (0 is the king); HOOD has only one. Hang spindrift() on it.
vec3 summit(int kind,int i){
    vec2 at=kind==HOOD?vec2(0):HORNS[i].xy,p=at;
    for(int k=0;k<8;k++){
        vec2 a=p+.14*(vec2(noise(p*2.3+5.),noise(p*2.3+81.))-.5),w=a+.46*(vec2(noise(a*.95+3.),noise(a*.95+37.))-.5);
        p+=at-w;
    }
    return vec3(p.x,massif(p,kind,2,.02),p.y);
}
// Spruce tips along every black crest, always a few pixels tall.
float landFirs(vec3 p,float h,float t){
    float s=exp2(ceil(log2(footprint(t)*2.)));
    vec2 q=p.xz/s,i=floor(q),f=q-i,r=hash2(i);
    return s*1.6*(.35+r.x)*max(0.,1.-length(f-.3-.4*r)*2.2)*smoothstep(1.05,.8,h)*smoothstep(.17,.24,h)*smoothstep(1.2,2.5,t);
}
float reachPeaks(vec3 ro,vec3 rd,int kind,float tmin,float tmax){
    float t=tmin,a=tmin;
    if(ro.y>4.&&rd.y<0.)t=max(t,(4.-ro.y)/rd.y);
    for(int i=0;i<240&&t<tmax;i++){
        vec3 p=ro+rd*t;if(p.y>4.&&rd.y>0.)break;
        float h=massif(p.xz,kind,2,footprint(t));h+=landFirs(p,h,t);
        if(p.y<h){
            for(int j=0;j<7;j++){float m=(a+t)*.5;p=ro+rd*m;h=massif(p.xz,kind,2,footprint(m));h+=landFirs(p,h,m);if(p.y<h)t=m;else a=m;}
            return t;
        }
        a=t;t+=max(.003*t,.36*(p.y-h));
    }
    return -1.;
}
vec3 peakNormal(vec2 p,int kind,float px){
    float e=px*.8;
    return normalize(vec3(massif(p-vec2(e,0),kind,3,px)-massif(p+vec2(e,0),kind,3,px),2.*e,massif(p-vec2(0,e),kind,3,px)-massif(p+vec2(0,e),kind,3,px)));
}
float peakShadow(vec3 p,vec3 l,int kind){
    float t=.08;
    for(int i=0;i<30;i++){vec3 q=p+l*t;float h=q.y-massif(q.xz,kind,1,.02);if(h<0.)return 0.;if(q.y>4.)break;t+=max(h*.7,.05);}
    return 1.;
}
// Returns tone and leaves the distance in km in t (-1 is sky). Snow faces that
// look at the light are white, everything else is black.
// mist 0..2 fills the valleys with white, rim>0 draws the shadowed skyline that
// many pixels wide so a black slope still stands against a black sky.
float mountains(vec3 ro,vec3 rd,vec3 l,int kind,float mist,float rim,out float t){
    t=reachPeaks(ro,rd,kind,.05,18.);if(t<0.)return 0.;
    vec3 p=ro+rd*t;float px=footprint(t);
    float ground=massif(p.xz,kind,2,px);
    vec3 n=peakNormal(p.xz,kind,px*1.5);
    float lam=dot(n,l)*1.1+.20;
    if(lam>.4)lam*=peakShadow(p+vec3(0,.02,0),l,kind);
    float line=kind==HOOD?1.0:.9;
    float snow=smoothstep(-.02,.02,p.y-line+.75*(noise(p.xz*1.4)-.5)+.8*(n.y-.6));
    float v=lam*snow*step(p.y-ground,px*1.5);
    if(rim>0.&&v<.5&&p.y>line*.8){
        vec3 r=normalize(cross(vec3(0,1,0),rd)),u=cross(rd,r);
        float side=dot(l,r)>0.?-1.:1.;
        if(reachPeaks(ro,normalize(rd+(r*side+u*.7)*rim*PIX/FOC*.8),kind,t,t+.6)<0.)v=1.;
    }
    // Mist lies in the valleys. Integrated along the ray, so the ranks separate.
    float hh=.10,y0=ro.y/hh,y1=ground/hh+1.6*noise(vec2(p.x*.9+T*.06,p.z*.5));
    float fog=mist*t*abs(exp(-y0)-exp(-y1))/max(abs(y1-y0),1e-3);
    return max(v,1.-exp(-3.*fog));
}

// Grass along a crest, a pixel or three tall wherever you look at it from.
float landTuft(vec2 p,float t){
    float s=exp2(ceil(log2(footprint(t)*1.5)));
    vec2 q=p/s,i=floor(q),f=q-i,r=hash2(i);
    return s*(.3+1.9*r.x*r.x)*smoothstep(.42,.75,noise(p*.4))*max(0.,1.-length(f-.3-.4*r.yx)*2.2)*smoothstep(34.,9.,t);
}

// ---- prairie -----------------------------------------------------------
// The trail runs along x at z=0 and stays level there, so wagons and people
// can stand on y=0. Away from it the ground rolls in long swells.
const int SOD=70,SPIRE=71,DOME=72,BASALT=73,CRAG=74,RAPID=75,FIR=76;
float RUTS=1.;                                         // 0 leaves the ruts out
float trail(float x){return 7.*sin(x*.031)*smoothstep(9.,70.,abs(x));}   // where the ruts wander
float prairie(vec2 p){
    float off=abs(p.y-trail(p.x));
    float roll=2.9*(fbm(p*.021+4.7,2)-.42)+.8*(noise(p*.071+9.)-.5);
    float h=roll*smoothstep(2.5,26.,off)*(1.+min(off,160.)*.010);
    float rut=abs(off-.76);
    return h-.09*RUTS*smoothstep(.20,.05,rut)+.03*noise(p*.8)*smoothstep(1.,3.,off);
}
// Long rises that lift the far horizon off the ruler.
float landRise(vec2 p,float t){return 26.*smoothstep(120.,700.,t)*(noise(p*vec2(.0045,.002)+3.3)-.35);}
// For backdrops: the plain on its own, out to any distance. Returns metres or -1.
float reachPrairie(vec3 ro,vec3 rd,float tmin,float tmax){
    float t=tmin,a=tmin;
    for(int i=0;i<200&&t<tmax;i++){
        vec3 p=ro+rd*t;if(rd.y>=0.&&p.y>32.)break;
        float h=prairie(p.xz)+landTuft(p.xz,t)+landRise(p.xz,t);
        if(p.y<h){
            for(int j=0;j<7;j++){float m=(a+t)*.5;p=ro+rd*m;if(p.y<prairie(p.xz)+landTuft(p.xz,m)+landRise(p.xz,m))t=m;else a=m;}
            return t;
        }
        a=t;t+=max(.004*t,.5*(p.y-h));
    }
    return -1.;
}
vec3 prairieNormal(vec2 p,float px){
    float e=.25+px*2.;
    return normalize(vec3(prairie(p-vec2(e,0))-prairie(p+vec2(e,0)),2.*e,prairie(p-vec2(0,e))-prairie(p+vec2(0,e))));
}
// Shadows of clouds sliding over the plain. 1 is sun, 0 is shade. cover about
// .5, size in metres, wind in metres a second.
float cloudshade(vec2 p,float cover,float size,vec2 wind){
    vec2 q=(p-wind*T)/size;return smoothstep(-.03,.03,fbm(q+3.1,3)+.06*noise(q*9.)-cover);
}
// Ground is judged against level. amb above 0 gives a white plain with black
// hollows, below 0 a black plain whose crests catch the light. .12 and -.12
// are plenty. Uses Q as world space.
float paintPrairie(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    vec2 p=Q.xz;float off=abs(p.y-trail(p.x));
    float tilt=dot(n,l)-l.y*n.y;
    float b=strokes(vec2(p.x+p.y*.3,p.y),px*2.,2.2,6.);
    float v=dry((.5+amb+3.2*tilt)*sh,b,.9);
    float rut=RUTS*smoothstep(max(.19,px*1.4),max(.13,px*1.),abs(off-.76+.09*(noise(p.x*.7)-.5)));
    return amb>0.?v*(1.-rut*step(abs(p.x),120.)):max(v,rut*sh*step(abs(p.x),120.));
}

// ---- rock --------------------------------------------------------------
// Chimney Rock. Metres, 92 high, a clay apron 200 across, stands on y=0. Same
// from any side, but the spire leans a little towards +x.
void chimney(vec3 p){
    float bound=max(length(p.xz)-150.,p.y-100.);
    if(bound>12.){put(bound,SPIRE,p);return;}
    vec3 q=p;q.x-=max(p.y-45.,0.)*.055;
    float a=atan(q.z,q.x),r=length(q.xz),y=max(p.y,0.);
    // The apron. Rain has cut it into fins that spread as they fall.
    float u=sat(y/57.),low=1.-u;
    float R=8.+100.*pow(low,2.3)+7.*low;
    float aw=a+.20*noise(vec2(a*2.+20.,y*.05))+.10*sin(a*3.+1.);
    float fin=abs(fract(aw/TAU*11.)-.5)*2.,fin2=abs(fract(aw/TAU*27.+.3)-.5)*2.;
    R*=1.+(.34*(fin-.5)+.12*(fin2-.5))*smoothstep(.0,.35,low);
    R+=2.2*(fract(y/11.+.3*noise(a*2.))-.5)*smoothstep(.7,.3,low);     // ledges near the neck
    R+=5.*max(-p.y,0.);float d=smax((r-R)*.42,p.y-56.,3.);
    // The spire. Blocky, chipped, broken off at a slant.
    vec2 b=rot(.5+y*.004)*q.xz;
    float w=8.2-.055*(y-45.)+1.5*(noise(vec2(y*.16,3.))-.5)+1.2*step(.5,fract(y*.09));
    float s=pow(pow(abs(b.x),3.4)+pow(abs(b.y)*1.12,3.4),1./3.4)-w+1.6*(noise(vec3(b*.22,y*.11))-.5);
    s=smax(s,y-90.-b.x*.42+2.*noise(b*.3),2.);
    put(smin(d,s*.6,5.),SPIRE,p);
}
// Independence Rock, a granite whale. Metres, 180 long on x, 100 deep, 30
// high, higher towards -x. domeHeight says where to stand on it.
float domeHeight(vec2 p){
    vec2 q=p+9.*(vec2(noise(p*.03),noise(p*.03+40.))-.5);
    float e=pow(abs(q.x-4.)/88.,2.3)+pow(abs(q.y)/50.,2.2);
    float h=29.*pow(max(1.-e,0.),.62);
    h*=.90+.20*smoothstep(50.,-30.,q.x);                          // the head is higher than the tail
    float skin=noise(q*.045+3.);h-=3.4*smoothstep(.52,.56,skin)*smoothstep(4.,16.,h);   // a shed slab
    return h+1.6*(noise(q*.09)-.5)*smoothstep(1.,8.,h);
}
void independence(vec3 p){
    float bound=sdBox(p-vec3(5,12,0),vec3(108,18,62));
    if(bound>8.){put(bound,DOME,p);return;}
    put((p.y-domeHeight(p.xz))*.42,DOME,p);
    // Boulders that rolled off it.
    for(int i=0;i<6;i++){
        vec2 h=hash2(vec2(float(i),3.));float r=1.6+3.*h.y;
        vec3 c=vec3(-88.+176.*h.x,r*.35,-50.-9.*hash(float(i)+.5)+20.*pow(abs(h.x*2.-1.),3.));
        meld(sdEll(p-c,vec3(r*1.3,r,r*1.1))+.7*(noise(p*.5)-.5),DOME,p,1.);
    }
}
// The Columbia. The river runs along x at y=0, walls of basalt columns stand
// 60 to 90 m off on both sides, in tiers, 190 m high. Fir on every ledge.
float gorgeMid(float x){return 34.*sin(x*.0085)+12.*sin(x*.021+2.);}
void gorge(vec3 p){
    float mid=gorgeMid(p.x),z=p.z-mid,s=z<0.?-1.:1.;z=abs(z);
    if(p.y>215.){put(p.y-200.,BASALT,p);return;}
    float base=62.+16.*noise(vec2(p.x*.011,s*7.));
    if(base-z>40.){put((base-z)*.6-18.,BASALT,p);return;}
    float top=150.+60.*noise(vec2(p.x*.009+3.,s*5.));
    // Three tiers, each set back behind a ledge.
    float yy=p.y+14.*noise(vec2(p.x*.02,s*3.)),tier=floor(yy/58.),f=yy/58.-tier;
    float set=11.*(tier+smoothstep(.86,1.,f));
    // Columns in bundles. Every tier breaks differently.
    float cx=p.x/7.5+tier*3.7,ci=floor(cx),cf=cx-ci;
    float k0=hash(vec2(ci,tier*7.+s)),k1=hash(vec2(ci+1.,tier*7.+s));
    float col=7.*mix(k0,k1,smoothstep(.86,1.,cf))+2.2*sqrt(max(0.,1.-pow(cf*2.-1.,2.)))*-1.;
    float face=base+set+col+12.*noise(vec2(p.x*.03,tier+s*2.));
    float talus=base+4.+max(0.,p.y)*1.15+9.*noise(p.xz*.06);          // scree at the foot
    float wall=max(face-z,p.y-top);
    put(min(wall,(min(face,talus)-z)*.55)*.55,BASALT,p);
    // Fir along ledges and rim.
    float ledge=min(abs(f-.97)*58.,abs(p.y-top));
    if(wall<14.&&(ledge<13.||p.y<22.)){
        float g=5.5;vec2 c=floor(p.xz/g),h=hash2(c+s);vec2 q=p.xz-(c+.3+.4*h)*g;
        float foot=p.y>top-3.?top:p.y<24.?max(0.,(z-base)/1.15):(tier+(f>.5?1.:0.))*58.-14.*noise(vec2(p.x*.02,s*3.));
        float H=7.+9.*h.x;put(max((length(q)-(H-(p.y-foot))*.24)*.6,foot-2.-p.y),FIR,p);
    }
}
// A broken crest to cross. The way along x is level at y=0 and 2.4 m wide;
// rock shoulders up behind it (+z) and falls away in front.
// Broken plates standing at odd angles, one to a cell. Sharp arrises, flat faces.
float landShards(vec2 p,float cell,float seed){
    vec2 q=p/cell,ip=floor(q);float h=-9.;
    for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
        vec2 c=ip+vec2(i,j),k=hash2(c+seed),m=hash2(c+seed+7.7);
        vec2 r=rot(k.x*2.2-1.1)*(q-c-.2-.6*k);
        float slope=max(max(r.x*(1.1+m.x),-r.x*(2.6-m.x)),max(r.y*1.9,-r.y*(1.2+m.y)));
        h=max(h,.25+.85*m.y*m.x+.2*k.y-slope);
    }
    return h*cell;
}
float cragHeight(vec2 p){
    float z=p.y+.8*(noise(p.x*.23)-.5);
    float big=landShards(p,3.4,1.),small=landShards(p+3.,1.5,5.);
    float back=smoothstep(1.2,3.2,z)*(max(big*1.25,small)-.2)-.06*max(z-6.,0.)*z;
    float front=-max(-z-1.5,0.)*1.1+smoothstep(-1.4,-2.6,z)*max(big*1.1-.4,small*.8);
    return max(back+front,-9.)+.07*(noise(p*1.1)-.5);
}
void crag(vec3 p){put((p.y-cragHeight(p.xz))*.34,CRAG,p);}
// One paint for all of it. Rock is a white face or a black one; cracks are
// black cuts that run with the grain of each stone. amb lifts everything.
float paintRock(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    if(M==FIR)return 0.;
    float lam=dot(n,l),tilt=lam-l.y*n.y*.8,v;
    if(M==SPIRE){
        float a=atan(Q.z,Q.x);
        v=dry(.52+amb+1.5*tilt,strokes(vec2(Q.y,a*(12.+max(0.,50.-Q.y)*1.4)),px,3.,7.),.5);
    }else if(M==DOME){
        // Long cracks that follow the curve of the back.
        float c=abs(noise(Q.xz*vec2(.018,.06)+7.+.6*noise(Q.xz*.05))-.5);
        v=(.62+amb+1.2*tilt)*step(px*.0030+.012,c);
    }else if(M==BASALT)v=.30+amb+1.1*lam+.35*smoothstep(.55,.8,n.y);
    else v=max(.42+amb+1.4*tilt,smoothstep(.70,.86,n.y)*step(-.1,lam));      // wind leaves snow on top
    return v*(sh*.9+.1);
}

// ---- water -------------------------------------------------------------
// Bars of light lying flat on water. p is world xz turned so that x runs
// across the picture. px, pz: a pixel's size across and into the picture, so a
// bar stays about `lng` by `tall` pixels from the near bank to the far one.
// Two sheets slide over each other, so bars swell, part and close. 0..1.
float landBars(vec2 p,float px,float pz,float lng,float tall,float flow){
    float a=log2(max(px*lng,1e-4)),b=log2(max(pz*tall,1e-4)),n[2];
    vec2 s=exp2(floor(vec2(a,b)));float fa=fract(a),fb=fract(b);
    for(int k=0;k<2;k++){
        float sx=s.x*float(k+1);vec2 u=vec2(sx,s.y),w=vec2(sx,s.y*2.);
        vec2 m=vec2(flow*T,0),j=vec2(flow*.6*T,T*.35*sqrt(s.y));
        float c=.5*noise((p-m)/u+3.7)+.5*noise((p-j)/u*1.31+19.3);
        float d=.5*noise((p-m)/w+3.7)+.5*noise((p-j)/w*1.31+19.3);
        n[k]=mix(c,d,fb);
    }
    return sat((mix(n[0],n[1],fa)-.5)*1.9+.5);
}
// Hit of the still surface y=level. Returns distance or -1.
float reachWater(vec3 ro,vec3 rd,float level){return rd.y<-1e-4&&ro.y>level?(level-ro.y)/rd.y:-1.;}
// The road the sun or moon lays on calm water. l points at the light, `wide`
// is the half width of the road in radians (.12 moon, .25 low sun). Solid near
// the middle, then bars, then nothing. flow drifts them, metres a second.
float lightroad(vec3 ro,vec3 rd,vec3 p,vec3 l,float wide,float flow){
    vec2 f=normalize(l.xz),r=vec2(f.y,-f.x),d=p.xz-ro.xz;
    float t=length(p-ro),px=footprint(t),pz=px/max(-rd.y,.02);
    float az=atan(dot(d,r),dot(d,f))/wide;
    float b=landBars(vec2(dot(p.xz,r),dot(p.xz,f)),px,pz,15.,2.6,flow);
    return b+.38-.62*abs(az)-.06*smoothstep(8.,2.,t);
}
// How far a mirror image is pushed about, in uv. Add it to the picture-plane
// lookup of whatever stands on the far bank. Look roughly along z: the bars lie
// along world x.
vec2 ripple(vec3 ro,vec3 rd,vec3 p,float flow){
    float t=length(p-ro),px=footprint(t),pz=px/max(-rd.y,.02);
    float b=landBars(p.xz,px,pz,18.,2.6,flow)-.5;
    return vec2(b*.07,b*.05);
}
// White water, running towards +x. Standing waves hold their place while the
// river pours through them. put((p.y-rapids(p.xz,1.))*.55,RAPID,p). About 1 m
// from trough to crest at rough=1. Look across the flow: it is the long black
// and white strands riding up and over the waves that say speed.
vec2 landWave(vec2 p){                                           // height, 0..1 up the crest
    float ph=p.x*1.9+3.6*noise(p*vec2(.21,.42)+4.)+.9*sin(p.y*.8+1.);
    float s=.5+.5*sin(ph+.7*cos(ph)),amp=smoothstep(.30,.72,noise(p*vec2(.33,.62)+23.));
    s*=s*s;return vec2(s*(.12+.88*amp),s*amp);
}
float rapids(vec2 p,float rough){
    float run=noise(vec2(p.x*.8-T*2.6,p.y*1.2)),lip=noise(vec2(p.x*3.2-T*4.,p.y*3.4));
    vec2 w=landWave(p);
    return rough*(.85*w.x+.16*(run-.5)+.26*(lip-.3)*smoothstep(.5,.9,w.y)-.25);
}
float paintRapids(vec3 n,vec3 rd,vec3 l,float sh,float px,float amb){
    vec2 p=Q.xz;float w=landWave(p).y,fall=landWave(p-vec2(.42,.0)).y;
    float pz=px/max(.2,abs(dot(n,rd)));
    float comb=landBars(vec2(p.x-T*3.2,p.y),px,pz,24.,3.,0.);           // strands
    float rag=noise(vec2(p.x*2.6-T*3.4,p.y*3.4));
    float cap=(step(.70,w+.45*(rag-.5))+step(.72,fall+.9*(rag-.5)))*step(px,.2);
    return sat(comb-.20+amb+cap);
}
// Drops thrown off a crest at `at`, up to `size` high in uv. Set SPECK=1. where it lands.
float spray(vec2 uv,vec2 at,float size,float seed){
    float g=0.;
    for(int i=0;i<16;i++){
        float k=float(i),r=hash(k*7.1+seed*3.),period=.55+.5*r,u=fract(T/period+hash(k+seed)),c=floor(T/period+hash(k+seed));
        vec2 h=hash2(vec2(k+c*3.7,seed));
        vec2 v=vec2((h.x-.25)*1.5,1.6+.9*h.y)*size;
        vec2 q=at+vec2((hash(k+c+seed)-.5)*size*1.2,0)+v*u-vec2(0,2.4*size)*u*u;
        vec2 dir=normalize(v-vec2(0,4.8*size)*u);
        float rad=PIX*(.55+1.1*h.x*(1.-u));
        g=max(g,step(sdSeg(uv,q-dir*rad*.8,q+dir*rad*.8),rad));
    }
    return g;
}
// ---- under water ---------------------------------------------------------
// Net of light the ripples throw on the bed. Lines at least w pixels wide.
float caustics(vec2 p,float px,float w){
    vec2 q=p+.5*vec2(noise(p*.9+T*.35),noise(p*.9+31.-T*.3));
    float a=noise(q*1.1+T*.12),b=noise(q*1.3+vec2(17.,5.)-T*.14);
    float net=min(abs(a-.5),abs(b-.5)+.02);
    return step(net,.028+px*w*.35);
}
// The ceiling seen from below, y=0, camera under it. l points at the sun
// above. Silver plates that crowd together towards the light, black between.
float undersurface(vec3 ro,vec3 rd,vec3 l,out float t){
    t=-1.;if(rd.y<.01)return 0.;
    t=-ro.y/rd.y;vec3 p=ro+rd*t;if(t>90.)return 0.;
    float px=footprint(t),pz=px/rd.y;
    vec3 s=normalize(vec3(l.x,l.y*1.33+.2,l.z));                 // the sun looks higher from below
    float near=smoothstep(.72,.995,dot(rd,s));
    float b=landBars(p.xz+.4*sin(p.zx*1.3+T*.7),px,pz,12.,3.2,.25);
    return b-.17+.55*near;
}

// ---- grass and trees in the picture plane --------------------------------
// All of these take a point in uv-like units with the root at (0,0) and return
// 1 inside, 0 outside. Marks never get thinner than the panel can hold, so
// give heights in uv: a spruce wants h=.25 or more to show its boughs.

// A spruce in the picture plane. Root at (0,0), height h. Boughs droop in
// tiers with the sky between them, no two alike. gust 0..1 rocks the top.
float spruce(vec2 p,float h,float seed,float gust){
    float y=p.y/h;if(y<-.02||y>1.02)return 0.;
    float bend=gust*(.018+.03*(noise(T*.9+seed*5.)-.5))*y*y;
    float x=p.x/h+.014*sin(y*5.+seed*9.)-bend;
    if(abs(x)>.34)return 0.;
    float mn=PIX*.55/h;                                            // the thinnest mark, in tree units
    float g=step(abs(x),max(.014*(1.-y)+.003,mn*(1.-y*.6)));
    float n=clamp(h/PIX*.23,5.,12.);                                // tiers at least four pixels apart
    float side=x<0.?0.:1.,ax=abs(x);
    for(int k=-1;k<=2;k++){
        float i=floor(y*n)+float(k);
        vec2 r=hash2(vec2(i+side*47.,seed*13.1));
        float base=(i+.55+(r.x-.5)*.7)/n;
        if(base<.08||base>1.)continue;
        float reach=(1.-base*.97)*(.19+.12*r.y)*smoothstep(.0,.2,base+.05)+mn;
        float u=ax/reach;if(u>1.)continue;
        float drop=(.17+.05*r.x)*(1.-base*.75);
        float mid=base-drop*u+.45*drop*u*u*u;                     // down from the trunk, up at the tip
        float thick=max((.78/n)*(1.-u*.84)*(.6+.7*r.x)*(1.-base*.30),mn);          // solid at the trunk, open at the tips
        float hang=(.55/n)*noise(vec2(ax*h/PIX*.42+seed*7.,i))*(1.-u*.7); // hanging fronds
        g=max(g,step(mid-thick-hang,y)*step(y,mid+thick*.30));
    }
    return g;
}
float spruce(vec2 p,float h,float seed){return spruce(p,h,seed,.3);}
// A stand of spruces along a baseline. q.y=0 is the root line. n trees a unit.
float stand(vec2 q,float n,float h,float seed){
    if(q.y>h*1.15)return 0.;
    float g=step(q.y,h*.10);
    for(int j=-3;j<=3;j++){
        float i=floor(q.x*n)+float(j);vec2 r=hash2(vec2(i,seed));
        g=max(g,spruce(q-vec2((i+.5+(r.x-.5)*.9)/n,-.02*h*r.y),h*(.5+.6*r.y*r.y+.1*r.x),i*.731+seed));
    }
    return g;
}
// Ranks of forest standing in mist, for the shoulder of a valley. uv.y=0 is
// the foot of the picture. Slide pan with the camera: near ranks move fastest.
// lvl is the height in uv of the farthest crowns (.5 to .9). Returns tone, black trees and
// white mist; cover is 0 in the sky above them, which wants to be white: the
// farthest crowns are black. h is the height of the nearest trees.
float forest(vec2 uv,float pan,float lvl,float h0,float seed,out float cover){
    cover=0.;float v=0.;
    for(int k=2;k>=0;k--){
        float f=float(k),s=1./(1.+f*.75),h=h0*s;
        vec2 q=vec2(uv.x+pan*s+f*3.7,uv.y);
        float hill=.10*(noise(q.x*1.1+seed+f*9.)-.5)+.05*(noise(q.x*2.7+f*4.)-.5);
        float root=(lvl-.30)*pow(f/2.,.8)+hill*(.6+s)-.10*(1.-s)-(k==0?.10:.0);
        if(stand(q-vec2(0,root),4.3/h,h,seed+f*2.3)>.5||q.y<root){v=0.;cover=1.;}
        // Mist pooled among the trunks, drifting, with a long torn top edge.
        float top=root+h*(-.38+1.15*noise(vec2(q.x*1.7-T*.06,f*3.+seed))+.04*sin(q.x*7.+T*.25+f));
        if(k>0&&q.y<top){v=1.;cover=1.;}
    }
    return v;
}
// A broadleaf tree with real branching. h is the height in uv. kind 0 is an old
// cottonwood in leaf, 1 the same tree bare, 2 a dead snag. lean 0..1 is how
// hard a lifetime of wind has pushed it over towards +x (use -p.x for the
// other way). gust moves it now. Returns 1 inside.
// Light it by asking twice: rim = tree(p) && !tree(p+towards_light*1.3*PIX).
float tree(vec2 p,float h,int kind,float seed,float lean,float gust){
    vec2 q=p/h;if(q.y<-.06||q.y>1.25||abs(q.x)>1.0)return 0.;
    float mn=PIX*.42/h,d=9.,leaf=9.;
    int deep=kind==2?4:5;
    // Roots gripping the ground.
    d=min(d,sdLimb(q,vec2(-.10,-.03),vec2(0,.07),.012,.034));d=min(d,sdLimb(q,vec2(.12,-.03),vec2(.01,.06),.010,.030));
    int leaves=1<<deep;
    for(int i=0;i<leaves;i++){
        vec2 a=vec2(0,-.02);float ang=.10*lean+.05,len=.30,w=.044;int path=1;
        for(int k=0;k<=deep;k++){
            vec2 r=hash2(vec2(float(path),seed)),m=hash2(vec2(float(path)+51.,seed));
            // Every limb wanders, then bows to the wind.
            float sway=gust*.035*float(k)*sin(T*(1.3+.4*r.x)+float(path)*1.7+a.x*3.);
            float g=ang+(r.x-.5)*.35+sway;
            vec2 dir=vec2(sin(g),cos(g)),b=a+dir*len*(.55+.35*r.y),bend=vec2(dir.y,-dir.x)*(m.x-.5)*len*.5;
            float w2=w*(kind==2?.62:.70);
            vec2 mid=(a+b)*.5+bend*.5;
            if(i%(1<<(deep-k))==0){
                d=min(d,sdLimb(q,a,mid,max(w,mn),max((w+w2)*.5,mn)));d=min(d,sdLimb(q,mid,b,max((w+w2)*.5,mn),max(w2,mn)));
                if(kind==0&&k>=3){float R=(k==deep?.10:.085)*(.65+.7*m.y);vec2 e=(q-b-vec2(.01*sin(T*2.+float(path))*gust,.01))*vec2(.8,1.15);leaf=min(leaf,length(e)-R);}
            }
            if(k==deep)break;
            int bit=(i>>(deep-1-k))&1;
            float side=bit==0?-1.:1.,fork=mix(.30,.62,hash(vec2(float(path)+9.,seed)));
            ang=g+side*fork*(bit==0?.9:1.15)+lean*(.16+.05*float(k))*(1.-.4*sat(g));
            if(kind==2)ang+=.25*(m.x-.5);
            len*=mix(.66,.92,r.x)*(kind==2&&m.y>.75?.45:1.);w=w2*(bit==0?.95:.80);
            a=b;path=path*2+bit;
        }
    }
    if(kind==0){
        // Leaf in clumps, ragged at the edge, sky showing through.
        float rag=noise(q*h/PIX*.36+seed)-.5,hole=noise(q*h/PIX*.17+seed*3.+T*.12*gust);
        leaf+=.055*rag+.05*smoothstep(.60,.72,hole);
        d=min(d,leaf);
    }
    return step(d,0.);
}
// ---- grass ---------------------------------------------------------------
// Blades rooted on y=0: x along the ground, y up. h is the tallest blade, n
// blades per unit (10 to 24 reads best). bend leans the tips; gusts roll
// through from -x. Returns coverage.
float landBlades(vec2 p,float n,float h,float bend,float seed,out float tip){
    tip=0.;
    if(p.y>h*1.2||p.y<-.02)return p.y<0.?1.:0.;
    float g=0.;
    for(int k=0;k<3;k++){
        float s=seed+float(k)*13.7,cell=n*(1.+.21*float(k));
        float x=p.x+float(k)*.37/n;
        float gust=.30+.9*smoothstep(.35,.75,noise(vec2(x*1.6-T*1.1,s)))+.10*sin(T*5.+x*9.);
        for(int j=-4;j<=4;j++){
            float i=floor(x*cell)+float(j);vec2 r=hash2(vec2(i,s));
            float top=h*(.35+.75*r.x*r.x+.1*r.y),v=p.y/top;
            if(v>1.)continue;
            float lean=clamp((r.y-.5)*.8+gust*bend,-.8,.8)*top;
            float cx=(i+.5+(r.x-.5)*.8)/cell+lean*v*v;
            float w=max(.34/cell,PIX*1.1)*(1.-v*v)*.75+PIX*.18;
            if(abs(x-cx)<w){g=1.;tip=k==0?step(.30+.25*r.y,v)*step(.25,r.x):0.;}
        }
    }
    return max(g,step(p.y,h*.12*noise(p.x*9.+seed)));
}
float grass(vec2 p,float n,float h,float bend,float seed){float t;return landBlades(p,n,h,bend,seed,t);}
// The same grass with the light behind it: tone, black stems and burning
// tips. cover says where the grass is.
float grasslit(vec2 p,float n,float h,float bend,float seed,out float cover){float t;cover=landBlades(p,n,h,bend,seed,t);return t;}
// Tall stems with heavy heads that nod. Same units. Returns coverage; head is
// 1 on the heads and upper stems, where a low sun would catch them.
float seedheads(vec2 p,float n,float h,float bend,float seed,out float head){
    float g=0.,x=p.x;head=0.;
    for(int j=-5;j<=5;j++){
        float i=floor(x*n)+float(j);vec2 r=hash2(vec2(i,seed));if(r.x<.35)continue;
        float top=h*(.55+.5*r.y),v=p.y/top;if(v<0.||v>1.2)continue;
        float gust=.25+.8*smoothstep(.35,.75,noise(vec2(i/n*1.6-T*1.1,seed)))+.12*sin(T*4.+i*1.9);
        float lean=clamp((r.y-.5)*.4+bend*gust,-.75,.75)*top;
        vec2 a=vec2((i+.5+(r.x-.5)*.7)/n,0.),c=a+vec2(lean,top),b=a+vec2(lean*.18,top*.62);
        float vv=sat(p.y/top),cx=mix(mix(a.x,b.x,vv),mix(b.x,c.x,vv),vv);
        if(abs(x-cx)<PIX*.62&&p.y<top){g=1.;head=max(head,step(.55,vv));}
        vec2 dir=normalize(c-b+vec2(lean*.6,-abs(lean)*.35)),e=c+dir*h*.13;
        float u=dot(p-c,dir)/(h*.13);
        float l=sdLimb(p,c-dir*h*.05,e,PIX*.9,PIX*.4)-PIX*.8*sat(u*(1.-u)*4.);
        if(l<0.){g=1.;head=1.;}
    }
    return g;
}
float reeds(vec2 p,float n,float h,float bend,float seed){float k;return seedheads(p,n,h,bend,seed,k);}
