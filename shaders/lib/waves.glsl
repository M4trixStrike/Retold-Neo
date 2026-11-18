#ifndef WAVES_GLSL
#define WAVES_GLSL

vec3 windSway(vec3 worldPos, float time, float strength) {
    
    float gust   = sin(time * 0.9 + worldPos.x + worldPos.z);
    float sway   = sin(time * 1.7 + worldPos.x + worldPos.z);
    float flutter = sin(time * 3.9 + worldPos.x + worldPos.z);
    float waveX = gust * 0.5 + sway * 0.35 + flutter * 0.15;

    float waveZ = cos(time * 1.3 + worldPos.x * 0.7 + worldPos.z * 1.1) * 0.4
                + sin(time * 2.9 + worldPos.z * 1.9) * 0.1;

    return vec3(waveX,0., waveZ) * 0.08 * strength;
}

#endif