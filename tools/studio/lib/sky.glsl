// SKY. Sun and moon discs, silver-lined cloud, stars, haze. All of it is
// evaluated on the screen or on a view direction, so it costs nothing to use.

// Flat layered cloud seen from below, by view direction. l points at the light.
// Returns (cover 0..1, brightness 0..1). Dark bellies, burning edges.
vec2 clouds(vec3 rd,vec3 l,vec2 wind,float cover,float scale){
    float y=max(rd.y,.012)+.045;
    vec2 p=rd.xz/y*scale+wind;
    vec2 toward=normalize(l.xz/max(l.y+.05,.05)-rd.xz/y+1e-4);
    float a=fbm(p,6),b=fbm(p+toward*.16,5);
    float c=smoothstep(1.-cover,1.-cover+.24,a);
    float thick=smoothstep(1.-cover,1.-cover+.55,a);
    float lit=sat((a-b)*3.4+.32)*(1.-thick*.75);
    float glow=pow(sat(dot(rd,l)),6.);
    lit+=glow*(1.-thick)*.9+smoothstep(.0,.35,c)*smoothstep(1.,.4,c)*(.35+.65*glow);
    return vec2(c,sat(lit));
}
// Long banks lying on the horizon, drawn in the picture plane. y=0 is the horizon.
vec2 banks(vec2 q,float drift,float seed,float cover){
    float s=.5+q.y*2.6;                                  // finer and flatter low down
    vec2 p=vec2(q.x*1.5/s+drift,q.y*9./s)+seed*7.13;
    float a=fbm(p,6),b=fbm(p+vec2(.05,.42),6);
    float c=smoothstep(1.-cover,1.-cover+.13,a);
    return vec2(c,sat((a-b)*3.8+.24));
}
// A disc with the faintest limb. Units are uv. Returns coverage.
float disc(vec2 uv,vec2 at,float r){return sat(.5-(length(uv-at)-r)/(PIX*.25));}
float halo(vec2 uv,vec2 at,float r,float reach){return exp(-max(length(uv-at)-r,0.)/reach);}
// The moon's seas, broad enough to survive on forty pixels.
float moonface(vec2 uv,vec2 at,float r){
    vec2 p=(uv-at)/r;float z=sqrt(max(0.,1.-dot(p,p)));vec3 n=vec3(p,z);
    float m=fbm(n.xy*1.9+vec2(3.1,7.7),4)+.25*fbm(n.xy*6.+2.,3);
    return smoothstep(.72,.55,m-.16*(1.-z));
}
float crescent(vec2 uv,vec2 at,float r,vec2 bite,float br){return disc(uv,at,r)*(1.-disc(uv,at+bite,br));}
// Stars that land on whole OLED pixels. dens around .01..03. Twinkle is slow and rare.
float stars(vec2 uv,float dens,float seed){
    vec2 c=floor(uv/PIX);float h=hash(c+seed*17.);
    if(h>dens)return 0.;
    float k=hash(c+seed*31.+5.);
    return step(.22,k+.35*sin(T*(1.+2.*k)+k*40.));
}
// Milky way: a drift of finer stars along a tilted band.
float galaxy(vec2 uv,vec2 at,float ang,float seed){
    vec2 p=rot(ang)*(uv-at);float band=exp(-p.y*p.y*38.)*(.55+.9*fbm(p*vec2(3.,9.)+seed,4));
    vec2 c=floor(uv/PIX);
    return step(hash(c+seed*3.),band*.16)*step(.35,hash(c+9.));
}
// Shafts of light from a source, broken by whatever hides it. angle noise turns slowly.
float shafts(vec2 uv,vec2 at,float n,float speed){
    vec2 d=uv-at;float a=atan(d.y,d.x);
    return sat(noise(vec2(a*n,T*speed))*1.3-.25)*exp(-length(d)*1.3);
}
