#version 330 compatibility

// #define WATER_DEBUG
#define WATER_DEBUG_MODE 0

in vec2 texCoord;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex3;
uniform sampler2D lightmap;

layout(location = 0) out vec4 fragColor;

#include "/lib/space_transform.glsl"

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

    fragColor.rgb = textureColor;
}