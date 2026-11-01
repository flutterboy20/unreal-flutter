#version 460 core
#include <flutter/runtime_effect.glsl>

// Gyro Portal: the card is a window (z = 0) into a box that runs back to
// z = -depth. Each pixel casts a ray from the eye through its spot on the
// window, so moving the eye gives true off-axis parallax. Inside, two glossy
// balls bounce slowly on the floor, one near the window and one deep in the
// box. Balls are ray-traced exactly (no marching): squashed spheres, with
// analytic soft shadows, contact occlusion and a floor reflection.
//
// Units: the window is 2 tall, 2 * aspect wide, y up; the floor is y = -1.

uniform vec2 uSize;     // render target in px
uniform vec3 uEye;      // eye position relative to the window centre
uniform float uDepth;   // box depth
uniform float uTime;    // seconds, for the sheen and grain
uniform float uGlow;    // tap flash, 0..1
uniform vec4 uBall0;    // front ball: centre xyz, radius
uniform float uSquash0; // height / width ratio of the front ball, 1 = round
uniform vec4 uBall1;    // back ball
uniform float uSquash1;
uniform vec4 uRing0;    // landing ripple under the front ball: x, z, age s, strength
uniform vec4 uRing1;

out vec4 fragColor;

const vec3 kLight = vec3(-0.5, 0.95, 0.7);
const vec3 kRimLight = vec3(0.75, -0.25, -0.62);

// Walls: dusky plum on the left, deep teal on the right, near-black at the back.
const vec3 kPlum = vec3(0.34, 0.13, 0.30);
const vec3 kTeal = vec3(0.06, 0.22, 0.26);
const vec3 kViolet = vec3(0.21, 0.15, 0.38);
const vec3 kFloor = vec3(0.13, 0.10, 0.24);
const vec3 kBack = vec3(0.018, 0.022, 0.055);
const vec3 kGold = vec3(1.0, 0.78, 0.42);

// Ball colours, top (lit) to bottom.
const vec3 kLilacTop = vec3(0.80, 0.68, 1.0);
const vec3 kLilacLow = vec3(0.44, 0.32, 0.98);
const vec3 kBlueTop = vec3(0.40, 0.46, 1.0);
const vec3 kBlueLow = vec3(0.08, 0.12, 0.80);

float hash(vec2 p) {
  return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Per-axis radii of a ball squashed to [squash] (volume kept).
vec3 radii(vec4 b, float squash) {
  float side = inversesqrt(squash);
  return b.w * vec3(side, squash, side);
}

// Ray against a squashed ball. Returns the hit distance, or -1. m is the
// closest approach of the ray to the centre in ball units (1 = surface),
// tm the distance there, so near misses can be blended for clean edges.
float ballHit(vec3 o, vec3 d, vec4 b, float squash, out float m, out float tm) {
  vec3 rad = radii(b, squash);
  vec3 oe = (o - b.xyz) / rad;
  vec3 de = d / rad;
  float dl = length(de);
  vec3 dn = de / dl;
  float tca = -dot(oe, dn);
  vec3 c = oe + dn * tca;
  m = length(c);
  tm = tca / dl;
  if (m >= 1.0 || tca < 0.0) return -1.0;
  return (tca - sqrt(1.0 - m * m)) / dl;
}

vec3 ballNormal(vec3 p, vec4 b, float squash) {
  vec3 rad = radii(b, squash);
  return normalize((p - b.xyz) / (rad * rad));
}

// Soft shadow of a sphere along a ray (Inigo Quilez), 1 = lit.
float ballShadow(vec3 o, vec3 d, vec4 b, float k) {
  vec3 oc = o - b.xyz;
  float bb = dot(oc, d);
  float c = dot(oc, oc) - b.w * b.w;
  float h = bb * bb - c;
  return bb > 0.0 ? step(-0.0001, c) : smoothstep(0.0, 1.0, h * k / bb);
}

// How much of the sky a sphere hides from a surface point, 0..1.
float ballOcclusion(vec3 p, vec3 n, vec4 b) {
  vec3 di = b.xyz - p;
  float l = length(di);
  return clamp(max(0.0, dot(n, di / l)) * b.w * b.w / (l * l), 0.0, 1.0);
}

// Ray/box exit through the side walls and the back; n is the wall normal.
float boxExit(vec3 o, vec3 d, float aspect, out vec3 n) {
  vec3 s = vec3(abs(d.x) < 1e-5 ? 1e-5 : d.x, abs(d.y) < 1e-5 ? 1e-5 : d.y, d.z);
  float tx = ((s.x > 0.0 ? aspect : -aspect) - o.x) / s.x;
  float ty = ((s.y > 0.0 ? 1.0 : -1.0) - o.y) / s.y;
  float tz = s.z < 0.0 ? (-uDepth - o.z) / s.z : 1e3;
  float t = min(tx, min(ty, tz));
  n = t == tz ? vec3(0.0, 0.0, 1.0) : (t == tx ? vec3(-sign(s.x), 0.0, 0.0) : vec3(0.0, -sign(s.y), 0.0));
  return t;
}

// Lit wall colour without dots or ball effects: shared by direct view and reflections.
vec3 wallBase(vec3 h, vec3 n, float aspect, float lit) {
  float depth01 = clamp(-h.z / uDepth, 0.0, 1.0);
  float x01 = clamp(h.x / aspect * 0.5 + 0.5, 0.0, 1.0);
  float y01 = clamp(h.y * 0.5 + 0.5, 0.0, 1.0);

  vec3 front = mix(kPlum, kTeal, smoothstep(0.1, 0.9, x01));
  front = mix(front, kViolet, smoothstep(0.55, 1.0, y01) * 0.6);
  front = mix(front, kFloor, smoothstep(0.35, 0.0, y01) * 0.5);
  vec3 col = mix(front, kBack, pow(depth01, 0.55));

  // Lamp. Reflections skip the per-wall term: it jumps at the box edges,
  // and a curved glossy coat would draw those jumps as fine lines.
  vec3 toL = kLight - h;
  float lam = mix(0.45, max(dot(n, normalize(toL)), 0.0), lit);
  col *= 0.55 + 0.9 * lam / (1.0 + 0.25 * dot(toL, toL));

  // Gold light from the rim spilling onto the walls just inside the window.
  col += kGold * 0.16 * exp(h.z * 9.0) * (abs(n.z) < 0.5 ? 1.0 : 0.0);

  // Corners and far edges sink into shadow.
  float m = 1e3;
  if (abs(n.x) < 0.5) m = min(m, aspect - abs(h.x));
  if (abs(n.y) < 0.5) m = min(m, 1.0 - abs(h.y));
  if (abs(n.z) < 0.5) m = min(m, uDepth + h.z);
  col *= mix(0.35, 1.0, smoothstep(0.0, 0.4, m));
  return col;
}

// Flat colour of a ball for reflections, where full shading would be wasted.
vec3 ballTint(vec3 n, int which) {
  float up = n.y * 0.5 + 0.5;
  return which == 0 ? mix(kLilacLow, kLilacTop, up) * 0.75 : mix(kBlueLow, kBlueTop, up) * 0.75;
}

// What a glossy coat sees along a reflected ray: the other ball, the box, or,
// out through the window, the dark room and a soft gold glow from the rim.
vec3 environment(vec3 o, vec3 d, float aspect, int skip) {
  float m, tm;
  if (skip != 0) {
    float t = ballHit(o, d, uBall0, uSquash0, m, tm);
    if (t > 0.0) return ballTint(ballNormal(o + d * t, uBall0, uSquash0), 0);
  }
  if (skip != 1) {
    float t = ballHit(o, d, uBall1, uSquash1, m, tm);
    if (t > 0.0) return ballTint(ballNormal(o + d * t, uBall1, uSquash1), 1);
  }
  vec3 n;
  float t = boxExit(o, d, aspect, n);
  if (d.z > 0.0) {
    float tw = -o.z / d.z;
    if (tw < t) {
      vec3 w = o + d * tw;
      float e = min(aspect - abs(w.x), 1.0 - abs(w.y));
      vec3 room = kGold * 0.14 * exp(-max(e, 0.0) * 2.5) + vec3(0.02, 0.018, 0.045);
      // Studio softbox hanging in front of the window, up and to the left:
      // the long soft highlight that makes the balls read as polished.
      vec3 s = o + d * ((0.3 - o.z) / d.z);
      vec2 q = abs(s.xy - vec2(-0.3, 0.6)) - vec2(0.45, 0.3);
      float box = 1.0 - smoothstep(-0.06, 0.08, max(q.x, q.y));
      return room + vec3(1.0, 0.96, 1.0) * box * 0.9;
    }
  }
  return wallBase(o + d * t, n, aspect, 0.0) + kLilacLow * 0.06;
}

vec3 shadeBall(vec3 pos, vec3 rd, vec3 n, int which, float aspect) {
  vec3 v = -rd;
  vec3 l = normalize(kLight - pos);
  float nv = clamp(dot(n, v), 0.0, 1.0);
  float up = n.y * 0.5 + 0.5;
  vec3 base = which == 0 ? mix(kLilacLow, kLilacTop, up) : mix(kBlueLow, kBlueTop, up);
  vec4 other = which == 0 ? uBall1 : uBall0;

  // Soft wrapped diffuse with a hint of light through the body.
  float diff = clamp((dot(n, l) + 0.35) / 1.35, 0.0, 1.0);
  float shadow = ballShadow(pos + n * 0.002, l, other, 10.0);
  vec3 col = base * (0.1 + 0.95 * diff * diff * mix(0.45, 1.0, shadow));
  col += base * base * 0.22 * pow(1.0 - nv, 2.0);

  // Darker where the underside faces the floor, and where the other ball is near.
  float floorAo = 1.0 - max(0.0, -n.y) * exp(-(pos.y + 1.0) * 5.0) * 0.75;
  float ao = floorAo * (1.0 - 0.7 * ballOcclusion(pos, n, other));
  col *= 0.4 + 0.6 * ao;

  // Clear coat: reflections of the box and the other ball, strongest at grazing angles.
  vec3 r = reflect(rd, n);
  vec3 env = environment(pos + n * 0.002, r, aspect, which);
  float fres = 0.05 + 0.95 * pow(1.0 - nv, 5.0);
  col = mix(col, env, fres * 0.8) + env * 0.06;

  // Pearl: a thin-film hue shift on the rims, moving as the view changes.
  vec3 film = 0.5 + 0.5 * cos(6.2831 * (vec3(0.0, 0.33, 0.67) + nv * 1.6 + float(which) * 0.35));
  col += film * pow(1.0 - nv, 2.5) * 0.16;

  // Key highlight: a sharp hot spot plus a wide soft bloom.
  float rv = max(dot(reflect(-l, n), v), 0.0);
  col += vec3(1.0, 0.97, 1.0) * (pow(rv, 120.0) * 1.7 + pow(rv, 14.0) * 0.12) * shadow;

  // Cool rim light from behind, to cut the silhouette out of the dark.
  float rim = pow(1.0 - nv, 3.0) * max(dot(n, normalize(kRimLight)), 0.0);
  col += vec3(0.45, 0.85, 1.0) * rim * 0.55;

  col += base * uGlow * 0.5;
  return mix(col, kBack, clamp((-pos.z - 0.5) / uDepth, 0.0, 1.0) * 0.25);
}

// Landing ripple: a ring of light running out across the floor's pinholes.
float ripple(vec2 xz, vec4 ring) {
  float d = length(xz - ring.xy);
  float front = ring.z * 0.6;
  float band = exp(-pow((d - front) / 0.07, 2.0));
  return band * ring.w * exp(-ring.z * 1.4);
}

vec3 wall(vec3 h, vec3 n, vec3 rd, float spread, float aspect) {
  vec3 col = wallBase(h, n, aspect, 1.0);
  float depth01 = clamp(-h.z / uDepth, 0.0, 1.0);
  float x01 = clamp(h.x / aspect * 0.5 + 0.5, 0.0, 1.0);

  // Violet glow on the back of the box, behind the balls.
  vec2 off = (h.xy - vec2(0.0, -0.2)) / vec2(0.8, 1.0);
  col += kLilacLow * 0.16 * exp(-dot(off, off) * 2.2) * smoothstep(0.3, 1.0, depth01);

  // Pinholes: light from behind the walls glinting through a fine grid.
  vec2 uv = abs(n.x) > 0.5 ? h.zy : (abs(n.y) > 0.5 ? h.xz : h.xy);
  const float pitch = 0.08;
  vec2 cell = (fract(uv / pitch) - 0.5) * pitch;
  float fw = spread / max(abs(dot(n, rd)), 0.2);
  float dr = length(cell);
  float core = 1.0 - smoothstep(0.0055 - fw, 0.0055 + fw, dr);
  float halo = exp(-dr * dr / 0.00018);
  float fade = 1.0 - smoothstep(0.3, 0.65, fw / pitch);
  float sweep = smoothstep(0.6, 1.0, sin(uTime * 0.9 - (h.y * 2.2 + h.x * 1.3 - h.z * 1.6)));
  float lit = (0.35 + 0.65 * (1.0 - depth01)) * (0.75 + 0.9 * sweep);
  vec3 tint = mix(vec3(1.0, 0.72, 0.9), vec3(0.6, 0.95, 1.0), x01);

  // Balls: soft shadows from the lamp, contact occlusion, coloured bounce light.
  vec3 l = normalize(kLight - h);
  float sh = ballShadow(h, l, uBall0, 6.0) * ballShadow(h, l, uBall1, 6.0);
  float occ = (1.0 - ballOcclusion(h, n, uBall0)) * (1.0 - ballOcclusion(h, n, uBall1));
  col *= mix(0.4, 1.0, sh) * mix(0.2, 1.0, occ);
  float near0 = exp(-max(length(h - uBall0.xyz) - uBall0.w, 0.0) * 4.0);
  float near1 = exp(-max(length(h - uBall1.xyz) - uBall1.w, 0.0) * 4.0);
  col += (kLilacLow * near0 + kBlueLow * near1) * (0.12 + 0.25 * uGlow);
  lit += (near0 + near1) * 1.2;
  tint = mix(tint, kLilacTop, clamp(near0 + near1, 0.0, 1.0) * 0.5);

  if (n.y > 0.5) {
    float rip = ripple(h.xz, uRing0) + ripple(h.xz, uRing1);
    lit += rip * 4.0;
    tint = mix(tint, vec3(0.85, 0.8, 1.0), clamp(rip, 0.0, 1.0));
    col += kLilacTop * rip * 0.05;
  }
  col += tint * (core * 0.5 + halo * 0.1) * lit * fade * mix(0.35, 1.0, sh);
  col = mix(col, col * 0.55, core * (1.0 - fade));

  // Floor: a dim glossy reflection of the balls.
  if (n.y > 0.5) {
    vec3 r = reflect(rd, n);
    float m, tm;
    float t0 = ballHit(h, r, uBall0, uSquash0, m, tm);
    float t1 = ballHit(h, r, uBall1, uSquash1, m, tm);
    float fres = 0.12 + 0.5 * pow(1.0 - abs(rd.y), 4.0);
    if (t0 > 0.0 && (t1 < 0.0 || t0 < t1)) {
      vec3 p = h + r * t0;
      col = mix(col, shadeBall(p, r, ballNormal(p, uBall0, uSquash0), 0, aspect), fres * (1.0 - depth01 * 0.5));
    } else if (t1 > 0.0) {
      vec3 p = h + r * t1;
      col = mix(col, shadeBall(p, r, ballNormal(p, uBall1, uSquash1), 1, aspect), fres * (1.0 - depth01 * 0.5));
    }
  }
  return col;
}

// Coverage and colour of one ball for this pixel: exact hits are solid, rays
// passing within a pixel of the edge blend in, so silhouettes stay clean.
float ballLayer(vec3 p, vec3 rd, vec4 b, float squash, int which, float px, float eyeDist, float aspect,
                out vec3 col, out float depth) {
  col = vec3(0.0);
  float m, tm;
  float t = ballHit(p, rd, b, squash, m, tm);
  depth = tm;
  if (tm <= 0.0) return 0.0;
  vec3 rad = radii(b, squash);
  float fp = px * (eyeDist + tm) / eyeDist / min(rad.x, rad.y);
  float cover = clamp(0.5 - (m - 1.0) / fp, 0.0, 1.0);
  if (cover <= 0.0) return 0.0;
  vec3 pos;
  if (t > 0.0) {
    pos = p + rd * t;
  } else {
    // Just outside the edge: shade the silhouette point nearest the ray.
    vec3 oe = (p - b.xyz) / rad;
    vec3 c = oe + rd / rad * tm;
    pos = b.xyz + rad * (c / m);
  }
  col = shadeBall(pos, rd, ballNormal(pos, b, squash), which, aspect);
  return cover;
}

vec3 aces(vec3 x) {
  return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  float aspect = uSize.x / uSize.y;
  vec2 uv = frag / uSize;
  vec3 p = vec3((uv.x * 2.0 - 1.0) * aspect, 1.0 - uv.y * 2.0, 0.0);
  vec3 toP = p - uEye;
  float eyeDist = length(toP);
  vec3 rd = toP / eyeDist;

  // Pixel footprint grows with distance from the eye.
  float px = 2.0 / uSize.y;
  vec3 n;
  float tWall = boxExit(p, rd, aspect, n);
  vec3 col = wall(p + rd * tWall, n, rd, px * (eyeDist + tWall) / eyeDist, aspect);

  // Composite the balls far to near.
  vec3 c0, c1;
  float d0, d1;
  float a0 = ballLayer(p, rd, uBall0, uSquash0, 0, px, eyeDist, aspect, c0, d0);
  float a1 = ballLayer(p, rd, uBall1, uSquash1, 1, px, eyeDist, aspect, c1, d1);
  if (d0 > d1) {
    if (a0 > 0.0) col = mix(col, c0, a0);
    if (a1 > 0.0) col = mix(col, c1, a1);
  } else {
    if (a1 > 0.0) col = mix(col, c1, a1);
    if (a0 > 0.0) col = mix(col, c0, a0);
  }

  // Inner vignette, filmic tone curve, fine moving grain.
  vec2 cv = uv - 0.5;
  col *= 1.0 - 0.35 * pow(dot(cv, cv) * 2.2, 1.5);
  col = aces(col * 1.25);
  col += (hash(frag + fract(uTime * 7.31) * 113.0) - 0.5) * 0.022;
  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
