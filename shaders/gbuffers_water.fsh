#version 330 compatibility

/*
    const int colortex0Format = RGBA16F;
*/

#define WATER_ID 10001

in vec2 texCoord;
in vec2 lightCoord;
in vec4 vertexColor;
flat in int blockId;
in vec3 surfaceNormal;

uniform sampler2D colortex0;
uniform sampler2D lightmap;

/* RENDERTARGETS: 0,1,2,3 */
layout(location = 0) out vec4 fragColor;
layout(location = 1) out vec4 terrainLightData;
layout(location = 2) out vec4 terrainNormalData;
layout(location = 3) out vec4 waterSurfaceInfo;

void main() {

    if(blockId == WATER_ID){

        vec4 textureColor = texture(colortex0, texCoord);
        vec4 lightColor = texture(lightmap, lightCoord);
        fragColor = textureColor * lightColor * vertexColor;
        fragColor.a = .5;
        terrainLightData = vec4(lightCoord.xy, 1., 0.);
        waterSurfaceInfo = vec4(surfaceNormal*.5+.5,1.);
        terrainNormalData = vec4(surfaceNormal*.5+.5,0.);
        return;

    }
    else waterSurfaceInfo.a = 0.;

    vec4 textureColor = texture(colortex0, texCoord);
    vec4 lightColor = texture(lightmap, lightCoord);
    fragColor = textureColor * vertexColor;
    terrainLightData.xyz = vec3(lightCoord.xy,1.);
    terrainNormalData = vec4(surfaceNormal*.5+.5,1.);

}