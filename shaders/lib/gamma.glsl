#ifndef GAMMA_GLSL
#define GAMMA_GLSL


#define GAMMA 2.2

vec3 toLinear(vec3 color){
    return pow(color, vec3(GAMMA));
}

vec3 toSRGB(vec3 color){
    return pow(color, vec3(1./GAMMA));
}


#endif