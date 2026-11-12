#version 330 compatibility

#define RAY_MARCH_STEP_SIZE 0.5
#define RAY_MARCH_STEP_AMOUNT 256

#define SSR_FADE_X .5
#define SSR_FADE_Y .5

// #define WATER_DEBUG
#define WATER_DEBUG_MODE 0

in vec2 texCoord;
uniform sampler2D depthtex2;
uniform sampler2D colortex0;
uniform sampler2D colortex7;
uniform sampler2D colortex3;
uniform sampler2D lightmap;

uniform float far;
uniform float near;

layout(location = 0) out vec4 fragColor;

#include "/lib/space_transform.glsl"

float linearizeDepth(float d) {
    return (2.0 * near * far) / (far + near - (2.0 * d - 1.0) * (far - near));
}

void main() {

    vec3 textureColor = texture(colortex0, texCoord).rgb;

    #ifdef WATER_DEBUG

        switch(WATER_DEBUG_MODE){

            case 0:
                fragColor.rgb = texture(colortex3,texCoord).rgb;
                return;
            case 1:
                fragColor.rgb = vec3(texture(colortex3,texCoord).a);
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
    
    if(NdotL <= 0.) {
        fragColor.rgb = vec3(1.);
        return;
    }  

    float waterDepth = texture(colortex7,texCoord).x;
    vec3 viewPos = screenToViewPos(texCoord,waterDepth);
    vec3 viewDir = normalize(viewPos);

    vec3 reflectionVector = normalize(reflect(viewDir,waterSurfaceNormal));

    vec3 marchPoint = viewPos;
    vec3 reflectionScreenUV;
    bool hasHit = false;

    for(int m = 0; m < RAY_MARCH_STEP_AMOUNT; m++){

        marchPoint += reflectionVector * RAY_MARCH_STEP_SIZE;

        vec3 marchScreenPos = viewToScreenPos(marchPoint);
        float realScreenDepth = texture(depthtex2,marchScreenPos.xy).r;

        if(marchScreenPos.x < 0 || marchScreenPos.x > 1. ||
        marchScreenPos.y < 0 || marchScreenPos.y > 1 ||
        marchScreenPos.z < 0 || marchScreenPos.z > 1.) break;

        if(marchScreenPos.z > realScreenDepth){
            hasHit = true;
            reflectionScreenUV = marchScreenPos;
            break;
        }

    }

    vec2 borderDist = min(reflectionScreenUV.xy,1.-reflectionScreenUV.xy);
    float fadeFactorX = smoothstep(.0,SSR_FADE_X,borderDist.x);
    float fadeFactorY = reflectionScreenUV.y > .5 ? smoothstep(.0,SSR_FADE_Y,borderDist.y) : 1.;
    float fadeFactor = min(fadeFactorX,fadeFactorY);

    if(hasHit){
        vec3 reflectionColor = texture(colortex0,reflectionScreenUV.xy).rgb;
        fragColor.rgb = mix(textureColor,reflectionColor,fadeFactor);
    }
    else fragColor.rgb = textureColor;

}