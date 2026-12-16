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
