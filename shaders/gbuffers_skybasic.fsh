#version 330 compatibility

in vec2 texCoord;
in vec2 lightCoord;
in vec4 vertexColor;

uniform sampler2D colortex0;
uniform sampler2D lightmap;

/* RENDERTARGETS: 0,1 */
layout(location = 0) out vec4 fragColor;
layout(location = 1) out vec4 lightData;

void main() {
    vec4 textureColor = texture(colortex0, texCoord);
    vec4 lightColor = texture(lightmap, lightCoord);
    fragColor = textureColor * lightColor * vertexColor;
    lightData.xy = vec2(0.);
}