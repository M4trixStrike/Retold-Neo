#ifndef REFLECTIONS_GLSL
#define REFLECTIONS_GLSL

#include "/lib/sky_state.glsl"
#include "/lib/distort.glsl"
#include "/lib/settings/settings_raymarch.glsl"
#include "/lib/settings/settings_specular.glsl"

uniform sampler2D shadowtex0;

struct rayMarchData{
    bool hasHit;
    vec3 front;
    vec3 back;
};

float getFresnel(vec3 waterSurfaceNormal, vec3 viewDir, float ior){

    float cosTheta = max(0., dot(waterSurfaceNormal,-viewDir));
    return ior + ( 1. - ior ) * pow(( 1. - cosTheta ),5.);

}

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

vec3 addSpecular(vec3 textureColor, vec3 viewPos, vec3 viewDir, vec3 surfaceNormal){

    SkyState sky = getSkyState();
    vec3 shadowScreenPos = screenToShadowScreen(viewPos,.001);

    if(shadowScreenPos.z < texture(shadowtex0,shadowScreenPos.xy).r){
        vec3 H = normalize( normalize(shadowLightPosition) - viewDir );
        float NdotH = max(dot(surfaceNormal, H), 0.0);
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
        
        if(marchPoint.z > -0.05) return rayMarchData(false,vec3(-1),vec3(-1));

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

#endif