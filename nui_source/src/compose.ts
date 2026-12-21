import { hasLayers, liveParts, type Layer, type LivePart, type Part } from "./layers";
import { motionLevel } from "./looks/motion";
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
    // Real seconds since the frame before
    seconds: number;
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

// The preset's values for this frame, with the knobs its animation moves and the share of each a look keeps
const partParams = (part: Part, strength: number): Partial<Params> => {
    const { preset, t, state, random, mix } = part;
    const params = preset.animate ? { ...preset.params, ...preset.animate({ t, state, random, strength }) } : preset.params;
    if (!mix) return params;

    const mixed = { ...params };

    for (const key of paramKeys) {
        const value = mixed[key];

        if (value !== undefined && mix[key] !== undefined) mixed[key] = value * mix[key];
    }

    return mixed;
};

// Effective multiplier for one knob of a preset at the layer's current strength and fade
const knobWeight = (preset: Preset, key: ParamKey, strength: number, fade: number) => {
    const curve = preset.curves?.[key];

    return (curve ? evalCurve(curve, strength) : strength) * fade;
};

// Envelope and colour of the palette pulse now, each pulse rises and falls back to nothing before the next colour
const pulseAt = (part: Part, layer: Layer): [number, Colour] => {
    const { preset, t } = part;
    const given = part.palette ?? layer.palette;
    const palette = given?.length ? given : preset.palette;
    if (!palette?.length) return [1, part.colour ?? layer.colour ?? white];

    const seconds = Math.max(0.5, preset.pulseSeconds ?? 6);
    const index = Math.floor(t / seconds) % palette.length;
    const progress = (t % seconds) / seconds;

    return [Math.sin(progress * Math.PI) ** 2, palette[index]];
};

// Adds parts up frame after frame, with a clock of its own
export const createComposer = () => {
    let clock = 0;
    let lastNow = 0;

    const compose = (live: LivePart[], now: number): Frame => {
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

        for (const { part, layer, strength, fade: layerFade } of live) {
            part.t += dt * part.speed;
            part.seconds += dt;

            if (strength * layerFade <= 0.0005) continue;

            const { preset, state, random } = part;
            const fade = layerFade * motionLevel(part.motion, preset, part.mix?.flash ?? 1, { t: part.t, state, random, strength }, part.seconds);
            const params = partParams(part, strength);
            const colours = preset.colours ?? {};
            const override = part.colour ?? layer.colour;

            for (const key of paramKeys) {
                const value = params[key];

                if (value !== undefined) sums[key] += value * knobWeight(preset, key, strength, fade);
            }

            if (params.pulse) {
                const pulseW = knobWeight(preset, "pulse", strength, fade);
                const [envelope, colour] = pulseAt(part, layer);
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
            vignette.add(part.edge ?? colours.vignette ?? black, vigW);
            wash.add(override ?? colours.wash ?? defaultWash, washW);
            flash.add(override ?? colours.flash ?? white, flashW);

            styleSum += (part.geometry ?? preset.patternStyle ?? 0.5) * patW;
            styleWeight += patW;

            let motion = 0;

            for (const key of motionKeys) motion += Math.abs(params[key] ?? 0) * knobWeight(preset, key, strength, fade);

            speedSum += part.speed * motion;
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
            seconds: dt,
        };
    };

    // Called when drawing stops, so the next start does not jump the clock
    const pause = () => {
        lastNow = 0;
    };

    return { compose, pause };
};

const screen = createComposer();

// The whole screen's frame, and whether any layer is left to draw
export const composeFrame = (now: number) => {
    const frame = screen.compose(liveParts(now), now);

    return { frame, live: hasLayers() };
};

export const pauseClock = screen.pause;
