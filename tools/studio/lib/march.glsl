// MARCH. Include after core. The film supplies `void scene(vec3 p)` which calls
// put(distance, material, object-space point) for everything on the set.
float D;int M;vec3 Q;
void put(float d,int m,vec3 q){if(d<D){D=d;M=m;Q=q;}}
// Union where the new shape melts into whatever is there within k.
void meld(float d,int m,vec3 q,float k){float s=smin(D,d,k);if(d<D){M=m;Q=q;}D=s;}
void scene(vec3 p);
float map(vec3 p){D=1e4;M=0;Q=p;scene(p);return D;}
// Hit distance, or -1. After a hit M and Q describe the surface.
float march(vec3 ro,vec3 rd,float tmin,float tmax){
    float t=tmin,px=PIX/FOC*.12;
    for(int i=0;i<220;i++){
        float d=map(ro+rd*t);
        if(d<px*t*.5+1e-4){map(ro+rd*t);return t;}
        t+=d*.88;
        if(t>tmax)break;
    }
    return -1.;
}
vec3 normal(vec3 p,float e){
    vec2 k=vec2(1,-1)*.5773;int m=M;vec3 q=Q;
    vec3 n=normalize(k.xyy*map(p+k.xyy*e)+k.yyx*map(p+k.yyx*e)+k.yxy*map(p+k.yxy*e)+k.xxx*map(p+k.xxx*e));
    M=m;Q=q;return n;
}
// Hard-edged shadow, 0 or 1. k only shifts where the edge falls (32 is tight).
float shadow(vec3 p,vec3 l,float tmin,float tmax,float k){
    int m=M;vec3 q=Q;float r=1.,t=tmin;
    for(int i=0;i<70;i++){float d=map(p+l*t);r=min(r,k*d/t);if(r<.004||t>tmax)break;t+=clamp(d,.01,tmax*.12);}
    M=m;Q=q;return step(.5,r);
}
float occlusion(vec3 p,vec3 n,float s){
    int m=M;vec3 q=Q;float o=0.,w=1.;
    for(int i=1;i<=5;i++){float h=s*float(i)/5.;o+=(h-map(p+n*h))*w;w*=.75;}
    M=m;Q=q;return sat(1.-1.6*o/s);
}
// Light that catches the edge of a form facing a source behind it. `wide` in
// OLED pixels: the lit band never falls below what the panel can show.
float rimlight(vec3 n,vec3 rd,vec3 l,float radius,float dist,float wide){
    float f=1.-sat(dot(n,-rd)),need=sat(wide*footprint(dist)/max(radius,1e-4));
    float edge=1.-sqrt(max(0.,1.-(1.-need)*(1.-need)));
    return smoothstep(edge-.08,edge+.08,f)*smoothstep(-.1,.3,dot(n,l));
}
