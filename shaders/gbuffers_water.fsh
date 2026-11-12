#version 330 compatibility

/*
    const int colortex7Format = RGBA32F;
*/

#define WATER_ID 10001

in vec2 texCoord;
in vec2 lightCoord;
in vec4 vertexColor;
flat in int blockId;
in vec3 surfaceNormal;

uniform sampler2D colortex0;

#include "/lib/gamma.glsl"

/* RENDERTARGETS: 3,4,5,6,7 */
layout(location = 0) out vec4 waterSurfaceInfo;  
layout(location = 1) out vec4 translucentColor;  
layout(location = 2) out vec4 translucentLight;   
layout(location = 3) out vec4 translucentNormal;
layout(location = 4) out vec4 waterDepthInfo;

void main() {

    bool isWater = blockId == WATER_ID;

    vec4 albedo = texture(colortex0, texCoord) * vertexColor;

    if(albedo.a < .1) discard;

    if(isWater)albedo.a = .5;

    vec3 normal = normalize(surfaceNormal);
    waterDepthInfo.x = gl_FragCoord.z;
    // waterDepthInfo.a = 1.;

    translucentColor = vec4(toLinear(albedo.rgb), albedo.a);
    translucentLight = vec4(lightCoord.xy, isWater ? 1. : 0., 1.);
    translucentNormal = vec4(normal*.5+.5, 1.);
    waterSurfaceInfo = isWater ? vec4(normal*.5+.5, 1.) : vec4(0.);

}