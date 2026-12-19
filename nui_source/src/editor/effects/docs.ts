import type { Look } from "../../looks/types";
import { nameFor } from "../lookTools";
import type { CreatorEffects, Doc, EffectMix, MixEntry, StatusEffect, StatusEntry, StatusSettings } from "./types";

// Between what the server keeps and what the creator edits

const primaryOf = (name: string) => name.split(".")[0];

export const isAddiction = (doc: Doc) => primaryOf(doc.name) === "addiction";

export const lookDoc = (look: Look): Doc => ({ ...look, kind: "look", actions: [], isOwn: true });

export const statusDoc = ({ name, isReversed, isTimed, isOwn, effect }: StatusEntry): Doc => ({
    kind: "status",
    name,
    label: effect.label ?? "",
    layers: effect.layers,
    actions: effect.actions,
    settings: effect.settings,
    isReversed,
    isTimed,
    isOwn,
});

export const mixDoc = ({ isOwn, mix: { name, label, actions, ...mix } }: MixEntry): Doc => ({ kind: "mix", name, label: label ?? "", layers: [], actions: actions.map((action) => ({ ...action, at: 0.01 })), mix, isOwn });

export const toLook = ({ name, label, layers, replaces }: Doc): Look => ({ name, label, layers, replaces });

export const toStatus = ({ name, label, layers, actions, settings, isOwn }: Doc): StatusEffect => ({ name, label: isOwn ? label : undefined, layers, actions, settings: settings! });

export const toMix = ({ name, label, actions, mix, isOwn }: Doc): EffectMix => ({ ...mix!, name, label: isOwn ? label : undefined, actions: actions.map(({ type, value }) => ({ type, value })) });

const newSettings: StatusSettings = { drain: 200, arc: { onset: 15, onsetStart: 0.3, peak: 240, comedown: 240, comedownLevel: 0.5 }, overdose: false, decrease: false };

// A name ending in a dot is one to finish on the first save
export const newDrug = (): Doc => ({ kind: "status", name: "high.", label: "", layers: [], actions: [], settings: structuredClone(newSettings), isReversed: false, isTimed: true, isOwn: true });

export const newMix = (): Doc => ({ kind: "mix", name: "", label: "", layers: [], actions: [], mix: { statuses: [], count: 2, min: 15, notification: false, damage: 1, overdose: 1 }, isOwn: true });

// A copy to change and save under its own name. Only drugs and addictions can be added, so any other status becomes a drug
export const copyOf = (doc: Doc, label: string): Doc => {
    const copy = { ...structuredClone(doc), label, isOwn: true };
    if (doc.kind !== "status") return { ...copy, name: "", replaces: [] };
    if (isAddiction(doc)) return { ...copy, name: "addiction." };

    return { ...copy, name: "high.", isReversed: false, isTimed: true };
};

// Every drug or addiction without an effect of its own runs on these
export const isFallback = (doc: Doc) => doc.name === "high.base" || doc.name === "addiction.base";

export const isUnnamed = (doc: Doc) => doc.name === "" || doc.name.endsWith(".");

// The name a new status or mix gets from its label
export const nameStatus = (doc: Doc, { statuses, mixes }: CreatorEffects) => {
    if (doc.kind === "mix") return nameFor(doc.label, mixes.map((entry) => entry.name), false);

    const prefix = `${primaryOf(doc.name)}.`;
    const taken = statuses.filter((entry) => entry.name.startsWith(prefix)).map((entry) => entry.name.slice(prefix.length));

    return prefix + nameFor(doc.label, [...taken, "base"], false);
};
