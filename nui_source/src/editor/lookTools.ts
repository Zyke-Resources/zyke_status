import { customPreset, type DoseWindow, type LookLayer } from "../looks/types";
import { presetGroups, presets } from "../presets";
import type { ParamKey } from "../params";
import type { Doc } from "./effects/types";

export const maxLayers = 8;
export const maxActions = 80;

export const fullDose: DoseWindow = [0, 1, 1, 1];

export const newLayer = (preset: string): LookLayer => ({
    preset,
    strength: 1,
    dose: [...fullDose],
    ...(preset === customPreset && { mix: { saturation: 0.3, vignette: 0.4 } }),
});

const initials: Record<string, string> = { thc: "THC", mdma: "MDMA", lsd: "LSD", dmt: "DMT", pcp: "PCP", ghb: "GHB", "2cb": "2C-B", khole: "K-hole" };

// "doubleVision" reads "Double vision". Names stay as they are written in configs, so they are not translated
export const presetLabel = (name: string) => {
    const words = name.replace(/([a-z])([A-Z])/g, "$1 $2").toLowerCase();

    return initials[name] ?? words.charAt(0).toUpperCase() + words.slice(1);
};

export const knobsOf = (preset: string) => Object.keys(presets[preset]?.params ?? {}) as ParamKey[];

const uses = (layer: LookLayer, keys: ParamKey[]) => {
    const own = layer.preset === customPreset ? Object.entries(layer.mix ?? {}).filter(([, value]) => value) : Object.entries(presets[layer.preset]?.params ?? {});

    return own.some(([key]) => keys.includes(key as ParamKey));
};

// A custom layer's pulses take the one colour until they have a palette, a preset's always have theirs
export const usesColour = (layer: LookLayer) => uses(layer, ["tint", "wash", "flash"]) || (layer.preset === customPreset && !layer.palette && uses(layer, ["pulse"]));
export const usesPalette = (layer: LookLayer) => uses(layer, ["pulse"]);
export const usesEdge = (layer: LookLayer) => uses(layer, ["vignette", "tunnel"]);
export const usesPattern = (layer: LookLayer) => uses(layer, ["pattern"]);

const slug = (label: string) =>
    label
        .normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "")
        .toLowerCase()
        .replace(/[^a-z0-9]+/g, "_")
        .replace(/^_+|_+$/g, "")
        .slice(0, 34);

// The name configs and scripts use, made from the label once and kept, so renaming an effect breaks nothing
// A look shares its names with the presets, `avoidsPresets` false is for what does not
export const nameFor = (label: string, taken: string[], avoidsPresets = true) => {
    const base = slug(label) || "effect";
    const isFree = (name: string) => !taken.includes(name) && !(avoidsPresets && (presets[name] || name === customPreset));

    if (isFree(base)) return base;

    let number = 2;

    while (!isFree(`${base}_${number}`)) number += 1;

    return `${base}_${number}`;
};

const pick = <T,>(list: T[]) => list[Math.floor(Math.random() * list.length)];
const between = (low: number, high: number) => Math.round((low + Math.random() * (high - low)) * 100) / 100;

const randomColour = () => {
    const hue = Math.random() * 6;
    const part = (offset: number) => {
        const x = Math.abs(((hue + offset) % 6) - 3) - 1;

        return Math.round((0.25 + 0.75 * Math.min(1, Math.max(0, x))) * 255).toString(16).padStart(2, "0");
    };

    return `#${part(0)}${part(4)}${part(2)}`;
};

// Left out of a shuffle: they hide the picture or flash
const notShuffled = ["blackout", "whiteout", "flash", "strobe", "blink", "rush"];
const shuffleBlocks = presetGroups.blocks.filter((name) => !notShuffled.includes(name));

// A random mix: a base look, one or two blocks on top and sometimes a beat
export const shuffledLayers = (): LookLayer[] => {
    const names = [pick([...presetGroups.drugs, ...presetGroups.films]), pick(shuffleBlocks), ...(Math.random() < 0.5 ? [pick(shuffleBlocks)] : [])];

    return [...new Set(names)].map((preset, index) => {
        const start = index === 0 ? 0 : between(0, 0.4);
        const layer: LookLayer = { preset, strength: between(0.45, 0.95), speed: between(0.5, 1.6), dose: [start, between(start + 0.2, 1), 1, 1] };

        if (usesColour(layer) || usesPalette(layer)) layer.colour = randomColour();
        if (usesPalette(layer)) layer.palette = [randomColour(), randomColour(), randomColour()];
        if (index > 0 && Math.random() < 0.35) layer.motion = { kind: pick(["pulse", "heartbeat", "swell"]), rate: between(0.2, 1), depth: between(0.4, 0.9) };

        return layer;
    });
};

export const isSameDoc = (a: Doc | undefined, b: Doc | undefined) => JSON.stringify(a) === JSON.stringify(b);
