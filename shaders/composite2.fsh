#version 330 compatibility

in vec2 texCoord;

uniform vec3 cameraPosition;
uniform float frameTimeCounter;

uniform sampler2D colortex0;
uniform sampler2D depthtex0;

layout(location = 0) out vec4 fragColor;

#include "/lib/space_transform.glsl"
#include "/lib/noise.glsl"
#include "/lib/gamma.glsl"
#include "/lib/sky_state.glsl"
#include "/lib/settings/settings_clouds.glsl"

/*
    const int colortex0Format = RGBA16F;
*/

void main() {

    vec3 textureColor = texture(colortex0, texCoord).rgb;

    #ifdef CLOUDS_ENABLED

    float sceneDepth = texture(depthtex0, texCoord).r;

    if (sceneDepth < 1.0) {
        fragColor.rgb = textureColor;
        return;
    }

    vec3 viewPos  = screenToViewPos(texCoord, sceneDepth);
    vec3 worldPos = viewToWorldPos(viewPos, cameraPosition);
    vec3 rayDir   = normalize(worldPos - cameraPosition);

    float t = (CLOUD_HEIGHT - cameraPosition.y) / rayDir.y;

    if (t <= 0.0 || abs(rayDir.y) < 0.00001) {
        fragColor.rgb = textureColor;
        return;
    }

    vec3 planePos = cameraPosition + rayDir * t;

    float w  = worley2D(planePos.xz + vec2(frameTimeCounter) * CLOUD_SPEED, 0.002, 0.2);
    float p1 = perlin2D(planePos.xz + vec2(frameTimeCounter) * -CLOUD_SPEED, .002, 1.);
    float p2 = perlin2D(planePos.xz + vec2(frameTimeCounter) * CLOUD_SPEED, 0.004, .5);
    float p3 = perlin2D(planePos.xz + vec2(frameTimeCounter) * -CLOUD_SPEED, 0.008, .25);

    float finalNoise = clamp(w + p1 + p2 + p3, 0., 1.);

    SkyState state = getSkyState();
    float dayAmount  = smoothstep(0.0, CLOUD_DAY_RAMP, state.dayCycle); // 0 when sun is at/below horizon
    float visibility = mix(CLOUD_NIGHT_OPACITY, 1.0, dayAmount);
    finalNoise *= visibility;

    vec3 skyboxColor = mix(textureColor, vec3(1.), finalNoise);

    float fade = smoothstep(0.0, 0.15, abs(rayDir.y));

    fragColor.rgb = mix(textureColor, skyboxColor, fade);

    #else

    fragColor.rgb = textureColor;

    #endif
}