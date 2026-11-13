#version 330 compatibility

/*
    const int colortex7Format = RGBA32F;
*/

#define NORMALS_A_SCALE .02
#define NORMALS_A_STRENGTH .6
#define NORMALS_A_SPEED vec2(.05,.01)
#define NORMALS_B_SCALE .4
#define NORMALS_B_STRENGTH .02
#define NORMALS_B_SPEED vec2(-.09,.07)


#define WATER_ID 10001

in vec2 texCoord;
in vec2 lightCoord;
in vec4 vertexColor;
flat in int blockId;
in vec3 surfaceNormal;
in vec3 surfaceTangent;
in vec3 worldPos;

uniform sampler2D colortex0;
uniform sampler2D water_normals_a;
uniform sampler2D water_normals_b;
uniform sampler2D water_normals_c;

uniform float frameTimeCounter;

#include "/lib/gamma.glsl"
#include "/lib/matrices.glsl"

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

            vec3 decodedNormal1 = normalize(texture(water_normals_a,worldPos.xz*NORMALS_A_SCALE + frameTimeCounter * NORMALS_A_SPEED).rgb * 2. - 1.);
            vec3 decodedNormal2 = normalize(texture(water_normals_b,worldPos.xz*NORMALS_B_SCALE + frameTimeCounter * NORMALS_B_SPEED).rgb * 2. - 1.);
            decodedNormal1.xy *= NORMALS_A_STRENGTH;
            decodedNormal2.xy *= NORMALS_B_STRENGTH;

            vec3 tangent = normalize(surfaceTangent);
            vec3 bitangent = normalize(cross(normal,tangent));

            mat3 TBN = mat3(tangent,bitangent,normal);
            
            vec3 blendedNoise = normalize(
                decodedNormal1 +
                decodedNormal2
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