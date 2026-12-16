import { jitter } from "./animate";
import { rgb, type Preset } from "./types";

// Our take on the timecycle modifiers older configs name, Config.Visuals.timecycles maps each name to one of these

export const lookPresets: Record<string, Preset> = {
    // DaxTrip03: high contrast, warm and bright, film
    acidFilm: {
        params: { contrast: 0.45, saturation: 0.95, brightness: 0.1, tint: 0.25, grain: 0.25, chroma: 0.12, vignette: 0.35 },
        colours: { tint: rgb("#ffd860") },
    },
    // MP_Arena_theme_storm: blue fog that swallows the distance
    blueStorm: {
        params: { wash: 0.5, contrast: -0.35, saturation: -0.4, blur: 0.2, brightness: -0.05, tint: 0.3 },
        colours: { wash: rgb("#5a7fb8"), tint: rgb("#7ea6ff") },
    },
    // BarryFadeOut: white, bright and blurry
    whiteHaze: {
        params: { brightness: 0.25, contrast: -0.3, saturation: -0.3, blur: 0.35, wash: 0.3, leaks: 0.15 },
        colours: { wash: rgb("#ffffff") },
    },
    // BikerFilter: a warm, faded drunk filter
    bikerSepia: {
        params: { tint: 0.3, contrast: 0.1, saturation: -0.15, vignette: 0.35, blur: 0.08 },
        colours: { tint: rgb("#ffcf9a") },
    },
    // NG_filmnoir_BW01
    noir: { params: { saturation: -1, contrast: 0.3, brightness: -0.08, vignette: 0.4, grain: 0.2 } },
    // NG_filmic11: black and white with bright whites
    brightMono: { params: { saturation: -1, brightness: 0.1, contrast: 0.15 } },
    // ArenaEMP_Blend: green and blue glass that flickers
    empGlitch: {
        params: { tint: 0.4, chroma: 0.35, snow: 0.2, wobble: 0.08 },
        colours: { tint: rgb("#6fe0c8") },
        animate: (ctx) => ({ brightness: 0.06 * jitter(ctx, "flicker", 9), chroma: 0.3 + 0.15 * jitter(ctx, "split", 4) }),
    },
    // phone_cam11: fewer colours, darker, flat
    dullFilm: {
        params: { saturation: -0.45, contrast: -0.25, brightness: -0.08, grain: 0.2, tint: 0.15 },
        colours: { tint: rgb("#c8d0c0") },
    },
    // DanceIntensity02: an intense red-orange
    redHeat: {
        params: { tint: 0.5, contrast: -0.15, saturation: 0.2, brightness: 0.03 },
        colours: { tint: rgb("#ff6a3a") },
    },
    // WeaponUpgrade: heavy blue and darker
    blueDark: {
        params: { tint: 0.55, brightness: -0.12, saturation: -0.2 },
        colours: { tint: rgb("#3f6fff") },
    },
    // InchPurple02
    purpleTint: { params: { tint: 0.35, brightness: -0.06 }, colours: { tint: rgb("#b07cff") } },
    // BeastLaunch01
    redTint: { params: { tint: 0.3, brightness: -0.06, vignette: 0.2 }, colours: { tint: rgb("#ff5a5a") } },
    // BeastLaunch02: dark corners round a bright, whitish middle
    brightCorners: {
        params: { brightness: 0.1, saturation: -0.2, vignette: 0.45, wash: 0.12 },
        colours: { wash: rgb("#ffffff") },
    },
    // NG_filmic15: flat and orange-red
    warmFaded: {
        params: { tint: 0.35, contrast: -0.3, saturation: -0.1 },
        colours: { tint: rgb("#ff8c5a") },
    },
    // glasses_yellow
    yellowLens: { params: { tint: 0.55 }, colours: { tint: rgb("#ffe24a") } },
    // Dax_TripBlend01: a faint blue and a little flatter
    softBlue: { params: { tint: 0.2, contrast: -0.12 }, colours: { tint: rgb("#9cc4ff") } },
    // glasses_Darkblue
    deepBlue: { params: { tint: 0.6, brightness: -0.1 }, colours: { tint: rgb("#3c5cff") } },
    // jewel_gas: green gas
    gasHaze: {
        params: { wash: 0.35, blur: 0.15, saturation: -0.2, contrast: -0.15 },
        colours: { wash: rgb("#9fe07a") },
    },
    // drug_wobbly
    wobbly: { params: { wobble: 0.55, breathe: 0.2, double: 0.15, saturation: 0.1 } },
    // Drug_deadman: drained and closing in
    deadman: {
        params: { saturation: -0.75, brightness: -0.15, contrast: 0.15, vignette: 0.6, blur: 0.15, tint: 0.15 },
        colours: { tint: rgb("#a0b0c0") },
    },
    // REDMIST_blend
    redMist: {
        params: { wash: 0.35, tint: 0.25, vignette: 0.35 },
        colours: { wash: rgb("#ff4030"), tint: rgb("#ff6050"), vignette: rgb("#5a0000") },
    },
};
