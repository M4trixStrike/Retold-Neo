#ifndef NOISE_GLSL
#define NOISE_GLSL

vec2 smootherstep5(float a, float b, vec2 t){
    
    vec2 v = t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
    return a + v * (b - a);

}

vec3 smootherstep5(float a, float b, vec3 t){
    
    vec3 v = t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
    return a + v * (b - a);

}

vec2 H22(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

vec2 H22S(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy) * 2. - 1.;
}

vec3 H33(vec3 p3) {
    p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xxy + p3.yxx) * p3.zyx);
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

float perlin3D(vec3 uv3D, float f, float a){

    vec3 gv = fract(uv3D * f);
    vec3 id = floor(uv3D * f);
    vec3 sGv = smootherstep5(0., 1., gv);

    vec3 vBotLeftBack = H33(id) * 2. - 1.;
    vec3 cBotLeftBack = gv;
    float dotBotLeftBack = dot(vBotLeftBack, cBotLeftBack);

    vec3 vBotRightBack = H33(id + vec3(1., 0., 0.)) * 2. - 1.;
    vec3 cBotRightBack = gv - vec3(1., 0., 0.);
    float dotBotRightBack = dot(vBotRightBack, cBotRightBack);

    vec3 vTopLeftBack = H33(id + vec3(0., 1., 0.)) * 2. - 1.;
    vec3 cTopLeftBack = gv - vec3(0., 1., 0.);
    float dotTopLeftBack = dot(vTopLeftBack, cTopLeftBack);

    vec3 vTopRightBack = H33(id + vec3(1., 1., 0.)) * 2. - 1.;
    vec3 cTopRightBack = gv - vec3(1., 1., 0.);
    float dotTopRightBack = dot(vTopRightBack, cTopRightBack);

    vec3 vBotLeftFront = H33(id + vec3(0., 0., 1.)) * 2. - 1.;
    vec3 cBotLeftFront = gv - vec3(0., 0., 1.);
    float dotBotLeftFront = dot(vBotLeftFront, cBotLeftFront);

    vec3 vBotRightFront = H33(id + vec3(1., 0., 1.)) * 2. - 1.;
    vec3 cBotRightFront = gv - vec3(1., 0., 1.);
    float dotBotRightFront = dot(vBotRightFront, cBotRightFront);

    vec3 vTopLeftFront = H33(id + vec3(0., 1., 1.)) * 2. - 1.;
    vec3 cTopLeftFront = gv - vec3(0., 1., 1.);
    float dotTopLeftFront = dot(vTopLeftFront, cTopLeftFront);

    vec3 vTopRightFront = H33(id + vec3(1., 1., 1.)) * 2. - 1.;
    vec3 cTopRightFront = gv - vec3(1., 1., 1.);
    float dotTopRightFront = dot(vTopRightFront, cTopRightFront);

    float perlinBotBack = mix(dotBotLeftBack, dotBotRightBack, sGv.x);
    float perlinTopBack = mix(dotTopLeftBack, dotTopRightBack, sGv.x);
    float perlinBack = mix(perlinBotBack, perlinTopBack, sGv.y);

    float perlinBotFront = mix(dotBotLeftFront, dotBotRightFront, sGv.x);
    float perlinTopFront = mix(dotTopLeftFront, dotTopRightFront, sGv.x);
    float perlinFront = mix(perlinBotFront, perlinTopFront, sGv.y);

    float perlin = mix(perlinBack, perlinFront, sGv.z);

    return perlin * a;

}

float worley3D(vec3 uv3D, float f, float a){

    vec3 gv = fract(uv3D * f);
    vec3 id = floor(uv3D * f);
   
    float finalDistance = 9.0;
    
    for (int z = -1; z <= 1; z++){
        for (int y = -1; y <= 1; y++) {
            for (int x = -1; x <= 1; x++) {
        
                vec3 offset = vec3(float(x), float(y),float(z));
                vec3 pointInGrid = H33(id + offset);
                float distToPoint = length((offset + pointInGrid) - gv);
                finalDistance = min(finalDistance, distToPoint);
            
            }
        }
    }
        
    return (1. - finalDistance) * a;

}

float ign(vec2 p){

    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));

}

#endif