#version 330 compatibility

out vec2 texCoord;
out vec2 lightCoord;
out vec4 vertexColor;
out vec3 surfaceNormal;
flat out int blockId;

attribute vec3 mc_Entity;

void main() {

    gl_Position = ftransform();
    texCoord = gl_MultiTexCoord0.xy;
    lightCoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    vertexColor = gl_Color;
    blockId = int(mc_Entity.x + 0.5);
    surfaceNormal = gl_NormalMatrix * gl_Normal;

}