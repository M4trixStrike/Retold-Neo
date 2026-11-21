#version 330 compatibility

#ifndef VSH_SIMPLE
#define VSH_SIMPLE

    out vec2 texCoord;

    void main() {

        gl_Position = ftransform();
        texCoord = gl_MultiTexCoord0.xy;
        
    }

#endif