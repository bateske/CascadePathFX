// People at work. 0 the steering sweep, 1 the lead rope waist deep, 2 crouch and
// aim on a ridge under the moon, 3 Ida runs to catch up, 4 a rider at the gallop.
//@ shot 4.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 4.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 4.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 3.0 sharp=.9 hold=.05 key=-.7,.7
//@ shot 3.0 sharp=.9 hold=.05 key=-.7,.7
#include "core.glsl"
#include "march.glsl"
#include "sky.glsl"
#include "people.glsl"
const int GROUND=90,RAFT=91;
float X,HEAVE;vec3 GRIP;
void scene(vec3 p){
    company(p);
    if(SHOT==0){
        for(int i=0;i<4;i++)put(sdCap(p,vec3(-2.6,-.13+.02*float(i%2),-.45+.32*float(i)),vec3(2.4,-.12,-.42+.32*float(i)),.15),RAFT,p);
        sweepOar(p,GRIP+vec3(.55,.18,0),vec3(-3.3,-.35,.1));
    }else if(SHOT==1)rope(p,outof(CAST[0],handR(CAST[0])),vec3(3.6,1.1,.1),.10);
    else{
        put((p.y-.12*noise(p.xz*vec2(.6,1.))+.06+.12*p.z*p.z)*.6,GROUND,p);
        if(SHOT==2)rifle(p,CAST[0]);
        if(SHOT==3)wildflower(p,outof(CAST[0],handL(CAST[0])),normalize(vec3(.5,.8,0)),vec3(0,.2,-1),.09);
    }
}
void shoot(vec2 uv){
    Cam c;vec3 l=normalize(vec3(-.75,.50,-.35));CASTN=1;float s=0.;
    if(SHOT==0){
        HEAVE=sin(T*1.7-1.2);uv=rot(.05*HEAVE)*uv;
        c=lens(vec3(.4,.85,-4.6),vec3(-.05,.92,0),2.1);PEOPLE_PX=footprint(4.6);
        Pose a=poseSweep(T,HEAVE);CAST[0]=stage(WHO_JONAH,a,vec3(.3,0,0),PI);
        GRIP=outof(CAST[0],(handR(CAST[0])+handL(CAST[0]))*.5);
        s=step(uv.y,.40+.08*noise(vec2(uv.x*3.+T*.1,2.)));
    }else if(SHOT==1){
        X=T*.45;
        c=lens(vec3(.2,.95,-5.),vec3(.35,1.05,0),2.1);PEOPLE_PX=footprint(5.);
        CAST[0]=stage(WHO_JONAH,poseHaul(gait(WHO_JONAH,X,.52)),vec3(.5-X*.3,-.45,0),PI);
        s=disc(uv,vec2(-.30,.16),.24);
    }else if(SHOT==2){
        c=lens(vec3(.2,.35,-5.),vec3(-.35,.80,0),2.1);PEOPLE_PX=footprint(5.);
        CAST[0]=stage(WHO_RIDER,doAim(poseCrouch(T),(T-1.)/1.3),vec3(.0,0,0),PI);
        s=disc(uv,vec2(.0,.03),.43);
    }else if(SHOT==3){
        X=T*2.;
        c=lens(vec3(-X+.2,.35,-4.4),vec3(-X-.05,.70,0),2.4);PEOPLE_PX=footprint(4.4);
        CAST[0]=stage(WHO_IDA,poseRun(T*1.75),vec3(-X,0,0),PI);s=1.;
    }else{
        c=lens(vec3(-.6,1.0,-4.6),vec3(-.1,1.10,0),2.1);PEOPLE_PX=footprint(4.6);
        CAST[0]=stage(WHO_RIDER,poseRide(T*2.1),vec3(0,.1,0),PI);s=1.;
    }
    vec3 rd=ray(c,uv);INK=s;
    castFor(c.ro,rd);float t=march(c.ro,rd,1.,30.);
    if(SHOT==1){                                              // the river, ruled by nothing, over his waist
        float tw=(.42+.03*sin(T*1.1)-c.ro.y)/rd.y;
        if(tw>0.&&(t<0.||tw<t)){vec3 w=c.ro+rd*tw;INK=0.;DEPTH=tw;
            float g=noise(vec2(w.x*1.1,w.z*3.5+T*.8))+.5*noise(vec2(w.x*2.3-T*.5,w.z*7.));
            float road=smoothstep(.55,.0,abs(uv.x+.30));INK=step(1.02-.42*road,g);return;}
    }
    if(t<0.)return;
    vec3 p=c.ro+rd*t,n=normal(p,.003);float px=footprint(t);DEPTH=t;
    if(M==GROUND){INK=0.;ID=1.;return;}
    castFor(p,l);float sh=shadow(p+n*.01,l,.02,5.,20.);
    INK=M==RAFT?.9*sat(dot(n,l)*1.2)*sh:paintPerson(n,rd,l,sh,px,.03);
    ID=2.;RIM=SHOT==1?.9:-.8;
    if(SHOT==2)INK*=.62;
}
#include "head.glsl"
