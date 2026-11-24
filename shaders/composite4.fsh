#version 330 compatibility

in vec2 texCoord;

uniform sampler2D colortex0;
uniform sampler2D colortex2;
uniform sampler2D colortex8;
uniform sampler2D depthtex2;
uniform sampler2D depthtex1;

uniform vec3 skyColor;

layout(location = 0) out vec4 fragColor;

#include "/lib/space_transform.glsl"
#include "/lib/reflections.glsl"
#include "/lib/gamma.glsl"
#include "/lib/settings/settings_pbr.glsl"

void main() {

    vec3 textureColor = texture(colortex0, texCoord).rgb;

    #ifdef PBR_ENABLED

    vec4 blockPbrData = texture(colortex8,texCoord);

    float sceneDepth = texture(depthtex2,texCoord).r;
    float handMask = texture(depthtex1,texCoord).r; 

    if(blockPbrData.a < 1. || handMask < .56){
        fragColor.rgb = textureColor;
        return;
    }

    float pbrReflectivity = blockPbrData.r;
    float pbrFresnel = blockPbrData.b;

    vec3 linearSkyColor = toLinear(skyColor);

    vec3 viewPos = screenToViewPos(texCoord,sceneDepth);
    vec3 viewDir = normalize(viewPos);

    vec4 blockNormalData = texture(colortex2, texCoord);

    vec3 worldUp = gbufferModelView[1].xyz;
    vec3 surfaceNormal = normalize(blockNormalData.xyz * 2. - 1.);

    #ifdef SPECULAR_ENABLED
    textureColor = addSpecular(textureColor, viewPos, viewDir, surfaceNormal);
    #endif

    #ifdef REFLECTIONS_ENABLED

    vec3 reflectionVector = normalize(reflect(viewDir,surfaceNormal));
    rayMarchData marchData = rayMarch(viewPos,reflectionVector);

    float fresnel = getFresnel(surfaceNormal,viewDir,pbrFresnel);

    if(!marchData.hasHit){
        fragColor.rgb = mix(textureColor,linearSkyColor,.02);
        return;
    }

    vec3 back = binaryRefine(marchData.front,marchData.back);
    vec3 reflectionScreenUV = viewToScreenPos(back);

    float fadeStrength = getReflectionFade(reflectionScreenUV);

    vec3 reflectionColor = texture(colortex0,reflectionScreenUV.xy).rgb;

    vec3 sharpReflection = mix(textureColor,reflectionColor,fresnel * pbrReflectivity);
    vec3 finalReflection = mix(textureColor,sharpReflection,fadeStrength);

    fragColor.rgb = finalReflection;

    #else

    fragColor.rgb = textureColor;

    #endif

    #else

    fragColor.rgb = textureColor;

    #endif
}