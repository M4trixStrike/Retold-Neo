#version 330 compatibility

in vec2 texCoord;
uniform sampler2D depthtex0;
uniform sampler2D depthtex2;
uniform sampler2D colortex1;
uniform sampler2D colortex0;
uniform sampler2D colortex5;
uniform sampler2D colortex7;
uniform sampler2D colortex3;

uniform int isEyeInWater;
uniform vec3 skyColor;
uniform float far;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;

layout(location = 0) out vec4 fragColor;

#include "/lib/space_transform.glsl"
#include "/lib/gamma.glsl"
#include "/lib/sky_state.glsl"
#include "/lib/settings/settings_water.glsl"
#include "/lib/settings/settings_raymarch.glsl"
#include "/lib/reflections.glsl"
#include "/lib/noise.glsl"

vec3 getCaustics(vec3 textureColor, vec3 worldPos){

    float w1 = 1. - worley3D(vec3(worldPos.xz + vec2(sin(frameTimeCounter * .2), cos(frameTimeCounter * .1)),(sin(frameTimeCounter*.4)+cos(frameTimeCounter*.6)*.5)),.8,.5);
    return mix(textureColor, textureColor*2.,w1*w1*w1);

}

vec3 getRefractedUV(vec3 waterSurfaceNormal, vec3 worldUp){

    float baseDepth = texture(depthtex2, texCoord).r;

    if(dot(waterSurfaceNormal, worldUp) < .9) return vec3(texCoord, baseDepth);

    vec2 refractionOffset = (waterSurfaceNormal.xy - worldUp.xy) * REFRACTION_STRENGTH;
    vec2 refractedUV = clamp(texCoord + refractionOffset, 0., 1.);

    ivec2 size = textureSize(colortex3, 0);
    ivec2 texel = clamp(ivec2(refractedUV * vec2(size)), ivec2(0), size - 1);

    float refractedSceneDepth = texelFetch(depthtex2, texel, 0).r;

    bool sampleIsWater = texelFetch(colortex3, texel, 0).a > .99
                      && texelFetch(colortex5, texel, 0).z > .5;

    if(!sampleIsWater || refractedSceneDepth <= texture(depthtex0, texCoord).r)
    return vec3(texCoord, baseDepth);

    return vec3(refractedUV, refractedSceneDepth);

}

vec3 applyWaterAbsorption(vec3 textureColor, vec2 refractedUV, float refractedSceneDepth, vec3 viewPos){

    float thickness = 9999.;

    if(refractedSceneDepth < 1.)
        thickness = length(screenToViewPos(refractedUV,refractedSceneDepth) - viewPos);

    float absorb = 1. - exp(-thickness * WATER_ABSORPTION);

    return mix(textureColor,toLinear(DEEP_WATER_COLOR),absorb);

}

void main() {

    vec3 textureColor = texture(colortex0, texCoord).rgb;
    vec3 linearSkyColor = toLinear(skyColor*.8);

    if(isEyeInWater == 1){
        fragColor.rgb = textureColor;
        return;
    }

    vec4 surfaceData = texture(colortex3,texCoord);

    if(surfaceData.a < 1.){
        fragColor.rgb = textureColor;
        return;
    }

    vec4 translucentLightData = texture(colortex5, texCoord);
    if(translucentLightData.z < .5){
        fragColor.rgb = textureColor;
        return;
    }

    vec3 worldUp = gbufferModelView[1].xyz;
    vec3 waterSurfaceNormal = normalize(surfaceData.xyz * 2. - 1.);
    float NdotL = dot(shadowLightPosition,waterSurfaceNormal);

    vec3 waterData = texture(colortex7,texCoord).xyz;
    float waterDepth = waterData.x;
    
    float waterSkyLight = waterData.z;
    linearSkyColor *= waterSkyLight;

    vec3 viewPos = screenToViewPos(texCoord,waterDepth);
    vec3 viewDir = normalize(viewPos);

    float fresnel = getFresnel(waterSurfaceNormal,viewDir,F0);

    vec3 refractedUV = getRefractedUV(waterSurfaceNormal,worldUp);

    vec3 refractedViewPos = screenToViewPos(refractedUV.xy,refractedUV.z);
    vec3 refractedWorldPos = viewToWorldPos(refractedViewPos,cameraPosition);

    textureColor = texture(colortex0,refractedUV.xy).rgb;

    #ifdef WATER_CAUSTICS_ENABLED
    textureColor = getCaustics(textureColor,refractedWorldPos);
    #endif
    
    textureColor = applyWaterAbsorption(textureColor,refractedUV.xy,refractedUV.z,viewPos);

    #ifdef WATER_SPECULAR_ENABLED
    textureColor = addSpecular(textureColor,viewPos,viewDir,waterSurfaceNormal);
    #endif

    vec3 reflectionVector = normalize(reflect(viewDir,waterSurfaceNormal));

    rayMarchData marchData = rayMarch(viewPos,reflectionVector);

    if(!marchData.hasHit){
        fragColor.rgb = mix(textureColor,linearSkyColor,fresnel);
        return;
    }

    vec3 back = binaryRefine(marchData.front,marchData.back);

    float reflectedObjectDist = length(back) / far;

    vec3 reflectionScreenUV = viewToScreenPos(back);
    float realReflectionDepth = texture(depthtex2,reflectionScreenUV.xy).r;
    float fadeFactor = getReflectionFade(reflectionScreenUV);

    float distFade = smoothstep(0., REFLECTION_DISTANCE_FADE, reflectedObjectDist);
    
    fadeFactor *= ( 1. - distFade );

    vec3 reflectionColor = texture(colortex0,reflectionScreenUV.xy).rgb;
    vec3 reflectionFresnel = mix(textureColor,reflectionColor,fresnel);
    vec3 fallbackColor = mix(textureColor,linearSkyColor,fresnel);
    fragColor.rgb = mix(fallbackColor,reflectionFresnel,fadeFactor);

}
