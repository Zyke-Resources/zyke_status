import type { Colour } from "./params";
import { presets } from "./presets";
import type { AnimationState, Preset } from "./presets/types";

// The layers Lua asked for, each with its own fade in, fade out and strength that eases to a new value

export type ColourInput = string | [number, number, number];

export interface LayerInput {
    id: string;
    preset: string;
    strength?: number;
    fadeIn?: number;
    fade?: number;
    colour?: ColourInput;
    palette?: ColourInput[];
    // Multiplies the preset's own speed
    speed?: number;
    seed?: number;
}

export interface Layer {
    id: string;
    preset: Preset;
    from: number;
    target: number;
    rampStart: number;
    rampSeconds: number;
    fadeFrom: number;
    fadeTo: number;
    fadeStart: number;
    fadeSeconds: number;
    colour?: Colour;
    palette?: Colour[];
    pace: number;
    speed: number;
    state: AnimationState;
    random: () => number;
    // Seconds of the layer's own animation
    t: number;
}

const layers = new Map<string, Layer>();

const toColour = (input: ColourInput): Colour | undefined => {
    if (Array.isArray(input)) return [input[0] / 255, input[1] / 255, input[2] / 255];

    const hex = input.replace("#", "");
    if (!/^[0-9a-fA-F]{6}$/.test(hex)) return undefined;

    const value = parseInt(hex, 16);

    return [((value >> 16) & 255) / 255, ((value >> 8) & 255) / 255, (value & 255) / 255];
};

// mulberry32, the same series for the same seed
const seeded = (seed: number) => {
    let a = seed >>> 0;

    return () => {
        a = (a + 0x6d2b79f5) >>> 0;

        let t = a;

        t = Math.imul(t ^ (t >>> 15), t | 1);
        t ^= t + Math.imul(t ^ (t >>> 7), t | 61);

        return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
};

const smooth = (x: number) => {
    const t = Math.min(1, Math.max(0, x));

    return t * t * (3 - 2 * t);
};

const clamp01 = (value: number | undefined, fallback: number) => Math.min(1, Math.max(0, value ?? fallback));

const fadeLevel = (layer: Layer, now: number) => {
    if (layer.fadeSeconds <= 0) return layer.fadeTo;

    const progress = (now - layer.fadeStart) / (layer.fadeSeconds * 1000);

    return layer.fadeFrom + (layer.fadeTo - layer.fadeFrom) * smooth(progress);
};

// Linear, so a strength that Lua moves on every second glides at an even pace instead of easing in and out each time
const strengthAt = (layer: Layer, now: number) => {
    if (layer.rampSeconds <= 0) return layer.target;

    const progress = Math.min(1, Math.max(0, (now - layer.rampStart) / (layer.rampSeconds * 1000)));

    return layer.from + (layer.target - layer.from) * progress;
};

const applyLooks = (layer: Layer, input: LayerInput) => {
    if (input.colour !== undefined) layer.colour = toColour(input.colour);
    if (input.palette !== undefined) layer.palette = input.palette.map(toColour).filter((c): c is Colour => !!c);
    if (input.speed !== undefined) layer.pace = Math.max(0.05, input.speed);

    layer.speed = (layer.preset.speed ?? 1) * layer.pace;
};

export const addLayer = (input: LayerInput, now: number) => {
    const preset = presets[input.preset];
    if (!preset) return false;

    const old = layers.get(input.id);
    const level = old ? fadeLevel(old, now) : 0;
    const strength = clamp01(input.strength, 1);
    const seed = input.seed ?? Math.floor(Math.random() * 1e9);

    const layer: Layer = {
        id: input.id,
        preset,
        from: strength,
        target: strength,
        rampStart: now,
        rampSeconds: 0,
        fadeFrom: level,
        fadeTo: 1,
        fadeStart: now,
        fadeSeconds: Math.max(0, input.fadeIn ?? 1.5),
        pace: 1,
        speed: 1,
        state: old?.preset === preset ? old.state : {},
        random: seeded(seed),
        t: old?.t ?? 0,
    };

    applyLooks(layer, input);
    layers.set(input.id, layer);

    return true;
};

export const setLayer = (input: Partial<LayerInput> & { id: string }, now: number) => {
    const layer = layers.get(input.id);
    if (!layer) return;

    if (input.preset && presets[input.preset] && presets[input.preset] !== layer.preset) {
        layer.preset = presets[input.preset];
        layer.state = {};
    }

    if (input.strength !== undefined) {
        layer.from = strengthAt(layer, now);
        layer.target = clamp01(input.strength, layer.target);
        layer.rampStart = now;
        layer.rampSeconds = Math.max(0, input.fade ?? 1);
    }

    applyLooks(layer, input as LayerInput);
};

export const removeLayer = (id: string, fadeOut: number | undefined, now: number) => {
    const layer = layers.get(id);
    if (!layer) return;

    layer.fadeFrom = fadeLevel(layer, now);
    layer.fadeTo = 0;
    layer.fadeStart = now;
    layer.fadeSeconds = Math.max(0, fadeOut ?? 1.5);

    if (layer.fadeSeconds === 0) layers.delete(id);
};

export const clearLayers = (fadeOut: number, now: number) => {
    for (const id of [...layers.keys()]) removeLayer(id, fadeOut, now);
};

export const hasLayers = () => layers.size > 0;

export interface LiveLayer {
    layer: Layer;
    // Stage strength, 0 to 1
    strength: number;
    // Fade-in / fade-out envelope, 0 to 1
    fade: number;
}

// Layers with their strength and fade now, faded out ones are dropped here
export const liveLayers = (now: number): LiveLayer[] => {
    const live: LiveLayer[] = [];

    for (const layer of layers.values()) {
        const fade = fadeLevel(layer, now);

        if (layer.fadeTo === 0 && fade <= 0.0005) {
            layers.delete(layer.id);

            continue;
        }

        live.push({ layer, strength: strengthAt(layer, now), fade });
    }

    return live;
};
