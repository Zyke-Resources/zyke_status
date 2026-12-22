// GLSL ES 1.0 for WebGL 1, the context FiveM hands the game's picture to

export const vertexSource = `
attribute vec2 aPos;
varying vec2 vUv;
void main() {
    vUv = aPos * 0.5 + 0.5;
    gl_Position = vec4(aPos, 0.0, 1.0);
}`;

const noise = `
float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * noise(p);
        p = p * 2.03 + 17.1;
        a *= 0.5;
    }
    return v;
}
// Around 0.5, how far the drift pulls each way
vec2 driftNoise(vec2 uv, float time) {
    vec2 q = uv * 2.5;
    return vec2(fbm(q + vec2(time * 0.08, 0.0)), fbm(q + vec2(5.2, 1.3) - time * 0.07));
}
// Height map the flowing pattern draws the contour lines of
float veinNoise(vec2 p, float time) {
    vec2 q = p * 2.6 + vec2(time * 0.05, -time * 0.04);
    return fbm(q + fbm(q * 1.3) * 1.2);
}`;

// The layered noise is by far the most expensive part of a look and changes slowly over the screen, so it is worked out
// in a small buffer once and read back smoothed. SMALL_NOISE is left out where that buffer can't be made
const readNoise = `
#ifdef SMALL_NOISE
uniform highp sampler2D uNoise;
vec2 driftAt(vec2 uv) { return texture2D(uNoise, uv).rg; }
float veinAt(vec2 uv) { return texture2D(uNoise, uv).b; }
#else
vec2 driftAt(vec2 uv) { return driftNoise(uv, uTime); }
float veinAt(vec2 uv) { return veinNoise((uv - 0.5) * uAspect, uTime); }
#endif`;

export const noiseSource = `
precision highp float;
varying vec2 vUv;
uniform vec2 uAspect;
uniform float uTime;
uniform float uDrift;
uniform float uVeins;
${noise}
void main() {
    vec2 drift = vec2(0.5);
    float veins = 0.5;

    if (uDrift > 0.0) drift = driftNoise(vUv, uTime);
    if (uVeins > 0.0) veins = veinNoise((vUv - 0.5) * uAspect, uTime);

    gl_FragColor = vec4(drift, veins, 1.0);
}`;

// A copy of the game's picture without the holes in it. The picture is sometimes handed over before the graphics card is
// done with it, and what is missing reads as blocks of pure black. A pixel that turns pure black keeps its last colour
// for one draw, one that is still black in the next is black in the game too. Alpha 0 marks a pixel that was kept
export const cleanSource = `
precision highp float;
varying vec2 vUv;
uniform sampler2D uGame;
uniform sampler2D uPrev;
uniform float uHasPrev;
void main() {
    vec4 col = vec4(texture2D(uGame, vUv).rgb, 1.0);

    if (uHasPrev > 0.5 && col.r + col.g + col.b <= 0.0) {
        vec4 prev = texture2D(uPrev, vUv);
        if (prev.a > 0.5) col = vec4(prev.rgb, 0.0);
    }

    gl_FragColor = col;
}`;

// The pull towards the middle: 8 readings of the game's picture on the way there. They smear the picture anyway, so a
// buffer of half the size does for them
export const radialSource = `
precision highp float;
varying vec2 vUv;
uniform sampler2D uGame;
uniform float uRadial;
void main() {
    vec3 acc = vec3(0.0);
    for (int i = 1; i <= 8; i++) {
        acc += texture2D(uGame, mix(vUv, vec2(0.5), float(i) / 8.0 * uRadial * 0.14)).rgb;
    }
    gl_FragColor = vec4(acc / 8.0, 1.0);
}`;

// The game's picture warped, split and folded at one point of the screen. Goes after uAspect, uTime and the noise
const scene = `
uniform sampler2D uGame;
uniform sampler2D uPull;
uniform float uBreathe;
uniform float uWobble;
uniform float uDrift;
uniform float uZoom;
uniform float uDouble;
uniform float uChroma;
uniform float uRadial;
uniform float uKaleido;
// The screen's height in pixels
uniform float uRows;

vec2 warp(vec2 uv) {
    vec2 c = uv - 0.5;
    float breath = uBreathe * 0.035 * (0.5 + 0.5 * sin(uTime * 0.9));
    float wave = uBreathe * 0.006 * sin(length(c * uAspect) * 14.0 - uTime * 1.3);

    // Zoomed in a little whenever the picture moves, so the warp never pulls the screen's edge into view
    c *= 1.0 - uZoom * 0.18 - breath - uWobble * 0.012 - uDrift * 0.03 - wave;
    c.x += uWobble * 0.0075 * sin(uv.y * 8.0 + uTime * 1.9) + uWobble * 0.004 * sin(uv.y * 23.0 - uTime * 3.1);
    c.y += uWobble * 0.006 * sin(uv.x * 6.0 + uTime * 1.4);

    if (uDrift > 0.0) c += (driftAt(uv) - 0.5) * uDrift * 0.05;

    return c + 0.5;
}

vec3 split(vec2 uv) {
    if (uChroma <= 0.0) return texture2D(uGame, uv).rgb;

    vec2 d = (uv - 0.5) * uChroma * 0.02;
    return vec3(texture2D(uGame, uv + d).r, texture2D(uGame, uv).g, texture2D(uGame, uv - d).b);
}

vec3 picture(vec2 uv) {
    vec3 col = split(uv);

    if (uDouble > 0.0) {
        float swing = 0.65 + 0.35 * sin(uTime * 0.7);
        vec2 off = vec2(cos(uTime * 0.23), sin(uTime * 0.31) * 0.35) * uDouble * 0.03 * swing;
        col = mix(col, split(uv + off), min(0.5, uDouble * 0.8));
    }

    return col;
}

vec2 fold(vec2 uv) {
    vec2 p = (uv - 0.5) * uAspect;
    float r = length(p);
    float seg = 6.2831853 / 6.0;
    float a = mod(atan(p.y, p.x) + uTime * 0.05, seg);

    a = abs(a - seg * 0.5);
    return vec2(cos(a), sin(a)) * r / uAspect + 0.5;
}

vec3 sceneAt(vec2 at) {
    vec2 uv = warp(at);
    vec3 col = picture(uv);

    if (uKaleido > 0.0) col = mix(col, picture(fold(uv)), uKaleido);

    if (uRadial > 0.0) {
        // Right around the middle the pull is shorter than a pixel of the small buffer, which would only soften the picture
        float smeared = smoothstep(1.0, 4.0, length((uv - 0.5) * uAspect) * uRadial * 0.14 * uRows);
        col = mix(col, mix(texture2D(uGame, uv).rgb, texture2D(uPull, uv).rgb, smeared), min(1.0, uRadial * 1.2));
    }

    return col;
}`;

// The scene in a buffer of its own, smeared into the trail of the frames before it
export const pictureSource = `
precision highp float;
varying vec2 vUv;
uniform sampler2D uPrev;
uniform vec2 uAspect;
uniform float uTime;
uniform float uTrails;
${noise}
${readNoise}
${scene}
void main() {
    vec3 col = sceneAt(vUv);

    if (uTrails > 0.0) col = mix(col, texture2D(uPrev, vUv).rgb, uTrails);

    gl_FragColor = vec4(col, 1.0);
}`;

// Four readings into one, the first step of the blur
export const downSource = `
precision highp float;
varying vec2 vUv;
uniform sampler2D uSource;
uniform vec2 uTexel;
void main() {
    vec3 c = texture2D(uSource, vUv + uTexel * vec2(-1.0, -1.0)).rgb;
    c += texture2D(uSource, vUv + uTexel * vec2(1.0, -1.0)).rgb;
    c += texture2D(uSource, vUv + uTexel * vec2(-1.0, 1.0)).rgb;
    c += texture2D(uSource, vUv + uTexel * vec2(1.0, 1.0)).rgb;
    gl_FragColor = vec4(c * 0.25, 1.0);
}`;

// One direction of a 9-tap gaussian, read with 5 linear taps
export const blurSource = `
precision highp float;
varying vec2 vUv;
uniform sampler2D uSource;
uniform vec2 uStep;
void main() {
    vec3 c = texture2D(uSource, vUv).rgb * 0.2270270270;
    c += texture2D(uSource, vUv + uStep * 1.3846153846).rgb * 0.3162162162;
    c += texture2D(uSource, vUv - uStep * 1.3846153846).rgb * 0.3162162162;
    c += texture2D(uSource, vUv + uStep * 3.2307692308).rgb * 0.0702702703;
    c += texture2D(uSource, vUv - uStep * 3.2307692308).rgb * 0.0702702703;
    gl_FragColor = vec4(c, 1.0);
}`;

// Grades the picture and draws every overlay on top. Without the picture the grade turns into see-through washes.
// WARPS draws the scene here instead of reading it from a buffer, which saves a pass over the whole screen. The parts a
// look may do without each have a name of their own, see variants.ts
// The output is premultiplied, as the canvas expects
export const finalSource = `
precision highp float;
varying vec2 vUv;
uniform sampler2D uPic;
uniform sampler2D uBlur;
uniform float uPicture;
uniform float uBlurAmt;
uniform vec2 uAspect;
uniform vec2 uRes;
uniform float uTime;
uniform float uFrame;
uniform float uHue;
uniform float uSat;
uniform float uContrast;
uniform float uBright;
uniform float uTintAmt;
uniform vec3 uTint;
uniform float uPulse;
uniform vec3 uPulseColour;
uniform float uWash;
uniform vec3 uWashColour;
uniform float uPattern;
uniform float uPatternStyle;
uniform float uLeaks;
uniform float uGrain;
uniform float uSnow;
uniform float uVignette;
uniform vec3 uVigColour;
uniform float uTunnel;
uniform float uFlash;
uniform vec3 uFlashColour;
uniform float uBlink;
uniform float uBlackout;
uniform vec4 uProbe;
uniform vec3 uProbeColour;
uniform float uProbeOn;
${noise}
${readNoise}
#ifdef WARPS
${scene}
#endif

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3 hueRotate(vec3 c, float turns) {
    float a = turns * 6.2831853;
    float cs = cos(a);
    vec3 k = vec3(0.57735);
    return c * cs + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cs);
}

// A coloured lens that keeps the light of the scene
vec3 lens(vec3 c, vec3 tint) {
    return c * tint / max(dot(tint, LUMA), 0.2);
}

vec3 screen(vec3 a, vec3 b) {
    return 1.0 - (1.0 - a) * (1.0 - b);
}

vec3 hsv(float h) {
    return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

// A mirrored lattice of rings and lines nested three times, or flowing organic veins, coloured and slowly moving
vec4 pattern(vec2 uv) {
    vec2 p = (uv - 0.5) * uAspect;
    float r = length(p);
    float g = 0.0;

    if (uPatternStyle > 0.01) {
        float seg = 6.2831853 / 10.0;
        float a = abs(mod(atan(p.y, p.x) + uTime * 0.05, seg) - seg * 0.5);
        vec2 k = vec2(cos(a), sin(a)) * r * 1.7 - vec2(uTime * 0.05, 0.0);
        float amp = 0.85;

        for (int i = 0; i < 3; i++) {
            k = abs(fract(k * 1.25) - 0.5);

            float ring = abs(length(k) - 0.3 - 0.06 * sin(uTime * 0.5 + float(i) * 1.7));
            float line = abs(k.x - k.y);

            g += amp * (smoothstep(0.06, 0.0, ring) + 0.55 * smoothstep(0.035, 0.0, line));
            amp *= 0.6;
            k = k * 1.9 + 0.13;
        }

        g = clamp(g, 0.0, 1.0);
    }

    float o = 0.0;

    if (uPatternStyle < 0.99) {
        // Contour lines of the noise, like wood grain or veins
        o = pow(0.5 + 0.5 * cos(veinAt(uv) * 46.0 + uTime * 0.6), 5.0);
    }

    float v = clamp(mix(o, g, uPatternStyle), 0.0, 1.0);
    vec3 col = mix(vec3(0.85), hsv(fract(r * 0.8 + v * 0.18 - uTime * 0.06)), 0.72);
    float edge = 0.2 + 0.8 * smoothstep(0.10, 0.75, r);
    return vec4(col, v * edge);
}

// Lights up dark surfaces and colours bright ones, so it shows on both
vec3 etch(vec3 c, vec3 ink) {
    return mix(screen(c, ink * 0.75), c * (0.25 + ink), smoothstep(0.35, 0.8, dot(c, LUMA)));
}

vec3 leak(vec2 uv) {
    vec2 a = vec2(-0.05 + 0.15 * sin(uTime * 0.13), 0.85 + 0.15 * sin(uTime * 0.17));
    vec2 b = vec2(1.05 + 0.1 * sin(uTime * 0.11 + 2.0), 0.2 + 0.2 * sin(uTime * 0.09));
    vec2 pa = (uv - a) * uAspect;
    vec2 pb = (uv - b) * uAspect;
    return vec3(1.0, 0.55, 0.25) * exp(-dot(pa, pa) * 5.0) + vec3(1.0, 0.3, 0.6) * exp(-dot(pb, pb) * 4.0);
}

void over(inout vec3 col, inout float alpha, vec3 c, float a) {
    a = clamp(a, 0.0, 1.0);
    col = c * a + col * (1.0 - a);
    alpha = a + alpha * (1.0 - a);
}

void main() {
    vec2 uv = vUv;
    vec2 p = (uv - 0.5) * uAspect;
    float dist = length(p) / length(0.5 * uAspect);
    vec3 col = vec3(0.0);
    float alpha = 0.0;

#ifdef GRAIN
    float grain = hash12(floor(uv * uRes) + vec2(uFrame * 7.13, uFrame * 3.7)) - 0.5;
#endif
#ifdef SNOW
    float snowHash = hash12(floor(uv * uRes * 0.5) + vec2(uFrame * 1.31, uFrame * 2.17));
    float snowBright = step(0.968, snowHash);
    float snowDark = step(snowHash, 0.024);
#endif
#ifdef PATTERN
    vec4 pat = pattern(uv);
#endif

    if (uPicture > 0.5) {
#ifdef WARPS
        col = sceneAt(uv);
#else
        col = texture2D(uPic, uv).rgb;
#endif
        if (uBlurAmt > 0.0) col = mix(col, texture2D(uBlur, uv).rgb, uBlurAmt);

#ifdef REST
        if (uHue != 0.0) col = hueRotate(col, uHue);
#endif
        col = mix(vec3(dot(col, LUMA)), col, 1.0 + uSat);
        col = (col - 0.5) * (1.0 + uContrast) + 0.5;
        col = col * (1.0 + uBright) + uBright * 0.12;
        col = mix(col, lens(col, uTint), uTintAmt);
        col = mix(col, lens(col, uPulseColour), uPulse);
        col = mix(col, screen(col, uWashColour), uWash);
#ifdef PATTERN
        col = mix(col, etch(col, pat.rgb), uPattern * pat.a);
#endif
#ifdef LEAKS
        col = screen(col, leak(uv) * uLeaks);
#endif
#ifdef GRAIN
        col += grain * uGrain * 0.34;
#endif
#ifdef SNOW
        col = mix(col, vec3(1.0), snowBright * uSnow * 0.75);
        col = mix(col, vec3(0.0), snowDark * uSnow * 0.55);
#endif
        col = clamp(col, 0.0, 1.0);
        alpha = 1.0;
    }
#ifdef REST
    else {
        if (uSat < 0.0) over(col, alpha, vec3(0.5), -uSat * 0.4);
        if (uBright > 0.0) over(col, alpha, vec3(1.0), uBright * 0.4);
        if (uBright < 0.0) over(col, alpha, vec3(0.0), -uBright * 0.6);
        over(col, alpha, uTint, uTintAmt * 0.4);
        over(col, alpha, uPulseColour, uPulse * 0.4);
        over(col, alpha, uWashColour, uWash * 0.5);
#ifdef PATTERN
        over(col, alpha, pat.rgb, uPattern * pat.a * 0.5);
#endif
#ifdef LEAKS
        vec3 l = leak(uv) * uLeaks;
        over(col, alpha, normalize(l + 0.0001), min(1.0, length(l)) * 0.45);
#endif
#ifdef GRAIN
        over(col, alpha, vec3(grain + 0.5), uGrain * 0.16);
#endif
#ifdef SNOW
        over(col, alpha, vec3(1.0), snowBright * uSnow * 0.75);
#endif
    }
#endif

    over(col, alpha, uVigColour, uVignette * smoothstep(0.35, 1.05, dist) * 0.9);

    float r0 = mix(0.95, 0.12, clamp(uTunnel, 0.0, 1.0));
    over(col, alpha, vec3(0.0), smoothstep(r0, r0 + 0.45, dist) * min(1.0, uTunnel * 1.3));

    over(col, alpha, uFlashColour, uFlash);

#ifdef BLINK
    if (uBlink > 0.001) {
        float curve = (uv.x - 0.5) * (uv.x - 0.5) * 0.6;
        float top = 1.0 - uBlink * 0.56 + curve;
        float bottom = uBlink * 0.56 - curve;
        float lid = max(smoothstep(top - 0.07, top + 0.01, uv.y), 1.0 - smoothstep(bottom - 0.01, bottom + 0.07, uv.y));
        over(col, alpha, vec3(0.0), lid);
    }
#endif

    over(col, alpha, vec3(0.0), uBlackout);

#ifdef REST
    if (uProbeOn > 0.5 && uv.x > uProbe.x && uv.x < uProbe.z && uv.y > uProbe.y && uv.y < uProbe.w) {
        col = uProbeColour;
        alpha = 1.0;
    }
#endif

    gl_FragColor = vec4(col, alpha);
}`;

// Reads the game's picture at a few points into a row of pixels, to see what the picture holds
export const probeSource = `
precision highp float;
uniform sampler2D uGame;
uniform vec2 uPoints[6];
void main() {
    int i = int(floor(gl_FragCoord.x));
    vec2 at = uPoints[0];
    if (i == 1) at = uPoints[1];
    if (i == 2) at = uPoints[2];
    if (i == 3) at = uPoints[3];
    if (i == 4) at = uPoints[4];
    if (i == 5) at = uPoints[5];
    gl_FragColor = vec4(texture2D(uGame, at).rgb, 1.0);
}`;
