//@ shot 4.0 sharp=.9 hold=.06 key=-.7,.7
//@ shot 3.4 sharp=.9 hold=.06 key=1,.4
//@ shot 2.6 sharp=.9 hold=.05 key=1,.4
//@ shot 3.4 sharp=.9 hold=.06 key=-.3,1
//@ shot 2.6 sharp=.9 hold=.05 key=.4,1
//@ shot 3.2 sharp=.9 hold=.05 key=-.4,1
//@ shot 4.0 sharp=.9 hold=.05 key=.7,.6
//@ shot 3.4 sharp=.9 hold=.05 key=-.7,.7
//@ shot 3.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 3.6 sharp=.9 hold=.05 key=-.7,.7
// Every creature in wild.glsl, lit the way the storyboard wants it.
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "wild.glsl"
const int GROUND=80,LOG=81;
Beast A,B,C3;Trout F;Bird E1,E2;Hare H;mat3 R=mat3(1);vec3 P=vec3(0);float X=0.;
float hill(vec2 p){return .10*noise(p*.6)+.05*noise(p*2.1);}
void scene(vec3 p){
    if(SHOT==0||SHOT==1)deer(p,A);
    if(SHOT==0||SHOT==6||SHOT==7)put(p.y-hill(p.xz)+.09,GROUND,p);
    if(SHOT==2){
        deer(p-vec3(X,0,0),A);put(p.y-hill(p.xz)+.09,GROUND,p);
        vec3 a=vec3(-1.6,.05,.5),b=vec3(1.2,.62,-.35);                 // the windfall
        float d=sdLimb(p,a,b,.24,.15)-.05*noise(p*vec3(3,9,9));
        d=min(d,sdLimb(p,mix(a,b,.75),vec3(.75,1.05,-.6),.055,.02));d=min(d,sdLimb(p,mix(a,b,.55),vec3(-.35,.95,.45),.05,.02));
        d=min(d,sdLimb(p,mix(a,b,.9),vec3(1.45,.95,-.1),.05,.02));
        put(d*.8,LOG,p);
    }
    if(SHOT==3||SHOT==4)trout((p-P)*R,F);
    if(SHOT==5)bird((p-P)*R,E1);
    if(SHOT==6){vec3 q=p;q.x=-q.x;bison(q-vec3(X,0,0),A);bison(q-vec3(X-3.3,0,-2.4),B);bison(q-vec3(X+2.6,0,-4.),C3);}
    if(SHOT==7)hare(p,H);
    if(SHOT==8){
        put(sdLimb(p,vec3(-.02,-1.5,0),vec3(.02,.0,0),.075,.062)-.02*noise(p*vec3(9,3,9)),LOG,p);      // a grave post
        put(sdLimb(p,vec3(-.42,-.26,0),vec3(.38,-.20,0),.045,.050)-.02*noise(p*vec3(3,9,9)),LOG,p);
        bird(p-P,E1);bird(vec3(-1,1,1)*(p-vec3(-.33,-.205,0)),E2);
    }
}
// Black trunks with a wandering edge. n across the frame.
float trunks(vec2 uv,float n,float w,float seed){
    float g=0.;
    for(int i=-1;i<=1;i++){
        float k=floor(uv.x*n)+float(i);vec2 r=hash2(vec2(k,seed));
        float x=(k+.5+(r.x-.5)*.7)/n+(r.y-.5)*.12*uv.y,ww=w*(.6+.8*r.y)*(1.+.25*uv.y*uv.y)+.010*(noise(uv.y*9.+k*7.)-.5);
        ww+=.05*smoothstep(-.22,-.5,uv.y)*w/.05;
        g=max(g,step(abs(uv.x-x),ww));
        float b=uv.y-(.05+.35*r.x)-abs(uv.x-x)*(.5-r.y)*1.6;                                       // a dead bough
        g=max(g,step(abs(b),.007+.010*step(abs(uv.x-x),.10))*step(abs(uv.x-x),.10+.16*r.x)*step(.35,r.y));
    }
    return g;
}
void shoot(vec2 uv){
    Cam c;vec3 l;float px,amb=0.;int bg=0;
    if(SHOT==0){        // mist between the trunks. He grazes, hears it, lifts his head
        c=lens(vec3(.55-.10*U,.75,-3.7),vec3(.42-.06*U,.98,0),1.72);px=3.7*PIX/1.72;
        float up=glide(.7,1.5,T);
        A=wildStand(BUCK,T,.45*ease(1.7,2.3,T),.55*up,1.-up,px);l=normalize(vec3(-.55,.55,.45));
        INK=1.;
        INK*=1.-trunks(uv+vec2(.05*U-.10,0),1.7,.030,5.)*step(.27,abs(uv.x-.27));
        INK=max(INK,step(uv.y,-.18+.05*noise(uv.x*3.+T*.25)+.02*noise(uv.x*9.-T*.3)));          // ground mist swallows their feet
        if(abs(uv.x+.93+.12*U)<.10+.012*noise(uv.y*8.)||abs(uv.x-.97+.02*U)<.09+.014*noise(uv.y*7.+4.))INK=0.;
    }else if(SHOT==1){  // the head, one lamp
        c=lens(vec3(1.35,1.42,-1.95),vec3(.92-.03*U,1.58,-.12),2.05);px=2.1*PIX/2.05;
        A=wildStand(BUCK,T+3.,.40+.30*ease(1.2,1.8,T),.4,0.,px);l=normalize(vec3(1.,.5,-.6));
        vec3 ns=toScreen(c,A.poll+A.H*vec3(.36,-.05,0));
        INK=wildBreath(uv,ns.xy+vec2(.02,0),normalize(vec2(1.,-.12)),.17,1.7,T+.5);
    }else if(SHOT==2){  // over the windfall and into the light
        float u=remap(.0,.92,U);X=-2.9+5.6*u;
        c=lens(vec3(-.4+.9*U,.55,-6.4),vec3(-.2+.8*U,1.22,0),1.75);px=6.4*PIX/1.75;
        A=wildLeap(BUCK,u,.85,px);l=normalize(vec3(.6,.4,.6));
        INK=1.;
        INK*=1.-trunks(uv+vec2(.12*U,0),1.3,.030,11.);
    }else if(SHOT==3){  // under water: shafts, the silver ceiling, a slow turn at the fly
        c=lens(vec3(.10,-.02,-.80),vec3(.06,.03,0),1.55);px=.82*PIX/1.55;
        float tu=glide(1.5,2.7,T);
        F=troutSwim(T,.35+.4*bump(1.4,1.8,2.4,3.,T),px);F.curl+=.9*bump(1.5,2.0,2.3,3.,T);
        P=vec3(mix(-.45,.10,glide(0.,2.,T))+.05*tu,.01*sin(T*2.)+.05*tu,.0);R=wildAim(.25+.75*tu,.12*tu,.10*sin(T*1.7));
        l=normalize(vec3(-.25,1.,-.45));
        float w=.36+.030*noise(vec2(uv.x*4.+T*.9,T*.7))+.02*noise(vec2(uv.x*11.-T*1.3,3.));
        INK=step(w,uv.y);
        float a=(uv.x+.30*uv.y+.12)*1.;                                       // light leaning down through it
        for(int i=0;i<4;i++){float x0=-.95+.55*float(i)+.05*sin(T*.5+float(i)*2.),ww=(.022+.035*hash(float(i)+2.))*(1.+1.2*(w-uv.y))*(.7+.3*sin(T*.9+float(i)*3.));
            if(abs(uv.x-x0+.55*(w-uv.y))<ww&&uv.y>-.30+.25*hash(float(i)+9.)+.05*noise(uv.x*20.))INK=max(INK,1.);}
    }else if(SHOT==4){  // it bursts out, every drop backlit
        c=lens(vec3(0,.28,-1.15),vec3(0,.31,0),1.55);px=1.15*PIX/1.55;
        F=troutLeap(T*.8+.2,px);float a=U*1.15;
        P=vec3(-.30+.52*U,-.36+3.05*a*(1.05-a),0);R=wildAim(.25,1.15-2.3*U,-.25+1.1*U);l=normalize(vec3(.3,.8,-.35));
    }else if(SHOT==5){  // the eagle, near enough to hear
        c=lens(vec3(.95,.55,-1.25),vec3(-.05,.0,.05),1.30);px=1.6*PIX/1.30;
        E1=birdSoar(EAGLE,T,px);P=vec3(-1.5+3.*U,.12-.2*U,.25*sin(U*3.));R=wildAim(.05+.15*U,-.03,-.80+.2*sin(T*.9));l=normalize(vec3(-.6,.6,-.5));
        // plains far below, the river, long shadows of nothing
        vec2 g=uv+vec2(.10*T,.02*T);INK=1.;
        float rv=abs(g.y+.10+.16*sin(g.x*2.1)+.05*sin(g.x*6.))-.030;INK=step(0.,rv);
        INK*=step(.36,noise(g*vec2(2.2,6.)+4.)+.12*noise(g*vec2(9.,20.)));
    }else if(SHOT==6){  // the herd, walking left out of the sun
        c=lens(vec3(-.5,.40,-6.4),vec3(-.5,1.25,0),1.6);px=6.4*PIX/1.6;X=-1.4+T*.7;
        A=wildWalk(BISON,X,px);B=wildWalk(BISON,X+.7,px*1.3);C3=wildWalk(BISON,X+.35,px*1.5);l=normalize(vec3(.8,.5,.45));
        INK=step(uv.y,.30+.06*noise(uv.x*2.+T*.1)+.03*noise(uv.x*7.));
        float du=.10+.07*fbm(vec2(uv.x*3.-T*.35,T*.2),3)-.10*sat(-uv.x);INK=max(INK,step(uv.y+.29,du)*step(-.29,uv.y));
    }else if(SHOT==7){  // a jackrabbit hears the wagons
        c=lens(vec3(.22,.20,-1.30),vec3(.00,.29,0),1.85);px=1.30*PIX/1.85;
        H=hareSit(T,ease(1.4,1.8,T),px);l=normalize(vec3(-.55,.62,-.5));amb=.0;
    }else if(SHOT==8){  // ravens on a grave post
        c=lens(vec3(.10,-.05,-2.1),vec3(.03,.06,0),1.75);px=2.1*PIX/1.75;
        float q=1.-ease(0.,.72,U);E1=birdLand(RAVEN,U,px);P=vec3(-1.5*q,.02+.75*q*q,0);E2=birdPerch(RAVEN,T+2.,px);
        l=normalize(vec3(-.5,.5,-.6));INK=1.;
    }else{              // geese across the moon, crows, an eagle very high
        INK=disc(uv,vec2(-.18,.08),.36);
        float k=geese(uv,vec2(.35-.22*T,.12),.15,9.,.15,-1.,T);
        k=max(k,farEagle(uv,vec2(-.30+.03*T,-.12),.30,.12+.05*T,T));
        float far=max(crows(uv,vec2(.62,-.22),vec2(.30,.16),.12,6,T),0.);
        INK=abs(INK-max(k,far));
        float h=-.36+.05*noise(uv.x*2.)+.02*noise(uv.x*8.);if(uv.y<h){INK=0.;SPECK=0.;}
        return;
    }
    vec3 rd=ray(c,uv);
    float t=march(c.ro,rd,.05,40.);
    if(t>0.){
        vec3 p=c.ro+rd*t,n=normal(p,.0012*t);float f=footprint(t);DEPTH=t;ID=2.;
        if(M==GROUND){
            ID=1.;INK=0.;
            if(SHOT==0)INK=1.;
            if(SHOT==0&&uv.y<-.41+.05*noise(uv.x*4.)+.09*uv.x*uv.x)INK=0.;
        }else if(M==LOG){INK=0.;ID=3.;}
        else if(SHOT==0||SHOT==8){INK=0.;ID=2.;if(SHOT==0&&(M==WPALE||M==WEYE))INK=paintWild(n,rd,normalize(vec3(-.2,.5,-1.)),1.,f,0.)*step(.5,noise(p*3.));INK=0.;}
        else if(SHOT==2||SHOT==6)INK=0.;
        else if(SHOT==5){INK=M==WPALE||M==WBILL?1.:0.;RIM=-1.35;}
        else {INK=paintWild(n,rd,l,shadow(p,l,.02,2.,14.),f,amb);if(SHOT==7)RIM=1.;}
    }
    if(SHOT==4){        // black water, a crown of spray, drops
        float w=-.36+.02*sin(uv.x*9.+T*4.)*exp(-uv.x*uv.x*6.);
        if(uv.y<w){INK=0.;ID=4.;
            if(abs(uv.y-w+.05)<.010+.006*sin(uv.x*17.+T*3.)&&abs(uv.x)<.55+.2*sin(T))INK=1.;
            if(abs(uv.y-w+.10)<.008&&abs(uv.x+.1*sin(T*2.))<.30)INK=1.;
        }
        for(int i=0;i<26;i++){
            vec2 r=hash2(vec2(float(i),4.)),r2=hash2(vec2(float(i),8.));
            float s=T-.55*r2.x,x=-.34+(r.x-.5)*.22+(r.x-.5)*.75*s,y=w+(.55+1.05*r.y)*s-1.05*s*s;
            float z=.010+.018*r2.y;
            if(s>0.&&y>w&&length((uv-vec2(x,y))*vec2(1.15,1.))<z){INK=1.;SPECK=1.;}
        }
    }
}
#include "head.glsl"
