#version 330 compatibility

/*
    const int shadowMapResolution = 2048;
*/

in vec2 texCoord;
in vec2 lightCoord;
in vec4 vertexColor;

uniform sampler2D colortex0;
uniform sampler2D lightmap;

uniform float alphaTestRef;

/* RENDERTARGETS: 0,1 */
layout(location = 0) out vec4 fragColor;
layout(location = 1) out vec4 glassData;

void main() {

    vec4 textureColor = texture(colortex0, texCoord);
    if(textureColor.a < alphaTestRef) discard;
    vec4 lightColor = texture(lightmap, lightCoord);
    fragColor = textureColor * lightColor * vertexColor;

    
}