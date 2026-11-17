#version 330 compatibility

in vec2 texCoord;
uniform sampler2D depthtex0;
uniform sampler2D depthtex2;
uniform sampler2D colortex0;
uniform sampler2D colortex7;
uniform sampler2D colortex3;
uniform sampler2D shadowtex0;
uniform sampler2D lightmap;

uniform int isEyeInWater;
uniform vec3 skyColor;
uniform vec3 shadowLightPosition;

layout(location = 0) out vec4 fragColor;

#include "/lib/space_transform.glsl"
#include "/lib/gamma.glsl"
#include "/lib/distort.glsl"
#include "/lib/sky_state.glsl"
#include "/lib/settings/settings_water.glsl"

struct rayMarchData{
    bool hasHit;
    vec3 front;
    vec3 back;
};

vec3 screenToShadowScreen(vec3 viewPos, float bias){

    vec3 feetPlayerPos = (gbufferModelViewInverse * vec4(viewPos,1.)).xyz;
    vec3 shadowViewPos = (shadowModelView * vec4(feetPlayerPos,1.)).xyz;
    vec4 shadowClipPos = shadowProjection * vec4(shadowViewPos,1.);
    shadowClipPos.z -= bias;
    shadowClipPos.xyz = distort(shadowClipPos.xyz);
    vec3 shadowNdcPos = shadowClipPos.xyz / shadowClipPos.w;
    vec3 shadowScreenPos = shadowNdcPos * .5 + .5;
    return shadowScreenPos;

}

float getFresnel(vec3 waterSurfaceNormal, vec3 viewDir){

    float cosTheta = max(0., dot(waterSurfaceNormal,-viewDir));
    return F0 + ( 1. - F0 ) * pow(( 1. - cosTheta ),5.);

}

vec3 getRefractedUV(vec3 waterSurfaceNormal, vec3 worldUp){

    if(dot(waterSurfaceNormal,worldUp) < .9) return vec3(texCoord,texture(depthtex2,texCoord));

    vec2 refractionOffset = (waterSurfaceNormal.xy - worldUp.xy) * REFRACTION_STRENGTH;
    vec2 refractedUV = clamp(texCoord + refractionOffset, 0., 1.);
    float refractedSceneDepth = texture(depthtex2,refractedUV).r;

    if(refractedSceneDepth <= texture(depthtex0,texCoord).r) refractedUV = texCoord;

    return vec3(refractedUV,refractedSceneDepth);

}

vec3 applyWaterAbsorption(vec3 textureColor, vec2 refractedUV, float refractedSceneDepth, vec3 viewPos){

    float thickness = 9999.;

    if(refractedSceneDepth < 1.)
        thickness = length(screenToViewPos(refractedUV,refractedSceneDepth) - viewPos);

    float absorb = 1. - exp(-thickness * WATER_ABSORPTION);

    return mix(textureColor,toLinear(DEEP_WATER_COLOR),absorb);

}

vec3 addSpecular(vec3 textureColor, vec3 viewPos, vec3 viewDir, vec3 waterSurfaceNormal){

    SkyState sky = getSkyState();
    vec3 shadowScreenPos = screenToShadowScreen(viewPos,.001);

    if(shadowScreenPos.z < texture(shadowtex0,shadowScreenPos.xy).r){
        vec3 H = normalize( normalize(shadowLightPosition) - viewDir );
        float NdotH = max(dot(waterSurfaceNormal, H), 0.0);
        float specular = pow(NdotH, SPECULAR_SHARPNESS) * SPECULAR_SIZE;
        textureColor += (sky.isDay ? SUN_COLOR : MOON_COLOR ) * specular;
    }

    return textureColor;

}

rayMarchData rayMarch(vec3 viewPos, vec3 reflectionVector){

    vec3 marchPoint = viewPos;
    vec3 lastMarchPoint = marchPoint;

    for(int m = 0; m < RAY_MARCH_STEP_AMOUNT; m++){

        lastMarchPoint = marchPoint;
        marchPoint += reflectionVector * RAY_MARCH_STEP_SIZE;
    
        vec3 marchScreenPos = viewToScreenPos(marchPoint);

        if(marchScreenPos.x < 0. || marchScreenPos.x > 1. ||
           marchScreenPos.y < 0. || marchScreenPos.y > 1. ||
           marchScreenPos.z < 0. || marchScreenPos.z > 1.) return rayMarchData(false,vec3(-1),vec3(-1));

        float realScreenDepth = texture(depthtex2,marchScreenPos.xy).r;

        if(marchScreenPos.z > realScreenDepth){

            float sceneViewZ = screenToViewPos(marchScreenPos.xy, realScreenDepth).z;
            float gap = sceneViewZ - marchPoint.z;

            if(gap < SSR_DEPTH) return rayMarchData(true,lastMarchPoint,marchPoint);

        }

    }

    return rayMarchData(false,vec3(-1),vec3(-1));

}

vec3 binaryRefine(vec3 front, vec3 back){

    for(int r = 0; r < MAX_BINARY_REFINES; r++){

        vec3 midPoint = ( front + back ) / 2.;
        vec3 midPointScreenUV = viewToScreenPos(midPoint);
        float realDepthAtMidUV = texture(depthtex2,midPointScreenUV.xy).r;

        if(midPointScreenUV.z > realDepthAtMidUV) back = midPoint;
        else front = midPoint;

    }

    return back;

}

float getReflectionFade(vec3 reflectionScreenUV){

    vec2 borderDist = min(reflectionScreenUV.xy,1.-reflectionScreenUV.xy);
    float fadeFactorX = smoothstep(.0,SSR_FADE_X,borderDist.x);
    float fadeFactorY = reflectionScreenUV.y > .5 ? smoothstep(.0,SSR_FADE_Y,borderDist.y) : 1.;
    return min(fadeFactorX,fadeFactorY);

}

void main() {

    vec3 textureColor = texture(colortex0, texCoord).rgb;
    vec3 linearSkyColor = toLinear(skyColor);

    if(isEyeInWater == 1){
        fragColor.rgb = textureColor;
        return;
    }

    #ifdef WATER_DEBUG

        switch(WATER_DEBUG_MODE){

            case 0:
                fragColor.rgb = texture(colortex3,texCoord).rgb;
                return;
            case 1:
                fragColor.rgb = vec3(texture(colortex3,texCoord).a);
                return;
            case 2:
                fragColor.rgb = vec3(pow(texture(depthtex2,texCoord).r,44.));
                return;

        }

    #endif

    vec4 surfaceData = texture(colortex3,texCoord);

    if(surfaceData.a < 1.){
        fragColor.rgb = textureColor;
        return;
    }

    vec3 worldUp = gbufferModelView[1].xyz;
    vec3 waterSurfaceNormal = normalize(surfaceData.xyz * 2. - 1.);
    float NdotL = dot(shadowLightPosition,waterSurfaceNormal);

    float waterDepth = texture(colortex7,texCoord).x;
    vec3 viewPos = screenToViewPos(texCoord,waterDepth);
    vec3 viewDir = normalize(viewPos);

    float fresnel = getFresnel(waterSurfaceNormal,viewDir);

    vec3 refractedUV = getRefractedUV(waterSurfaceNormal,worldUp);

    textureColor = texture(colortex0,refractedUV.xy).rgb;
    textureColor = applyWaterAbsorption(textureColor,refractedUV.xy,refractedUV.z,viewPos);
    textureColor = addSpecular(textureColor,viewPos,viewDir,waterSurfaceNormal);

    vec3 reflectionVector = normalize(reflect(viewDir,waterSurfaceNormal));

    rayMarchData marchData = rayMarch(viewPos,reflectionVector);

    if(!marchData.hasHit){
        fragColor.rgb = mix(textureColor,linearSkyColor,fresnel);
        return;
    }

    vec3 back = binaryRefine(marchData.front,marchData.back);

    vec3 reflectionScreenUV = viewToScreenPos(back);
    float realReflectionDepth = texture(depthtex2,reflectionScreenUV.xy).r;
    float fadeFactor = getReflectionFade(reflectionScreenUV);

    vec3 reflectionColor = texture(colortex0,reflectionScreenUV.xy).rgb;
    vec3 reflectionFresnel = mix(textureColor,reflectionColor,fresnel);
    vec3 fallbackColor = mix(textureColor,linearSkyColor,fresnel);
    fragColor.rgb = mix(fallbackColor,reflectionFresnel,fadeFactor);

}
