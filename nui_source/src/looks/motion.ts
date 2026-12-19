import { heartbeat, jitter, swell, wave } from "../presets/animate";
import type { AnimationContext, Preset } from "../presets/types";
import type { DosePoint, LookLayer, Motion } from "./types";

// Most flashes a second a look may show, above three they can set off a seizure
const maxFlashes = 3;

const flashes = (preset: Preset, flash: number) => (preset.params.flash ?? 0) * flash > 0.02;

// The fastest a preset that flashes on its own may run in a look
export const safeSpeed = (preset: Preset, speed: number) => (preset.flashHz ? Math.min(speed, maxFlashes / preset.flashHz) : speed);

// Share of a layer's strength its motion leaves right now. `flash` is how much of the preset's flash the layer keeps
export const motionLevel = (motion: Motion | undefined, preset: Preset, flash: number, ctx: AnimationContext, seconds: number) => {
    if (!motion || motion.kind === "steady") return 1;

    // A heartbeat flashes twice a beat
    const limit = flashes(preset, flash) && motion.kind === "heartbeat" ? maxFlashes / 2 : maxFlashes;
    const rate = Math.min(limit, Math.max(0.05, motion.rate));
    const own = { ...ctx, t: seconds };
    let level = 1;

    if (motion.kind === "pulse") level = wave(seconds, rate);
    if (motion.kind === "heartbeat") level = heartbeat(seconds, rate * 60);
    if (motion.kind === "flicker") level = 0.5 + 0.5 * jitter(own, "motion", rate * 2);

    if (motion.kind === "swell") {
        const beat = 1 / rate;

        level = swell(own, "motion", { gap: [beat * 0.3, beat], rise: [beat * 0.2, beat * 0.4], hold: [beat * 0.1, beat * 0.4], fall: [beat * 0.2, beat * 0.5] });
    }

    return 1 - motion.depth * (1 - level);
};

const pointLevel = (points: DosePoint[], dose: number) => {
    const next = points.findIndex(([at]) => dose <= at);
    if (next < 0) return points[points.length - 1][1];
    if (next === 0) return points[0][1];

    const [from, low] = points[next - 1];
    const [to, high] = points[next];

    return to > from ? low + (high - low) * ((dose - from) / (to - from)) : high;
};

// How far a layer is in at a dose, 0 to 1. The same as GetLayerLevel in effect_manager/visual_doses.lua
export const doseLevel = ({ dose: [start, full, fade, end], ease = 1, points }: Pick<LookLayer, "dose" | "ease" | "points">, dose: number) => {
    if (dose <= 0) return 0;
    if (points?.length) return pointLevel(points, dose);
    if (dose < start) return 0;
    if (dose < full) return ((dose - start) / (full - start)) ** ease;
    if (dose <= fade) return 1;
    if (dose < end) return 1 - (dose - fade) / (end - fade);

    return 0;
};
