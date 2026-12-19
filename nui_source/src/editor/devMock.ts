import english from "../../../locales/en.lua?raw";
import type { Look } from "../looks/types";
import { setMock } from "./api";
import type { CreatorEffects, EffectAction, EffectMix, StatusEffect } from "./effects/types";
import { newLayer } from "./lookTools";

// Stands in for client/looks.lua and the server on the dev page. Saves are kept until a reload

const readStrings = () => {
    const strings: Record<string, string> = {};

    for (const [, key, text] of english.matchAll(/\["([^"]+)"\] = (?:\{msg = )?"((?:[^"\\]|\\.)*)"/g)) strings[key] = text.replace(/\\"/g, '"');

    return strings;
};

const status = (name: string, preset: string, actions: EffectAction[]) => {
    const isReversed = /^(hunger|addiction)/.test(name);
    const isTimed = /^(high|drunk)/.test(name);
    const effect: StatusEffect = { name, layers: [{ ...newLayer(preset), dose: [0.03, 1, 1, 1], ease: 0.45 }], actions, settings: { drain: 200, arc: isTimed && { onset: 15, onsetStart: 0.35, peak: 210, comedown: 240, comedownLevel: 0.4 }, overdose: false, decrease: false } };

    return { name, isReversed, isTimed, isOwn: false, isChanged: false, effect };
};

// A few statuses as the game lists them, or all of them when a page sets `creatorEffects` before this one loads
const sampleEffects = (): CreatorEffects =>
    (window as { creatorEffects?: CreatorEffects }).creatorEffects ?? {
        statuses: [
            status("high.cocaine", "cocaine", [
                { type: "movementSpeed", at: 0.05, value: { value: 1.08 } },
                { type: "movementSpeed", at: 0.2, value: { value: 1.15 } },
                { type: "damage", at: 0.85, value: { value: 0.5 } },
            ]),
            status("drunk.base", "drunk", [{ type: "walkingStyle", at: 0.2, value: { value: "move_m@buzzed" } }]),
            status("hunger.base", "hunger", [{ type: "notification", at: 0.5, value: { value: "hunger1", play: "start" } }]),
        ],
        mixes: [{ name: "candyFlip", isOwn: false, isChanged: false, mix: { name: "candyFlip", statuses: ["high.cocaine", "drunk"], count: 2, min: 15, notification: { value: "comboCandyFlip" }, damage: 1, overdose: 1, actions: [] } }],
        palettes: [{ name: "acid", colours: ["#ff4fd8", "#5dff7a", "#4f8bff"] }],
        poses: ["lie", "sit"],
    };

export const startMock = (send: (message: object) => void) => {
    const looks = new Map<string, Look>();
    const shipped = sampleEffects();
    const effects = structuredClone(shipped);
    const publish = () => send({ action: "looks", looks: [...looks.values()] });

    looks.set("purple_haze", { name: "purple_haze", label: "Purple haze", layers: [newLayer("thc"), { ...newLayer("lens"), colour: "#8a4bff", strength: 0.4 }], replaces: ["thc"] });
    looks.set("after_the_crash", { name: "after_the_crash", label: "After the crash", layers: ["melt", "desaturate", "vignette", "doubleVision"].map(newLayer), replaces: [] });

    setMock(async (event, data) => {
        const { look, name, previousName } = data as { look: Look; name: string; previousName?: string };

        if (event === "GetStrings") return readStrings();

        if (event === "GetEffects") return structuredClone(effects);

        // Back from walking around on Backspace, as in the game
        if (event === "Roam") {
            await new Promise<void>((resolve) => {
                const back = ({ key }: KeyboardEvent) => {
                    if (key !== "Backspace") return;

                    window.removeEventListener("keydown", back);
                    resolve();
                };

                window.addEventListener("keydown", back);
            });
        }

        if (event === "SaveStatus") {
            const { value } = data as { value: StatusEffect };
            const base = effects.statuses.find((entry) => entry.name === value.name);
            const entry = { name: value.name, isReversed: base?.isReversed ?? value.name.startsWith("addiction"), isTimed: base?.isTimed ?? true, isOwn: !!value.label, isChanged: true, effect: value };

            effects.statuses = [...effects.statuses.filter((other) => other !== base), entry];
            send({ action: "statusEffectsChanged" });
        }

        if (event === "SaveMix") {
            const { value } = data as { value: EffectMix };

            effects.mixes = [...effects.mixes.filter((other) => other.name !== value.name), { name: value.name, isOwn: !!value.label, isChanged: true, mix: value }];
            send({ action: "statusEffectsChanged" });
        }

        if (event === "ResetStatus" || event === "ResetMix") {
            const { value } = data as { value: string };
            const list = event === "ResetMix" ? "mixes" : "statuses";
            const own = shipped[list].find((entry) => entry.name === value);

            Object.assign(effects, { [list]: [...effects[list].filter((entry) => entry.name !== value), ...(own ? [own] : [])] });
            send({ action: "statusEffectsChanged" });
        }

        if (event === "Save") {
            if (previousName) looks.delete(previousName);

            looks.set(look.name, look);
            publish();

            return { ok: true, look };
        }

        if (event === "Delete") {
            looks.delete(name);
            publish();
        }

        return { ok: true };
    });

    publish();
    send({ action: "openCreator" });
};
