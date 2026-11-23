#version 330 compatibility

#define SWAY_TOP 10002
#define SWAY_TOP_BOTTOM 10003

out vec2 texCoord;
out vec2 lightCoord;
out vec4 vertexColor;

uniform float frameTimeCounter;
uniform vec3 cameraPosition;

attribute vec3 at_midBlock;
attribute vec3 mc_Entity;

#include "/lib/distort.glsl"
#include "/lib/matrices.glsl"
#include "/lib/waves.glsl"
#include "/lib/settings/settings_wind.glsl"

vec3 shadowClipToWorldPos(vec4 clipPos, vec3 cameraPos){

    vec3 shadowViewPos = (shadowProjectionInverse * clipPos).xyz;
    vec3 feetPlayerPos = (shadowModelViewInverse * vec4(shadowViewPos,1.)).xyz;
    vec3 worldPos = feetPlayerPos + cameraPos;
    return worldPos;

}

vec4 worldToShadowClipPos(vec3 worldPos, vec3 cameraPos){

    vec3 feetPlayerPos = worldPos - cameraPos;
    vec3 shadowViewPos = (shadowModelView * vec4(feetPlayerPos,1.)).xyz;
    vec4 shadowClipPos = shadowProjection * vec4(shadowViewPos,1.);
    return shadowClipPos;

}

void main() {

    #ifdef WIND_SWAY_ENABLED
    if(int(mc_Entity + .5) == SWAY_TOP && gl_Vertex.y > at_midBlock.y || int(mc_Entity + .5) == SWAY_TOP_BOTTOM){
      
        vec3 worldPos = shadowClipToWorldPos(ftransform(),cameraPosition);
        vec3 offset = windSway(worldPos,frameTimeCounter,SWAY_STRENGTH);
        worldPos += offset;
        vec4 shadowClipPosOffset = worldToShadowClipPos(worldPos,cameraPosition);
        gl_Position = shadowClipPosOffset;  
    
    }
    else gl_Position = ftransform();
    #else
    gl_Position = ftransform();
    #endif
    
    texCoord = gl_MultiTexCoord0.xy;
    lightCoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    vertexColor = gl_Color;

    gl_Position.xyz = distort(gl_Position.xyz);

}
