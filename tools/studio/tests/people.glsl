// The company. 0 line-up at 20 pixels, 1 the walk across the sun, 2 night and one
// lantern, 3 the fiddle by the fire, 4 Ida waves, 5 at the grave, 6 asleep on her
// mother's lap, 7 carried to bed.
//@ shot 4.0 sharp=.8 hold=.05
//@ shot 5.0 sharp=.8 hold=.05
//@ shot 4.0 sharp=.9 gain=1.25 hold=.05 key=.75,.65
//@ shot 5.0 sharp=.9 hold=.06 key=.6,.8
//@ shot 4.0 sharp=.9 hold=.05 key=.7,.7
//@ shot 5.0 sharp=.9 hold=.05 key=-.8,.6
//@ shot 4.0 sharp=.9 hold=.06 key=.6,.8
//@ shot 4.0 sharp=.9 hold=.06 key=.6,.8
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "people.glsl"
const int GROUND=90,EMBER=91,LOG=92;
float X,FLK;vec3 LAMP;bool DIM=false;   // the lamp must not shade its own light
float lay(vec2 p){return .10*noise(p*.5)+.03*noise(p*2.1)-.07;}
void scene(vec3 p){
    put((p.y-(SHOT==1||SHOT==5?lay(p.xz)-.10*p.z*p.z:0.))*.6,GROUND,p);   // a ridge, so feet show
    company(p);
    if(SHOT==1){goad(p,CAST[0],normalize(vec3(.80,.52,.0)));wildflower(p,outof(CAST[2],handL(CAST[2])),vec3(0,1,0),vec3(0,.2,-1),.10);}
    if(SHOT==2&&!DIM)lantern(p,CAST[0],.10*sin(T*2.6));
    if(SHOT==3)fiddle(p,CAST[0]);
    if(SHOT==4)wildflower(p,outof(CAST[0],handL(CAST[0])),normalize(vec3(.12,1,-.10)),normalize(vec3(.25,.3,-1.)),.085);
    if(SHOT==5){
        put(min(sdBox(p-vec3(-1.05,.45,.02),vec3(.045,.55,.04)),sdBox(p-vec3(-1.05,.72,.0),vec3(.26,.045,.04)))-.008,LOG,p);
        wildflower(p,outof(CAST[2],handR(CAST[2])),normalize(vec3(-.55,.75,-.25)),normalize(vec3(-.3,.7,-.7)),.075);
    }
}
void shoot(vec2 uv){
    X=T*.95;Cam c;vec3 l=normalize(vec3(.6,.5,-.6));
    if(SHOT==0){
        c=lens(vec3(0,1.1,-12.),vec3(0,.95,0),3.6);PEOPLE_PX=footprint(12.);
        CASTN=6;
        CAST[0]=stage(WHO_JONAH,poseStand(T),vec3(-2.6,0,0),0.);CAST[1]=stage(WHO_ADA,poseStand(T+3.),vec3(-1.55,0,0),0.);
        CAST[2]=stage(WHO_IDA,poseStand(T+5.),vec3(-.6,0,0),0.);CAST[3]=stage(WHO_NELL,poseStand(T+8.),vec3(.35,0,0),0.);
        CAST[4]=stage(WHO_EMMET,poseStand(T+11.),vec3(1.35,0,0),0.);CAST[5]=stage(WHO_RIDER,doCarry(poseStand(T+17.)),vec3(2.5,0,0),0.);
    }else if(SHOT==1){
        c=lens(vec3(-X+1.2-.15*T,.42,-13.),vec3(-X+1.2-.15*T,1.35,0),3.3);PEOPLE_PX=footprint(13.);
        CASTN=5;
        CAST[0]=stage(WHO_JONAH,poseWalk(gait(WHO_JONAH,X,.70),.70),vec3(-X-1.5,-.02,0),PI);
        vec3 hold=vec3(-X+.55+.03*sin(T*4.),.84,.14);          // where two hands meet
        CAST[1]=stage(WHO_ADA,poseWalk(gait(WHO_ADA,X,.58)+.3,.58),vec3(-X+.15,-.02,0),PI);
        CAST[2]=stage(WHO_IDA,poseWalk(gait(WHO_IDA,X,.66)+.55,.66),vec3(-X+1.0,-.02,.05),PI);
        CAST[1]=stage(WHO_ADA,doReach(poseWalk(gait(WHO_ADA,X,.58)+.3,.58),vec4(into(CAST[1],hold),1),false),vec3(-X+.15,-.02,0),PI);
        CAST[2]=stage(WHO_IDA,doReach(poseWalk(gait(WHO_IDA,X,.66)+.55,.66),vec4(into(CAST[2],hold),1),false),vec3(-X+1.0,-.02,.05),PI);
        CAST[3]=stage(WHO_NELL,poseWalk(gait(WHO_NELL,X,.60)+.8,.60),vec3(-X+2.4,-.02,0),PI);
        CAST[4]=stage(WHO_EMMET,poseWalk(gait(WHO_EMMET,X,.72)+.15,.72),vec3(-X+3.5,-.02,0),PI);
    }else if(SHOT==2){
        c=lens(vec3(-.25,.95,-3.9),vec3(-.10,1.10,0),1.95);PEOPLE_PX=footprint(3.9);
        CASTN=2;
        CAST[0]=stage(WHO_JONAH,doLantern(poseStand(T),T/1.6),vec3(.45,0,.10),PI+1.25);
        CAST[1]=stage(WHO_EMMET,poseStand(T+4.),vec3(-.95,0,.05),-.80);
        LAMP=outof(CAST[0],handR(CAST[0]))+vec3(0,-.28,0);
    }else if(SHOT==3){
        FLK=.5+.5*noise(T*6.);
        c=lens(vec3(-.25+.04*T,1.05,-3.2),vec3(.14,1.06,0),2.05);PEOPLE_PX=footprint(3.3);
        CASTN=1;
        CAST[0]=stage(WHO_JONAH,doFiddle(poseSit(T,.50),T),vec3(-.25,0,.3),-.75);
        LAMP=vec3(.85+.05*FLK,.50+.12*FLK,-.75);
    }else if(SHOT>=6){
        FLK=.5+.5*noise(T*6.);
        CASTN=2;
        if(SHOT==6){
            c=lens(vec3(-.20+.03*T,.95,-2.9),vec3(-.05,.74,0),1.95);PEOPLE_PX=footprint(3.);
            CAST[0]=stage(WHO_ADA,doCradle(poseSit(T+2.,.52),T,1.),vec3(.25,0,.0),PI+.50);
            CAST[1]=inArms(CAST[0],WHO_IDA,poseAsleep(T,1.),1.);
            LAMP=vec3(-1.25+.05*FLK,.62+.10*FLK,-.75);
        }else{
            c=lens(vec3(-.1,1.45,-2.9),vec3(-.05,1.22,0),1.9);PEOPLE_PX=footprint(2.9);
            CAST[0]=stage(WHO_ADA,doCradle(poseStand(T+2.),T,0.),vec3(.1,0,0),PI*.5+.45);
            CAST[1]=inArms(CAST[0],WHO_IDA,poseAsleep(T,0.),0.);
            LAMP=vec3(-1.6,1.5,-1.0);
        }
    }else if(SHOT==4){
        c=lens(vec3(-.3,.85,-3.2),vec3(.02,.66,0),2.15);PEOPLE_PX=footprint(3.2);
        CASTN=1;
        Pose a=doWave(poseStand(T),(T-.4)/1.7,T);a.hl=vec4(.30,-.26,.12,0);
        CAST[0]=stage(WHO_IDA,a,vec3(0),-1.35);
        l=normalize(vec3(.8,.45,-.35));
    }else{
        c=lens(vec3(.3,.55,-7.),vec3(.12,1.02,0),2.35);PEOPLE_PX=footprint(7.);
        CASTN=3;
        CAST[0]=stage(WHO_JONAH,doHat(poseStand(T),(T-.3)/2.4),vec3(.62,0,.2),PI);
        CAST[1]=stage(WHO_ADA,poseStand(T+6.),vec3(1.55,0,.1),PI);
        CAST[2]=stage(WHO_IDA,poseLayFlower(T,(T-1.2)/1.8),vec3(-.32,0,-.15),PI);
        l=normalize(vec3(-.85,.30,-.12));
    }
    vec3 rd=ray(c,uv);
    float s=0.;
    if(SHOT==0||SHOT==4)s=1.;
    if(SHOT==1){vec2 at=vec2(-.18-.02*T,-.02);s=disc(uv,vec2(-.02,-.22),.70);}
    if(SHOT==2){s=stars(uv,.010,3.);SPECK=s;}
    if(SHOT==3){vec2 q=(uv-vec2(.10,-.42))/vec2(.95,.98);s=step(length(pow(abs(q),vec2(1.25))),.86+.02*sin(uv.x*30.));s*=step(.03,abs(uv.x-.52-.05*uv.y))*step(.025,abs(uv.x+.46-.05*uv.y));}   // lamplit canvas
    if(SHOT==5){vec2 b=banks(uv-vec2(0,-.08),T*.01,5.,.50);s=step(uv.y,.26+.10*fbm(vec2(uv.x*2.2+T*.02,3.),4)+.06*uv.x);}
    INK=s;
    castFor(c.ro,rd);float t=march(c.ro,rd,1.,40.);
    if(t<0.)return;
    vec3 p=c.ro+rd*t,n=normal(p,.003);float px=footprint(t);
    DEPTH=t;
    bool who=M>=10&&M<20;
    if(SHOT==0){INK=M==GROUND?step(-.7,p.z):0.;return;}
    if(SHOT==1){INK=M==PGLOW?1.:0.;ID=1.;return;}
    if(SHOT==2||SHOT==3||SHOT>=6){
        vec3 d=LAMP-p;float r=length(d);d/=r;
        castFor(p,d);DIM=true;float sh=shadow(p+n*.015,d,.03,max(r-(SHOT==2?.16:.1),.05),10.);
        if(M==PGLOW&&SHOT==2){INK=1.;ID=3.;return;}
        float g=exp(-r*r*(SHOT==2?.10:.12));
        if(M==GROUND)INK=dry(.9*step(r,SHOT==2?2.3:1.25+.12*FLK)*sh,strokes(p.xz,px,2.,4.),.3);
        else if(who)INK=paintPerson(n,rd,d,sh,px,.0);
        else INK=.9*step(.45,dot(n,d))*sh;
        ID=M==GROUND?1.:2.;RIM=SHOT==3?-.9:who?.9:0.;if(SHOT==3&&M==GROUND)INK=0.;
        return;
    }
    castFor(p,l);float sh=shadow(p+n*.01,l,.02,5.,20.);
    if(M==GROUND){INK=SHOT==4?1.:.0;ID=1.;return;}
    INK=who?paintPerson(n,rd,l,sh,px,.04):.8*sat(dot(n,l))*sh;ID=2.;RIM=-.8;if(SHOT==5&&M!=PGLOW&&M!=PSKIN){INK=0.;}
}
#include "head.glsl"
