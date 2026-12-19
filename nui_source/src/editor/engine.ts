import { setSolo } from "../layers";
import { setDraft } from "../looks/registry";
import type { Look } from "../looks/types";

// What the creator shows on the screen behind it: the look being made, alone, at the dose the timeline stands on

export interface Engine {
    // Draws the layers again after a look changed
    refresh: () => void;
    handle: (message: object) => void;
    // Draws the overlays players get whose picture can't be read
    setFallback: (forced: boolean) => void;
}

const previewId = "creator:preview";
const draftName = "creator:draft";
const empty: Look = { name: draftName, label: "", layers: [] };

let engine: Engine | undefined;

export const startPreview = (given: Engine) => {
    engine = given;

    setDraft(draftName, empty);
    setSolo(previewId);
    engine.handle({ action: "add", id: previewId, preset: draftName, strength: 1, fadeIn: 0 });
};

export const stopPreview = () => {
    setSolo(undefined);
    setDraft(draftName, undefined);
    engine?.handle({ action: "remove", id: previewId, fadeOut: 0 });
    engine = undefined;
};

export const preview = {
    show: (look: Look | undefined) => {
        setDraft(draftName, look ?? empty);
        engine?.refresh();
    },
    setDose: (dose: number) => engine?.handle({ action: "set", id: previewId, strength: dose, fade: 0 }),
    // Everything off for as long as it is on, to see the plain game
    setCompare: (on: boolean) => {
        if (engine) setSolo(on ? "creator:nothing" : previewId);
    },
    setFallback: (on: boolean) => engine?.setFallback(on),
};
