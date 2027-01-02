#version 460 core
#include <flutter/runtime_effect.glsl>

// Card Toss: thick, slow paint behind the cards. One set of folds, colored by
// up to three palettes: the one on screen and two that are still spreading
// out from the stack, so cards can be thrown in quick succession.

uniform vec2 uSize;     // logical px
uniform float uTime;    // seconds
uniform vec2 uOrigin;   // where new color spreads from, logical px
uniform float uFloodB;  // 0 = not there yet, 1 = covers the screen
uniform float uFloodC;
uniform vec3 uPull;     // dragged card: center in logical px, strength 0..1
uniform float uRipple;  // landing ripple, 0..1, 1 = gone
uniform vec3 uA0;       // palettes: base, fold, glint
uniform vec3 uA1;
uniform vec3 uA2;
uniform vec3 uB0;
uniform vec3 uB1;
uniform vec3 uB2;
uniform vec3 uC0;
uniform vec3 uC1;
uniform vec3 uC2;

out vec4 fragColor;

float hash(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

vec3 tone(vec3 base, vec3 fold, vec3 glint, float f, float g) {
  vec3 c = mix(base, fold, smoothstep(0.12, 0.88, f));
  return mix(c, glint, smoothstep(0.52, 1.0, g) * 0.85);
}

// Paints one spreading color over what is already there.
vec3 pour(vec3 under, vec3 over, float amount, float dist) {
  if (amount <= 0.0) return under;
  float edge = amount * 3.1 - 0.35;
  float body = 1.0 - smoothstep(edge - 0.05, edge + 0.03, dist);
  float lip = exp(-pow((dist - edge + 0.06) / 0.07, 2.0));
  return mix(under, over + lip * 0.10, body);
}

void main() {
  vec2 px = FlutterFragCoord().xy;
  float w = uSize.x;
  vec2 q = px / w;

  // The paint bends around the card being dragged.
  vec2 away = (px - uPull.xy) / w;
  q -= away * uPull.z * 0.75 * exp(-dot(away, away) * 4.5);

  // One soft ring rolling up from the stack when a card lands.
  vec2 out2 = (px - uOrigin) / w;
  float r = length(out2);
  float ring = r - uRipple * 2.3;
  float swell = exp(-ring * ring * 22.0) * (1.0 - uRipple) * (1.0 - uRipple);
  q -= out2 / max(r, 0.001) * swell * 0.13;

  // Wide folds: a few layers of slow sine warping, no hard edges.
  float t = uTime;
  vec2 p = q * 1.25;
  p += 0.60 * vec2(sin(p.y * 1.7 + t * 0.31), cos(p.x * 1.5 - t * 0.27));
  p += 0.36 * vec2(sin(p.y * 2.6 - t * 0.36 + 1.3), cos(p.x * 2.9 + t * 0.33 + 0.7));
  p += 0.17 * vec2(sin(p.y * 4.4 + t * 0.29 + 2.1), cos(p.x * 4.0 - t * 0.34 + 4.0));
  float f = 0.5 + 0.5 * sin(p.x * 2.1 + p.y * 1.5 + t * 0.16);
  float g = 0.5 + 0.5 * sin(p.y * 2.5 - p.x * 1.2 - t * 0.19 + 1.7);

  // Color edges wander with the folds, like ink in water.
  float dist = r + (f - 0.5) * 0.42 + (g - 0.5) * 0.30;

  // Calmer behind the balance.
  float calm = mix(0.5, 1.0, smoothstep(0.16, 0.5, px.y / uSize.y));
  float cf = mix(0.42, f, calm);
  float cg = mix(0.3, g, calm);

  vec3 c = tone(uA0, uA1, uA2, cf, cg);
  c = pour(c, tone(uB0, uB1, uB2, cf, cg), uFloodB, dist);
  c = pour(c, tone(uC0, uC1, uC2, cf, cg), uFloodC, dist);

  // Light along the top of each fold, then film grain.
  float crest = smoothstep(0.55, 1.0, f) * smoothstep(0.25, 0.9, 1.0 - g);
  c += (crest * 0.07 + swell * 0.05) * calm;
  c += (hash(px * 2.0 + fract(t) * 61.0) - 0.5) * 0.030;
  fragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
