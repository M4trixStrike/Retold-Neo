#version 330 compatibility

#define AIR_ABSORPTION 5.
#define WATER_ABSORPTION 1.3
#define WATER_FOG_COLOR vec3(0.02, 0.12, 0.25)

in vec2 texCoord;

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
layout(location = 0) out vec4 fragColor;

uniform vec3 fogColor;
uniform float far;

#include "/lib/space_transform.glsl"
#include "/lib/gamma.glsl"

void main() {

    vec3 pixelColor = texture(colortex0, texCoord).rgb;
    float sceneDepth = texture(depthtex0,texCoord).r;
    vec3 viewPos = screenToViewPos(texCoord,sceneDepth);

    vec3 linearFogColor = toLinear(fogColor);

    if(sceneDepth >= 1.){

        vec3 viewDir = normalize(viewPos);
        vec3 worldDir = mat3(gbufferModelViewInverse) * viewDir;
        float up = worldDir.y;

        float horizon = 1.0 - smoothstep(0.0, 0.25, up);
        fragColor.rgb = mix(pixelColor, linearFogColor, horizon);

        return;
    }

    float pixelDistance = length(viewPos) / far;
    float fogStrength = exp( -AIR_ABSORPTION * ( 1. - pixelDistance ) );

    fragColor.rgb = mix(pixelColor,linearFogColor,clamp(fogStrength,0.,1.));

}