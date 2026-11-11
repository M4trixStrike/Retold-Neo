#version 330 compatibility

in vec2 texCoord;
in vec2 lightCoord;
in vec4 vertexColor;
in vec3 surfaceNormal;

uniform sampler2D colortex0;

#include "/lib/gamma.glsl"

/* RENDERTARGETS: 4,5,6 */
layout(location = 0) out vec4 translucentColor;
layout(location = 1) out vec4 translucentLight;
layout(location = 2) out vec4 translucentNormal;

void main() {

    vec4 albedo = texture(colortex0, texCoord) * vertexColor;

    if(albedo.a < .1) discard;

    translucentColor = vec4(toLinear(albedo.rgb), albedo.a);
    translucentLight = vec4(lightCoord.xy, 0., .5); 
    translucentNormal = vec4(normalize(surfaceNormal)*.5+.5, 1.);

}