#version 330 compatibility

/*
    const int colortex7Format = RGBA32F;
    const int colortex3Format = RGBA32F;
*/

#define RADIAN ( 3.1415 / 180. )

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

mat2 rotate2D(float angle) {
    float s = sin(angle);
    float c = cos(angle);
    return mat2(
        c,  s, 
       -s,  c 
    );
}

float getWaterNoise(vec2 uv){

    float noiseA = perlin2D(
        uv  * rotate2D(45 * RADIAN) + frameTimeCounter*NOISE_A_SPEED,
        NOISE_A_SCALE,
        NOISE_A_STRENGTH
    );
        
    float noiseB = perlin2D(
        uv * rotate2D(90 * RADIAN) + frameTimeCounter*NOISE_B_SPEED,
        NOISE_B_SCALE,
        NOISE_B_STRENGTH
    );
        
    float noiseC = perlin2D(
        uv + frameTimeCounter*NOISE_C_SPEED,
        NOISE_C_SCALE,
        NOISE_C_STRENGTH
    );

    float noiseValue = noiseA + noiseB + noiseC;
    return noiseValue * .5 + .5;

}

void main() {

    bool isWater = blockId == WATER_ID;

    vec4 albedo = texture(colortex0, texCoord) * vertexColor;

    if(albedo.a < .1) discard;
    vec3 normal = normalize(surfaceNormal);

    if(isWater){

        #ifndef ENABLE_WATER_TEXTURE
        albedo.rgb = vec3(0.,0.47,0.52);
        #endif

        albedo.a = .4;

        #ifdef WATER_WAVES_ENABLED
        vec3 worldUp = gbufferModelView[1].xyz;
        if(dot(worldUp,normal) > 0.9){

            vec3 tangent = normalize(surfaceTangent);
            vec3 bitangent = normalize(cross(normal,tangent));

            mat3 TBN = mat3(tangent,bitangent,normal);

            float left  = getWaterNoise(worldPos.xz + vec2(-DERIVATIVE_PRECISION, 0.0));
            float right = getWaterNoise(worldPos.xz + vec2(DERIVATIVE_PRECISION, 0.0));
            float bot   = getWaterNoise(worldPos.xz + vec2(0.0, -DERIVATIVE_PRECISION));
            float top   = getWaterNoise(worldPos.xz + vec2(0.0, DERIVATIVE_PRECISION));
            
            float dFx = (right - left) / (2.0 * DERIVATIVE_PRECISION);
            float dFy = (top - bot) / (2.0 * DERIVATIVE_PRECISION);

            normal = normalize(TBN * normalize(vec3(-dFx, -dFy, 1.0)));

        }
        #endif
    }
    
    waterDepthInfo = vec4(gl_FragCoord.z,lightCoord,1.);
    translucentColor = vec4(toLinear(albedo.rgb), albedo.a);
    translucentLight = vec4(lightCoord.xy, isWater ? 1. : 0., 1.);
    translucentNormal = vec4(normal*.5+.5, 1.);
    waterSurfaceInfo = isWater ? vec4(normal*.5+.5, 1.) : vec4(0.);

}