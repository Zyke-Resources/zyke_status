import { presetLabel } from "../lookTools";
import type { Translate } from "../Translation";
import type { CreatorEffects } from "./types";

// Street names of the substances whose config name is not one. Names of drugs are not translated
const drugs: Record<string, string> = {
    synthetic_cannabinoid: "Spice",
    phenethylamine: "2C-B",
    psilocybin: "Mushrooms",
    nitrite: "Poppers",
    benzodiazepine: "Benzo",
    cathinone: "Mephedrone",
    inhalant: "Inhalants",
    opioid: "Opioids",
    n2o: "Nitrous",
};

const drugLabel = (name: string) => drugs[name] ?? presetLabel(name.replace(/_/g, " "));

const words = (name: string) => presetLabel(name.replace(/_/g, " "));

// "high.cocaine" or "drunk", as configs, mixes and the list name a status
export const statusLabel = (name: string, { statuses }: CreatorEffects, T: Translate) => {
    const own = statuses.find((entry) => entry.name === name)?.effect.label;
    if (own) return own;

    const [primary, secondary = "base"] = name.split(".");

    if (primary === "high") return secondary === "base" ? T("fx:status:highBase") : drugLabel(secondary);
    if (primary === "addiction") return secondary === "base" ? T("fx:status:addictionBase") : T("fx:status:addiction", [drugLabel(secondary)]);

    return T(`fx:status:${primary}`);
};

export const mixLabel = (name: string, { mixes }: CreatorEffects) => mixes.find((entry) => entry.name === name)?.mix.label ?? words(name).replace(/ghb/i, "GHB").replace(/lsd/i, "LSD");

// The name mixes know a status by, "high.lsd" or "drunk"
export const plainName = (name: string) => name.replace(/\.base$/, "");
