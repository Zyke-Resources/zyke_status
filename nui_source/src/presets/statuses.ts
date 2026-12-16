import { heartbeat, jitter, nods, swell } from "./animate";
import { bell, early, gate, ramp } from "./curves";
import { rgb, type Preset } from "./types";

// The looks of the statuses that are no drug: drink, caffeine, cold, hunger, thirst, stress, withdrawal, fumes and poisoning

export const statusPresets: Record<string, Preset> = {
    drunkLight: {
        params: { double: 0.1, wobble: 0.08, vignette: 0.24, brightness: 0.03, saturation: 0.08, blur: 0.05, trails: 0.18 },
        speed: 0.8,
    },
    drunk: {
        params: { double: 0.42, wobble: 0.2, blur: 0.18, vignette: 0.38, trails: 0.34 },
        speed: 0.75,
    },
    drunkHeavy: {
        params: {
            double: 0.65, wobble: 0.28, blur: 0.32, radial: 0.18,
            vignette: 0.52, tunnel: 0.22, saturation: -0.14, trails: 0.5, blink: 1,
        },
        curves: { tunnel: ramp(0.4, 1), blink: gate(0.42, 0.92, 0.85) },
        speed: 0.85,
        animate: (ctx) => ({ blink: nods(ctx, [7, 14], 0.7) }),
    },
    // Caffeine: subtle clarity low, restless fine tremor mid, fast light edge palpitation, slight tightening and mild
    // queasiness near the top, without cocaine's glare, leaks, zoom or snow
    caffeine: {
        params: {
            contrast: 0.15, saturation: 0.1, brightness: 0.035,
            wobble: 0.22, grain: 0.15, vignette: 0.5, tunnel: 0.3,
            blur: 0.13, double: 0.14, drift: 0.09,
        },
        curves: {
            contrast: ramp(0, 0.85, 0.9),
            saturation: bell(0, 0.38, 0.95),
            brightness: bell(0, 0.35, 0.85),
            wobble: ramp(0.16, 1),
            grain: ramp(0.22, 1),
            vignette: ramp(0.2, 1),
            tunnel: ramp(0.4, 1, 1.1),
            blur: ramp(0.62, 1),
            double: ramp(0.65, 1),
            drift: ramp(0.65, 1),
        },
        animate: (ctx) => {
            const beat = heartbeat(ctx.t, 110 + 30 * ctx.strength);
            const pulse = Math.min(1, Math.max(0, (ctx.strength - 0.36) / 0.22));
            const tremor = 0.45 + 0.55 * Math.abs(jitter(ctx, "tremor", 11));

            return {
                wobble: 0.22 * tremor,
                vignette: 0.22 + 0.28 * beat * pulse,
                tunnel: 0.16 + 0.14 * beat,
            };
        },
    },
    // Cold: wind-watering blur and muted lethargy, progressing to hypothermic tunnel and heavy lids, no blue frost lens
    cold: {
        params: {
            blur: 0.2, saturation: -0.26, brightness: -0.07, contrast: -0.08,
            vignette: 0.44, tunnel: 0.26, trails: 0.24, double: 0.14, blink: 1,
        },
        curves: {
            blur: ramp(0.1, 0.95), saturation: ramp(0.25, 1), vignette: ramp(0.25, 1),
            trails: ramp(0.4, 1), double: ramp(0.65, 1), tunnel: ramp(0.65, 1, 1.3), blink: gate(0.78, 0.9, 0.95),
        },
        animate: (ctx) => ({ blink: nods(ctx, [8, 15], 0.65) }),
    },
    // Withdrawal: harsh photophobic glare, washed-out dysphoria, watering blur, grain and pulsing headache, no blue grade
    withdrawal: {
        params: {
            saturation: -0.36, brightness: 0.12, contrast: 0.14, blur: 0.14,
            grain: 0.34, wobble: 0.08, double: 0.1, vignette: 0.48,
        },
        curves: {
            saturation: early(0.7), brightness: ramp(0.15, 0.9), blur: ramp(0.3, 1),
            grain: ramp(0.3, 1), wobble: ramp(0.45, 1), double: ramp(0.6, 1),
        },
        animate: (ctx) => {
            const beat = heartbeat(ctx.t, 96);

            return {
                vignette: 0.28 + 0.2 * beat,
                brightness: 0.11 + 0.03 * jitter(ctx, "glare", 7),
            };
        },
    },
    hunger: {
        params: { saturation: -0.5, brightness: -0.14, vignette: 0.6, tint: 0.2 },
        colours: { tint: rgb("#a8bce0") },
        animate: (ctx) => {
            const dizzy = swell(ctx, "dizzy", { gap: [8, 16], rise: [1, 2], hold: [0.5, 1.5], fall: [1.5, 2.5] });

            return { blur: 0.4 * dizzy, double: 0.3 * dizzy, vignette: 0.55 + 0.35 * dizzy };
        },
    },
    thirst: {
        params: { brightness: 0.18, contrast: -0.2, saturation: -0.3, vignette: 0.5, drift: 0.15, tint: 0.35 },
        colours: { tint: rgb("#fff0d0") },
        speed: 1.5,
    },
    fumes: {
        params: { wash: 0.3, blur: 0.15, saturation: -0.25, contrast: -0.15, wobble: 0.08, tint: 0.15 },
        colours: { wash: rgb("#b8e07a"), tint: rgb("#d0f0a0") },
    },
    // Stress: sympathetic fight-or-flight dark pulsing tunnel, crisp contrast and mild glare, no lens chroma
    stress: {
        params: { saturation: -0.22, contrast: 0.14, brightness: 0.04, vignette: 0.68, tunnel: 0.36 },
        curves: { contrast: early(0.6), saturation: ramp(0.25, 1), tunnel: ramp(0.38, 1, 1.3) },
        animate: ({ t, strength }) => {
            const beat = heartbeat(t, 96 + 24 * strength);

            return { vignette: 0.26 + 0.4 * beat, tunnel: 0.1 + 0.26 * beat };
        },
    },
    poisoned: {
        params: { wobble: 0.45, double: 0.15, tint: 0.3, saturation: -0.2, breathe: 0.15, vignette: 0.2 },
        colours: { tint: rgb("#b8e08a") },
    },
};
