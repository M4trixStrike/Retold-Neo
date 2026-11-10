#version 330 compatibility

#define BLOCK_LIGHT_COLOR vec3(0.8, 0.6, 0.18)
#define LIGHT_DAY vec3(0.82, 0.78, 0.70)
#define LIGHT_NIGHT vec3(0.225, 0.24, 0.50)

#define AMBIENT_LIGHT vec3(.05)

#define BLOCK_LIGHT_CONTRAST .3

#define DAY_SHADOW_STRENGTH .4
#define NIGHT_SHADOW_STRENGTH .6

#define NIGHT_VISION_TINT vec3(.7,.75,.7)

#define VOGEL_DISK_SAMPLES 16
#define SHADOW_RESOLUTION 2048

#define BRIGHTNESS 1.3

#define SHADOW_NORMAL_OFFSET_STRENGTH 0.05

// #define LIGHT_DEBUG
#define LIGHT_DEBUG_MODE 0

const float sunPathRotation = -45;

in vec2 texCoord;

uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D depthtex1;
uniform sampler2D depthtex2;
uniform sampler2D shadowtex0;
uniform sampler2D shadowcolor0;

uniform vec3 shadowLightPosition;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform float nightVision;

uniform vec3 cameraPosition;

layout(location = 0) out vec4 fragColor;

#include "/lib/space_transform.glsl"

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

        }

    #endif

    vec4 textureColor = texture(colortex0, texCoord);

    vec2 surfaceLight = texture(colortex1, texCoord).xy;

    vec3 surfaceNormal = normalize(texture(colortex2, texCoord).xyz*2.-1.);

    float sceneDepthFull = texture(depthtex1, texCoord).r;
    float sceneDepth = texture(depthtex2, texCoord).r;

    if (sceneDepth > 1.) {
        fragColor = textureColor;
        return;
    }

    float ndl = dot(normalize(shadowLightPosition), surfaceNormal);

    vec3 worldUp = gbufferModelView[1].xyz;
    float dayCycle = dot( normalize(sunPosition), worldUp);
    float nightCycle = dot( normalize(moonPosition), worldUp);
    bool isDay = dayCycle >= 0.;
    float currentCycle = isDay ? dayCycle : nightCycle;

    vec3 directLight = max( 0.1, smoothstep(-0.05,0.2,currentCycle) ) * ( isDay ? LIGHT_DAY : LIGHT_NIGHT ) * surfaceLight.y;
    directLight = mix(directLight,NIGHT_VISION_TINT,nightVision);
    vec3 ambientLight = AMBIENT_LIGHT;

    float blockLightContrastDay = smoothstep(BLOCK_LIGHT_CONTRAST,.1,max(0,dayCycle));
    float blockLightStrength = mix(1.,blockLightContrastDay,surfaceLight.y);
    vec3 blockLight = BLOCK_LIGHT_COLOR * surfaceLight.x * blockLightStrength;

    if (sceneDepthFull < sceneDepth - 0.0001) {
        fragColor = vec4(textureColor.rgb * ( directLight + ambientLight + blockLight ),1.);
        return;
    }

    vec3 viewPos = screenToViewPos(texCoord,sceneDepth);
    vec3 feetPlayerPos = (gbufferModelViewInverse * vec4(viewPos,1.)).xyz;
    vec3 shadowViewPos = (shadowModelView * vec4(feetPlayerPos,1.)).xyz;
    shadowViewPos += surfaceNormal * SHADOW_NORMAL_OFFSET_STRENGTH;
    vec4 shadowClipPos = shadowProjection * vec4(shadowViewPos,1.);

    // shadowClipPos.xyz = distort(shadowClipPos.xyz);
    // shadowClipPos.z -= 0.0002;

    // VOGEL DISK SAMPLING HERE?

    float softShadow = 0.;
    float samples = 0.;
    for(int s = 0; s < VOGEL_DISK_SAMPLES; s++){

        float theta = 2.4 * float(s);
        float r = sqrt(float(s) + .5) / sqrt(float(VOGEL_DISK_SAMPLES));
        vec2 vogelOffset = r * vec2(sin(theta),cos(theta));
        vogelOffset /= float(SHADOW_RESOLUTION);

        vec4 vogShadowClipPos = shadowClipPos;
        vogShadowClipPos.xy += vogelOffset;
        vogShadowClipPos.xyz = distort(vogShadowClipPos.xyz);
        // vogShadowClipPos.z -= 0.0005;

        vec3 vogShadowNdcPos = vogShadowClipPos.xyz / vogShadowClipPos.w;
        vec3 vogShadowScreenPos = vogShadowNdcPos * .5 + .5;

        float vogSampleDepth = texture(shadowtex0, vogShadowScreenPos.xy).r;

        softShadow += step(vogShadowScreenPos.z, vogSampleDepth);
        samples++;
    }

    float rawShadow = softShadow / max(1., samples);
    // vec3 shadowNdcPos = shadowClipPos.xyz / shadowClipPos.w;
    // vec3 shadowScreenPos = shadowNdcPos * .5 + .5;
    // float rawShadow = step(shadowScreenPos.z, texture(shadowtex0,shadowScreenPos.xy).r);

    float shadowStrength = isDay ? DAY_SHADOW_STRENGTH : NIGHT_SHADOW_STRENGTH;
    float ndlFactor = smoothstep(0., .6, ndl);
    float lit = rawShadow * ndlFactor;
    float finalShadow = mix(shadowStrength, 1., lit);
    finalShadow = mix(finalShadow,1.,surfaceLight.x);
    
    vec3 finalLight = directLight * finalShadow + ambientLight + blockLight;

    fragColor = vec4(textureColor.rgb * finalLight * BRIGHTNESS,1.);

}