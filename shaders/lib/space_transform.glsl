#ifndef SPACE_TRANSFORM_GLSL
#define SPACE_TRANSFORM_GLSL

#include "/lib/matrices.glsl"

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

vec3 screenToPlayerEyePos(vec2 uv, float depth){

    vec3 viewPos = screenToViewPos(uv,depth);
    vec3 eyePlayerPos = mat3(gbufferModelViewInverse) * viewPos;
    return eyePlayerPos;

}

vec3 viewToScreenPos(vec3 viewPos){

    vec3 ndcPos = projectAndDivide(gbufferProjection,viewPos);
    vec3 screenPos = ndcPos * .5 + .5;
    return screenPos;

}

vec3 clipToWorldPos(vec4 clipPos, vec3 cameraPos){

    vec3 viewPos = (gbufferProjectionInverse * clipPos).xyz;
    vec3 feetPlayerPos = (gbufferModelViewInverse * vec4(viewPos,1.)).xyz;
    vec3 worldPos = feetPlayerPos + cameraPos;
    return worldPos;

}

vec4 worldToClipPos(vec3 worldPos, vec3 cameraPos){

    vec3 feetPlayerPos = worldPos - cameraPos;
    vec3 viewPos = (gbufferModelView * vec4(feetPlayerPos,1.)).xyz;
    vec4 clipPos = gbufferProjection * vec4(viewPos,1.);
    return clipPos;

}

vec3 viewToWorldPos(vec3 viewPos, vec3 cameraPos){

    vec3 feetPlayerPos = (gbufferModelViewInverse * vec4(viewPos,1.)).xyz;
    vec3 worldPos = feetPlayerPos + cameraPos;
    return worldPos;

}

#endif