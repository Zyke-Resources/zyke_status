import type { Look } from "./types";

// The looks the server sent, by name, and the presets they stand in for. A name of ours always wins over a look's

const looks = new Map<string, Look>();
// What each status draws, "status:high.cocaine"
const statusLooks = new Map<string, Look>();
const replacements = new Map<string, Look>();
// Looks nobody saved yet: the one open in the creator and one under test
const drafts = new Map<string, Look>();

export const setLooks = (list: Look[]) => {
    looks.clear();
    replacements.clear();

    for (const look of list) {
        looks.set(look.name, look);

        for (const name of look.replaces ?? []) replacements.set(name, look);
    }
};

export const setStatusLooks = (list: Look[]) => {
    statusLooks.clear();

    for (const look of list) statusLooks.set(look.name, look);
};

export const setDraft = (name: string, look: Look | undefined) => {
    if (look) drafts.set(name, look);
    else drafts.delete(name);
};

export const lookFor = (name: string) => drafts.get(name) ?? replacements.get(name);

export const savedLook = (name: string) => looks.get(name) ?? statusLooks.get(name);

export const savedLooks = () => [...looks.values()];
