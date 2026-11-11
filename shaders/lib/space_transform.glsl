#ifndef SPACE_TRANSFORM_GLSL
#define SPACE_TRANSFORM_GLSL

#include "/lib/matrices.glsl"
#include "/lib/distort.glsl"

vec3 projectAndDivide(mat4 projectionMatrix, vec3 positon){

    vec4 homogeneusPos = projectionMatrix * vec4(positon,1.);
    return homogeneusPos.xyz / homogeneusPos.w;

}

vec3 screenToViewPos(vec2 uv, float depth){

    vec3 screenPos = vec3(uv,depth);
    vec3 ndcPos = screenPos * 2. - 1.;
    vec3 viewPos = projectAndDivide(gbufferProjectionInverse,ndcPos);
    return viewPos;

}

vec3 viewToScreenPos(vec3 viewPos){

    vec3 ndcPos = projectAndDivide(gbufferProjection,viewPos);
    vec3 screenPos = ndcPos * .5 + .5;
    return screenPos;

}

#endif