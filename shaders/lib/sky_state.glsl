uniform vec3 sunPosition;
uniform vec3 moonPosition;

struct SkyState {
    bool isDay;
    float dayCycle;
    float currentCycle;
};

SkyState getSkyState(){

    SkyState sky;
    vec3 worldUp = gbufferModelView[1].xyz;
    sky.dayCycle = dot(normalize(sunPosition), worldUp);
    float nightCycle = dot(normalize(moonPosition), worldUp);
    sky.isDay = sky.dayCycle >= 0.;
    sky.currentCycle = sky.isDay ? sky.dayCycle : nightCycle;
    return sky;

}