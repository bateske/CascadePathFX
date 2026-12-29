// SPARE PARTS for the machine on a phone. Two pieces of deck for the hands when the phone
// lies on its side, and the posts the machine stands on when it is held upright.
// Cut-outs, pixels, y down, in the wood, ink and light of cabinet.glsl.
//@ picture wing size=1000,880 cells=2,1 arg=0 clear=1 ss=3 ink=3.2
//@ picture post size=480,1600 cells=2,1 arg=1 clear=1 ss=3 ink=4.6
#include "core.glsl"
#include "march.glsl"
#include "lamp.glsl"
vec4 PIC;const vec3 INKED=vec3(18,10,6)/255.;
float sq2(float x){return x*x;}
void lay(float d,vec3 c,float id){if(d<0.){PIC=vec4(c,1);EDGE=id*10.;}}
float lines(vec2 p,float seed,float gap,float much){     // x along the grain. Strokes that swell and run out
    p+=seed*vec2(3.7,1.3);float w=p.y/gap+1.6*(noise(vec2(p.x*1.7,p.y*7.))-.5)+.5*(noise(vec2(p.x*6.,p.y*25.))-.5),i=floor(w);
    float wide=(.07+.24*hash(i*1.7+3.))*smoothstep(1.-much,1.25-much,noise(vec2(p.x*1.6+i*5.7,i*3.1)));
    return step(abs(fract(w)-.5),wide)*step(.045,wide);
}
void nailAt(vec2 p,vec2 a,float turn){                   // square, as a smith makes them
    p-=a;lay(sdBox(rot(turn)*(p-vec2(3,4)),vec2(5.5))-1.5,hex(OAK[0]),30.);
    vec2 q=rot(turn)*p;lay(sdBox(q,vec2(5.5))-1.5,under(IRON,q.x+q.y<-2.?3:1),31.);
}
void wing(vec2 p){
    float s=float(CELL)*7.+3.,x=p.x-250.,wob=5.*noise(vec2(p.y*.012,s))-2.5;
    // the shadow on what is behind
    if(sdBox(p-vec2(262,452),vec2(226,418))<0.)PIC=vec4(INKED,.6);
    float d=sdBox(p-vec2(243.+wob*.4,436),vec2(228,420))-4.;if(d>0.)return;
    // four boards
    float seam[3]=float[3](-116.+(CELL==0?0.:14.),4.-(CELL==0?0.:10.),118.);
    float i=0.,g=99.;for(int k=0;k<3;k++){float e=x-seam[k]-3.*sin(p.y*.011+float(k)*2.+s);i+=step(0.,e);g=min(g,abs(e));}
    int k=3;if(i==(CELL==0?3.:0.))k=2;
    if(x*.9+(p.y-440.)>(470.+34.*(noise(vec2(p.x*.09,p.y*.010)+s)-.5)))k--;          // out of the lamp's reach
    PIC=vec4(under(PINE,k-int(lines(vec2(p.y,p.x)/470.,i+s,.024,.52))),1);EDGE=(10.+i)*10.;
    // a knot, in the board that does not match
    vec2 e=(p-(CELL==0?vec2(420,205):vec2(66,560)))/vec2(9.,14.);float R=length(e*(1.+.10*(noise(e*1.3)-.5)));
    if(R<3.3&&(abs(R-2.)<.14||abs(R-2.95)<.12))PIC.rgb=under(PINE,1);if(R<1.4)PIC.rgb=hex(OAK[2]);if(R<1.)PIC.rgb=hex(NIGHT[0]);
    for(int n=0;n<4;n++){float c=n==0?-172.:n==1?-56.:n==2?62.:174.;nailAt(p,vec2(250.+c-26.,84.),.1*float(n));nailAt(p,vec2(250.+c+26.,84.),.3);
        nailAt(p,vec2(250.+c-26.,752.),.2);nailAt(p,vec2(250.+c+26.,752.),.07*float(n));}
    // a rail above, the lip below with its worn hollow, iron on the outer corner
    if(p.y>50.&&p.y<62.)PIC.rgb=hex(OAK[1]);
    float top=52.+2.5*sin(p.x*.013+s);
    if(p.y<top){int t=p.y<24.?3:2;PIC=vec4(under(OAK,t-int(lines(p/470.,s+9.,.022,.55))),1);EDGE=300.;}
    float lip=786.+9.*exp(-sq2((p.x-(CELL==0?262.:240.))/95.));
    if(p.y>lip){float y=(p.y-lip)/36.,u=(p.x-(CELL==0?262.:240.))/118.;bool worn=length(vec2(u,y))+.12*(noise(p*vec2(.02,.2))-.5)<1.;
        int t=worn?3:2-int(p.y>836.);PIC=vec4(under(OAK,t-(worn?0:int(lines(p/470.,s+5.,.022,.6)))),1);EDGE=310.;}
    vec2 c=vec2(CELL==0?p.x-46.:p.x-442.,p.y-823.);
    if(p.y>lip-8.)lay(sdBox(c,vec2(38,36))-4.,under(IRON,c.x+c.y<-52.?3:c.x-c.y*.5>26.?1:2),320.);
    if(p.y>lip-8.){nailAt(c,vec2(-14,-12),.2);nailAt(c,vec2(14,12),.6);}
}
void post(vec2 p){                                       // 240 wide with its shadow, 1600 long
    float s=float(CELL)*5.+2.,adze=4.*noise(vec2(p.y*.013,s))+.8*noise(vec2(p.y*.05,s+4.));
    if(p.x>150.&&p.x<232.)PIC=vec4(INKED,.6);
    float x=p.x-100.,h=94.;if(abs(x)>h+adze-3.)return;
    float bevel=x<-62.+adze?0.:x>50.-adze?2.:1.;
    int k=bevel<.5?3:bevel>1.5?1:2;float b=noise(vec2(p.x*.05,p.y*.006)+s);
    if(bevel==1.&&x+60.*(b-.5)>34.)k=1;
    k-=int(lines(vec2(p.y,p.x+bevel*40.)/330.,s+bevel*3.,.030,.56));
    PIC=vec4(under(OAK,max(k,0)),1);EDGE=(5.+bevel)*10.;
    if(CELL==1){vec2 e=(p-vec2(88,700))/vec2(10.,20.);float R=length(e*(1.+.12*(noise(e*1.3)-.5)));if(abs(R-1.8)<.16||abs(R-2.7)<.13)PIC.rgb=hex(OAK[1]);if(R<1.)PIC.rgb=hex(OAK[0]);}
    // an iron hoop, driven on hot
    float y=abs(p.y-(CELL==0?338.:352.)-x*.03);
    if(y<30.){PIC.rgb=under(IRON,bevel<.5?4:bevel>1.5?1:2+int(p.y-x*.4<322.));EDGE=100.+bevel;}
    nailAt(p,vec2(94,CELL==0?338.:352.),.3);
    // the shadow of the machine
    if(p.y<118.+.22*x+6.*(noise(vec2(p.x*.05,s))-.5)){PIC.rgb=hex(OAK[0]);EDGE=5.;}
}
vec4 paint(vec2 at){PIC=vec4(0);EDGE=0.;if(ARG==0)wing(at);else post(at);return PIC;}
void scene(vec3 p){}
