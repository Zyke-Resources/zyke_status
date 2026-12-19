import type { Look } from "../looks/types";
import type { CreatorEffects, EffectAction, EffectMix, StatusEffect } from "./effects/types";

// The creator's calls to client/looks.lua, answered by a stand-in on the dev page

export interface Reply {
    ok: boolean;
    error?: string;
    look?: Look;
}

// Lua sends an empty list as an object
const asList = <T,>(list: T[] | object | undefined): T[] => (Array.isArray(list) ? list : []);

type Handler = (event: string, data: object) => Promise<unknown>;

let mock: Handler | undefined;

export const setMock = (handler: Handler) => {
    mock = handler;
};

const call = async (event: string, data: object = {}): Promise<unknown> => {
    if (mock) return mock(event, data);

    const resource = (window as unknown as { GetParentResourceName: () => string }).GetParentResourceName();
    const response = await fetch(`https://${resource}/lookCreator`, {
        method: "POST",
        headers: { "Content-Type": "application/json; charset=UTF-8" },
        body: JSON.stringify({ event, data }),
    });

    return response.json();
};

const ask = async (event: string, data?: object): Promise<Reply> => {
    try {
        return (await call(event, data)) as Reply;
    } catch {
        return { ok: false, error: "fx:error:failed" };
    }
};

export const creatorApi = {
    strings: () => call("GetStrings") as Promise<Record<string, string | { msg: string }>>,
    close: () => ask("Close"),
    // Every status and mix as it is now, the shipped ones included
    effects: async (): Promise<CreatorEffects> => {
        const given = (await call("GetEffects")) as CreatorEffects;

        return {
            statuses: asList(given.statuses).map((entry) => ({ ...entry, effect: { ...entry.effect, layers: asList(entry.effect.layers), actions: asList(entry.effect.actions) } })),
            mixes: asList(given.mixes).map((entry) => ({ ...entry, mix: { ...entry.mix, actions: asList(entry.mix.actions) } })),
            palettes: asList(given.palettes),
            poses: asList(given.poses),
        };
    },
    saveStatus: (value: StatusEffect, isNew: boolean) => ask("SaveStatus", { value, isNew }),
    resetStatus: (value: string) => ask("ResetStatus", { value }),
    saveMix: (value: EffectMix, isNew: boolean) => ask("SaveMix", { value, isNew }),
    resetMix: (value: string) => ask("ResetMix", { value }),
    // Answers once the admin is back from walking around. Without a dose every action runs
    roam: (actions: EffectAction[], dose?: number) => ask("Roam", { actions, dose }),
    // The dose went past the start or end of an action on the way
    setRoamDose: (dose: number) => ask("RoamDose", { dose }),
    save: (look: Look, previousName?: string) => ask("Save", { look, previousName }),
    remove: (name: string) => ask("Delete", { name }),
    test: (targetId: number, look: Look, strength: number, duration: number, actions: EffectAction[]) => ask("Test", { targetId, look, strength, duration, actions }),
};
