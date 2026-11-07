#version 330 compatibility

out vec2 texCoord;
out vec2 lightCoord;
out vec4 vertexColor;

#include "/lib/distort.glsl"

void main() {

    gl_Position = ftransform();
    texCoord = gl_MultiTexCoord0.xy;
    lightCoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    vertexColor = gl_Color;

    gl_Position.xyz = distort(gl_Position.xyz);

}
