import { createContext, useContext, useEffect, useState, type ReactNode } from "react";
import { customPreset, type LookLayer } from "../looks/types";
import { creatorApi } from "./api";
import { schema } from "./effects/schema";
import type { ActionType, ActionValue, Doc, EffectAction } from "./effects/types";
import { preview } from "./engine";
import { isSameDoc, maxActions, maxLayers, newLayer } from "./lookTools";
import { useEffects } from "./useEffects";
import { useHistory } from "./useHistory";
import { useSaving } from "./useSaving";

export type Tab = "add" | "selected" | "effect";

// What is picked on the timeline
export interface Selection {
    kind: "layer" | "action";
    index: number;
}

// At no dose at all an action would run on everyone
export const minDose = 0.01;

const isEmpty = (doc: Doc) => doc.layers.length === 0 && doc.actions.length === 0;

// The looks a mix draws, so its screen effects show while it is edited
const mixLayers = (doc: Doc) => doc.actions.filter((action) => action.type === "screenEffect").map((action) => ({ ...newLayer(String(action.value.value)), strength: Math.min(1, Number(action.value.intensity ?? 1) * 0.75) }));

const useCreatorState = () => {
    const { looks, effects, refresh } = useEffects();
    const { doc: look, start, edit: editDoc, replace, undo, redo, canUndo, canRedo } = useHistory();
    const [selection, setSelection] = useState<Selection>({ kind: "layer", index: 0 });
    const [tab, setTab] = useState<Tab>("add");
    const [dose, setDose] = useState(1);
    // A preset under the mouse, tried on top of the look
    const [trial, setTrial] = useState<LookLayer>();
    const [isRoaming, setIsRoaming] = useState(false);

    const open = (next: Doc | undefined, savedAs?: Doc) => {
        start(next);
        saving.setSaved(savedAs);
        saving.setNotice(undefined);
        setSelection({ kind: "layer", index: 0 });
        setTab(next && isEmpty(next) ? "add" : next?.kind === "look" ? "selected" : "effect");
        setDose(1);
        setTrial(undefined);
    };

    const saving = useSaving({ doc: look, lookNames: looks.map((entry) => entry.name), effects, refresh, replace, open });

    useEffect(() => {
        const layers = [...(look ? (look.kind === "mix" ? mixLayers(look) : look.layers) : []), ...(trial ? [trial] : [])];

        preview.show(layers.length > 0 ? { name: "", label: "", layers } : undefined);
    }, [look, trial]);

    useEffect(() => preview.setDose(dose), [dose]);

    // The dose can still play while walking around, so the player is told which actions it reached
    const activeActions = isRoaming && look?.kind === "status" ? look.actions.map(({ at, to }) => dose >= at && (!to || dose < to)).join() : "";

    useEffect(() => {
        if (activeActions) void creatorApi.setRoamDose(dose);
    }, [activeActions]);

    const edit = (next: Doc, key: string) => {
        saving.setNotice(undefined);
        editDoc(next, key);
    };

    const setLayers = (layers: LookLayer[], key: string) => look && edit({ ...look, layers }, key);
    const setActions = (actions: EffectAction[], key: string) => look && edit({ ...look, actions }, key);

    const select = (kind: Selection["kind"], index: number) => {
        setSelection({ kind, index });
        setTab("selected");
    };

    const editLayer = (index: number, change: Partial<LookLayer>) =>
        setLayers((look?.layers ?? []).map((layer, at) => (at === index ? { ...layer, ...change } : layer)), `${index}:${Object.keys(change).join()}`);

    const insertLayer = (layer: LookLayer, at: number) => {
        if (!look || look.layers.length >= maxLayers) return;

        setLayers([...look.layers.slice(0, at), layer, ...look.layers.slice(at)], `insert:${Date.now()}`);
        setSelection({ kind: "layer", index: at });
        setTrial(undefined);
    };

    const addPreset = (preset: string) => {
        insertLayer(newLayer(preset), look?.layers.length ?? 0);

        if (preset === customPreset) setTab("selected");
    };

    const removeLayer = (index: number) => {
        if (!look) return;

        setLayers(look.layers.filter((_, at) => at !== index), `remove:${Date.now()}`);
        setSelection({ kind: "layer", index: Math.max(0, Math.min(index, look.layers.length - 2)) });
    };

    const editAction = (index: number, change: Partial<EffectAction>, key = Object.keys(change).join()) =>
        setActions((look?.actions ?? []).map((action, at) => (at === index ? { ...action, ...change } : action)), `action:${index}:${key}`);

    const insertAction = (action: EffectAction) => {
        if (!look || look.actions.length >= maxActions) return;

        setActions([...look.actions, structuredClone(action)], `insert:${Date.now()}`);
        select("action", look.actions.length);
    };

    // Goes on from what the one before it does, so a row of them is only small steps
    const addAction = (type: ActionType, at: number) => {
        const before = look?.actions.filter((action) => action.type === type && action.at <= at).sort((a, b) => b.at - a.at)[0];
        const value: ActionValue = before && type !== "notification" ? before.value : schema[type].start;

        insertAction({ type, at: Math.max(minDose, Math.min(1, at)), value });
    };

    const removeActions = (matches: (action: EffectAction, index: number) => boolean) => {
        if (!look) return;

        setActions(look.actions.filter((action, index) => !matches(action, index)), `remove:${Date.now()}`);
        setSelection({ kind: "action", index: -1 });
    };

    // Walks around with the effect on. Given one action it runs whatever the dose, otherwise those active at it
    const roam = async (only?: EffectAction) => {
        setIsRoaming(true);

        await creatorApi.roam(only ? [only] : (look?.actions ?? []), only || look?.kind === "mix" ? undefined : dose);

        setIsRoaming(false);
    };

    const isDirty = look !== undefined && !isSameDoc(look, saving.saved) && (saving.saved !== undefined || !isEmpty(look));

    return {
        ...saving,
        looks, effects, look, selection, tab, dose, isDirty, isRoaming, canUndo, canRedo, undo, redo,
        // Opening a starter and going back again loses nothing
        wouldLose: isDirty && canUndo,
        isFull: (look?.layers.length ?? 0) >= maxLayers,
        open, edit, editLayer, insertLayer, addPreset, removeLayer, setLayers, editAction, insertAction, addAction, removeActions, select, setTab, setDose, setTrial, roam,
        leave: () => open(undefined),
    };
};

type CreatorState = ReturnType<typeof useCreatorState>;

const CreatorContext = createContext<CreatorState | undefined>(undefined);

export const useCreator = () => useContext(CreatorContext)!;

export const CreatorProvider = ({ children }: { children: ReactNode }) => <CreatorContext.Provider value={useCreatorState()}>{children}</CreatorContext.Provider>;
