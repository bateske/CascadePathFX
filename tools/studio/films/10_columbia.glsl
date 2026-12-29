//@ shot 3.2 sharp=.9 hold=.05 key=-.6,.8
//@ shot 4.2 sharp=.9 hold=.05 key=.6,.8
//@ shot 5.0 sharp=.9 hold=.05 key=-.6,.8
// THE COLUMBIA. A family on a few logs, a wave, and then nothing for too long.
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "people.glsl"
#include "land.glsl"
#include "build.glsl"
#include "fire.glsl"
// ---- the raft, and everyone on her, lives in her own space
vec4 RAFT;                                                      // heave, bow up, roll, where she is along x
float SWEEP=0.,DIP=0.;
vec3 aboard(vec3 p){p.x-=RAFT.w;p.y-=RAFT.x;p.xy=rot(RAFT.y)*p.xy;p.yz=rot(RAFT.z)*p.yz;return p;}
const int TILT=80;
vec3 MAN;const float TALL=1.36;                                 // where Jonah stands, and how much taller the gorge draws him
// The raft as the gorge sees it: four fat trunks, the wagon's hood lashed down on
// them and a man on a long oar. Caricatured, because she is forty pixels long.
void drifter(vec3 p){
    float b=sdBox(p-vec3(-.6,1.4,0),vec3(5.2,2.0,2.4));
    if(b>.8){put(b,B_LOG,p);return;}
    for(int i=0;i<4;i++){                                        // trunks as they fell, nothing cut to length
        float f=float(i),z=p.z-(f-1.5)*.98,x0=-3.35+.75*hash(f+2.),x1=3.35+.75*hash(f*1.7+4.);
        vec2 w=vec2(length(vec2(z,p.y-.02*sin(p.x*1.7+f*2.)))-.44,max(p.x-x1,x0-p.x));
        put((min(max(w.x,w.y),0.)+length(max(w,0.)))*.95,B_LOG,vec3(p.x,p.z,f));
    }
    // The hood: swaybacked, leaning out over both ends, tied to the logs.
    vec3 c=p-vec3(1.45,.36,0);float y=max(c.y,0.),h=1.86+.14*c.x*c.x;
    vec2 a=vec2(abs(c.z)/1.02,y/h);
    float skin=(pow(pow(a.x,2.7)+pow(a.y,2.4),.4)-1.)*.85+.05*sin(PI*fract(c.x/.78));
    put(max(smax(skin,(abs(c.x)-1.22-.42*ease(0.,1.9,y))*.9,.10),-c.y)*.8,TILT,c);
    // The sweep in its crutch, and the blade in the river.
    bPole(p,vec3(-2.85,0,0),vec3(-2.85,1.40,0),bThick(.09),bThick(.09));
    vec3 v=vec3(-2.85,1.42,0),g=v+.92*(raftGrip(SWEEP,DIP)-RAFT_PIVOT),o=normalize(v-g),e=v+o*2.6;
    put(sdLimb(p,g,e,bThick(.09),bPx*.95),B_LOG,p);
    put(sdLimb(p,e-o*.2,e+o*.95,bPx,max(.24,bPx*1.7)),B_LOG,p);
    float d=D;int m=M;vec3 q=Q;D=1e4;company((p-MAN)/TALL);D*=TALL;if(d<D){D=d;M=m;Q=q;}
}
void scene(vec3 p){vec3 q=aboard(p);if(SHOT==0){drifter(q);return;}raft(q,SWEEP,DIP,T);company(q);}
// Everybody. x is Jonah's weight on the sweep, -1 back to 1 thrown in. fold is Ada closing over the child.
void crew(float x,float fold,float wave){
    SWEEP=.35*x;DIP=.55+.45*x;
    vec3 g=mix(RAFT_PIVOT,raftGrip(SWEEP,DIP),.74);              // well down the loom, right at her stern
    vec3 at=vec3(g.x-.62-.12*x,.18,g.z*.6+.10);
    Pose a=poseSweep(T,x);Body b=solve(WHO_JONAH,a);b.at=at;b.way=vec2(1,0);
    a.hr=vec4(into(b,g+vec3(-.05,.02,-.12)),1.);a.hl=vec4(into(b,g+vec3(.02,.02,.14)),1.);
    CAST[0]=stage(WHO_JONAH,a,at,0.);
    // Ada on the load with the child held into her. When it comes she shuts herself round her like a door.
    Pose m=poseSit(T,.62),c=poseSit(T,.8);vec3 am=vec3(-.02,.92,.05),ac=vec3(mix(.56,.46,fold),.95,.10);
    m.lean=mix(.10,.62,fold);m.look.y=mix(.05,-.55,fold);c.hat=1.;c.lean=mix(.10,.42,fold);c.look.y=-.25*fold;
    ac+=vec3(-.10,-.62,0)*wave;                                  // she gets up: from here on she is drawn, see ida()
    m.look.y+=.6*wave;m.lean-=.10*wave;
    Body mb=solve(WHO_ADA,m),cb=solve(WHO_IDA,c);mb.at=am;cb.at=ac;cb.way=vec2(-1,0);
    m.hr=vec4(into(mb,ac+vec3(.13,.40-.05*fold,-.05)),1.);m.hl=vec4(into(mb,ac+vec3(.15,.24,.10)),1.);
    c.hr=vec4(into(cb,am+vec3(.10,.55,.12)),1.);
    CAST[1]=stage(WHO_ADA,m,am,0.);CAST[2]=stage(WHO_IDA,c,ac,PI);
    CASTN=3;CASTMASK=-1;
}
// ---- a. high over the gorge. A multiplane: black headlands in ranks, each on its
// own sheet of glass, with the river and the evening shining between them.
// One headland. The nose is at x=0 and it runs back towards +x; y=0 is the river.
// H its height, shore how fast its foot comes towards us. Returns (inside, lit): lit is the light raking down its gullies.
vec2 headland(vec2 p,float H,float seed,float px,float fr,float shore){
    float vv=max(p.y/H,0.);
    // The nose leans, juts at each shelf, and stands on a skirt of fallen rock.
    float x=p.x-.10*p.y*(.6+.4*sin(seed*3.))-H*(.045*sin(vv*7.+seed)+.075*(noise(vv*6.+seed*2.)-.5)+.035*(noise(vv*17.+seed)-.5)+.03*step(.30+.1*hash(seed),vv))+.16*H*pow(sat(1.-vv/.34),2.);
    if(p.y<-shore*max(x,0.)-.03*noise(x*3.+seed)||p.y>H*1.5||x<-.2*H)return vec2(0);
    float u=x/H,n=.16*(noise(u*2.3+seed)-.5)+.05*(noise(u*7.+seed*3.)-.5);
    // Three shelves of basalt, each set back, then the plateau.
    float top=.44*smoothstep(-.02,.05,u)+.27*smoothstep(.13+.08*hash(seed),.20+.08*hash(seed),u)+.24*smoothstep(.36,.52,u)+n*smoothstep(.05,.3,u);
    float fir=0.;
    float k=px/H*3.,c=floor(u/k),f=fract(u/k)-.5;                    // spruces on the skyline, three pixels wide
    fir=(.2+.8*hash(c+seed*7.))*px/H*5.*max(0.,1.-abs(f)*2.4)*smoothstep(.05,.1,u);
    if(p.y/H>top+fir)return vec2(0);
    // Gullies: long cuts that start under a shelf and taper as they fall.
    float v=p.y/H,g=p.x*fr+.6*sin(v*4.+seed)+.5*noise(v*6.+seed),i=floor(g),h=hash(i*1.7+seed*5.),h2=hash(i*3.1+seed);
    float a=top*(.95-.45*h),b=a-(.16+.40*h2),t=(a-v)/(a-b);
    float w=(.22+.34*h2)*(1.-t)*smoothstep(0.,.35,t+.25*noise(p.x*fr*3.))*smoothstep(1.3,.15,u);
    float lit=step(0.,t)*step(t,1.)*step(abs(fract(g)-.45),w)*step(.22+.5*smoothstep(.3,1.1,u),h);
    return vec2(1.,lit);
}
void seed(vec2 uv){
    uv+=shake(.003,1.2);uv=rot(.02*sin(T*.7))*uv;
    float g=glide(-.10,1.12,U),zc=1.1*g+.06*T,yc=1.62-.32*g,xc=-.10+.26*g;     // forward, down, and a drift to the right
    vec2 vp=vec2(.02,.27-.03*g);const float F=1.25;
    vec2 q=uv-vp;
    INK=1.;
    // Where she is: laid out on the river, so that the banks go by her and not with her.
    vec2 at=mix(vec2(.60,3.62),vec2(.22,5.05),glide(-.35,1.25,U));
    float az=at.y-zc,k=7.4*3.62/az;vec2 as=vp+vec2(at.x-xc,-yc)*F/az;       // k OLED pixels to the metre
    // The river, seen through its own perspective. rz is how far off this point of it lies.
    float rz=q.y<-.001?-yc*F/q.y:1e4,rx=xc+q.x*rz/F;
    if(q.y<-.02){                                                // long slivers of current, black in the silver
        float px=PIX*rz/F,pz=px*rz/yc/F;
        float bars=landBars(vec2(rx+3.,rz),px,pz,20.,2.8,.12);
        vec2 e=(uv-as)/PIX/k;                                    // metres on the glass, from the middle of her
        float clear=3.*max(length((e-vec2(1.6,.2))/vec2(6.4,3.0))-.8,0.);   // the river lies still and bright round her
        INK=step(.20+.10*smoothstep(12.,4.,rz)-.30*smoothstep(3.2,.4,clear)-.4*step(as.y,uv.y),bars);
    }
    // Ranks, far to near: depth, where the nose stands, which side it comes from, height.
    const vec4 R[6]=vec4[6](vec4(30.,.9,-1.,5.0),vec4(24.,-1.0,1.,8.5),vec4(17.5,.75,-1.,10.),vec4(8.6,-2.7,1.,8.5),vec4(6.2,4.5,-1.,9.0),vec4(3.9,-2.1,1.,9.0));
    for(int i=0;i<6;i++){
        float z=R[i].x-zc;if(z<.25)continue;
        float s=z/F,px=PIX*s;vec2 p=vec2(xc,yc)+q*s;
        p.x=(p.x-R[i].y)*-R[i].z;float fr=F/(PIX*(R[i].x-1.1)*9.);
        float shore=i<3?.10:.34;if(i<3){p.y+=.7*noise(p.x*.42+float(i)*3.+.7)+.3*noise(p.x*1.7)-.5;fr*=.6;}
        vec2 k=headland(p,R[i].w,float(i)*3.7+1.,px,fr,shore);
        if(k.x>.5){                                              // light only high up, the feet of the walls are black
            INK=i==3?k.y:0.;
            if(i==2)for(int j=0;j<2;j++){                        // two long cuts of light down the far wall, to say how high it is
                float f=float(j),t=(5.0-.2*f-p.y)/(4.0-1.5*f),x=p.x-6.9-2.1*f+.75*t+.10*sin(p.y*2.1+f);
                if(t<1.&&abs(x)<(.40-.10*f)*(1.-t)*(.75+.5*noise(p.y*2.3+f)))INK=1.;
            }
        }else{                                                   // its reflection, laid on the water in bars
            vec2 m=vec2(p.x,-p.y*2.6);
            if(p.y<0.&&headland(m,R[i].w,float(i)*3.7+1.,px,fr,shore).x>.5&&i>2){
                float b=noise(vec2(p.x*2.2/s,p.y*26./s+T*.5));INK=min(INK,step(.52,b+.45*sat(-p.y*1.1)));
            }
        }
    }
    // White water at the bend: claws of it go up against the black wall, lean over with the current and fall.
    {
        float z=7.3-zc,u=F/(z*PIX*11.);                                   // u is 1 where eleven pixels make a unit
        vec2 o=(q-vec2(-2.05-xc,-yc)*F/z)/PIX/u;
        float d=max(abs(o.x)-11.,abs(o.y-.3)-1.6),wob=.9*(noise(o*.40+vec2(0,-T*2.))-.5);
        for(int i=0;i<6;i++){
            float f=float(i),c=T*.60+f*.36+.30,b=fract(c),n=hash(floor(c)*7.+f),h=(11.+7.*n-.8*f)*(1.-pow(2.*b-1.,2.));
            vec2 a=vec2(-8.5+3.7*f+1.5*(n-.5),-1.),e=a+vec2(-(.15+.30*b)*h-1.,h*(1.-.35*b*b));
            d=smin(d,sdBez(vec3(o,0),vec3(a,0),vec3(a+vec2(.10*h+.5,h*1.05),0),vec3(e,0),3.4,.55),1.2);
        }
        if(d+wob<0.&&o.y>-2.5)INK=1.;
    }
    // Her, down there on it: forty pixels of logs, a hood, and a man on a long oar.
    vec2 e=(uv-as)/PIX/k;
    if(abs(e.x-.4)>6.||abs(e.y-.8)>3.6)return;
    float x=.9*sin(T*2.1-.9);SWEEP=.62*sin(T*2.1-1.2);DIP=.24+.24*sin(T*2.1+.5);
    RAFT=vec4(.05*sin(T*2.2),.035*sin(T*1.7+.5),.04*sin(T*1.4),0.);
    vec3 gr=vec3(-.60,.44,0)+mix(RAFT_PIVOT,raftGrip(SWEEP,DIP),.70);MAN=vec3(gr.x-.85-.12*x,.42,gr.z*.6+.05);
    gr=(gr-MAN)/TALL;
    Pose a=poseSweep(T,x);Body b=solve(WHO_JONAH,a);
    a.hr=vec4(into(b,gr+vec3(-.05,.02,-.10)),1.);a.hl=vec4(into(b,gr+vec3(.02,.02,.10)),1.);
    CAST[0]=stage(WHO_JONAH,a,vec3(0),0.);CASTN=1;CASTMASK=-1;
    const float DI=24.,EL=.42,YA=.55;                            // how far, how steeply we look down, and how much she goes away from us
    float foc=k*PIX*DI;
    // World axes turned into hers: bow to the left and away.
    vec3 ro=vec3(0,DI*sin(EL),-DI*cos(EL));Cam c=lens(ro,vec3(0),foc);
    vec3 rd=ray(c,uv-as),X=vec3(-cos(YA),0,sin(YA)),Z=vec3(-sin(YA),0,-cos(YA));
    ro=vec3(dot(ro,X),ro.y,dot(ro,Z));rd=vec3(dot(rd,X),rd.y,dot(rd,Z));
    PEOPLE_PX=bPx=footprint(DI);
    float t=march(ro,rd,DI-6.,DI+7.);
    if(t>0.){
        vec3 p=ro+rd*t;int m=M;vec3 h=Q,n=normal(p,.01);
        INK=0.;ID=2.;DEPTH=t;
        if(m==TILT){                                             // the evening soaks through the cloth between the bows
            float bay=h.x>.8?1.22+.42*ease(0.,1.9,h.y)-h.x:abs(fract(h.x/.78)-.5)*.78;
            INK=step(.5*1.1/k,bay)*step(-1.17,h.x)*step(.10,h.y);ID=3.;RIM=-1.;
        }else if(m==B_LOG&&h.z<8.&&n.y>.1&&h.y<9.){                // sky between the trunks
            float gap=abs(fract(h.y/.98)-.5)*.98;
            INK=step(.98*.5-.66/k/sin(EL),gap)*step(abs(h.y-.5),1.)*step(-2.45,h.x)*step(.35,noise(vec2(h.x*.9,floor(h.y/.98+.5)*7.)));
        }
    }
}
vec3 ashore(vec3 q){q.yz=q.yz*rot(RAFT.z);q.xy=q.xy*rot(RAFT.y);return q+vec3(RAFT.w,RAFT.x,0);}
// The lantern, drawn on the glass so that it is one: a cap, a black box, a white pane. It
// hangs from an arm at the head of the post. night is 1 where the dark is
// behind it, and then the flame catches the cap and the foot. 0 nothing, 1 ink, 2 light
int lantern(vec2 uv,Cam c,float night){
    vec2 P=vec2(uv.x,-uv.y)/PIX,m=toScreen(c,ashore(vec3(1.52,2.33,.62))).xy,h=toScreen(c,ashore(vec3(1.88,2.33,.62))).xy;
    m=vec2(m.x,-m.y)/PIX;h=vec2(h.x,-h.y)/PIX;h=m+normalize(h-m)*8.;h.x+=1.1*sin(T*2.9);
    h=floor(h)+.5;vec2 q=P-h;float x=abs(q.x);                   // it moves by whole pixels, or the pane would crumble
    if(x<1.5&&q.y>4.5&&q.y<9.5)return 2;
    if(night>.5&&((q.y>2.5&&q.y<3.5&&x<2.5)||(q.y>10.5&&q.y<11.5&&x<3.5)))return 2;
    if(q.y>1.5&&q.y<3.5&&x<1.5+(q.y-1.5))return 1;
    if(q.y>3.5&&q.y<11.5&&x<3.5)return 1;
    if(q.y>10.5&&q.y<11.5&&x<4.5)return 1;
    if(x<.5&&q.y>-.5&&q.y<2.)return 1;
    return sdSeg(P,m,h)<.85?1:0;
}
// Ida on her feet on top of the load, one arm up as high as it goes. Twelve pixels of her, so
// she is drawn: a head, a dress, an arm. k 0..1 is how far she has got up.
bool ida(vec2 uv,Cam c,float k){
    vec2 a=toScreen(c,ashore(vec3(.86,1.38,.1))).xy;a=floor(vec2(a.x,-a.y)/PIX)+.5;
    vec2 q=vec2(uv.x,-uv.y)/PIX-a;q.y-=floor(14.*(1.-k)+.5);
    if(q.y>6.||q.y<-18.||abs(q.x)>8.)return false;
    float w=1.9*sin(T*7.5)*k;                                    // the hand goes from side to side
    return length((q-vec2(0,-9.9))*vec2(1.,.94))<2.45
        ||(q.y>-7.6&&q.y<6.&&abs(q.x)<1.25+.24*(q.y+7.6))
        ||sdLimb(q,vec2(.2,-7.2),vec2(0,-6.),1.1,1.3)<0.
        ||sdLimb(q,vec2(-.8,-6.6),vec2(-3.6,-9.4),1.1,1.)<0.||sdLimb(q,vec2(-3.6,-9.4),vec2(-4.2+w,-14.8),1.,1.25)<0.
        ||sdLimb(q,vec2(1.,-6.4),vec2(3.4,-3.6),.9,.8)<0.;
}
// ---- b. the wave. Laid out in metres on the plane of the raft, X to the right of the picture.
float lap(float X){return .20*sin(X*1.05+T*3.1)+.12*sin(X*2.3-T*2.2+1.);}
// The one that has their name on it. Inside its black body x is the depth below its skin, y runs along the crest.
// A hump with a barrel bored out of its face, which leaves a lip that runs to a point.
// x depth below its skin, y depth from the barrel, z angle round the barrel, w height up it 0..1.
vec4 comber(vec2 p,float c,float A,float curl){
    float s=(p.x-c)/A,y=p.y/A,H=exp(-pow(s/(s<0.?1.7:.62+.25*curl),2.));
    vec2 b=vec2(s-.70+.08*curl,y-.40),e=b*vec2(1.,.92);float rb=mix(.30,.53,curl);
    return vec4((H-y)*A,(length(e)-rb)*A,atan(b.y,-b.x),y);
}
// Light pulled up its face: long strokes that start low on its back and are drawn up into the lip.
float pulls(vec2 p,float c,float A,vec4 k,float seed,float need){
    float s=(p.x-c)/A,f=k.w/max(k.w+k.x/A,.05)+.55*exp(-max(k.y,0.)/(.24*A));
    float u=noise(vec2(f*6.5+.35*sin(s*2.+seed),s*1.25-T*.75+seed*3.));
    return step(need,u)*step(.12,f);
}
void terror(vec2 uv){
    float drop=ease(1.15,1.85,T),up=ease(2.55,3.7,T),fall=ease(1.55,2.15,T);
    float pitch=.10+.10*ease(0.,1.,T)-.52*drop+.40*up;
    RAFT=vec4(.10+.35*ease(.0,1.,T)-.62*drop+.45*up,pitch,.07*sin(T*2.1),0.);
    crew(mix(mix(-.8,.55,ease(.25,1.0,T)),mix(-1.,1.,ease(2.0,2.75,T)),ease(1.25,1.75,T)),ease(1.2,1.9,T)*(1.-.5*ease(3.4,4.2,T)),0.);
    uv+=shake(.006+.022*bump(1.9,2.1,2.5,3.3,T),5.);
    Cam c=lens(vec3(.75-.25*U,1.60+.15*drop,9.),vec3(.75-.25*U,1.62-.10*drop+.15*up,0.),2.0,.42*pitch);
    vec3 rd=ray(c,uv);PEOPLE_PX=bPx=footprint(9.);
    float z,px;vec2 q=fxCard(c,vec3(0),uv,z,px);q.x=dot(c.ro+rd*z,vec3(-1,0,0));q.y=(c.ro+rd*z).y;
    INK=1.;                                                     // nothing but evening. The wave is the only wall.
    // White water beyond her.
    float back=lap(q.x*.8+3.)*.8+.42+.5*noise(vec2(q.x*1.1+T*1.7,T*.8));
    // The comber, and the one after it, which is worse.
    for(int i=0;i<2;i++){
        // The first falls on her: its barrel shuts and it goes over the bow as one black hill.
        float g=i==0?ease(-.5,1.75,T):ease(1.9,4.5,T),shut=i==0?ease(1.60,2.20,T):0.,gone=i==0?ease(2.5,3.5,T):0.;
        float A=mix(1.7,i==0?3.9:4.35,g)*(1.-.22*shut)*(1.-.75*gone),cx=mix(-7.4,i==0?-3.75:-2.75,g)+2.0*shut-.8*gone;
        vec4 k=comber(q,cx,A,g);
        k.y+=.62*A*shut;                            // the barrel shuts
        float nz=noise(vec2(k.z*2.6-T*1.3,T*1.0+float(i)*5.)),nf=noise(vec2(k.z*6.5-T*1.9,T*1.4));
        float crest=smoothstep(.45,.95,k.w),lip=smoothstep(.1,1.3,k.z)*g;
        float claw=lip*A*(.02+.20*nf*nf*(.4+nz)),e=min(k.x+.05*A*crest*(nz-.3),k.y+claw);
        if(e<0.)continue;
        INK=0.;
        // Carved light: a torn edge of white hung just inside the lip, and long pulls up the face.
        float in_=min(k.x,k.y+claw),foam=A*(.012+.10*nz*nf)*crest*lip;
        if(in_>px*2.6&&in_<px*2.+foam)INK=1.;
        float v=(k.y-.62*A*shut)/A+.10*noise(vec2(k.z*1.7,T*.7+float(i)*4.)),u=noise(vec2(v*15.,k.z*1.0-T*1.0+float(i)*3.));
        if(in_>px*7.&&k.w<.86)INK=max(INK,step(.78,u)*step(k.z,1.2));
    }
    // Her.
    float t;{vec3 o=aboard(c.ro),d=aboard(c.ro+rd)-o;castFor(o,d);}
    t=march(c.ro,rd,4.,16.);
    if(t>0.){INK=0.;ID=2.;DEPTH=t;RIM=M<20||q.x>-1.2?0.:1.;}
    {int k=lantern(uv,c,0.);if(k>0){INK=float(k-1);ID=2.;RIM=0.;}}
    // The water she sits in, black, with a white collar.
    float f=lap(q.x)-.10+.30*pitch*-q.x*.35+RAFT.x*.55;
    if(q.y<f){
        float d=f-q.y,u=noise(vec2(q.x*.7+T*2.1,d*2.6-.3*sin(q.x*1.3+T)));
        INK=max(step(d,.10+.22*noise(vec2(q.x*1.7+T*2.6,1.))),step(.60,u));ID=3.;RIM=0.;
    }
    // It breaks over the logs.
    float b=T-1.86;
    if(b>0.){
        vec2 o=q-vec2(-2.7+.9*b,.1);o.x-=.28*o.y;float r=length(o),an=atan(o.y,o.x)+.35*(noise(o*1.3+vec2(0,-b*2.))-.5);
        float R=(3.9*sqrt(b)*exp(-b*.75)*(1.-ease(1.0,1.7,b)))*(.62+.95*pow(noise(vec2(an*2.3+1.4,b*1.1)),1.6)+.42*noise(vec2(an*6.3,b*1.8))-.12);
        if(r<R&&o.y>-1.){INK=step(.27,noise(vec2(an*6.,r*.9-b*3.5))+.35*step(r,R*.45));ID=4.;RIM=0.;}
        // and runs the length of her
        float run=-3.4+6.*b,sheet=RAFT.x+.30-(-q.x)*-0.+pitch*-q.x+(.75*exp(-b*.9)-.30*ease(.8,1.6,b))*noise(vec2(q.x*1.6-T*4.,2.));
        if(q.x<run&&q.y<sheet&&q.y>f-.2){INK=step(.33,noise(vec2(q.x*1.2-T*3.6,q.y*3.)));ID=4.;RIM=0.;}
    }
}
// ---- c. from the bank, on a long lens. She goes behind it, and the light goes with her.
// Nothing. Then one lantern, and the sky opens.
float HC,HH,HG;                                                 // the wave: where, how high, how far it curls
float hill(float X){float s=(X-HC)/HH;return -.30+HH*exp(-pow(s/(s<0.?1.7:.62+.25*HG),2.));}
void gone(vec2 uv){
    float sink=ease(.10,1.30,T),up=ease(-.1,1.15,T),calm=ease(3.4,4.6,T);
    float rise=.76*ease(2.25,3.10,T)+.24*ease(3.30,3.85,T);
    HG=mix(ease(-.2,1.1,T),.0,ease(3.2,3.9,T));HC=mix(1.7,.75,up)-2.0*calm;HH=mix(.12,3.2,up)-2.0*calm+.07*sin(T*2.4);
    float rx=mix(mix(3.1,-1.05,ease(-.6,1.9,T)),-2.0,ease(2.7,4.8,T));
    RAFT=vec4(mix(mix(.25,-1.85,sink),hill(rx)-.12,rise)+.05*sin(T*3.),
              -.24*bump(.1,.7,1.5,2.4,T)+.25*bump(2.7,3.25,3.5,4.6,T)-.02-.05*calm,.05*sin(T*2.3),-rx);
    HH*=1.-.95*ease(3.02,3.62,T);                                // it has done what it could, and falls down
    crew(mix(.6,-.6,ease(3.6,4.5,T)),1.-ease(3.8,4.3,T),ease(4.05,4.65,T));
    float pan=glide(-.1,1.08,U);uv+=shake(.004,1.6);
    float cx=mix(1.35,-1.5,pan);
    Cam c=lens(vec3(-cx,1.5+.4*pan,22.),vec3(-cx,1.55+.75*rise-.45*calm,0.),3.15+.85*ease(3.3,5.3,T),.02*sin(T));
    vec3 rd=ray(c,uv);PEOPLE_PX=bPx=footprint(22.);
    float z,px;vec2 q=fxCard(c,vec3(0),uv,z,px);vec3 w=c.ro+rd*z;q=vec2(-w.x,w.y);
    // The evening, the lid that comes down on it, and the wall with its firs.
    float shut=ease(.25,1.30,T)-ease(3.20,4.20,T);
    float lid=mix(7.2,1.15,shut)+.9*(noise(vec2(q.x*.42+T*.25,5.))-.5)+.35*(noise(vec2(q.x*1.3+T*.4,9.))-.5);
    INK=step(q.y,lid);
    float x=q.x-.9,ridge=1.0+1.7*(x+.2)+.7*(noise(x*.8+3.)-.5),kx=x/(px*3.4);
    ridge+=px*(2.+5.*hash(floor(kx)))*max(0.,1.-abs(fract(kx)-.5)*2.3);
    if(q.y<ridge)INK=0.;
    float mist=mix(3.1,-1.5,ease(.2,1.5,T))+.9*(noise(vec2(q.x*.42-T*.12,1.))-.5)+.25*noise(vec2(q.x*1.5-T*.2,3.));
    if(q.y<mist)INK=1.;                                          // it stands on the water, and sinks away
    float bg=INK;
    // Her.
    float t;{vec3 o=aboard(c.ro),d=aboard(c.ro+rd)-o;castFor(o,d);}
    t=march(c.ro,rd,14.,32.);
    if(t>0.){
        INK=0.;ID=2.;DEPTH=t;RIM=0.;
    }
    if(T>4.05&&ida(uv,c,ease(4.05,4.45,T))){INK=0.;ID=2.;RIM=0.;}
    {int k=lantern(uv,c,1.-bg);if(k>0){INK=float(k-1);ID=2.;RIM=0.;}}     // the one light in the world
    // The wave that will not move. It only breathes.
    vec4 k=comber(q+vec2(0,.30),HC,HH,HG);
    float nz=noise(vec2(k.z*2.6-T*1.5,T*1.1)),nf=noise(vec2(k.z*6.5-T*2.1,T*1.5));
    float crest=smoothstep(.40,.95,k.w)*smoothstep(1.2,2.4,HH),lip=smoothstep(-.4,1.2,k.z);
    float claw=HG*lip*crest*HH*(.02+.20*nf*nf*(.4+nz)),e=min(k.x+.05*HH*crest*(nz-.3),k.y+claw);
    if(e>0.&&q.x<HC+.66*HH){
        INK=0.;ID=3.;RIM=0.;
        if(e<px*1.3+HH*crest*(.05+.20*nz*nf+.05*lip))INK=1.;     // the white collar where it breaks
        if(e>HH*.15)INK=max(INK,pulls(q+vec2(0,.30),HC,HH,k,4.,.70));
    }
    float f=-.30+.75*lap(q.x)+.10*noise(vec2(q.x*2.+T*1.6,2.));
    // what threw her up carries her: the river itself stands under the whole length of the logs
    float far=abs(q.x-rx),lift=ease(2.9,3.5,T)*ease(q.x<rx?8.4:6.4,1.9,far);
    f=mix(f,RAFT.x+tan(RAFT.y)*clamp(rx-q.x,-2.9,2.9)-.09+.05*sin(q.x*2.3+T*3.4),lift);
    if(q.y<f){
        float d=f-q.y,u=noise(vec2(q.x*.55+T*1.7,d*2.1+.3*sin(q.x+T)));
        INK=max(step(d,px*(1.+1.6*noise(vec2(q.x*1.4+T*1.8,1.)))+lift*px*(.6+3.6*noise(vec2(q.x*2.+T*2.,7.)))*bump(1.9,2.6,3.0,4.0,far)),step(.64+.15*lift*ease(3.05,3.5,T),u)*step(px*4.,d));      // under her it is black, and bearsID=4.;RIM=0.;
    }
    // She comes out through the top of it.
    float b=T-3.12;
    if(b>0.){
        vec2 o=q-vec2(HC-1.2-.8*b,RAFT.x-.45);o.x+=.22*o.y;float r=length(o),an=atan(o.y,o.x)+.35*(noise(o*1.1+vec2(0,-b*2.))-.5);
        float R=3.0*sqrt(b)*exp(-b*1.2)*(1.-ease(.7,1.35,b))*(.55+.95*pow(noise(vec2(an*2.3+2.4,b*1.1)),1.6)+.4*noise(vec2(an*6.3,b*1.8)))*mix(.30,1.,smoothstep(-.35,.35,o.y/max(r,.01)));
        if(r<R&&q.y>f-px*2.)INK=step(.24,noise(vec2(an*6.,r*.9-b*3.))+.35*step(r,R*.45));
    }
}
void shoot(vec2 uv){
    if(SHOT==0){seed(uv);return;}
    if(SHOT==1){terror(uv);return;}
    gone(uv);
}
#include "head.glsl"
