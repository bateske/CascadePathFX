//@ shot 3.2 sharp=.9 hold=.05 key=.3,1
//@ shot 4.0 sharp=.9 hold=.05 key=0,1
//@ shot 5.2 sharp=.9 hold=.05 key=-.7,1
//@ shot 3.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 4.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 4.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 4.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 3.6 sharp=.9 hold=.05 key=-.7,1
//@ shot 4.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 4.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 4.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 3.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 3.4 sharp=.9 hold=.05 key=-.5,1
//@ shot 4.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 3.0 sharp=.9 hold=.05 key=-.5,1
//@ shot 3.0 sharp=.9 hold=.05 key=-.5,1
// 0 fort, 1 gate, 2 cabin, 3 window, 4 town, 5 mill, 6 grave far, 7 grave close,
// 8 raft from behind, 9 raft side, 10 camp, 11 signpost, 12 broken wheel, 13 bonnet, 14 gear, 15 grave with the hat
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "build.glsl"
const int GROUND=80,HILL=81;
const float FACE=-PI/2.;                 // turns a prop's +x towards the lens
const float CABIN_A=FACE-.42;
vec4 RAFT;                               // heave, roll, pitch, yaw
float ground(vec2 p){return .30*(fbm(p*.23,3)-.5)+.05*(noise(p*1.9)-.5);}
float swell(vec2 p){return .16*sin(p.x*1.1+T*1.9+.6*sin(p.y*.7))+.13*sin(p.y*1.7-T*1.5+p.x*.5)+.10*(noise(p*1.9+vec2(T*1.3,0))-.5);}
vec3 aboard(vec3 p){                      // world to raft
    p.y-=RAFT.x;p=bTurn(p,RAFT.w);p.yz=rot(RAFT.y)*p.yz;p.xy=rot(RAFT.z)*p.xy;return p;
}
void scene(vec3 p){
    if(SHOT==0){
        put((p.y-ground(p.xz)*2.)*.9,GROUND,p);
        fort(bTurn(p,FACE+.42),0.,T);
    }else if(SHOT==1){
        put((p.y-ground(p.xz))*.9,GROUND,p);
        fort(bTurn(p,FACE),ease(.05,.95,U),T);
    }else if(SHOT==2){
        put((p.y-ground(p.xz)*.6)*.9,GROUND,p);
        cabin(bTurn(p,CABIN_A),ease(.12,.6,U),1.,T);
    }else if(SHOT==3){
        cabin(bTurn(p,FACE),0.,ease(.1,.6,U),T);
    }else if(SHOT==4){
        float h=2.5*(fbm(p.xz*.02+3.,3)-.5)*smoothstep(6.,-30.,p.z);
        put((p.y-h)*.9,GROUND,p);town(p);
    }else if(SHOT==5){
        put(p.y+.35+.05*sin(p.x*2.+T*2.)*sin(p.z*3.-T),HILL,p);
        put((p.y-1.6*smoothstep(-2.8,-1.5,p.z)+.8)*.6,GROUND,p);
        mill(p,T*.55);millFoam(p);
    }else if(SHOT==6||SHOT==7){
        float g=SHOT==6?-.016*p.x*p.x-.05*max(p.z,0.)+.25*(noise(p.xz*.25)-.5)-.05:-.05*p.x*p.x*.3+.05*(noise(p.xz*1.3)-.5);
        put((p.y-g)*.8,GROUND,p);
        if(SHOT==6)grave(bTurn(p,FACE-.5),0,0.,T);
        else grave(bTurn(p,FACE+.42),2,1.,T);
    }else if(SHOT==8||SHOT==9){
        put((p.y-swell(p.xz))*.7,HILL,p);
        raft(aboard(p),.6*sin(T*1.3),.25-.25*cos(T*2.1),T);
    }else if(SHOT==10){
        put((p.y-.05*(noise(p.xz*2.)-.5))*.9,GROUND,p);
        campKettle(p,.06*sin(T*2.1));
        bedroll(bTurn(p-vec3(-1.50,0,.25),.95));
        barrel(p-vec3(1.45,0,.20));
        for(int i=0;i<3;i++){float a=float(i)*2.1+.3;put(sdLimb(p,vec3(.42*cos(a),.05,.42*sin(a)),vec3(-.05*cos(a),.12,-.05*sin(a)),.055,.045),B_LOG,p);}
    }else if(SHOT==11){
        put((p.y-ground(p.xz)*.5)*.9,GROUND,p);
        signpost(p);
        vec3 q=p-vec3(1.75,.60,-.45);q.xz=rot(.5)*q.xz;q.yz=rot(.42)*q.yz;q.xy=rot(.5)*q.xy;brokenWheel(q);
    }else if(SHOT==12){
        put((p.y-ground(p.xz)*.3)*.9,GROUND,p);
        vec3 q=p-vec3(-.15,.66,.1);q.xz=rot(-.35)*q.xz;q.yz=rot(.35)*q.yz;brokenWheel(q);
        q=p-vec3(.75,.06,-.55);q.xz=rot(.5)*q.xz;looseSpoke(q);
        q=p-vec3(-.70,.05,-.72);q.xz=rot(-.25)*q.xz;looseSpoke(q);
    }else if(SHOT==14){
        put((p.y-.03*(noise(p.xz*2.)-.5))*.9,GROUND,p);
        coffeePot(bTurn(p-vec3(-1.02,0,-.35),PI-.3)*.5);
        bedroll(bTurn(p-vec3(-.22,0,-.1),.48));
        barrel(p-vec3(.60,0,.25));
        crate(p-vec3(1.40,0,-.05),vec3(.36,.27,.28),2.);
    }else if(SHOT==15){
        put((p.y+.05*p.x*p.x*.3-.05*(noise(p.xz*1.3)-.5))*.8,GROUND,p);
        grave(bTurn(p,FACE+.42),1,0.,T);
    }else if(SHOT==13){
        bonnetInside(p,.02*sin(T*2.1),1.,T);
    }
}
float hitSet(Cam c,vec3 rd,float t0,float t1,out vec3 p,out vec3 n,out float px){
    float t=march(c.ro,rd,t0,t1);if(t<0.)return t;
    p=c.ro+rd*t;px=footprint(t);n=normal(p,max(px*.04,.0015));DEPTH=t;return t;
}
void shoot(vec2 uv){
    vec3 rd,l,p,n,k;Cam c;float t,px;
    if(SHOT==0){
        // Last light. The fort against the after-glow, one lantern lit.
        c=lens(vec3(-7.+T*.35,2.2,-42.),vec3(1.5,7.6,8.),1.9);rd=ray(c,uv);bPx=footprint(42.);
        float edge=.30+.05*sin(uv.x*3.1+1.+T*.03)+.10*(fbm(vec2(uv.x*2.3+T*.05,uv.y*5.),4)-.5)-.10*uv.x;
        INK=step(uv.y,edge);
        vec2 b=banks(uv-vec2(0,-.22),T*.012,3.,.36);INK*=1.-b.x*step(uv.x,.2)*step(uv.y,.16);
        t=hitSet(c,rd,10.,120.,p,n,px);
        if(t>0.){
            if(M==GROUND){INK=0.;ID=1.;}
            else{k=normalize(vec3(.95,.22,.45));INK=paintBuild(n,rd,k,shadow(p,k,.1,20.,20.),px,.0);ID=2.;}
        }
        vec3 lp=FORT_LAMP;lp.xz=rot(-(FACE+.42))*lp.xz;
        INK=max(INK,disc(uv,toScreen(c,lp).xy,.020));
    }else if(SHOT==1){
        float open=ease(.05,.95,U);
        c=lens(vec3(1.3-.4*U,1.35,-12.5+1.2*U),vec3(-.25,2.6,0.),1.45);rd=ray(c,uv);bPx=footprint(11.);
        vec3 lamp=vec3(-6.5,2.2,.5),lw=lamp;lw.xz=rot(-FACE)*lw.xz;
        float edge=.33+.06*uv.x+.09*(fbm(vec2(uv.x*2.+T*.03,uv.y*3.+4.),4)-.5);
        INK=step(uv.y,edge);INK=max(INK,stars(uv,.010,4.)*step(edge+.03,uv.y));SPECK=step(edge+.03,uv.y);
        t=hitSet(c,rd,1.,60.,p,n,px);
        if(t>0.){
            SPECK=0.;
            vec3 q=bTurn(p,FACE);l=normalize(lw-p);
            if(M==GROUND){INK=q.x<0.?1.:gateLight(q,open,lamp);ID=1.;}
            else{
                k=normalize(vec3(-.90,.42,-.12));
                vec3 hand=vec3(-.05,1.7,-.9),lh=normalize(hand-p);  // the porter's lantern in the gateway
                INK=paintBuild(n,rd,l,shadow(p,l,.05,distance(lw,p),20.),px,0.);
                if(open>.12)INK=max(INK,paintBuild(n,rd,lh,shadow(p,lh,.05,distance(hand,p),30.)*step(distance(hand,p),5.),px,0.));
                INK=max(INK,paintBuild(n,rd,k,.62*shadow(p,k,.05,6.,20.),px,0.));
                ID=2.;
            }
        }
    }else if(SHOT==2){
        float open=ease(.12,.6,U);
        c=lens(vec3(.4-.4*U,1.25,-13.4+.6*U),vec3(-.25,2.45,0),1.72);rd=ray(c,uv);bPx=footprint(12.);
        float edge=-.12+.05*uv.x+.10*(fbm(vec2(uv.x*2.6+T*.02,uv.y*9.),4)-.5);
        INK=step(uv.y,edge);INK=max(INK,stars(uv,.016,7.)*step(edge+.04,uv.y));SPECK=step(edge+.04,uv.y);
        t=hitSet(c,rd,1.,60.,p,n,px);
        if(t>0.){
            SPECK=0.;vec3 q=bTurn(p,CABIN_A);
            if(M==GROUND){INK=cabinLight(q,open,CABIN_LAMP)*step(length(q),9.5);ID=1.;}
            else{k=normalize(vec3(-.62,.80,.02));INK=paintBuild(n,rd,k,shadow(p,k,.12,6.,40.),px,.0);ID=2.;}
        }
    }else if(SHOT==3){
        c=lens(vec3(-1.5,1.62,-4.6),vec3(-1.10,1.47,-2.1),2.3);rd=ray(c,uv);bPx=footprint(2.5);
        t=hitSet(c,rd,.5,30.,p,n,px);
        if(t>0.){k=normalize(vec3(-.55,.80,-.35));INK=paintBuild(n,rd,k,M==B_PETAL?0.:.75,px,.0);ID=2.;}
    }else if(SHOT==4){
        // The valley from the last ridge.
        c=lens(vec3(-6.+T*.6,33.,-110.),vec3(1.,7.6,0),3.0);rd=ray(c,uv);bPx=footprint(112.);
        float h=.33+.16*ridged(vec2(uv.x*.9+4.,.5),4)+.03*uv.x;
        INK=step(h,uv.y);
        t=hitSet(c,rd,20.,260.,p,n,px);
        k=normalize(vec3(-.72,.46,-.52));
        if(t>0.){
            if(M==GROUND){INK=0.;ID=1.;}
            else{INK=paintBuild(n,rd,k,shadow(p,k,.3,60.,20.),px,.0);ID=M==B_SHAKE?3.:2.;if(M==B_SHAKE)RIM=-1.;}
        }
        for(int i=0;i<3;i++){
            vec3 s=TOWN_SMOKE[i];vec2 a=uv-toScreen(c,s).xy;
            float y=a.y,x=a.x-.02*sin(y*14.-T*1.2+float(i))*sat(y*5.);
            if(y>0.&&y<.30&&(t<0.||M==GROUND)&&abs(x)<.013+.045*y+.008*sin(y*40.-T*3.))INK=uv.y>h?0.:1.;
        }
    }else if(SHOT==5){
        c=lens(vec3(7.0+T*.12,2.0,-14.6),vec3(.6,3.75,-2.6),1.55);rd=ray(c,uv);bPx=footprint(12.);
        INK=0.;
        t=hitSet(c,rd,1.,60.,p,n,px);
        k=normalize(vec3(-.35,.50,-.80));
        if(t>0.){
            if(M==HILL){INK=step(.76,noise(vec2(p.x*.5+T*.7,p.z*1.8-T*.5)));ID=1.;}
            else if(M==GROUND){INK=0.;ID=1.;}
            else{INK=paintBuild(n,rd,k,shadow(p,k,.05,14.,20.),px,.0);ID=2.;}
        }
    }else if(SHOT==6){
        c=lens(vec3(0,.35,-9.5),vec3(.5+.05*T,1.5,0),1.9);rd=ray(c,uv);bPx=footprint(9.);
        vec2 sun=vec2(-.12,-.10);
        INK=disc(uv,sun,.24);
        t=hitSet(c,rd,1.,40.,p,n,px);
        if(t>0.){k=normalize(vec3(.4,.25,1.));INK=paintBuild(n,rd,k,1.,px,0.)*step(50.,float(M))*step(float(M),59.);ID=2.;}
    }else if(SHOT==7||SHOT==15){
        c=SHOT==7?lens(vec3(-.35+.05*T,.85,-2.6),vec3(.10,.66,0.),1.75):lens(vec3(-.35+.05*T,1.0,-3.0),vec3(.10,.82,0.),1.72);rd=ray(c,uv);bPx=footprint(2.7);
        INK=step(uv.y,.10+.05*sin(uv.x*2.+.5)+.10*(fbm(vec2(uv.x*2.,uv.y*6.),4)-.5));
        INK=0.;
        t=hitSet(c,rd,.5,40.,p,n,px);
        k=normalize(SHOT==7?vec3(.55,.42,-.62):vec3(.58,.16,-.70));
        if(t>0.){INK=M==GROUND?0.:paintBuild(n,rd,k,shadow(p,k,.02,3.,20.),px,.0);ID=float(M);}
    }else if(SHOT==8||SHOT==9){
        RAFT=vec4(.16+.14*sin(T*1.9),.09*sin(T*1.5),.12*sin(T*1.9+.8),SHOT==8?-1.05:.12);
        if(SHOT==8)c=lens(vec3(-2.4,4.4,-7.4),vec3(-.2,.7,0),1.75);
        else c=lens(vec3(.2,1.7,-9.),vec3(-.6,1.05,0),1.6);
        rd=ray(c,uv);bPx=footprint(9.);
        t=hitSet(c,rd,.5,60.,p,n,px);
        k=normalize(SHOT==8?vec3(-.78,.50,-.38):vec3(-.55,.62,-.56));
        if(t>0.){
            if(M==HILL){
                vec3 q=aboard(p);INK=step(.80,noise(vec2(p.x*.40+T*1.2,p.z*1.3+.6*sin(p.x*.5))))*step(1.1,sdBox(q.xz+vec2(.3,0),vec2(3.,1.6)));
                ID=1.;
            }else{INK=paintBuild(n,rd,k,shadow(p,k,.05,8.,20.),px,.0);ID=2.;}
        }
    }else if(SHOT==10){
        c=lens(vec3(.1+.04*T,.95,-4.1),vec3(.02,.92,0),1.45);rd=ray(c,uv);bPx=footprint(4.);
        vec3 fire=vec3(.03*sin(T*9.),.40,-.06+.03*sin(T*7.));
        t=hitSet(c,rd,.5,30.,p,n,px);
        if(t>0.){
            l=normalize(fire-p);float d=distance(p,fire);
            if(M==GROUND){INK=step(d,1.25+.25*noise(vec2(atan(p.x,p.z)*4.,T*3.)))*shadow(p+vec3(0,.02,0),l,.02,d,20.);ID=1.;}
            else{INK=paintBuild(n,rd,l,shadow(p,l,.03,d-.1,20.)*step(d,2.6),px,.0);
                k=normalize(vec3(-.70,.52,-.48));INK=max(INK,paintBuild(n,rd,k,.60,px,0.));ID=float(M);}
        }
        // Stand-in fire. It climbs round the back of the pot, so the pot is cut out in black.
        vec2 f=uv-toScreen(c,vec3(0,.04,0)).xy;float x=f.x-.04*sin(f.y*11.-T*7.)*f.y*3.;
        float top=.68-1.75*abs(x)-.15*noise(vec2(x*13.+3.,T*4.))-.18*abs(fract(x*7.+.3*sin(T*3.)+.5)-.5);
        if(t>0.&&M==B_IRON)INK=0.;
        if(f.y>-.01&&f.y<top&&(t<0.||M==GROUND||p.z>.25))INK=1.;
    }else if(SHOT==14){
        c=lens(vec3(.1+.05*T,.95,-3.9),vec3(.22,.42,0),1.75);rd=ray(c,uv);bPx=footprint(4.);
        t=hitSet(c,rd,.5,30.,p,n,px);
        k=normalize(vec3(-.52,.50,-.69));
        if(t>0.){INK=M==GROUND?0.:paintBuild(n,rd,k,shadow(p,k,.02,4.,20.),px,.0);ID=float(M);}
    }else if(SHOT==11){
        c=lens(vec3(-1.1+.1*T,.85,-5.2),vec3(.35,1.42,0),1.55);rd=ray(c,uv);bPx=footprint(5.2);
        t=hitSet(c,rd,.5,30.,p,n,px);
        k=normalize(vec3(-.55,.45,-.72));
        if(t>0.){INK=M==GROUND?0.:paintBuild(n,rd,k,shadow(p,k,.03,5.,20.),px,.0);ID=float(M);}
    }else if(SHOT==12){
        c=lens(vec3(-.5+.12*T,.75,-2.9),vec3(.05,.60,0),1.45);rd=ray(c,uv);bPx=footprint(2.9);
        t=hitSet(c,rd,.4,30.,p,n,px);
        k=normalize(vec3(-.62,.55,-.55));
        if(t>0.){float s=shadow(p+n*.004,k,.03,4.,20.);INK=M==GROUND?0.:paintBuild(n,rd,k,s,px,.0);ID=float(M);}
    }else if(SHOT==13){
        vec2 j=shake(.012,2.3);
        c=lens(vec3(.95,1.78+j.y,.06),vec3(-2.,1.88+j.x,.02),1.02,j.x);rd=ray(c,uv);bPx=footprint(2.4);
        l=normalize(vec3(-1.,.35,.25));
        vec2 hz=skyScreen(c,vec3(-1,0,0));
        INK=step(hz.y-.05+.012*sin(uv.x*9.),uv.y);                 // the plain outside
        t=hitSet(c,rd,.1,8.,p,n,px);
        if(t>0.){l=normalize(BONNET_HOLE-vec3(.1,0,0)-p);INK=paintBuild(n,rd,l,1.,px,.0);ID=float(M);}
    }
}
#include "head.glsl"
