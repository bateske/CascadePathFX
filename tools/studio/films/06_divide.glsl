//@ shot 4.0 sharp=.9 hold=.07
//@ shot 3.8 sharp=.9 hold=.05
//@ shot 5.4 sharp=.9 hold=.07 crumb=9 key=.2,1
// THE DIVIDE. How far there is to climb, what it costs, and what is on the other side.
//  a  Up through black spruces. A few specks on a snowfield, and then the wall
//     they have to cross.
//  b  The gale. They gain two yards, lose half of one, and gain it back.
//  c  The top. They stand in the cloud with nowhere left to climb, and it
//     opens. The light comes over the country and finds them.
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "land.glsl"
#include "nature.glsl"
#include "wagon.glsl"
#include "beasts.glsl"
#include "people.glsl"
#include "fire.glsl"
const int GROUND=80;
// ---- b. the gale -----------------------------------------------------------
float WON;                                                // metres of hill they have won
float steep(vec2 p){return .16*sin(p.x*.7+1.)*.5+.05*(noise(p.x*2.1)-.5)-.10*p.y*p.y*step(0.,p.y);}
// ---- c. the crest ----------------------------------------------------------
float snow(vec2 p){                                       // a brow of rock, and on the right a step further out
    float out_=mix(.75,4.0,smoothstep(1.45,2.15,p.x))-3.2*smoothstep(3.0,4.6,p.x)+.25*sin(p.x*1.7);
    float lip=max(p.y-out_,0.);
    return .06*sin(p.x*.8+p.y*.3)-min(.6*lip*lip,1.1*lip);
}
void scene(vec3 p){
    if(SHOT==1){
        put((p.y-steep(p.xz))*.8,GROUND,p);
        if(p.y>4.5)return;
        company(p);
        vec3 q=p-vec3(1.6-WON,.05,0);q.x=-q.x;
        wagon(q,WON,wagonSway(WON*2.)+.02*sin(T*11.),3.);teamAndTongue(q,WON,1,OX_STRAIN,.85);
    }
    if(SHOT==2){
        put((p.y-snow(p.xz))*.62,GROUND,p);company(p);
        vec3 q=vec3(p.z-1.6,p.y,-(p.x+5.3));q.xz=rot(.42)*q.xz;
        if(length(q)<4.5){wagon(q,0.,0.,0.);put(sdBox(q-vec3(.3,2.,0),vec3(.05,.8,.55)),HOLLOW,q);}
    }
}
// ---- a ---------------------------------------------------------------------
// Two yoke and a wagon seven pixels long. q in OLED pixels, feet on y=0, heading left.
float speck(vec2 q){
    q.y-=.35*sin(q.x*.35-T*5.)*step(q.x,-5.);
    float d=max(abs(q.x)-3.4,abs(q.y-2.)-.8);                                 // bed
    d=min(d,min(length(q-vec2(-2.2,1.1)),length(q-vec2(2.1,1.2)))-1.2);
    d=min(d,max(abs(q.x)-3.3-.25*q.y+.5,abs(q.y-4.0-.10*q.x*q.x*.5)-1.6));     // cloth
    for(int i=0;i<2;i++){vec2 o=q-vec2(-7.2-4.8*float(i),2.1);d=min(d,sdLimb(o,vec2(-1.2,.2),vec2(1.2,0),.95,.85));d=min(d,sdLimb(o,vec2(-1.7,.6),vec2(-2.2,1.5),.6,.45));
        d=min(d,min(sdSeg(o,vec2(-1.,0),vec2(-1.1,-2.)),sdSeg(o,vec2(1.,0),vec2(1.1,-2.)))-.42);}
    return step(d,0.);
}
float walker(vec2 q,float h){q.x+=.35*sin(T*5.+h*7.)*step(q.y,h*.3);return step(sdLimb(q,vec2(0,0),vec2(0,h*.62),.95,.55),0.)+step(length(q-vec2(-.1,h*.85))-.8,0.);}
// The range, drawn as an engraver would: a black sky, snow on the side the light comes
// from, and off every summit a white banner of blown snow for the dark side to stand
// against. Points are panel pixels, y down, where the crane comes to rest.
const vec2 PT[181]=vec2[181](
    vec2(60,4),vec2(55.6,9),vec2(53.8,14),vec2(48.6,19),vec2(46.8,24),vec2(40.6,28),vec2(38,33),vec2(31,38),vec2(24.8,46),vec2(17.8,59),vec2(112.8,59),vec2(104,49),vec2(97,44),vec2(91.7,37),vec2(86.4,34),vec2(82.9,28),vec2(77.6,25),vec2(75,20),vec2(70.6,18),vec2(67.9,13),vec2(64.4,11),vec2(62.6,6),   // KING
    vec2(60,4),vec2(55.6,9),vec2(53.8,14),vec2(48.6,19),vec2(46.8,24),vec2(40.6,28),vec2(38,33),vec2(31,38),vec2(24.8,46),vec2(17.8,59),vec2(65.3,59),vec2(68.8,49),vec2(63.5,44),vec2(66.2,37),vec2(60,32),vec2(63.5,26),vec2(58.2,22),vec2(62.6,17),vec2(59.1,13),vec2(61.8,9),vec2(60.9,6),   // KINGSNOW
    vec2(54.7,16),vec2(52.1,22),vec2(46.8,30),vec2(41.5,39),vec2(45,39),vec2(49.4,32),vec2(52.1,37),vec2(54.7,36),vec2(53.8,27),   // CUT1
    vec2(47.7,28),vec2(40.6,35),vec2(31.8,45),vec2(36.2,46),vec2(41.5,39),vec2(44.2,35),vec2(47.7,30),   // CUT2
    vec2(63.5,13),vec2(67.9,19),vec2(74.1,28),vec2(78.5,32),vec2(72.3,29),vec2(66.2,21),   // RIB1
    vec2(67,29),vec2(73.2,35),vec2(82.9,42),vec2(90.8,49),vec2(84.6,47),vec2(77.6,43),vec2(75.8,49),vec2(71.4,39),   // RIB2
    vec2(17,16.4),vec2(13.6,21.5),vec2(11,23.6),vec2(6.7,30.7),vec2(1.5,34.8),vec2(-7.1,45),vec2(-10.5,59.3),vec2(51.4,59.3),vec2(41.1,42.9),vec2(35.1,36.8),vec2(31.6,31.7),vec2(26.5,27.6),vec2(23.9,22.5),vec2(19.6,19.5),   // WEST
    vec2(17,16.4),vec2(13.6,21.5),vec2(11,23.6),vec2(6.7,30.7),vec2(1.5,34.8),vec2(-7.1,45),vec2(-10.5,59.3),vec2(22.2,59.3),vec2(20.4,47),vec2(23.9,40.9),vec2(17.9,34.8),vec2(20.4,28.7),vec2(16.1,24.6),vec2(17.9,19.5),   // WESTSNOW
    vec2(100,11.4),vec2(96.8,15.5),vec2(95.2,20.8),vec2(91.2,23.9),vec2(88,30.2),vec2(81.6,38.6),vec2(75.2,59.6),vec2(137.6,59.6),vec2(129.6,45),vec2(122.4,36.5),vec2(118.4,32.4),vec2(113.6,28.1),vec2(110.4,21.8),vec2(105.6,18.7),vec2(103.2,13.4),   // EAST
    vec2(100,11.4),vec2(96.8,15.5),vec2(95.2,20.8),vec2(91.2,23.9),vec2(88,30.2),vec2(81.6,38.6),vec2(75.2,59.6),vec2(107.2,59.6),vec2(108.8,49.1),vec2(103.2,41.8),vec2(106.4,34.5),vec2(100,28.1),vec2(102.4,21.8),vec2(99.2,16.6),   // EASTSNOW
    vec2(124,21),vec2(120,26),vec2(117,28),vec2(112,36),vec2(104,47),vec2(100,60),vec2(160,60),vec2(140,38),vec2(134,32),vec2(130,29),vec2(127,24),   // FAR
    vec2(124,21),vec2(120,26),vec2(117,28),vec2(112,36),vec2(104,47),vec2(100,60),vec2(128,60),vec2(126,48),vec2(129,42),vec2(123,36),vec2(126,30),vec2(123,26),   // FARSNOW
    vec2(-50,2.4),vec2(-41,.8),vec2(-35,1.2),vec2(-28,-.8),vec2(-23,-2.2),vec2(-17,-1.4),vec2(-12,-2.6),vec2(-6,-4.8),vec2(1,-5.6),vec2(6,-4.2),vec2(11,-4.6),vec2(16,-3.0),vec2(22,-3.4),vec2(28,-1.2),vec2(37,-1.6),vec2(29,.8),vec2(24,.6),vec2(19,2.6),vec2(13,1.8),vec2(9,3.4),vec2(3,3.0),vec2(-3,3.8),vec2(-9,1.6),vec2(-15,2.6),vec2(-21,1.2),vec2(-27,2.8),vec2(-34,2.2),vec2(-41,3.4));   // TORN
const ivec2 KING=ivec2(0,22),KINGSNOW=ivec2(22,43),CUT1=ivec2(43,52),CUT2=ivec2(52,59),RIB1=ivec2(59,65),RIB2=ivec2(65,73),WEST=ivec2(73,87),WESTSNOW=ivec2(87,101),EAST=ivec2(101,116),EASTSNOW=ivec2(116,130),FAR=ivec2(130,141),FARSNOW=ivec2(141,153),TORN=ivec2(153,181);
float shape(vec2 p,ivec2 k){                             // signed distance to one of them, below 0 inside
    float d=1e9,s=1.;
    for(int i=k.x,j=k.y-1;i<k.y;j=i,i++){
        vec2 e=PT[j]-PT[i],w=p-PT[i],b=w-e*sat(dot(w,e)/dot(e,e));d=min(d,dot(b,b));
        bvec3 c=bvec3(p.y>=PT[i].y,p.y<PT[j].y,e.x*w.y>e.y*w.x);if(all(c)||all(not(c)))s=-s;
    }
    return s*sqrt(d);
}
// Snow torn off the lee ridge of a peak: one plume that lifts, rolls and tears into tongues.
float banner(vec2 p,vec2 at,float len,float wide,float rise,float seed){
    float x=p.x-at.x,u=x/len;if(u<0.||u>1.)return 0.;
    float k=u*8.5-T*3.6+seed,arc=rise*(2.6*u-1.6*u*u)-2.6*u*u*sin(k*.55+.6);
    float top=at.y-arc+1.5*sqrt(u)*sin(k)*smoothstep(0.,.25,u);
    float bot=at.y+min(x*1.15,wide)-arc+(.6+2.4*u)*(abs(sin(k*.8+1.4))-.5)*smoothstep(0.,.2,u);
    bot=mix(bot,top+2.,u*u*u);
    float v=(p.y-top)/max(bot-top,.5);                       // 0 along the top of it, 1 below
    float tongue=abs(v-.42)<.17+.10*sin(k*.5)?.45+.12*sin(T*2.1+seed):1.;      // the wind has got into the middle of it
    float tail=(.74+.26*step(v,.42))*(.92+.08*sin(T*2.7+seed*2.+v*5.));
    return step(0.,v)*step(v,1.)*step(u,tail)*step(u,tongue*tail);
}
void wall(vec2 uv){
    float up=glide(-.12,1.02,U);
    vec3 ro=vec3(-.35+.25*U,.45+.22*up,.3);
    Cam c=lens(ro,vec3(.35+.10*U,mix(.35,1.90,up),6.2),1.5);
    float foot=toScreen(c,vec3(0.,.56,3.2)).y;
    vec2 p=vec2(64.+uv.x*64.,32.-uv.y*64.)+vec2(2.*(U-1.),(foot+.330)*64.*1.15);
    vec2 r=p+.9*(vec2(noise(p*.45),noise(p*.45+31.))-.5);
    INK=0.;
    float king=shape(r,KING),west=shape(r,WEST),east=shape(r,EAST),far=shape(r,FAR);
    // cloud heaped up behind them, lying in every saddle
    float heap=30.+5.*sin(p.x*.11+1.)-3.*abs(sin(p.x*.21-T*.12))-2.*abs(sin(p.x*.37+T*.2+2.));
    INK=step(heap,p.y)*step(2.2,min(min(king,east),far));
    INK=max(INK,banner(p,vec2(18,17),34.,6.,5.,1.)*step(2.2,king));
    INK=max(INK,banner(p,vec2(101,13),38.,7.,6.,5.)*step(2.2,far));
    if(far<0.)INK=step(shape(r,FARSNOW),0.);
    if(west<0.)INK=step(shape(r,WESTSNOW),0.);
    if(east<0.)INK=step(shape(r,EASTSNOW),0.);
    if(king<2.2)INK=0.;
    INK=max(INK,banner(p,vec2(61.5,5.5),56.,11.,5.,3.)*step(0.,king));
    if(king<0.){
        INK=step(shape(r,KINGSNOW),0.)*step(0.,min(shape(r,CUT1),shape(r,CUT2)));
        INK=max(INK,step(min(shape(r,RIB1),shape(r,RIB2)),0.));
    }
    // Foothills, black with fir
    float hx=p.x+3.*U,hill=41.5+4.5*noise(hx*.045+7.)+1.6*sin(hx*.13+.6),fir=0.;
    for(int k=-1;k<=1;k++){float i=floor(hx/4.4)+float(k);vec2 h=hash2(vec2(i,4.));fir=max(fir,(.8+5.2*h.y*h.y)*(1.-abs(hx-(i+.2+.6*h.x)*4.4)/(1.7+1.1*h.y)));}
    if(p.y>hill-fir)INK=0.;
    // The snowfield at the foot of it, and who is on it
    vec2 q=uv-vec2(0.,foot);
    float brow=.035*sin(q.x*3.+.5)+.08*(noise(q.x*2.3+3.)-.5)+.012*noise(q.x*11.);
    if(q.y<brow){
        INK=1.;
        vec2 w=q-vec2(.30-.030*T,0.);
        float path=-.125+.02*sin(q.x*2.2+.6);
        for(int i=0;i<3;i++){float x=.40*float(i)-.02;vec2 s=vec2(w.x-x,q.y-(-.125+.02*sin((q.x-w.x+x)*2.2+.6)))/PIX;if(speck(s)>.5)INK=0.;}
        vec2 s=vec2(w.x+.30,q.y-path)/PIX;
        if(walker(s,4.2)+walker(s-vec2(3.6,0),3.6)+walker(s-vec2(6.2,0),2.6)>.5)INK=0.;
    }
    // Spruces between us and all of it
    float lift=-.42*up,g=0.;
    vec2 z=vec2(uv.x+.05*U,uv.y);
    g=max(g,spruce(z-vec2(-.33,-.62+lift*1.2),.62,2.,.5));g=max(g,spruce(z-vec2(.47,-.66+lift*1.3),.56,7.,.5));g=max(g,spruce(z-vec2(.68,-.72+lift*1.35),.70,5.,.5));
    z.x=uv.x+.12*U;
    g=max(g,spruce(z-vec2(-.74,-.92+lift*1.7),1.65,1.,.4));g=max(g,spruce(z-vec2(1.00,-.98+lift*1.9),1.60,3.,.4));
    z.x=uv.x+.10*U;
    g=max(g,spruce(z-vec2(.19,-1.55+lift*3.25),2.25,4.,.4));
    if(g>.5)INK=0.;
}
void gale(vec2 uv){
    // They climb, the wheels slide, everything stops and shakes, and then it goes.
    WON=.42*min(T,1.35)-.34*ease(1.35,1.72,T)+.95*glide(2.15,3.8,T);
    float strain=ease(.9,1.35,T)*(1.-ease(2.6,3.3,T)),slid=bump(1.35,1.6,2.1,2.6,T);
    float cx=-.15-.40*glide(-.6,1.6,T)-.74*glide(1.9,4.1,T);          // the operator is climbing too
    vec2 v=uv+shake(.004,4.)+shake(.004,13.)*slid;
    Cam c=lens(vec3(cx,.55,-11.+.25*T),vec3(cx,1.05,0.),1.86,-.23);vec3 rd=ray(c,v);
    wgPx=bsPx=PEOPLE_PX=footprint(11.);wgThru=1.15;
    vec3 l=normalize(vec3(.1,.35,1.));
    CASTN=2;
    Pose a=poseHaul(gait(WHO_JONAH,WON,.52));
    a.hr=vec4(.40,-.02,.02,0);a.hl=vec4(.42,.02,-.02,0);a.lean=.62+.12*strain+.02*sin(T*17.)*slid;a.look.y=-.25-.3*strain;a.lag=vec3(-.22-.05*sin(T*9.),.10,.04*sin(T*7.));
    CAST[0]=stage(WHO_JONAH,a,vec3(1.6-WON+3.15,steep(vec2(4.75-WON,0.)),-.1),PI);
    Pose b=poseHaul(gait(WHO_ADA,WON,.52)+.4);
    b.lag=vec3(-.26-.05*sin(T*8.+1.),.08,.04*sin(T*6.));
    b.lean=.66+.10*strain;b.look.y=-.15-.3*strain;b.hl=vec4(-.30,-.02,.16,0);          // one hand back on the yoke
    float xb=1.6-WON-5.95;CAST[1]=stage(WHO_ADA,b,vec3(xb,steep(vec2(xb,0.)),-.55),PI);
    INK=1.;
    castFor(c.ro,rd);float t=march(c.ro,rd,6.,24.);bool who=false;       // who: somebody or something the snow blows behind
    if(t>0.){
        vec3 p=c.ro+rd*t;float px=footprint(t);vec3 n=normal(p,max(.004,px*.12));DEPTH=t;
        INK=0.;ID=1.;who=M!=GROUND;
        if(M==CANVAS||M==HOLLOW){INK=paintWagon(n,rd,l,1.,px,.0);ID=2.;RIM=-1.1;}
        if((M==WG_SPOKE||M==IRON)&&p.y<1.35){INK=p.y>1.02?0.:1.;who=false;}          // the wheels are drawn below
    }
    // The two wheels on our side, open and turning, so that every yard can be counted on them
    for(int i=0;i<2;i++){
        float r=i==0?.56:.74;vec3 hub=vec3(1.6-WON-(i==0?1.28:-1.22),.05+r,-.80);
        vec3 s=toScreen(c,hub);vec2 q=(v-s.xy)/PIX;float R=r*c.foc/s.z/PIX,rr=length(q);
        if(rr>R||(t>0.&&M==GROUND&&t<s.z-.15))continue;
        float k=TAU/6.,g=atan(q.y,q.x)-WON/r+.3,b=(fract(g/k)-.5)*k;
        who=true;ID=3.;DEPTH=s.z;RIM=0.;
        INK=rr>R-1.6||rr<2.1||abs(sin(b))*rr<.68?0.:1.;
    }
    // Snow running along the ground, up against everything that stands in its way
    vec2 r=rot(-.23)*uv;
    if(!who)for(int k=0;k<2;k++){
        float f=float(k),sp=2.1+1.1*f,y=r.y+.235+.16*f-.04*sin(r.x*3.-T*4.+f*2.)-.02*sin(r.x*8.-T*9.);
        float n=noise(vec2(r.x*1.15-T*sp*1.15,f*7.+T*.4));
        if(abs(y)<(.045+.03*f)*smoothstep(.45,.75,n)*(.6+.8*noise(vec2(r.x*5.-T*sp*5.,f+3.))))INK=1.;
    }
    // Flakes driven flat, behind them all
    vec2 w=rot(1.36)*uv;
    if(!who&&INK>.5)fxScratch(max(fxRainSheet(w,T,0.,PIX*7.,PIX*10.,4.2,.80,.20,1.),fxRainSheet(w,T,.10,PIX*14.,PIX*20.,7.5,1.15,.36,5.)));
    // and then there is nothing but white
    float tongue=.85*(noise(vec2(r.y*4.3+T*.6,3.))-.5)+.30*(noise(vec2(r.y*13.,T*1.5))-.5);
    if(r.x+tongue<-1.7+3.8*ease(3.15,4.0,T)){INK=1.;ID=0.;RIM=0.;DEPTH=0.;}      // nothing but white, not even an outline
}
// ---- c. the west -------------------------------------------------------------
// Panel pixels, x right, y down. h is the row of the horizon.
// The sun is over the right shoulder of the cloud, so every shaft leans the same way.
const float SKY=33.;                                     // rows from the sun to the hole in the cloud
float ray0(vec2 p,float h){return 121.+(p.x-121.)*SKY/(p.y-h+50.);}      // where the light in p came through, measured along the hole
float rayX(float x0,float y,float h){return 121.+(x0-121.)*(y-h+50.)/SKY;}
float rough(float x,float s){return 1.8*(noise(vec2(x*.21+T*.25,s))-.5)+1.4*(noise(vec2(x*.55+T*.4,s+5.))-.5);}
// Torn open, not cut out: the drawn outline, breathing a little, and two slivers beside it.
float hole(vec2 p,float h,float open){
    if(open<.02)return 9.;
    vec2 q=p-vec2(87.,h-15.);q.y/=open;
    vec2 r=q+vec2(.8*sin(q.y*.5+T*.9),.9*sin(q.x*.33+T*.8)+.5*sin(q.x*.71-T*1.1));
    float d=shape(r,TORN)*open;
    d=min(d,sdLimb(q,vec2(-55.,4.6),vec2(-64.,6.2),1.0,.4));
    return d;
}
// Three falls of light, walking over the country to the left. x: middle, y: half width, at the hole.
vec2 fall(int i){float s=2.1*(T-5.4);
    return i==0?vec2(94.-s,6.2*ease(2.5,4.4,T)):i==1?vec2(78.-s,1.5*ease(1.9,3.0,T)):vec2(66.-s,2.4*ease(1.5,2.7,T));}
float land(int i,float h){return h+(i==0?16.:i==1?6.2:3.2);}                        // the row where each comes down
float west(vec2 p,float h){
    float v=0.,d=p.y-h,open=ease(1.1,2.6,T);
    // Clear sky a long way off, under the hem of the cloud, and the peaks that stand in it.
    float gap=5.4*max(1.-smoothstep(4.,54.,p.x),.42*smoothstep(104.,122.,p.x))+.9*(noise(vec2(p.x*.14+T*.15,9.))-.5);
    float far=.7+3.6*pow(1.-abs(sin(p.x*.125+.9)),1.5)*(.3+.7*noise(p.x*.09+2.))+1.6*pow(1.-abs(sin(p.x*.29+2.)),2.);
    if(d<0.&&-d<gap&&-d>min(far,gap-1.2))v=1.;
    // the plain, black, with the river shining in it
    if(d>1.6){
        float a=3.1*log(d+.6)+1.1,X=110.+(1.6+1.25*d)*sin(a),k=1.25*sin(a)+(1.6+1.25*d)*cos(a)*3.1/(d+.6);
        if(abs(p.x-X)/sqrt(1.+k*k)<.75+.10*d)v=1.;
    }
    if(hole(p,h,open)<0.)v=1.;
    for(int i=0;i<3;i++){
        vec2 f=fall(i);float y1=land(i,h),x=rayX(f.x,y1,h),w=f.y*(y1-h+50.)/SKY;
        if(f.y<.3)continue;
        if(p.y>h-15.5&&p.y<y1&&abs(ray0(p,h)-f.x)<f.y)v=1.;
        vec2 q=p-vec2(x,y1);if(length(q/vec2(w*2.6+2.,min(1.7,f.y)+.06*w))<1.)v=1.;     // and the pool it makes
    }
    return v;
}
// Ida from behind, thirteen units tall, feet on y=0. moving 0 or 1, up 0..1 throws her arms wide.
float ida(vec2 q,float moving,float ph,float up,float blow,float gust){
    float st=sin(ph)*moving,bob=.7*abs(cos(ph))*moving,br=.2*sin(T*2.2);
    vec2 f1=vec2(-1.05,.4+2.*max(st,0.)),f2=vec2(1.05,.4+2.*max(-st,0.));
    float d=min(sdSeg(q,vec2(-.7,3.),f1),sdSeg(q,vec2(.7,3.),f2))-.62;
    q.y-=bob;q.x-=.035*q.y*sin(T*1.1)+.10*max(q.y-3.,0.)*blow;
    float hem=2.9+.35*sin(q.x*1.6+T*5.)*blow;
    d=min(d,max(abs(q.x-.10*max(6.-q.y,0.)*blow)-(1.05+mix(.30,.38,up)*max(7.2-q.y,0.)),max(q.y-8.,hem-q.y)));
    vec2 hd=vec2(0.,10.3+br*.5+.4*up);
    d=min(d,min(length(q-hd)-2.1,sdSeg(q,vec2(0.,7.),hd)-.75));
    // two short braids, the lee one lifting in the wind
    float w=sin(T*7.)*.45*blow+gust*6.*blow+.5*st;
    vec2 r1=hd+vec2(1.5,-1.0),r2=hd+vec2(-1.5,-1.0);
    d=min(d,1.4*up+min(sdLimb(q,r1,r1+mix(vec2(1.0,-3.6),vec2(3.0,-2.2+w),blow),.65,.5),sdLimb(q,r2,r2+mix(vec2(-1.0,-3.6),vec2(-.2,-3.6),blow),.65,.5)));
    float x=abs(q.x),sw=.7*st*sign(q.x);
    vec2 el=mix(vec2(2.4,5.4),vec2(3.6,8.2),up),ha=mix(vec2(2.8,3.6+sw),vec2(5.8,10.9+br),up);
    return min(d,min(sdSeg(vec2(x,q.y),vec2(.8,7.5),el),sdSeg(vec2(x,q.y),el,ha))-.60);
}
void crest(vec2 uv){
    float e=glide(.1,5.9,T),calm=ease(.9,2.4,T),blow=1.-.8*calm;
    float D0=mix(6.4,10.,e),H=mix(1.75,2.95,e),hy=mix(.05,.125,e);
    Cam c=lens(vec3(.1-.03*T,H,-D0),vec3(.1-.03*T,H,0.),1.7);
    vec2 sk=shake(.003*blow+.0015,2.),v=uv+sk-vec2(0.,hy);
    vec3 rd=normalize(vec3(v,c.foc)),ro=c.ro;
    PEOPLE_PX=footprint(D0)*1.3;wgPx=footprint(D0);wgThru=1.15;
    CASTN=4;
    float gust=sin(T*8.)*.05+sin(T*5.3)*.05;
    // Jonah's arm goes round her, and she lets her head down on his shoulder.
    float arm=glide(2.7,3.7,T),rest=glide(3.3,4.4,T);
    Pose a=poseStand(T);a.lag+=vec3(-.10,.0,-.30-gust)*blow;a.lean+=.10*blow;a.look.y-=.20*blow;
    a.hr=mix(a.hr,vec4(-.16,1.30,-.72,1),arm);if(arm>0.)a.hr.w=1.;a.look.z-=.03*rest;
    if(arm>0.&&arm<1.)a.hr.xyz=mix(vec3(.05,.95,-.32),vec3(-.16,1.30,-.72),arm)+vec3(-.10,.05,-.12)*sin(PI*arm);
    Pose b=poseStand(T+3.);b.lag+=vec3(-.10,0.,-.34-gust)*blow;b.lean+=.12*blow;b.look.y-=.25*blow;b.side+=.09*rest;b.look.z+=.26*rest;b.hip.z+=.06*rest;
    // Ida cannot stand still for it. She goes to the edge.
    float go=T-2.0,run=clamp(go/1.25,0.,1.),far=3.2*(run-.12*sin(TAU*run)/TAU);
    Pose f=poseStand(T+8.);f.lag+=vec3(-.05,0.,-.30-gust)*blow;Pose g=poseStand(T+11.);g.lean+=.10*blow;
    CAST[0]=stage(WHO_JONAH,a,vec3(-.32,0.,0.),PI*.5);
    CAST[1]=stage(WHO_ADA,b,vec3(.40,0.,.02),PI*.5);
    CAST[2]=stage(WHO_NELL,f,vec3(-1.75,0.,.3),PI*.5-.15);
    CAST[3]=stage(WHO_EMMET,g,vec3(-2.45,0.,.0),PI*.5-.1);
    // The cloud they are standing in lifts like a curtain that falls: the dark comes down
    // level from the top, and what is left of the white lies shining in the valley.
    vec2 p=vec2(64.+(uv.x+sk.x)*64.,32.-(uv.y+sk.y)*64.);float hz=32.-64.*hy;
    float sink=glide(.5,3.6,T),lip=mix(-9.,hz+min(7.8,(H-2.2)*108.8/D0-1.6)+5.2*smoothstep(80.,112.,p.x),sink);
    lip+=(6.-3.*sink)*(noise(vec2(p.x*.045+T*.5,2.))-.5)*2.+(3.2-1.6*sink)*(noise(vec2(p.x*.13+T*1.1,5.))-.5)*2.;
    INK=p.y>lip?1.:west(p,hz);
    if(p.y>lip+2.&&p.y<21.){                                      // the last of the gale goes by behind them, and then it is quiet
        vec2 z=rot(1.50)*uv;float fade=1.-ease(.3,1.5,T);
        fxScratch(max(fxRainSheet(z,T,0.,PIX*7.,PIX*10.,4.4,.80,.26*fade,2.),fxRainSheet(z,T,.06,PIX*14.,PIX*20.,7.5,1.1,.40*fade,6.)));
    }
    vec3 l=normalize(vec3(.62,.44,1.));
    castFor(ro,rd);float t=march(ro,rd,3.,40.);
    if(t>0.){
        vec3 q=ro+rd*t;DEPTH=t;SPECK=0.;
        if(M==GROUND){                                   // then the light comes up over the edge and finds them
            float edge=mix(3.2,-9.,ease(3.7,5.0,T))+.8*(noise(q.x*.9+3.)-.5);
            INK=0.;ID=1.;
            if(q.z>edge){castFor(q,l);INK=shadow(q+vec3(0,.03,0),l,.05,9.,24.);RIM=-2.2;}
        }else if(M==CANVAS){INK=1.;ID=4.;RIM=-1.4;}
        else{INK=0.;ID=2.;}
    }
    // The father's hat keeps its shape as he gets smaller: a broad crown, a brim that sags.
    vec2 ht=(uv+sk-vec2(0.,hy)-toScreen(c,vec3(-.46,1.88,0.)).xy)/PIX;
    float small=ease(1.2,3.0,T);
    float hat=min(max(abs(ht.x)-2.0*small,max(ht.y-2.3+.10*ht.x*ht.x,-1.2-ht.y)),max(abs(ht.x)-4.1*small,abs(ht.y+.7+.04*ht.x*ht.x)-.75));
    if(small>0.&&hat<0.){INK=0.;ID=2.;RIM=0.;SPECK=0.;DEPTH=3.;}
    else if(small>=1.&&hat<1.5&&t<=0.&&ht.y>0.)INK=1.;                // and a little air round it
    // The child is drawn, not built: she is never more than twenty pixels tall.
    vec3 at=vec3(1.42+.81*run,0.,1.03*far);at.y=snow(at.xz);
    float k=pow(.1225/footprint(D0+at.z),.85);
    vec2 q=(uv+sk-vec2(0.,hy)-toScreen(c,at).xy)/PIX/k;
    float moving=step(0.,go)*step(run,.999),ph=go*13.5,up=glide(3.3,4.0,T);
    float dd=ida(q,moving,ph,up,blow,gust);
    if(dd*k<0.){INK=0.;ID=2.;RIM=0.;SPECK=0.;DEPTH=3.;}
    else if(dd*k<1.1&&ID==1.&&q.y>1.5&&T<3.8){INK=1.;RIM=0.;}          // a line of snow light keeps her off the hill
}
void shoot(vec2 uv){
    if(SHOT==2){crest(uv);return;}
    if(SHOT==1){gale(uv);return;}
    if(SHOT==0){wall(uv);return;}
}
#include "head.glsl"
