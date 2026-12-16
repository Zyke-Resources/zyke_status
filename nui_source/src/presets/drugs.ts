import { eyelids, heartbeat, heavyLids, jitter, nods, nystagmus, wave } from "./animate";
import { bell, early, gate, ramp } from "./curves";
import { rgb, type Preset } from "./types";

// One look per substance of Config.Status.high, named after the drug a player knows.
// Per-knob curves stage each substance from its early low-dose feel into its full peak without colour-coding tropes

export const drugPresets: Record<string, Preset> = {
    // Cannabis: warm rich colour and a soft hazy glow, heavy stoned eyelids with slow blinks, a slow floaty sway and
    // lagging motion, and at the top a green-out: pale, dizzy and swimming
    thc: {
        params: {
            saturation: 0.34, contrast: -0.1, brightness: 0.06, wash: 0.2, leaks: 0.34,
            trails: 0.55, breathe: 0.7, drift: 0.3, blur: 0.2, wobble: 0.4, vignette: 0.45, blink: 1,
        },
        colours: { wash: rgb("#ffd296"), vignette: rgb("#140c04") },
        curves: {
            saturation: bell(0, 0.5, 1.05), contrast: early(0.5), brightness: ramp(0, 1), wash: early(0.55),
            leaks: ramp(0.05, 0.75), trails: ramp(0.08, 0.8), breathe: ramp(0.15, 0.9), vignette: ramp(0.1, 1),
            blink: early(0.5), drift: ramp(0.55, 1), blur: ramp(0.5, 1), wobble: ramp(0.75, 1),
        },
        speed: 0.55,
        animate: (ctx) => {
            const droop = 0.08 + 0.08 * ctx.strength;

            return { blink: droop + (1 - droop) * eyelids(ctx, [6, 12], 0.3 + 0.35 * ctx.strength) };
        },
    },
    // Spice: stark panic derealization, fast pounding tunnel and choppy visual lag, no yellow wash
    spice: {
        params: {
            contrast: 0.24, saturation: -0.32, trails: 0.62, double: 0.4, blur: 0.22,
            wobble: 0.32, drift: 0.24, chroma: 0.2, snow: 0.36, vignette: 0.85, tunnel: 0.52, zoom: 0.22,
        },
        curves: {
            contrast: early(0.45), saturation: early(0.5), trails: ramp(0.03, 0.8), blur: ramp(0.2, 1),
            tunnel: ramp(0.25, 1, 1.2), double: ramp(0.06, 0.9), wobble: ramp(0.08, 1), drift: ramp(0.35, 1),
            snow: ramp(0.45, 1), chroma: ramp(0.3, 1), zoom: ramp(0.1, 1),
        },
        animate: ({ t, strength }) => {
            const beat = heartbeat(t, 118 + 30 * strength);

            return { vignette: 0.38 + 0.47 * beat, tunnel: 0.16 + 0.36 * beat, zoom: 0.22 * beat };
        },
    },
    // Nicotine: a light head rush and alert crispness low, dizzy lightheadedness and blur when stacked
    nicotine: {
        params: {
            contrast: 0.1, brightness: -0.08, saturation: -0.18, vignette: 0.6, breathe: 0.3,
            wobble: 0.26, blur: 0.2, double: 0.16,
        },
        curves: {
            contrast: bell(0, 0.3, 0.65), brightness: ramp(0.3, 1), saturation: ramp(0.25, 1), vignette: early(0.6),
            breathe: ramp(0.05, 0.6), blur: ramp(0.35, 1), wobble: ramp(0.3, 1), double: ramp(0.45, 1),
        },
    },
    // Cocaine: dilated-pupil glare and hard, vivid colour from the first line, a racing heartbeat that pumps the view
    // and throbs dark at its edges, colour fringing on each beat, and at the top a tight tunnel, flicker and static
    cocaine: {
        params: {
            brightness: 0.17, contrast: 0.32, saturation: 0.36, leaks: 0.32,
            vignette: 0.9, tunnel: 0.55, zoom: 0.45, chroma: 0.7, grain: 0.22, snow: 0.24,
        },
        colours: { vignette: rgb("#1c0404") },
        curves: {
            brightness: early(0.4), contrast: early(0.4), saturation: early(0.45), leaks: ramp(0.08, 0.8),
            vignette: early(0.6), zoom: early(0.7), chroma: ramp(0.3, 1), tunnel: ramp(0.45, 1, 1.2),
            grain: ramp(0.55, 1), snow: ramp(0.8, 1),
        },
        animate: (ctx) => {
            const beat = heartbeat(ctx.t, 104 + 60 * ctx.strength);
            const overamped = Math.max(0, ctx.strength - 0.7) / 0.3;

            return {
                vignette: 0.3 + 0.6 * beat,
                tunnel: 0.15 + 0.4 * beat,
                zoom: 0.45 * beat,
                chroma: 0.7 * beat,
                brightness: 0.15 + 0.04 * beat + 0.05 * overamped * jitter(ctx, "flicker", 9),
            };
        },
    },
    // Crack: harsh glare, violent 140-165 bpm dark peripheral throb, colour fringing and edge flicker
    crack: {
        params: {
            contrast: 0.28, saturation: 0.2, brightness: 0.14, chroma: 0.4,
            grain: 0.3, snow: 0.32, vignette: 0.95, tunnel: 0.5, zoom: 0.5,
        },
        colours: { vignette: rgb("#140000") },
        curves: {
            contrast: early(0.4), brightness: early(0.45), saturation: early(0.5), zoom: ramp(0.05, 0.8),
            vignette: early(0.5), tunnel: ramp(0.2, 1, 1.1), grain: ramp(0.3, 1), snow: ramp(0.5, 1), chroma: ramp(0.25, 1),
        },
        animate: (ctx) => {
            const beat = heartbeat(ctx.t, 140 + 25 * ctx.strength);

            return {
                vignette: 0.35 + 0.6 * beat,
                tunnel: 0.14 + 0.36 * beat,
                zoom: 0.5 * beat,
                chroma: 0.4 * beat,
                brightness: 0.12 + 0.06 * beat + 0.04 * jitter(ctx, "edge", 12),
            };
        },
    },
    // Meth: clinical hyper-sharp glare, focused tunnel, eye-strain jitter and binge static
    meth: {
        params: {
            contrast: 0.3, brightness: 0.12, saturation: 0.12, tunnel: 0.45, vignette: 0.5,
            grain: 0.5, snow: 0.45, chroma: 0.45, wobble: 0.14, drift: 0.18, trails: 0.3,
        },
        curves: {
            contrast: early(0.4), brightness: early(0.45), saturation: early(0.5), vignette: early(0.7),
            tunnel: ramp(0.2, 1, 1.2), grain: ramp(0.1, 1), wobble: ramp(0.06, 1), chroma: ramp(0.08, 1),
            snow: ramp(0.45, 1), drift: ramp(0.55, 1), trails: ramp(0.55, 1),
        },
        animate: (ctx) => ({
            brightness: 0.1 + 0.05 * jitter(ctx, "flicker", 9),
            wobble: 0.14 * Math.abs(jitter(ctx, "twitch", 7)),
            chroma: 0.45 * Math.abs(jitter(ctx, "split", 8)),
        }),
    },
    // Amphetamine: clean narrow focus, crisp contrast and a steady pulse
    amphetamine: {
        params: {
            contrast: 0.24, saturation: 0.16, brightness: 0.1, tunnel: 0.42, vignette: 0.6,
            grain: 0.2, zoom: 0.32, blur: 0.08,
        },
        curves: {
            contrast: early(0.45), brightness: early(0.5), saturation: early(0.5), vignette: early(0.6),
            tunnel: ramp(0.25, 1, 1.2), zoom: early(0.7), grain: ramp(0.4, 1), blur: ramp(0.7, 1),
        },
        animate: ({ t, strength }) => {
            const beat = heartbeat(t, 98 + 30 * strength);

            return { vignette: 0.26 + 0.34 * beat, zoom: 0.32 * beat };
        },
    },
    // MDMA: luminous dilated-pupil light leaks, rich colours, soft trails and periodic nystagmus eye-wiggles
    mdma: {
        params: {
            saturation: 0.58, brightness: 0.12, contrast: -0.05, leaks: 0.8,
            trails: 0.5, blur: 0.14, breathe: 0.36, wobble: 0.26, double: 0.3,
        },
        curves: {
            saturation: early(0.45), brightness: early(0.5), leaks: early(0.6), trails: ramp(0.12, 0.9),
            blur: ramp(0.25, 1), breathe: ramp(0.04, 0.8), wobble: ramp(0.3, 0.9), double: ramp(0.3, 0.9),
        },
        speed: 0.8,
        animate: (ctx) => {
            const wig = nystagmus(ctx, [2.8, 5.5]);

            return {
                leaks: 0.55 + 0.25 * wave(ctx.t, 0.14),
                wobble: 0.26 * wig,
                double: 0.3 * wig,
            };
        },
    },
    // LSD: crisp acuity and colour low, drifting/breathing mid, structured lattice and gentle shimmer at peak
    lsd: {
        params: {
            saturation: 0.62, contrast: 0.18, hueCycle: 0.06, drift: 0.75,
            breathe: 0.65, trails: 0.66, pattern: 0.55, chroma: 0.2, wobble: 0.12,
        },
        curves: {
            saturation: early(0.45), contrast: early(0.45), breathe: ramp(0.05, 0.85), drift: ramp(0.08, 0.9),
            trails: ramp(0.12, 0.9), pattern: ramp(0.3, 1, 1.2), hueCycle: ramp(0.3, 1, 1.2),
            chroma: ramp(0.25, 1), wobble: ramp(0.35, 1),
        },
        patternStyle: 0.85,
        speed: 0.78,
    },
    // Mushrooms: warm earthy richness, deep slow organic breathing and flowing contour veins from mid
    mushrooms: {
        params: {
            saturation: 0.5, breathe: 0.9, wobble: 0.3, drift: 0.65,
            trails: 0.55, pattern: 0.48, leaks: 0.26, blur: 0.08, vignette: 0.36,
        },
        curves: {
            saturation: early(0.45), breathe: ramp(0.03, 0.85), drift: ramp(0.12, 0.9), leaks: ramp(0.1, 0.85),
            trails: ramp(0.15, 0.95), pattern: ramp(0.3, 1, 1.2), wobble: ramp(0.2, 1), blur: ramp(0.45, 1),
        },
        patternStyle: 0,
        speed: 0.55,
    },
    // DMT: hyper-crisp geometry low, full symmetrical kaleidoscope and radial tunnel pull into breakthrough
    dmt: {
        params: {
            kaleido: 0.7, pattern: 0.75, hueCycle: 0.08, saturation: 0.7, contrast: 0.18,
            radial: 0.45, chroma: 0.25, trails: 0.5, leaks: 0.3, brightness: 0.07, drift: 0.42, zoom: 0.32,
        },
        curves: {
            contrast: early(0.4), saturation: early(0.45), pattern: ramp(0.05, 0.8), drift: ramp(0.05, 0.75),
            trails: ramp(0.1, 0.85), kaleido: ramp(0.3, 0.9, 1.2), radial: ramp(0.2, 1),
            zoom: ramp(0.2, 1), hueCycle: ramp(0.25, 1),
        },
        patternStyle: 1,
        animate: ({ t }) => ({ zoom: 0.32 * Math.sin(t * 0.65), radial: 0.22 + 0.23 * wave(t, 0.32) }),
    },
    // Salvia: alien spatial shearing, split double vision, directional pull and mechanical page-fold, no teal tint
    salvia: {
        params: {
            drift: 1, double: 0.75, radial: 0.4, kaleido: 0.32, trails: 0.48,
            chroma: 0.2, wobble: 0.26, saturation: -0.22, contrast: 0.14,
        },
        curves: {
            drift: ramp(0.05, 0.8), double: ramp(0.05, 0.8), radial: ramp(0.15, 1),
            trails: ramp(0.12, 0.9), kaleido: ramp(0.4, 1, 1.3), wobble: ramp(0.2, 1), chroma: ramp(0.3, 1),
        },
        speed: 1.25,
    },
    // Ketamine: detached clinical muting, strong diplopia, heavy visual lag and receding perspective
    ketamine: {
        params: {
            saturation: -0.55, contrast: -0.18, trails: 0.75, blur: 0.32,
            double: 0.48, drift: 0.42, vignette: 0.55, brightness: -0.07, zoom: -0.26,
        },
        curves: {
            saturation: early(0.55), trails: ramp(0.03, 0.85), blur: ramp(0.12, 1),
            double: ramp(0.1, 0.95), drift: ramp(0.25, 1), zoom: ramp(0.15, 1), vignette: ramp(0.1, 1),
        },
        speed: 0.4,
    },
    // The k-hole: deep muted receding tunnel with diplopia and heavy radial lag
    khole: {
        params: {
            tunnel: 0.6, saturation: -0.68, radial: 0.48, trails: 0.68,
            double: 0.32, blur: 0.26, brightness: -0.1, zoom: -0.32,
        },
        curves: {
            tunnel: ramp(0.15, 0.95), saturation: early(0.75), radial: ramp(0.2, 1),
            trails: ramp(0.15, 0.95), double: ramp(0.25, 1), zoom: ramp(0.2, 1),
        },
        speed: 0.3,
        animate: ({ t }) => ({ zoom: -0.26 + 0.12 * Math.sin(t * 0.65) }),
    },
    // PCP: cold manic dissociative with diplopia, nystagmus, receding distance and pulsing dark tunnel, no red rage
    pcp: {
        params: {
            contrast: 0.24, saturation: -0.32, double: 0.56, trails: 0.58,
            wobble: 0.26, zoom: -0.28, vignette: 0.65, tunnel: 0.52,
        },
        curves: {
            contrast: early(0.45), saturation: early(0.55), double: ramp(0.05, 0.9),
            trails: ramp(0.1, 1), tunnel: ramp(0.25, 1, 1.2), zoom: ramp(0.15, 1), wobble: ramp(0.2, 1),
        },
        animate: (ctx) => {
            const beat = heartbeat(ctx.t, 118 + 30 * ctx.strength);
            const nys = nystagmus(ctx, [3, 6]);

            return {
                vignette: 0.3 + 0.35 * beat,
                tunnel: 0.2 + 0.32 * beat,
                wobble: 0.08 + 0.18 * nys,
            };
        },
    },
    // Nitrous: unmistakable 2.3 Hz wah-wah radial/vignette oscillation with bright floaty echo, strong from one balloon
    nitrous: {
        params: {
            radial: 0.7, zoom: 0.2, double: 0.46, trails: 0.46, chroma: 0.2,
            brightness: 0.2, saturation: -0.18, wobble: 0.22, vignette: 0.8, wash: 0.1, snow: 0.28,
        },
        colours: { wash: rgb("#eef3ff") },
        curves: {
            radial: early(0.5), vignette: early(0.5), zoom: early(0.6), chroma: early(0.6), brightness: early(0.5),
            trails: ramp(0.1, 1), double: ramp(0.1, 1), snow: ramp(0.5, 1), wobble: ramp(0.2, 1),
        },
        animate: ({ t }) => {
            const wah = wave(t, 2.3);

            return {
                radial: 0.3 + 0.4 * wah,
                zoom: 0.2 * wah,
                chroma: 0.06 + 0.14 * wah,
                vignette: 0.3 + 0.5 * wah,
                brightness: 0.08 + 0.12 * wah,
            };
        },
    },
    // Poppers: 135-155 bpm vasodilator reflex-tachycardia head rush with orthostatic radial/tunnel throb
    poppers: {
        params: {
            radial: 0.52, vignette: 0.85, tunnel: 0.42, zoom: 0.28,
            brightness: 0.18, blur: 0.28, double: 0.24, saturation: -0.15,
        },
        colours: { vignette: rgb("#160004") },
        curves: {
            radial: early(0.5), vignette: early(0.5), zoom: early(0.6), brightness: early(0.5), blur: early(0.6),
            tunnel: ramp(0.2, 1, 1.1), double: ramp(0.25, 1), saturation: ramp(0.4, 1),
        },
        animate: ({ t, strength }) => {
            const beat = heartbeat(t, 134 + 20 * strength);

            return {
                radial: 0.18 + 0.34 * beat,
                vignette: 0.3 + 0.55 * beat,
                tunnel: 0.1 + 0.32 * beat,
                zoom: 0.28 * beat,
                brightness: 0.06 + 0.12 * beat,
                blur: 0.12 + 0.16 * beat,
            };
        },
    },
    // Opioids: pinpoint-pupil dimness, heavy lids from the first dose, soft low contrast and full-closure nods above
    // mid, no purple tint
    opioid: {
        params: {
            brightness: -0.2, contrast: -0.15, saturation: -0.22, blur: 0.24,
            vignette: 0.55, tunnel: 0.26, trails: 0.32, double: 0.16, blink: 1,
        },
        curves: {
            brightness: early(0.5), contrast: early(0.5), saturation: early(0.6), blur: ramp(0.12, 1),
            trails: ramp(0.1, 1), vignette: ramp(0.05, 1), double: ramp(0.45, 1), tunnel: ramp(0.45, 1, 1.2),
            blink: early(0.5),
        },
        speed: 0.5,
        animate: (ctx) => ({ blink: heavyLids(ctx, 0.35, [3.8, 7.5], 0.75) }),
    },
    // Lean: promethazine anticholinergic blur, heavy slow trails, heavy lids and drowsy nods, no purple syrup filter
    lean: {
        params: {
            blur: 0.36, trails: 0.56, brightness: -0.1, contrast: -0.18,
            saturation: -0.2, vignette: 0.45, double: 0.22, blink: 1,
        },
        curves: {
            trails: ramp(0.03, 0.85), blur: ramp(0.05, 0.9), double: ramp(0.4, 1), vignette: ramp(0.05, 1), blink: early(0.5),
        },
        speed: 0.38,
        animate: (ctx) => ({ blink: heavyLids(ctx, 0.4, [4.5, 9], 0.7) }),
    },
    // Fentanyl: pinpoint-pupil darkness that deepens with every dose, then blur, diplopia, a dark hypoxic tunnel and
    // nods that start as drooping lids and close fully, ever more often, towards the overdose
    fentanyl: {
        params: {
            brightness: -0.3, contrast: -0.24, saturation: -0.5, blur: 0.34,
            double: 0.22, trails: 0.42, vignette: 0.48, tunnel: 0.44, blink: 1,
        },
        curves: {
            brightness: ramp(0, 1, 0.6), saturation: ramp(0, 1, 0.6), blur: ramp(0.1, 0.9), trails: ramp(0.1, 0.9),
            double: ramp(0.38, 1), tunnel: ramp(0.35, 0.95, 1.2), blink: gate(0.55, 0.3, 0.97),
        },
        speed: 0.35,
        animate: (ctx) => ({ blink: nods(ctx, [3.5, 7], 1) }),
    },
    // Benzodiazepines: flat muted sensory blunting, heavy lids, sloppy convergence double+blur and high-dose sleepy nods
    benzo: {
        params: {
            saturation: -0.34, contrast: -0.28, brightness: -0.07, blur: 0.3,
            double: 0.32, vignette: 0.45, trails: 0.42, blink: 1,
        },
        curves: {
            saturation: early(0.55), contrast: early(0.55), trails: ramp(0.08, 1), vignette: ramp(0.05, 1),
            blur: ramp(0.15, 1), double: ramp(0.2, 1), blink: early(0.5),
        },
        animate: (ctx) => ({ blink: heavyLids(ctx, 0.45, [7, 14], 0.55) }),
    },
    // GHB: warm clear tipsy buzz and sway low, diplopia/blur mid, steep cliff into heavy nodding at high doses
    ghb: {
        params: {
            brightness: 0.08, saturation: 0.22, double: 0.55, wobble: 0.26, breathe: 0.25,
            blur: 0.28, vignette: 0.45, trails: 0.4, blink: 1,
        },
        curves: {
            brightness: bell(0, 0.35, 0.75), saturation: bell(0, 0.4, 0.85), breathe: ramp(0.05, 0.6), trails: ramp(0.08, 1),
            double: ramp(0.15, 1), blur: ramp(0.2, 1), wobble: ramp(0.25, 1), blink: gate(0.5, 0.6, 0.88),
        },
        animate: (ctx) => ({ blink: nods(ctx, [6, 12], 0.65) }),
    },
    // Inhalants: hypoxic darkening flicker, dizzy vertigo double/blur and heavy choppy lag, no green tint
    inhalant: {
        params: {
            wobble: 0.38, double: 0.52, blur: 0.3, trails: 0.58, radial: 0.32,
            chroma: 0.18, saturation: -0.4, brightness: -0.12, vignette: 0.55, tunnel: 0.48, snow: 0.45,
        },
        curves: {
            double: ramp(0.05, 0.9), blur: ramp(0.1, 1), trails: ramp(0.1, 1), wobble: ramp(0.1, 1),
            radial: ramp(0.2, 1), tunnel: ramp(0.25, 1, 1.2), snow: ramp(0.35, 1), chroma: ramp(0.3, 1),
        },
        animate: (ctx) => ({
            brightness: -0.1 + 0.12 * jitter(ctx, "flicker", 7),
            tunnel: 0.28 + 0.2 * Math.abs(jitter(ctx, "hypoxia", 2.5)),
        }),
    },
    // Mephedrone: sharp bright punchy stimulant-empathogen, fast 125-155 bpm pulse and crisp glare, no pink wash
    mephedrone: {
        params: {
            contrast: 0.26, brightness: 0.12, saturation: 0.44, leaks: 0.36,
            trails: 0.36, grain: 0.28, chroma: 0.3, vignette: 0.7, zoom: 0.34, double: 0.2,
        },
        curves: {
            contrast: early(0.45), saturation: early(0.5), brightness: early(0.5), leaks: ramp(0.08, 0.85),
            trails: ramp(0.2, 1), zoom: ramp(0.08, 0.9), grain: ramp(0.3, 1), chroma: ramp(0.35, 1), double: ramp(0.5, 1),
        },
        animate: (ctx) => {
            const beat = heartbeat(ctx.t, 124 + 30 * ctx.strength);
            const wig = nystagmus(ctx, [4.5, 8.5]);

            return {
                vignette: 0.26 + 0.44 * beat,
                zoom: 0.34 * beat,
                chroma: 0.3 * beat,
                brightness: 0.1 + 0.04 * jitter(ctx, "buzz", 10),
                double: 0.2 * wig,
            };
        },
    },
    // 2C-B: clear electric brightness, luminous light bloom, lighter geometric overlays from mid, no magenta wash
    "2cb": {
        params: {
            saturation: 0.68, brightness: 0.1, contrast: 0.14, hueCycle: 0.05,
            pattern: 0.5, trails: 0.52, leaks: 0.58, breathe: 0.4, chroma: 0.2,
        },
        curves: {
            saturation: early(0.45), brightness: early(0.5), contrast: early(0.45), leaks: ramp(0.05, 0.85),
            breathe: ramp(0.1, 0.9), trails: ramp(0.15, 0.95), pattern: ramp(0.3, 1, 1.2),
            hueCycle: ramp(0.35, 1), chroma: ramp(0.25, 1),
        },
        patternStyle: 1,
        speed: 0.9,
    },
};
