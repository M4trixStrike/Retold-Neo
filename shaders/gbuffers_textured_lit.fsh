#version 330 compatibility

/*
    const int colortex3Format = RGBA16F;
*/

#define IS_LIGHT_SOURCE 10001

in vec2 texCoord;
in vec2 lightCoord;
in vec4 vertexColor;
in vec3 surfaceNormal;
in vec3 viewPos;
uniform float alphaTestRef;
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;

uniform sampler2D colortex0;

/* RENDERTARGETS: 0,1,2 */
layout(location = 0) out vec4 fragColor;
layout(location = 1) out vec4 terrainLightData;
layout(location = 2) out vec4 terrainNormalData;

void main() {

    vec2 lm = lightCoord.xy;
    float held = float(max(heldBlockLightValue, heldBlockLightValue2));
    float dist = length(viewPos);
    float heldLight = clamp((held - dist) / 15.0, 0.0, 1.0);
    lm.x = max(lm.x, heldLight);


    vec4 textureColor = texture(colortex0, texCoord);

    if(textureColor.a < alphaTestRef) discard;

    fragColor = textureColor * vertexColor;

    terrainLightData.xy = lm;

    terrainNormalData = vec4(surfaceNormal*.5+.5,1.);
    
}