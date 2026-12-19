import type { ParamKey } from "../params";

// A look an admin made: presets of ours stacked as layers, each with its own place on the dose, as the server saves it

export const customPreset = "custom";

export type MotionKind = "steady" | "pulse" | "heartbeat" | "flicker" | "swell";

export interface Motion {
    kind: MotionKind;
    // Times a second
    rate: number;
    // 0 stays at full strength, 1 goes all the way down between beats
    depth: number;
}

// Doses from 0 to 1 where a layer starts, is full, starts to fade and is gone. The last two at 1 keep it to the top
export type DoseWindow = [number, number, number, number];

export type DosePoint = [number, number];

export interface LookLayer {
    // A preset of ours, or "custom" for a layer built from `mix` alone
    preset: string;
    strength: number;
    dose: DoseWindow;
    // Shape of the way from the start to full, below 1 shows more early on
    ease?: number;
    // [dose, level] pairs in place of `dose`, for any shape
    points?: DosePoint[];
    muted?: boolean;
    speed?: number;
    colour?: string;
    edge?: string;
    palette?: string[];
    // 0 flowing, 1 geometric
    geometry?: number;
    // Times the preset's own value of a knob, for a custom layer the value itself
    mix?: Partial<Record<ParamKey, number>>;
    motion?: Motion;
}

export interface Look {
    name: string;
    label: string;
    layers: LookLayer[];
    // Presets drawn as this look everywhere
    replaces?: string[];
}
