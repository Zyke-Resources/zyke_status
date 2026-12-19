import type { ActionValue } from "./types";

// Reactions ready to use, the ones our own statuses play

export const reactions: Record<string, ActionValue> = {
    jaw: { facial: { dict: "facials@gen_male@base", clip: "effort_1" } },
    growl: { sound: { name: "stomach_growl.ogg", volume: 0.2, distance: 2 } },
    cough: {
        sound: {
            name: {
                male: ["cough_m1.wav", "cough_m2.ogg", "cough_m3.ogg", "cough_m4.ogg", "cough_m5.ogg"],
                female: ["cough_f1.wav", "cough_f2.wav", "cough_f3.wav", "cough_f4.wav", "cough_f5.wav", "cough_f6.wav"],
            },
            volume: 0.35,
            distance: 8,
        },
    },
    vomit: { animation: { dict: "anim@scripted@freemode@throw_up_toilet@male@", clip: "vomit", flag: 0, stop: 7000, onFoot: true } },
};

export const reactionKinds = [...Object.keys(reactions), "custom"];

interface Reaction {
    animation?: { dict?: string; clip?: string };
    facial?: { clip?: string };
    sound?: { name?: unknown };
}

export const reactionKind = (value: ActionValue) => {
    const { animation, facial, sound } = value as Reaction;

    const known = Object.entries(reactions).find(([, entry]) => {
        const other = entry as Reaction;

        return animation?.clip === other.animation?.clip && facial?.clip === other.facial?.clip && JSON.stringify(sound?.name) === JSON.stringify(other.sound?.name);
    });

    return known?.[0] ?? "custom";
};
