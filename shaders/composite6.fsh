#version 330 compatibility 

in vec2 texCoord;

uniform sampler2D colortex0;
uniform sampler2D depthtex0;

uniform vec3 shadowLightPosition;
uniform vec3 sunPosition;
uniform float near;

layout(location = 0) out vec4 fragColor;

#include "/lib/space_transform.glsl"
#include "/lib/settings/settings_godrays.glsl"
#include "/lib/gamma.glsl"

void main() {
    
    #ifdef GOD_RAYS_ENABLED

        vec3 sunScreenPos = viewToScreenPos(shadowLightPosition);
        float depth = texture(depthtex0,texCoord).r;
        vec3 viewPos = screenToViewPos(texCoord,depth);
        vec2 sunScreenUV = sunScreenPos.xy;

        vec2 marchDirection = (sunScreenUV - texCoord) / float(GOD_RAY_SAMPLES);
        vec2 marchPoint = texCoord;
        float accumulatedLight = 0.;
        float decay = 1.;

        for(int s = 0; s < GOD_RAY_SAMPLES; s++){

            marchPoint += marchDirection;
            float marchPointDepth = texture(depthtex0,marchPoint).r;
            float lightAtUV = marchPointDepth >= 1. ? 1 : 0;
            accumulatedLight += lightAtUV * decay * GOD_RAY_WEIGHT;
            decay *= GOD_RAY_DECAY;

        }

        float facing = -normalize(shadowLightPosition).z;
        float fade = smoothstep(0.0, 1.0, facing);
        accumulatedLight *= fade;

        bool isSun = -normalize(sunPosition).z > 0.;

        fragColor.rgb = texture(colortex0,texCoord).rgb + toLinear(isSun?vec3(1.0, .85, .6):vec3(.65, .78, 1.0)) * accumulatedLight * (isSun?GOD_RAY_INTENSITY_DAY:GOD_RAY_INTENSITY_NIGHT);


    #else

        fragColor.rgb = texture(colortex0,texCoord).rgb;

    #endif

}