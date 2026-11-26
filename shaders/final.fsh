#version 330 compatibility

in vec2 texCoord;

uniform sampler2D colortex0;
uniform sampler2D lightmap;

layout(location = 0) out vec4 fragColor;

#include "/lib/gamma.glsl"
#include "/lib/settings/settings_vignette.glsl"

void main() {

    vec3 textureColor = toSRGB(texture(colortex0, texCoord).rgb);
    
    #ifdef VIGNETTE_ENABLED
    float d = distance(texCoord, vec2(0.5));
    float vignette = 1.0 - smoothstep(VIGNETTE_RANGE, .9, d);
    textureColor *= mix(1.0, vignette, VIGNETTE_STRENGTH); 
    #endif

    fragColor.rgb = textureColor;

}