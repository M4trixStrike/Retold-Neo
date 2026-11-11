#version 330 compatibility

const float sunPathRotation = -45;

/*
    const int colortex0Format = RGBA16F;
*/

in vec2 texCoord;

uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex3;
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
#include "/lib/settings/settings_light.glsl"
#include "/lib/gamma.glsl"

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
                fragColor.rgb = vec3(texture(colortex1, texCoord).z);
                return;

        }

    #endif

    vec3 textureColor = texture(colortex0, texCoord).rgb;

    vec3 lightData = texture(colortex1, texCoord).xyz;
    vec2 surfaceLight = lightData.xy;
    bool isTranslucentSurface = lightData.z > .5;

    vec3 surfaceNormal = normalize(texture(colortex2, texCoord).xyz*2.-1.);

    float sceneDepth = texture(depthtex1, texCoord).r;
    float sceneDepth2 = texture(depthtex2, texCoord).r;

  

    float ndl = dot(normalize(shadowLightPosition), surfaceNormal);

    vec3 worldUp = gbufferModelView[1].xyz;
    float dayCycle = dot( normalize(sunPosition), worldUp);
    float nightCycle = dot( normalize(moonPosition), worldUp);
    bool isDay = dayCycle >= 0.;
    float currentCycle = isDay ? dayCycle : nightCycle;

    vec3 directLight = max( 0.1, smoothstep(-0.05,0.2,currentCycle) ) * toLinear( isDay ? LIGHT_DAY : LIGHT_NIGHT ) * surfaceLight.y;
    directLight = mix(directLight,toLinear(NIGHT_VISION_TINT),nightVision);
    vec3 ambientLight = toLinear(AMBIENT_LIGHT);

    float blockLightContrastDay = smoothstep(BLOCK_LIGHT_CONTRAST,.1,max(0,dayCycle));
    float blockLightStrength = mix(1.,blockLightContrastDay,pow(surfaceLight.y,2.));
    vec3 blockLight = toLinear(BLOCK_LIGHT_COLOR) * surfaceLight.x * blockLightStrength;

    if( ( sceneDepth >= 1. && isTranslucentSurface ) || 
        ( (sceneDepth2 > sceneDepth || isTranslucentSurface ) && sceneDepth < 1.)
    ){
        fragColor.rgb = textureColor * (directLight + ambientLight + blockLight);
        return;
    }
    

    if (sceneDepth >= 1.) {
        fragColor.rgb = textureColor;
        return;
    }

    vec3 viewPos = screenToViewPos(texCoord,sceneDepth);
    viewPos += surfaceNormal * SHADOW_NORMAL_OFFSET_STRENGTH;
    vec3 feetPlayerPos = (gbufferModelViewInverse * vec4(viewPos,1.)).xyz;
    vec3 shadowViewPos = (shadowModelView * vec4(feetPlayerPos,1.)).xyz;
    vec4 shadowClipPos = shadowProjection * vec4(shadowViewPos,1.);

    // VOGEL DISK SAMPLING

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

        vec3 vogShadowNdcPos = vogShadowClipPos.xyz / vogShadowClipPos.w;
        vec3 vogShadowScreenPos = vogShadowNdcPos * .5 + .5;

        float vogSampleDepth = texture(shadowtex0, vogShadowScreenPos.xy).r;

        softShadow += step(vogShadowScreenPos.z, vogSampleDepth);
        samples++;
    }

    float rawShadow = softShadow / max(1., samples);

    float shadowStrength = isDay ? DAY_SHADOW_STRENGTH : NIGHT_SHADOW_STRENGTH;
    float ndlFactor = smoothstep(0., .6, ndl);
    float lit = rawShadow * ndlFactor;
    float finalShadow = mix(shadowStrength, 1., lit);
    finalShadow = mix(finalShadow,1.,surfaceLight.x);
    
    vec3 finalLight = directLight * finalShadow + ambientLight + blockLight;

    fragColor.rgb = textureColor * finalLight * BRIGHTNESS;

}