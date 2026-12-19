import { eyelids, rushSurge, swell, wave } from "./animate";
import { rgb, type Preset } from "./types";

// Building blocks other resources can ask for one by one, and the effects zyke_status drives from Lua: the blurry
// spells, the tunnel of a slump, a blackout, a rush and the colour pulses of a trip

const white = rgb("#ffffff");

export const effectPresets: Record<string, Preset> = {
    blur: { params: { blur: 0.8 } },
    radialBlur: { params: { radial: 0.6 } },
    zoomBlur: {
        params: { radial: 0.35, zoom: 0.25 },
        animate: ({ t }) => ({ radial: 0.2 + 0.3 * wave(t, 0.4), zoom: 0.25 * wave(t, 0.4) }),
    },
    breathe: { params: { breathe: 0.8 }, speed: 0.8 },
    wobble: { params: { wobble: 0.7 } },
    melt: { params: { drift: 0.7, breathe: 0.2 }, speed: 0.7 },
    doubleVision: { params: { double: 0.7 } },
    chromatic: { params: { chroma: 0.8 } },
    kaleidoscope: { params: { kaleido: 0.7, pattern: 0.25 }, patternStyle: 1 },
    fractal: { params: { pattern: 0.6 }, patternStyle: 0.6 },
    trails: { params: { trails: 0.75 } },
    hueShift: { params: { hueCycle: 0.25, saturation: 0.2 } },
    desaturate: { params: { saturation: -0.85 } },
    saturate: { params: { saturation: 0.8 } },
    contrast: { params: { contrast: 0.5 } },
    brighten: { params: { brightness: 0.35 } },
    darken: { params: { brightness: -0.4 } },
    lens: { params: { tint: 0.6 }, colours: { tint: rgb("#ff4fd8") } },
    wash: { params: { wash: 0.5 }, colours: { wash: rgb("#ff9ac8") } },
    colourPulse: {
        params: { pulse: 0.8 },
        palette: [rgb("#ff4fd8"), rgb("#5dff7a"), rgb("#4f8bff"), rgb("#ffe14a")],
        pulseSeconds: 4,
    },
    vignette: { params: { vignette: 0.85 } },
    tunnel: { params: { tunnel: 0.85, saturation: -0.35, blur: 0.15, brightness: -0.05, vignette: 0.3, trails: 0.18, breathe: 0.08 }, speed: 0.35 },
    snow: { params: { snow: 0.55, grain: 0.3 } },
    grain: { params: { grain: 0.5 } },
    lightLeaks: { params: { leaks: 0.8 }, speed: 0.6 },
    flash: { params: { flash: 1 }, colours: { flash: white } },
    strobe: {
        params: { flash: 0.7 },
        colours: { flash: white },
        flashHz: 7,
        animate: ({ t }) => ({ flash: (t * 7) % 1 < 0.35 ? 0.7 : 0 }),
    },
    blink: {
        params: { blink: 1 },
        animate: (ctx) => ({ blink: eyelids(ctx, [3, 7], 0.2) }),
    },
    blackout: { params: { blackout: 1 } },
    whiteout: { params: { flash: 1 }, colours: { flash: white } },

    // blurryVision: blur that comes and goes every few seconds
    blurPulse: {
        params: { blur: 0.75, double: 0.12 },
        animate: (ctx) => {
            const amount = swell(ctx, "blur", { gap: [5, 10], rise: [0.5, 1.25], hold: [0.5, 1], fall: [0.5, 1.25] });

            return { blur: 0.75 * amount, double: 0.12 * amount };
        },
    },
    // A rush: front-loaded onset surge, the world pulled inwards with a brief glare bloom
    rush: {
        params: { flash: 0.24, radial: 0.54, zoom: 0.32, double: 0.28, chroma: 0.12, brightness: 0.2, vignette: 0.28 },
        colours: { flash: white },
        animate: ({ t }) => {
            const surge = rushSurge(t);

            return {
                flash: 0.24 * surge,
                radial: 0.12 + 0.42 * surge,
                zoom: 0.32 * surge,
                double: 0.28 * (0.35 + 0.65 * surge),
                chroma: 0.12 * surge,
                brightness: 0.04 + 0.16 * surge,
                vignette: 0.28 * surge,
            };
        },
    },
    // Colour pulses of a trip, the palette and pace come from the layer
    trip: {
        params: { pulse: 0.85, saturation: 0.2 },
        palette: [rgb("#ff4fd8"), rgb("#5dff7a"), rgb("#4f8bff"), rgb("#ff9a3c"), rgb("#a45cff"), rgb("#ffe14a")],
        pulseSeconds: 6,
    },
    // Overheating, a red heat haze
    heat: {
        params: { wash: 0.3, tint: 0.25, vignette: 0.35, drift: 0.06, saturation: 0.1 },
        colours: { wash: rgb("#ff4030"), tint: rgb("#ff7060"), vignette: rgb("#5a0000") },
        speed: 1.4,
    },
};
