#version 330 compatibility

/*
    const int colortex3Format = RGBA16F;
*/

in vec2 texCoord;
in vec2 lightCoord;
in vec4 vertexColor;
in vec3 surfaceNormal; 
in vec3 viewPos;
uniform float alphaTestRef;
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;
flat in int entityId;

uniform sampler2D colortex0;
uniform ivec2 atlasSize;

/* RENDERTARGETS: 0,1,2,8 */
layout(location = 0) out vec4 fragColor;
layout(location = 1) out vec4 terrainLightData;
layout(location = 2) out vec4 terrainNormalData;
layout(location = 3) out vec4 blockPbrData;

#include "/lib/settings/settings_pbr.glsl"

#ifdef PROCEDURAL_NORMALS_ENABLED

float getGrayscale(ivec2 texel) {
    texel = clamp(texel, ivec2(0), atlasSize - 1);
    return dot(texelFetch(colortex0, texel, 0).rgb, vec3(0.299, 0.587, 0.114));
}

float getSmoothGrayscale(vec2 uv, float bevel) {

    vec2 p = uv * vec2(atlasSize) - 0.5; 
    ivec2 i = ivec2(floor(p));
    vec2 f = fract(p);

    vec2 w = max(vec2(bevel), fwidth(p) * 0.5);
    w = min(w, vec2(0.5));

    vec2 s = smoothstep(0.5 - w, 0.5 + w, f);

    float h00 = getGrayscale(i);
    float h10 = getGrayscale(i + ivec2(1, 0));
    float h01 = getGrayscale(i + ivec2(0, 1));
    float h11 = getGrayscale(i + ivec2(1, 1));

    return mix(mix(h00, h10, s.x), mix(h01, h11, s.x), s.y);

}

vec3 getNormalMap(vec3 N, vec3 pos, float height) {
    vec3 dpdx = dFdx(pos);
    vec3 dpdy = dFdy(pos);
    float dhdx = dFdx(height) * HEIGHT_SCALE;
    float dhdy = dFdy(height) * HEIGHT_SCALE;

    vec3 r1 = cross(dpdy, N);
    vec3 r2 = cross(N, dpdx);
    float det = dot(dpdx, r1);

    vec3 grad = sign(det) * (dhdx * r1 + dhdy * r2);
    return normalize(abs(det) * N - grad);
}

#endif

void main() {

    vec2 lm = lightCoord.xy;
    float held = float(max(heldBlockLightValue, heldBlockLightValue2));
    float dist = length(viewPos);
    float heldLight = clamp((held - dist) / 15.0, 0.0, 1.0);
    lm.x = max(lm.x, heldLight);

    vec4 textureColor = texture(colortex0, texCoord);

    if(textureColor.a < alphaTestRef) discard;

    fragColor = textureColor * vertexColor;

    terrainLightData.xy = lm;

    #ifdef PROCEDURAL_NORMALS_ENABLED && PBR_ENABLED

    vec3 finalNormal;

    if(entityId != 10004 && entityId != 10003 && entityId != 10002){
        float height = 1. - getSmoothGrayscale(texCoord,BEVEL_STRENGTH);
        finalNormal = getNormalMap(surfaceNormal, viewPos, height);
    }
    else finalNormal = surfaceNormal;

    terrainNormalData = vec4(finalNormal * 0.5 + 0.5, 1.0);

    #else

    terrainNormalData = vec4(surfaceNormal * 0.5 + 0.5, 1.0);

    #endif
    // REFLECTIVITY - SPECULAR STRENGTH - FRESNEL FACTOR

    #ifdef PBR_ENABLED

    if(entityId == 10005) blockPbrData = vec4(.7,.8,.9,1.);
    else if(entityId == 10006) blockPbrData = vec4(.5,0.,.8,1.);
    else if(entityId == 10007) blockPbrData = vec4(.6,0.,.8,1.);
    else blockPbrData = vec4(0.);

    #endif
}