import { customPreset, type DoseWindow, type LookLayer } from "../../looks/types";
import { presets } from "../../presets";
import { fullDose, maxActions, maxLayers, newLayer } from "../lookTools";
import { lookDoc, newDrug, newMix } from "./docs";
import { schema } from "./schema";
import type { Doc, EffectAction } from "./types";

// Reads a pasted effect. The server checks every value again, this only keeps the page from breaking on it

const readLayers = (given: unknown): LookLayer[] =>
    (Array.isArray(given) ? (given as LookLayer[]) : [])
        .filter((layer) => typeof layer?.preset === "string" && (layer.preset === customPreset || presets[layer.preset]))
        .slice(0, maxLayers)
        .map((layer) => ({
            ...newLayer(layer.preset),
            ...layer,
            strength: Number.isFinite(layer.strength) ? layer.strength : 1,
            dose: Array.isArray(layer.dose) && layer.dose.length === 4 && layer.dose.every(Number.isFinite) ? layer.dose : ([...fullDose] as DoseWindow),
            points: Array.isArray(layer.points) && layer.points.length >= 2 && layer.points.every((point) => Array.isArray(point) && point.every(Number.isFinite)) ? layer.points : undefined,
        }));

const readActions = (given: unknown): EffectAction[] =>
    (Array.isArray(given) ? (given as EffectAction[]) : []).filter((action) => schema[action?.type] && Number.isFinite(action.at) && typeof action.value === "object" && action.value !== null).slice(0, maxActions);

export const parseEffect = (text: string): Doc | undefined => {
    try {
        const raw = JSON.parse(text) as Partial<Doc>;
        if (typeof raw?.label !== "string") return undefined;

        const read = { label: raw.label.slice(0, 40), layers: readLayers(raw.layers), actions: readActions(raw.actions) };

        if (raw.kind === "status") return { ...newDrug(), ...read, settings: { ...newDrug().settings!, ...raw.settings } };
        if (raw.kind === "mix" && Array.isArray(raw.mix?.statuses)) return { ...newMix(), ...read, mix: { ...newMix().mix!, ...raw.mix } };
        if (read.layers.length === 0) return undefined;

        return lookDoc({ name: "", label: read.label, layers: read.layers, replaces: [] });
    } catch {
        return undefined;
    }
};
