import { lookFor, savedLook } from "./looks/registry";
import { doseLevel, safeSpeed } from "./looks/motion";
import { customPreset, type LookLayer, type Motion } from "./looks/types";
import type { Colour, Params } from "./params";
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

// One preset being drawn. A preset of ours is one part, an admin's look has one for each of its layers
export interface Part {
    // Place in its look, muted layers counted
    slot: number;
    preset: Preset;
    // Name of the preset, so a look that changes keeps the animation of the parts it still has
    source: string;
    colour?: Colour;
    edge?: Colour;
    palette?: Colour[];
    geometry?: number;
    mix?: Partial<Params>;
    motion?: Motion;
    dose?: Pick<LookLayer, "dose" | "ease" | "points">;
    peak: number;
    // Its own speed in a look, times the layer's
    ownSpeed: number;
    speed: number;
    state: AnimationState;
    random: () => number;
    // Seconds of the part's animation, at its speed and in real time
    t: number;
    seconds: number;
}

export interface Layer {
    id: string;
    preset: string;
    parts: Part[];
    seed: number;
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
}

const layers = new Map<string, Layer>();
// The only layer drawn while the creator previews it, the others keep running unseen
let solo: string | undefined;

export const toColour = (input: ColourInput): Colour | undefined => {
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

const toColours = (input: ColourInput[]) => input.map(toColour).filter((colour): colour is Colour => !!colour);

const lookPart = (entry: LookLayer, fresh: Part): Part | undefined => {
    const isCustom = entry.preset === customPreset;
    const preset = isCustom ? { params: entry.mix ?? {} } : presets[entry.preset];
    if (!preset || entry.muted) return undefined;

    return {
        ...fresh,
        preset,
        source: entry.preset,
        colour: entry.colour ? toColour(entry.colour) : undefined,
        edge: entry.edge ? toColour(entry.edge) : undefined,
        palette: entry.palette?.length ? toColours(entry.palette) : undefined,
        geometry: entry.geometry,
        mix: isCustom ? undefined : entry.mix,
        motion: entry.motion,
        dose: { dose: entry.dose, ease: entry.ease, points: entry.points },
        peak: entry.strength,
        ownSpeed: safeSpeed(preset, entry.speed ?? 1),
    };
};

// The parts a name draws: an admin's look in place of a preset, a preset of ours, or a look by its own name
const buildParts = (name: string, seed: number, old: Part[]): Part[] | undefined => {
    const look = lookFor(name) ?? (presets[name] ? undefined : savedLook(name));
    const preset = presets[name];
    if (!look && !preset) return undefined;

    const fresh = (index: number, source: string): Part => {
        const kept = old.find((part) => part.slot === index && part.source === source);

        return {
            slot: index,
            preset,
            source,
            peak: 1,
            ownSpeed: 1,
            speed: 1,
            state: kept?.state ?? {},
            random: kept?.random ?? seeded(seed + index * 7919),
            t: kept?.t ?? 0,
            seconds: kept?.seconds ?? 0,
        };
    };

    if (!look) return [fresh(0, name)];

    return look.layers.map((entry, index) => lookPart(entry, fresh(index, entry.preset))).filter((part): part is Part => !!part);
};

const applySpeed = (layer: Layer) => {
    for (const part of layer.parts) part.speed = (part.preset.speed ?? 1) * part.ownSpeed * layer.pace;
};

const applyLooks = (layer: Layer, input: Partial<LayerInput>) => {
    if (input.colour !== undefined) layer.colour = toColour(input.colour);
    if (input.palette !== undefined) layer.palette = toColours(input.palette);
    if (input.speed !== undefined) layer.pace = Math.max(0.05, input.speed);

    applySpeed(layer);
};

export const addLayer = (input: LayerInput, now: number) => {
    const old = layers.get(input.id);
    const seed = input.seed ?? Math.floor(Math.random() * 1e9);
    const parts = buildParts(input.preset, seed, old?.preset === input.preset ? old.parts : []);
    if (!parts) return false;

    const strength = clamp01(input.strength, 1);

    const layer: Layer = {
        id: input.id,
        preset: input.preset,
        parts,
        seed,
        from: strength,
        target: strength,
        rampStart: now,
        rampSeconds: 0,
        fadeFrom: old ? fadeLevel(old, now) : 0,
        fadeTo: 1,
        fadeStart: now,
        fadeSeconds: Math.max(0, input.fadeIn ?? 1.5),
        pace: 1,
    };

    applyLooks(layer, input);
    layers.set(input.id, layer);

    return true;
};

export const setLayer = (input: Partial<LayerInput> & { id: string }, now: number) => {
    const layer = layers.get(input.id);
    if (!layer) return;

    if (input.preset && input.preset !== layer.preset) {
        const parts = buildParts(input.preset, layer.seed, []);

        if (parts) {
            layer.preset = input.preset;
            layer.parts = parts;
        }
    }

    if (input.strength !== undefined) {
        layer.from = strengthAt(layer, now);
        layer.target = clamp01(input.strength, layer.target);
        layer.rampStart = now;
        layer.rampSeconds = Math.max(0, input.fade ?? 1);
    }

    applyLooks(layer, input);
};

// After a look changed: every layer is drawn by what its name means now. One whose look is gone stops
export const refreshLayers = (now: number) => {
    for (const layer of layers.values()) {
        const parts = buildParts(layer.preset, layer.seed, layer.parts);

        if (parts) {
            layer.parts = parts;

            applySpeed(layer);
        } else {
            removeLayer(layer.id, 0.5, now);
        }
    }
};

export const setSolo = (id: string | undefined) => {
    solo = id;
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

export interface LivePart {
    part: Part;
    layer: Layer;
    // Stage strength, 0 to 1
    strength: number;
    // Fade-in / fade-out envelope, 0 to 1
    fade: number;
}

export const partStrength = (part: Part, dose: number) => (part.dose ? doseLevel(part.dose, dose) * part.peak : dose * part.peak);

// Parts with their strength and fade now, layers that faded out are dropped here
export const liveParts = (now: number): LivePart[] => {
    const live: LivePart[] = [];

    for (const layer of layers.values()) {
        const fade = fadeLevel(layer, now);

        if (layer.fadeTo === 0 && fade <= 0.0005) {
            layers.delete(layer.id);

            continue;
        }

        if (solo !== undefined && layer.id !== solo) continue;

        const dose = strengthAt(layer, now);

        for (const part of layer.parts) live.push({ part, layer, strength: partStrength(part, dose), fade });
    }

    return live;
};

// Parts outside the layers, for a small picture of a look
export const partsOf = (entries: LookLayer[], dose: number, old: LivePart[]): LivePart[] => {
    const live: LivePart[] = [];
    const layer = { id: "", pace: 1 } as Layer;

    entries.forEach((entry, index) => {
        const kept = old.find((live) => live.part.slot === index && live.part.source === entry.preset)?.part;
        const part = lookPart(entry, { slot: index, state: kept?.state ?? {}, random: kept?.random ?? seeded(index + 1), t: kept?.t ?? 0, seconds: kept?.seconds ?? 0 } as Part);
        if (!part) return;

        part.speed = (part.preset.speed ?? 1) * part.ownSpeed;

        live.push({ part, layer, strength: partStrength(part, dose), fade: 1 });
    });

    return live;
};
