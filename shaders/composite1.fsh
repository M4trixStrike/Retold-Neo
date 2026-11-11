#version 330 compatibility

const float sunPathRotation = -45;

in vec2 texCoord;

uniform sampler2D colortex0; 
uniform sampler2D colortex1; 
uniform sampler2D colortex2; 

uniform sampler2D colortex4; 
uniform sampler2D colortex5; 
uniform sampler2D colortex6; 

uniform sampler2D depthtex0; 
uniform sampler2D depthtex1; 
uniform sampler2D depthtex2; 
uniform sampler2D shadowtex0; 
uniform sampler2D shadowtex1;

uniform vec3 shadowLightPosition;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform float nightVision;

uniform vec3 cameraPosition;

layout(location = 0) out vec4 fragColor;

#include "/lib/space_transform.glsl"
#include "/lib/settings/settings_light.glsl"
#include "/lib/gamma.glsl"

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

float getShadow(vec2 uv, float depth, vec3 normal, vec2 lm, bool opaqueCastersOnly, SkyState sky){

    float ndl = dot(normalize(shadowLightPosition), normal);

    vec3 viewPos = screenToViewPos(uv, depth);
    viewPos += normal * SHADOW_NORMAL_OFFSET_STRENGTH;
    vec3 feetPlayerPos = (gbufferModelViewInverse * vec4(viewPos,1.)).xyz;
    vec3 shadowViewPos = (shadowModelView * vec4(feetPlayerPos,1.)).xyz;
    vec4 shadowClipPos = shadowProjection * vec4(shadowViewPos,1.);

    // VOGEL DISK SAMPLING

    float softShadow = 0.;
    for(int s = 0; s < VOGEL_DISK_SAMPLES; s++){

        float theta = 2.4 * float(s);
        float r = sqrt(float(s) + .5) / sqrt(float(VOGEL_DISK_SAMPLES));
        vec2 vogelOffset = r * vec2(sin(theta),cos(theta));
        vogelOffset /= float(SHADOW_RESOLUTION);

        vec4 vogShadowClipPos = shadowClipPos;
        vogShadowClipPos.xy += vogelOffset;
        vogShadowClipPos.xyz = distort(vogShadowClipPos.xyz);

        vec3 vogShadowNdcPos = vogShadowClipPos.xyz / vogShadowClipPos.w;
        vec3 vogShadowScreenPos = vogShadowNdcPos * .5 + .5;

        float vogSampleDepth = opaqueCastersOnly
            ? textureLod(shadowtex1, vogShadowScreenPos.xy, 0.).r
            : textureLod(shadowtex0, vogShadowScreenPos.xy, 0.).r;

        softShadow += step(vogShadowScreenPos.z, vogSampleDepth);
    }

    float rawShadow = softShadow / float(VOGEL_DISK_SAMPLES);

    float shadowStrength = sky.isDay ? DAY_SHADOW_STRENGTH : NIGHT_SHADOW_STRENGTH;
    float ndlFactor = smoothstep(0., .6, ndl);
    float lit = rawShadow * ndlFactor;
    float finalShadow = mix(shadowStrength, 1., lit);
    finalShadow = mix(finalShadow, 1., lm.x);

    return finalShadow;

}

vec3 getLight(vec2 lm, float shadow, SkyState sky){

    vec3 directLight = max( 0.1, smoothstep(BRIGHTNESS_SCALE_FACTOR_A,BRIGHTNESS_SCALE_FACTOR_B,sky.currentCycle) ) * toLinear( sky.isDay ? LIGHT_DAY : LIGHT_NIGHT ) * lm.y;
    directLight = mix(directLight,toLinear(NIGHT_VISION_TINT),nightVision);
    vec3 ambientLight = toLinear(AMBIENT_LIGHT);

    float blockLightContrastDay = smoothstep(BLOCK_LIGHT_CONTRAST,.1,max(0.,sky.dayCycle));
    float blockLightStrength = mix(1.,blockLightContrastDay,pow(lm.y,2.));
    vec3 blockLight = toLinear(BLOCK_LIGHT_COLOR) * lm.x * blockLightStrength;

    return (directLight * shadow + ambientLight + blockLight) * BRIGHTNESS;

}

void main() {

    #ifdef LIGHT_DEBUG

        switch(LIGHT_DEBUG_MODE){

            case 0:
                fragColor.rgb = texture(colortex2, texCoord).xyz;
                return;
            case 1:
                fragColor.rgb = vec3(texture(colortex1, texCoord).x);
                return;
            case 2:
                fragColor.rgb = vec3(texture(colortex1, texCoord).y);
                return;
            case 3:
                fragColor.rgb = vec3(texture(colortex4, texCoord).a);
                return;
            case 4:
                fragColor.rgb = texture(colortex6, texCoord).xyz;
                return;
            case 5:
                fragColor.rgb = vec3(texture(colortex5, texCoord).y);
                return;

        }

    #endif

    SkyState sky = getSkyState();

    vec3 sceneColor = texture(colortex0, texCoord).rgb;

    float opaqueDepth = texture(depthtex1, texCoord).r;
    float opaqueDepthNoHand = texture(depthtex2, texCoord).r;

    if(opaqueDepth < 1.){

        vec2 lm = texture(colortex1, texCoord).xy;
        vec3 normal = normalize(texture(colortex2, texCoord).xyz * 2. - 1.);

        bool isHand = opaqueDepthNoHand > opaqueDepth;
        float shadow = isHand ? 1. : getShadow(texCoord, opaqueDepth, normal, lm, false, sky);

        sceneColor *= getLight(lm, shadow, sky);

    }

    vec4 translucent = texture(colortex4, texCoord);

    if(translucent.a > 0.001){

        vec4 tLightData = texture(colortex5, texCoord);
        vec2 tLm = tLightData.xy;
        bool tIsHand = tLightData.w < .75;
        vec3 tNormal = normalize(texture(colortex6, texCoord).xyz * 2. - 1.);

        float translucentDepth = texture(depthtex0, texCoord).r;

        float tShadow = tIsHand ? 1. : getShadow(texCoord, translucentDepth, tNormal, tLm, true, sky);

        vec3 translucentLit = translucent.rgb * getLight(tLm, tShadow, sky);

        sceneColor = sceneColor * (1. - translucent.a) + translucentLit;

    }

    fragColor.rgb = sceneColor;

}