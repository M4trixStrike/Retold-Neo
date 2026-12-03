#version 330 compatibility

in vec2 texCoord;

uniform vec3 cameraPosition;
uniform float frameTimeCounter;
uniform float far;

uniform sampler2D colortex0;
uniform sampler2D depthtex1;

layout(location = 0) out vec4 fragColor;

#include "/lib/space_transform.glsl"
#include "/lib/noise.glsl"
#include "/lib/gamma.glsl"
#include "/lib/sky_state.glsl"
#include "/lib/settings/settings_clouds.glsl"

/*
    const int colortex0Format = RGBA16F;
*/

bool isBetweenSlabs(vec3 worldPos){

    return worldPos.y > SLAB_Y_START && worldPos.y < SLAB_Y_END;

}

float cloudDensity(vec3 worldPos){

    vec3 offset = vec3(
        frameTimeCounter * SCROLL_X_SPEED,
        frameTimeCounter * SCROLL_Y_SPEED,
        frameTimeCounter * SCROLL_Z_SPEED
    );

    float worley = worley3D(worldPos + offset,0.05,0.075);
    float perlin1 = perlin3D(worldPos + offset,0.012,0.3);
    float perlin2 = perlin3D(worldPos + offset,0.024,0.15); 
    float perlin3 = perlin3D(worldPos + offset,0.048,0.075); 

    float cloudNoise = worley + perlin1 + perlin2 + perlin3;

    return max(0.,cloudNoise - CLOUD_DENSITY);

}

void main() {

    vec3 textureColor = texture(colortex0, texCoord).rgb;

    #ifdef VOLUMETRIC_CLOUDS_ENABLED

    float sceneDepth = texture(depthtex1, texCoord).r;

    SkyState sky_state = getSkyState();

    vec3 slabRayDir = normalize(screenToPlayerEyePos(texCoord, sceneDepth));

    float tMin = (SLAB_Y_START - cameraPosition.y) / slabRayDir.y;
    float tMax = (SLAB_Y_END - cameraPosition.y) / slabRayDir.y;

    float tEnter = max(min(tMin, tMax), 0.);
    float tExit = max(tMin, tMax);

    vec3 approxMarchPoint = slabRayDir * tEnter;
    vec3 viewPos = screenToViewPos(texCoord,sceneDepth);

    if(tExit <= tEnter || tEnter >= CLOUD_FADE_END || length(approxMarchPoint) > length(viewPos)){
        fragColor.rgb = textureColor;
        return;
    }

    vec3 sunDir = normalize(mat3(gbufferModelViewInverse) * (sky_state.isDay ? sunPosition : moonPosition ) );
    vec3 sunColor = sky_state.isDay ? mix(MOON_COLOR,SUN_COLOR,sky_state.dayWeight) : mix(SUN_COLOR,MOON_COLOR,sky_state.nightWeight);

    float marchLength = min(tExit - tEnter, MAX_MARCH_LENGTH);
    float stepSize = marchLength / float(MAX_CLOUD_STEPS);

    float t = tEnter + stepSize * ign(gl_FragCoord.xy);
    float transmittance = 1.;
    vec3 scattered = vec3(0.);

    for(int m = 0; m < MAX_CLOUD_STEPS; m++){

        if(t > tExit) break;

        vec3 worldPos = cameraPosition + slabRayDir * t;

        if(!isBetweenSlabs(worldPos)) break;

        float density = cloudDensity(worldPos);

        if(density > 0.){

            float sunDepth = 0.;

            for(int s = 1; s <= MAX_SUN_STEPS; s++){

                vec3 sunPos = worldPos + sunDir * SUN_STEP_SIZE * float(s);

                if(!isBetweenSlabs(sunPos)) break;

                sunDepth += cloudDensity(sunPos) * SUN_STEP_SIZE;

            }

            float sunTransmittance = exp(-sunDepth);
            float stepTransmittance = exp(-density * stepSize);

            scattered += sunColor * sunTransmittance * density * stepSize * transmittance;
            transmittance *= stepTransmittance;

            if(transmittance < MIN_TRANSMITTANCE) break;

        }

        t += stepSize;

    }

    float fadeStrength = smoothstep(CLOUD_FADE_START,CLOUD_FADE_END,tEnter);
    fragColor.rgb = mix(textureColor * transmittance + scattered, textureColor,fadeStrength);

    #else

    fragColor.rgb = textureColor;

    #endif
    
}