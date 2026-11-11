#version 330 compatibility

in vec2 texCoord;

uniform sampler2D colortex0;
uniform sampler2D lightmap;

layout(location = 0) out vec4 fragColor;

#include "/lib/gamma.glsl"

void main() {

    vec3 textureColor = toLinear(texture(colortex0, texCoord).rgb);
    fragColor.rgb = textureColor;

}