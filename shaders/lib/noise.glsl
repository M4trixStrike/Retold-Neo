#ifndef NOISE_GLSL
#define NOISE_GLSL

vec2 smootherstep5(float a, float b, vec2 t){
    
    vec2 v = t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
    return a + v * (b - a);

}

vec2 H22(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return normalize(fract((p3.xx + p3.yz) * p3.zy));
}

vec2 H22S(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return normalize(fract((p3.xx + p3.yz) * p3.zy) * 2. - 1.);
}

float perlin2D(vec2 uv, float f, float a){

    vec2 gv = fract(uv * f);
    vec2 id = floor(uv * f);
    vec2 sGv = smootherstep5(0.,1.,gv);
    
    vec2 vBotLeft = H22S(id);
    vec2 cBotLeft = gv;
    float dotBotLeft = dot(vBotLeft,cBotLeft);
    
    vec2 vBotRight = H22S(id + vec2(1.,0.));
    vec2 cBotRight = gv - vec2(1.,0.);
    float dotBotRight = dot(vBotRight,cBotRight);
    
    float perlinBot = mix(dotBotLeft,dotBotRight,sGv.x);
    
    vec2 vTopLeft = H22S(id + vec2(0.,1.));
    vec2 cTopLeft = gv - vec2(0.,1.);
    float dotTopLeft = dot(vTopLeft,cTopLeft);
    
    vec2 vTopRight = H22S(id + vec2(1.,1.));
    vec2 cTopRight = gv - vec2(1.,1.);
    float dotTopRight = dot(vTopRight,cTopRight);
    
    float perlinTop = mix(dotTopLeft,dotTopRight,sGv.x);
    
    float perlin = mix(perlinBot,perlinTop,sGv.y);
    
    return perlin * a;

}

float worley2D(vec2 uv, float f, float a) {

    vec2 gv = fract(uv * f);
    vec2 id = floor(uv * f);
   
    float finalDistance = 3.0;
    
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
        
            vec2 offset = vec2(float(x), float(y));
            vec2 pointInGrid = H22(id + offset);
            float distToPoint = length((offset + pointInGrid) - gv);
            finalDistance = min(finalDistance, distToPoint);
            
        }
    }
    
    return (1. - finalDistance) * a;

}

vec3 perlin2Dnormals(vec2 uv, float e, float f, float a){

    float left  = perlin2D(uv + vec2(-e, 0.0), f, a);
    float right = perlin2D(uv + vec2(e, 0.0), f, a);
    float bot   = perlin2D(uv + vec2(0.0, -e), f, a);
    float top   = perlin2D(uv + vec2(0.0, e), f, a);
    
    float dFx = (right - left) / (2.0 * e);
    float dFy = (top - bot) / (2.0 * e);
    
    return normalize(vec3(-dFx, -dFy, 1.0));

}

vec3 worley2Dnormals(vec2 uv, float e, float f, float a){

    float left  = worley2D(uv + vec2(-e, 0.0), f, a);
    float right = worley2D(uv + vec2(e, 0.0), f, a);
    float bot   = worley2D(uv + vec2(0.0, -e), f, a);
    float top   = worley2D(uv + vec2(0.0, e), f, a);
    
    float dFx = (right - left) / (2.0 * e);
    float dFy = (top - bot) / (2.0 * e);
    
    return normalize(vec3(-dFx, -dFy, 1.0));

}

#endif