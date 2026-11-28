#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uAmount;
uniform sampler2D uLayer;
out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  // Both layers span the same field of view. Scale the kernel in cloud
  // coordinates so the half-resolution dust and full-resolution gas agree.
  vec2 stepUV = vec2(1.0, uSize.x / uSize.y) / 1536.0;
  vec2 axis = 3.0 * stepUV;
  vec2 diag = 5.5 * stepUV;
  vec4 center = texture(uLayer, uv);
  vec4 nearSum =
      texture(uLayer, uv + vec2(axis.x, 0.0)) +
      texture(uLayer, uv - vec2(axis.x, 0.0)) +
      texture(uLayer, uv + vec2(0.0, axis.y)) +
      texture(uLayer, uv - vec2(0.0, axis.y));
  vec4 farSum =
      texture(uLayer, uv + diag) + texture(uLayer, uv - diag) +
      texture(uLayer, uv + vec2(diag.x, -diag.y)) +
      texture(uLayer, uv - vec2(diag.x, -diag.y));
  vec4 localMean = nearSum * 0.15 + farSum * 0.10;
  vec4 detail = clamp(center - localMean, vec4(-0.14), vec4(0.14));
  vec4 value = clamp(center + uAmount * detail, 0.0, 1.0);
  fragColor = vec4(min(value.rgb, vec3(value.a)), value.a);
}
