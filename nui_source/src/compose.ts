import { liveLayers, type Layer } from "./layers";
import { capParam, paramKeys, zeroParams, type Colour, type ParamKey, type Params } from "./params";
import { evalCurve } from "./presets/curves";
import type { Preset } from "./presets/types";

// Adds the live layers together into the values one frame is drawn with

export interface Frame {
    params: Params;
    tint: Colour;
    vignette: Colour;
    wash: Colour;
    flash: Colour;
    pulse: Colour;
    patternStyle: number;
    // Seconds of animation, run at the layers' average speed
    clock: number;
    live: boolean;
}

const black: Colour = [0, 0, 0];
const white: Colour = [1, 1, 1];
const defaultTint: Colour = [1, 1, 1];
const defaultWash: Colour = [1, 0.85, 0.9];

// Knobs the clock drives, a layer without them has no say in its speed
const motionKeys: ParamKey[] = ["breathe", "wobble", "drift", "double", "kaleido", "hueCycle", "pattern", "leaks"];

class ColourSum {
    private sum: Colour = [0, 0, 0];
    private weight = 0;

    add(colour: Colour, weight: number) {
        if (weight <= 0) return;

        this.sum[0] += colour[0] * weight;
        this.sum[1] += colour[1] * weight;
        this.sum[2] += colour[2] * weight;
        this.weight += weight;
    }

    result(fallback: Colour): Colour {
        if (this.weight <= 0) return fallback;

        return [this.sum[0] / this.weight, this.sum[1] / this.weight, this.sum[2] / this.weight];
    }
}

let clock = 0;
let lastNow = 0;

// The preset's values for this frame, with the knobs its animation moves
const layerParams = (layer: Layer, strength: number): Partial<Params> => {
    const { preset, t, state, random } = layer;
    if (!preset.animate) return preset.params;

    return { ...preset.params, ...preset.animate({ t, state, random, strength }) };
};

// Effective multiplier for one knob of a preset at the layer's current strength and fade
const knobWeight = (preset: Preset, key: ParamKey, strength: number, fade: number) => {
    const curve = preset.curves?.[key];

    return (curve ? evalCurve(curve, strength) : strength) * fade;
};

// Envelope and colour of the palette pulse now, each pulse rises and falls back to nothing before the next colour
const pulseAt = (layer: Layer): [number, Colour] => {
    const { preset, t } = layer;
    const palette = layer.palette?.length ? layer.palette : preset.palette;
    if (!palette?.length) return [1, layer.colour ?? white];

    const seconds = Math.max(0.5, preset.pulseSeconds ?? 6);
    const index = Math.floor(t / seconds) % palette.length;
    const progress = (t % seconds) / seconds;

    return [Math.sin(progress * Math.PI) ** 2, palette[index]];
};

export const composeFrame = (now: number): Frame => {
    const live = liveLayers(now);
    const dt = lastNow > 0 ? Math.min(0.1, (now - lastNow) / 1000) : 0;
    const sums = zeroParams();
    const tint = new ColourSum();
    const vignette = new ColourSum();
    const wash = new ColourSum();
    const flash = new ColourSum();
    const pulse = new ColourSum();
    let styleSum = 0;
    let styleWeight = 0;
    let speedSum = 0;
    let speedWeight = 0;

    for (const { layer, strength, fade } of live) {
        layer.t += dt * layer.speed;

        if (strength * fade <= 0.0005) continue;

        const preset = layer.preset;
        const params = layerParams(layer, strength);
        const colours = preset.colours ?? {};
        const override = layer.colour;

        for (const key of paramKeys) {
            const value = params[key];

            if (value !== undefined) sums[key] += value * knobWeight(preset, key, strength, fade);
        }

        if (params.pulse) {
            const pulseW = knobWeight(preset, "pulse", strength, fade);
            const [envelope, colour] = pulseAt(layer);
            const amount = params.pulse * pulseW * envelope;

            sums.pulse += amount - params.pulse * pulseW;
            pulse.add(colour, amount);
        }

        const tintW = (params.tint ?? 0) * knobWeight(preset, "tint", strength, fade);
        const vigW = (params.vignette ?? 0) * knobWeight(preset, "vignette", strength, fade)
            + (params.tunnel ?? 0) * knobWeight(preset, "tunnel", strength, fade);
        const washW = (params.wash ?? 0) * knobWeight(preset, "wash", strength, fade);
        const flashW = (params.flash ?? 0) * knobWeight(preset, "flash", strength, fade);
        const patW = (params.pattern ?? 0) * knobWeight(preset, "pattern", strength, fade);

        tint.add(override ?? colours.tint ?? defaultTint, tintW);
        vignette.add(colours.vignette ?? black, vigW);
        wash.add(override ?? colours.wash ?? defaultWash, washW);
        flash.add(override ?? colours.flash ?? white, flashW);

        styleSum += (preset.patternStyle ?? 0.5) * patW;
        styleWeight += patW;

        let motion = 0;

        for (const key of motionKeys) motion += Math.abs(params[key] ?? 0) * knobWeight(preset, key, strength, fade);

        speedSum += layer.speed * motion;
        speedWeight += motion;
    }

    const capped = zeroParams();

    for (const key of paramKeys) capped[key] = capParam(key, sums[key]);

    const speed = speedWeight > 0 ? speedSum / speedWeight : 1;

    lastNow = now;
    clock += dt * speed;

    return {
        params: capped,
        tint: tint.result(defaultTint),
        vignette: vignette.result(black),
        wash: wash.result(defaultWash),
        flash: flash.result(white),
        pulse: pulse.result(white),
        patternStyle: styleWeight > 0 ? styleSum / styleWeight : 0.5,
        clock,
        live: live.length > 0,
    };
};

// Called when drawing stops, so the next start does not jump the clock
export const pauseClock = () => {
    lastNow = 0;
};
