import type { Colour, ParamKey, Params } from "../params";
import type { Curve } from "./curves";

// Per-layer memory an animation keeps between frames, such as when its next blink is due
export type AnimationState = Record<string, number>;

export interface AnimationContext {
    // Seconds since the layer was added, times its speed
    t: number;
    state: AnimationState;
    // 0 to 1, the same series for the same seed
    random: () => number;
    // Current stage strength of the layer, 0 to 1
    strength: number;
}

export interface PresetColours {
    tint?: Colour;
    vignette?: Colour;
    wash?: Colour;
    flash?: Colour;
}

export interface Preset {
    params: Partial<Params>;
    // Per-knob staging curves over strength; knobs without one scale linearly with strength
    curves?: Partial<Record<ParamKey, Curve>>;
    colours?: PresetColours;
    // Colours the pulse knob runs through, one per pulse
    palette?: Colour[];
    // Seconds of each pulse of the palette
    pulseSeconds?: number;
    // 0 flowing organic shapes, 1 folded geometric ones
    patternStyle?: number;
    // Motion speed of the wobble, breathing and drift, 1 by default
    speed?: number;
    // Flashes a second at normal speed, a look may not run it faster than is safe
    flashHz?: number;
    // Knobs that move on their own, returned at full strength and in place of the preset's values for this frame
    animate?: (ctx: AnimationContext) => Partial<Params>;
}

export const rgb = (hex: string): Colour => {
    const value = parseInt(hex.replace("#", ""), 16);

    return [((value >> 16) & 255) / 255, ((value >> 8) & 255) / 255, (value & 255) / 255];
};
