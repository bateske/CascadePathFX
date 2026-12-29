// PRINT. Contact-print the supersampled frame to OLED pixels, adding the
// one-pixel rims that hold black forms off black grounds.
layout(location=0) out vec4 o;   // lit share, speck flag, nearest id, share with an id
uniform sampler2D INKS;
uniform sampler2D DEPTHS;
uniform vec2 KEYDIR;             // screen direction of the backlight
uniform int SS;
void main(){
    ivec2 b=ivec2(gl_FragCoord.xy)*SS,lim=textureSize(INKS,0)-1;
    float s=0.,g=0.,id=0.,near=1e9,body=0.;
    for(int y=0;y<SS;y++)for(int x=0;x<SS;x++){
        ivec2 q=b+ivec2(x,y);
        vec4 a=texelFetch(INKS,q,0);float d=texelFetch(DEPTHS,q,0).x,t=clamp(a.x,0.,1.);
        if(a.w!=0.){
            float w=abs(a.w)*float(SS);
            if(a.w>0.){
                // Backlit edge, only where the key comes from.
                ivec2 k=clamp(q+ivec2(round(normalize(KEYDIR)*w)),ivec2(0),lim);
                if(texelFetch(INKS,k,0).z!=a.z&&texelFetch(DEPTHS,k,0).x>d)t=1.;
            }else{
                // Black keyline all the way round.
                for(int i=0;i<8;i++){
                    float h=float(i)*.785398;
                    ivec2 k=clamp(q+ivec2(round(vec2(cos(h),sin(h))*w)),ivec2(0),lim);
                    if(texelFetch(INKS,k,0).z!=a.z&&texelFetch(DEPTHS,k,0).x>d){t=0.;break;}
                }
            }
        }
        s+=t;g=max(g,a.y);if(a.z!=0.)body+=1.;if(d<near){near=d;id=a.z;}
    }
    float n=float(SS*SS);
    o=vec4(s/n,g,id,body/n);
}
