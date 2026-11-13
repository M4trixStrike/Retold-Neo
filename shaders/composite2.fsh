#version 330 compatibility

#define RAY_MARCH_STEP_SIZE 0.5
#define RAY_MARCH_STEP_AMOUNT 256

#define SSR_FADE_X .05
#define SSR_FADE_Y .25

#define F0 0.02
#define FRESNEL_SCALE 0.8

#define MAX_BINARY_REFINES 16
#define SSR_DEPTH 3.

// #define WATER_DEBUG
#define WATER_DEBUG_MODE 2

#define SKY_COLOR vec3(0.,0.,1.);

in vec2 texCoord;
uniform sampler2D depthtex2;
uniform sampler2D colortex0;
uniform sampler2D colortex7;
uniform sampler2D colortex3;
uniform sampler2D lightmap;

uniform int isEyeInWater;
uniform vec3 skyColor;

layout(location = 0) out vec4 fragColor;

#include "/lib/space_transform.glsl"
#include "/lib/gamma.glsl"

void main() {

    vec3 textureColor = texture(colortex0, texCoord).rgb;
    vec3 linearSkyColor = toLinear(skyColor);

    if(isEyeInWater == 1){
        // TODO: Water fog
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
    float NdotL = dot(worldUp,waterSurfaceNormal);

    float waterDepth = texture(colortex7,texCoord).x;
    vec3 viewPos = screenToViewPos(texCoord,waterDepth);
    vec3 viewDir = normalize(viewPos);

    // ############################ FRESNEL ############################

    float cosTheta = max(0., dot(waterSurfaceNormal,-viewDir));
    float fresnel = F0 + ( 1. - F0 ) * pow(( 1. - cosTheta ),5.); 
    fresnel *= FRESNEL_SCALE;

    // #################################################################

    vec3 reflectionVector = normalize(reflect(viewDir,waterSurfaceNormal));

    vec3 marchPoint = viewPos;
    vec3 lastMarchPoint = marchPoint;
    bool hasHit = false;

    for(int m = 0; m < RAY_MARCH_STEP_AMOUNT; m++){

        lastMarchPoint = marchPoint;
        marchPoint += reflectionVector * RAY_MARCH_STEP_SIZE;

        vec3 marchScreenPos = viewToScreenPos(marchPoint);
        float realScreenDepth = texture(depthtex2,marchScreenPos.xy).r;

        if(marchScreenPos.x < 0 || marchScreenPos.x > 1. ||
        marchScreenPos.y < 0 || marchScreenPos.y > 1 ||
        marchScreenPos.z < 0 || marchScreenPos.z > 1.) break;

        if(marchScreenPos.z > realScreenDepth){

            float sceneViewZ = screenToViewPos(marchScreenPos.xy, realScreenDepth).z;
            float gap = sceneViewZ - marchPoint.z;

            if(gap < SSR_DEPTH){
                hasHit = true;
                break;
            }
            
        }

    }

    if(!hasHit){
        fragColor.rgb = mix(textureColor,linearSkyColor,fresnel);
        return;
    }

    vec3 front = lastMarchPoint;
    vec3 back = marchPoint;

    for(int r = 0; r < MAX_BINARY_REFINES; r++){

        vec3 midPoint = ( front + back ) / 2.;
        vec3 midPointScreenUV = viewToScreenPos(midPoint);
        float realDepthAtMidUV = texture(depthtex2,midPointScreenUV.xy).r;

        if(midPointScreenUV.z > realDepthAtMidUV) back = midPoint;
        else front = midPoint;

    }

    vec3 reflectionScreenUV = viewToScreenPos(back);
    float realReflectionDepth = texture(depthtex2,reflectionScreenUV.xy).r;

    vec2 borderDist = min(reflectionScreenUV.xy,1.-reflectionScreenUV.xy);
    float fadeFactorX = smoothstep(.0,SSR_FADE_X,borderDist.x);
    float fadeFactorY = reflectionScreenUV.y > .5 ? smoothstep(.0,SSR_FADE_Y,borderDist.y) : 1.;
    float fadeFactor = min(fadeFactorX,fadeFactorY);

    vec3 reflectionColor = texture(colortex0,reflectionScreenUV.xy).rgb;
    vec3 reflectionFresnel = mix(textureColor,reflectionColor,min(fresnel,1.));
    vec3 fallbackColor = mix(textureColor,linearSkyColor,fresnel);
    fragColor.rgb = mix(fallbackColor,reflectionFresnel,fadeFactor);



}