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
in vec3 surfaceTangent;
in vec3 worldPos;

uniform sampler2D colortex0;

uniform float frameTimeCounter;

#include "/lib/gamma.glsl"
#include "/lib/matrices.glsl"
#include "/lib/settings/settings_water.glsl"
#include "/lib/noise.glsl"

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
    vec3 normal = normalize(surfaceNormal);

    if(isWater){
        albedo.a = .4;

        vec3 worldUp = gbufferModelView[1].xyz;
        if(dot(worldUp,normal) > 0.9){

            vec3 tangent = normalize(surfaceTangent);
            vec3 bitangent = normalize(cross(normal,tangent));

            mat3 TBN = mat3(tangent,bitangent,normal);
            
            vec3 noiseA = perlin2Dnormals(
                worldPos.xz + frameTimeCounter*NORMALS_A_SPEED.xy,
                .1,
                NORMALS_A_SCALE,
                NORMALS_A_STRENGTH
            );
            
            vec3 noiseB = perlin2Dnormals(
                worldPos.xz + frameTimeCounter*NORMALS_B_SPEED.xy,
                .1,
                NORMALS_B_SCALE,
                NORMALS_B_STRENGTH
            );
            
            vec3 noiseC = perlin2Dnormals(
                worldPos.xz + frameTimeCounter*NORMALS_C_SPEED.xy,
                .1,
                NORMALS_C_SCALE,
                NORMALS_C_STRENGTH
            );


            vec3 blendedNoise = normalize(
                vec3(noiseA.xy + noiseB.xy + noiseC.xy,noiseA.z*noiseB.z*noiseC.z)
            );

            normal = normalize(TBN * blendedNoise);

        }
    }
    
    waterDepthInfo.x = gl_FragCoord.z;

    translucentColor = vec4(toLinear(albedo.rgb), albedo.a);
    translucentLight = vec4(lightCoord.xy, isWater ? 1. : 0., 1.);
    translucentNormal = vec4(normal*.5+.5, 1.);
    waterSurfaceInfo = isWater ? vec4(normal*.5+.5, 1.) : vec4(0.);

}