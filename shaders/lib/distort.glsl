#ifndef DISTORT_GLSL
#define DISTORT_GLSL

    #define OFFSET .1

    vec3 distort(vec3 shadowClipPosXYZ){

        float distortFactor = length(shadowClipPosXYZ.xy);
        distortFactor += OFFSET;

        shadowClipPosXYZ.xy /= distortFactor;
        shadowClipPosXYZ.z *= .5;

        return shadowClipPosXYZ;

    }

#endif