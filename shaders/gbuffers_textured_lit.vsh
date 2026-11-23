#version 330 compatibility

#define SWAY_TOP 10002
#define SWAY_TOP_BOTTOM 10003

out vec2 texCoord;
out vec2 lightCoord;
out vec4 vertexColor;
out vec3 surfaceNormal;
out vec3 viewPos;
flat out int entityId;

attribute vec3 at_midBlock;
attribute vec3 mc_Entity;

uniform vec3 cameraPosition;
uniform float frameTimeCounter;

#include "/lib/waves.glsl"
#include "/lib/space_transform.glsl"
#include "/lib/settings/settings_wind.glsl"

void main() {

    entityId = int(mc_Entity.x + .5);

    #ifdef WIND_SWAY_ENABLED
    if(int(mc_Entity + .5) == SWAY_TOP && gl_Vertex.y > at_midBlock.y || int(mc_Entity + .5) == SWAY_TOP_BOTTOM){
        vec3 worldPos = clipToWorldPos(ftransform(),cameraPosition);
        vec3 offset = windSway(worldPos,frameTimeCounter,SWAY_STRENGTH);
        worldPos += offset;
        vec4 clipPos = worldToClipPos(worldPos,cameraPosition);
        gl_Position = clipPos;
    }
    else gl_Position = ftransform();
    #else
    gl_Position = ftransform();
    #endif
    
    texCoord = gl_MultiTexCoord0.xy;
    lightCoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    vertexColor = gl_Color;

    surfaceNormal = gl_NormalMatrix * gl_Normal;
    viewPos = (gl_ModelViewMatrix * gl_Vertex).xyz;

    
}   