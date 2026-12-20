import type { Look, LookLayer } from "../../looks/types";

// What the creator edits. A screen effect is a look alone, a status adds what it does to the player along the same dose,
// and a mix has actions without a dose. The shapes of shared/status_effects.lua

export type ActionType =
    | "movementSpeed"
    | "strength"
    | "walkingStyle"
    | "cameraShaking"
    | "blurryVision"
    | "blockSprinting"
    | "blockJumping"
    | "stumble"
    | "damage"
    | "notification"
    | "reaction"
    | "face"
    | "trip"
    | "rush"
    | "slump"
    | "blackout"
    | "body"
    | "needs"
    | "swerve"
    | "shakyAim"
    | "paranoia"
    | "screenEffect";

export type ActionValue = Record<string, unknown>;

export interface EffectAction {
    type: ActionType;
    // Dose it starts at, 0 to 1
    at: number;
    // Dose it ends at, kept to the top without
    to?: number;
    value: ActionValue;
}

export interface NotificationValue {
    value: string;
    type?: string;
    play?: string;
    force?: boolean;
}

export interface Arc {
    onset?: number;
    onsetStart?: number;
    peak?: number;
    comedown?: number;
    comedownLevel?: number;
}

export interface StatusSettings {
    // Per hour
    drain?: number;
    arc: Arc | false;
    overdose: { at: number; kind: "depressant" | "stimulant" } | false;
    decrease: { notification: NotificationValue; minAmount?: number; cooldown?: number } | false;
    addiction?: { drain: number; threshold: number; clearOnHeal: boolean; restore: number };
}

export interface MixSettings {
    off?: boolean;
    statuses: string[];
    count: number;
    min: number;
    notification: NotificationValue | false;
    damage: number;
    overdose: number;
}

export interface Doc extends Look {
    kind: "look" | "status" | "mix";
    actions: EffectAction[];
    settings?: StatusSettings;
    mix?: MixSettings;
    // Counts down from full, such as hunger
    isReversed?: boolean;
    isTimed?: boolean;
    // Made here, not in the config files
    isOwn: boolean;
}

export interface StatusEffect {
    name: string;
    label?: string;
    layers: LookLayer[];
    actions: EffectAction[];
    settings: StatusSettings;
}

export interface StatusEntry {
    name: string;
    isReversed: boolean;
    isTimed: boolean;
    isOwn: boolean;
    isChanged: boolean;
    effect: StatusEffect;
}

export interface EffectMix extends MixSettings {
    name: string;
    label?: string;
    actions: Omit<EffectAction, "at">[];
}

export interface MixEntry {
    name: string;
    isOwn: boolean;
    isChanged: boolean;
    mix: EffectMix;
}

export interface Palette {
    name: string;
    colours: string[];
}

export interface CreatorEffects {
    statuses: StatusEntry[];
    mixes: MixEntry[];
    palettes: Palette[];
    poses: string[];
}
