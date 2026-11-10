#version 330 compatibility

out vec2 texCoord;
out vec2 lightCoord;
out vec4 vertexColor;
out vec3 surfaceNormal;
out vec3 viewPos;

void main() {

    gl_Position = ftransform();
    texCoord = gl_MultiTexCoord0.xy;
    lightCoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    vertexColor = gl_Color;

    surfaceNormal = gl_NormalMatrix * gl_Normal;
    viewPos = (gl_ModelViewMatrix * gl_Vertex).xyz;
}   