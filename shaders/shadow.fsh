#version 330 compatibility

/*
    const int shadowMapResolution = SHADOW_RESOLUTION;
*/

in vec2 texCoord;
in vec2 lightCoord;
uniform sampler2D colortex0;

uniform float alphaTestRef;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 fragColor;

void main() {

    vec4 textureColor = texture(colortex0, texCoord);
    if(textureColor.a < alphaTestRef) discard;
    fragColor = textureColor;

    
}