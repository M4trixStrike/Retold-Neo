#ifndef SKY_STATE_GLSL
#define SKY_STATE_GLSL

uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 shadowLightPosition;

struct SkyState {
    bool isDay;
    float dayCycle;
    float nightCycle;
    float currentCycle;
};

SkyState getSkyState(){

    SkyState sky;
    vec3 worldUp = gbufferModelView[1].xyz;
    sky.dayCycle = dot(normalize(sunPosition), worldUp);
    float nightCycle = dot(normalize(moonPosition), worldUp);
    sky.nightCycle = nightCycle;
    sky.isDay = sky.dayCycle >= 0.;
    sky.currentCycle = sky.isDay ? sky.dayCycle : nightCycle;
    return sky;

}

#endif