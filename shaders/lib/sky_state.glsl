#ifndef SKY_STATE_GLSL
#define SKY_STATE_GLSL

#define SKY_TRANSITION_WINDOW 0.15

uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 shadowLightPosition;

struct SkyState {
    bool isDay;
    float dayCycle;
    float nightCycle;
    float currentCycle;
    float dayWeight;
    float nightWeight;
};

SkyState getSkyState(){

    SkyState sky;
    vec3 worldUp = gbufferModelView[1].xyz;
    sky.dayCycle = dot(normalize(sunPosition), worldUp);
    sky.nightCycle = dot(normalize(moonPosition), worldUp);
    sky.isDay = sky.dayCycle >= 0.;
    sky.dayWeight = smoothstep(-SKY_TRANSITION_WINDOW, SKY_TRANSITION_WINDOW, sky.dayCycle);
    sky.nightWeight = smoothstep(-SKY_TRANSITION_WINDOW, SKY_TRANSITION_WINDOW, sky.nightCycle);
    sky.currentCycle = sky.isDay ? sky.dayCycle : sky.nightCycle;
    return sky;

}

#endif