#version 330 compatibility

out vec2 texCoord;
out vec2 lightCoord;
out vec4 vertexColor;
out vec3 surfaceNormal;
out vec3 surfaceTangent;
out vec3 worldPos;
flat out int blockId;

uniform vec3 cameraPosition;

attribute vec3 mc_Entity;
attribute vec4 at_tangent;

#include "/lib/matrices.glsl"

void main() {

    gl_Position = ftransform();
    texCoord = gl_MultiTexCoord0.xy;
    lightCoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    vertexColor = gl_Color;
    blockId = int(mc_Entity.x + 0.5);
    surfaceNormal = gl_NormalMatrix * gl_Normal;
    surfaceTangent = gl_NormalMatrix * at_tangent.xyz;

    vec3 viewPos = (gl_ModelViewMatrix * gl_Vertex).xyz;
    vec3 feetPlayerPos = (gbufferModelViewInverse * vec4(viewPos,1.)).xyz;
    worldPos = feetPlayerPos + cameraPosition;

}