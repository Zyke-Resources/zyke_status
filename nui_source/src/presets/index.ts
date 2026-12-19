import { drugPresets } from "./drugs";
import { effectPresets } from "./effects";
import { lookPresets } from "./looks";
import { statusPresets } from "./statuses";
import type { Preset } from "./types";

export const presets: Record<string, Preset> = {
    ...effectPresets,
    ...lookPresets,
    ...statusPresets,
    ...drugPresets,
};

export const presetNames = () => Object.keys(presets);

// Names by kind, in the order the files define them
export const presetGroups = {
    blocks: Object.keys(effectPresets),
    drugs: Object.keys(drugPresets),
    statuses: Object.keys(statusPresets),
    films: Object.keys(lookPresets),
};

export type PresetGroup = keyof typeof presetGroups;
