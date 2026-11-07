#version 330 compatibility

in vec2 texCoord;
in vec2 lightCoord;
in vec4 vertexColor;

uniform sampler2D colortex0;
uniform sampler2D lightmap;

layout(location = 0) out vec4 fragColor;

void main() {
    vec4 textureColor = texture(colortex0, texCoord);
    vec4 lightColor = texture(lightmap, lightCoord);
    fragColor = textureColor * lightColor * vertexColor;
}