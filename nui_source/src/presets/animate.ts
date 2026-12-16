import type { AnimationContext } from "./types";

const smooth = (x: number) => {
    const t = Math.min(1, Math.max(0, x));

    return t * t * (3 - 2 * t);
};

const pick = (range: [number, number], random: () => number) => range[0] + (range[1] - range[0]) * random();

// A double beat, lub-dub, 0 to 1
export const heartbeat = (t: number, bpm: number) => {
    const phase = ((t * bpm) / 60) % 1;
    const beat = (at: number, width: number) => Math.exp(-((phase - at) ** 2) / (2 * width * width));

    return Math.min(1, beat(0.08, 0.06) + 0.6 * beat(0.27, 0.07));
};

// 0 to 1 and back, `hz` times a second
export const wave = (t: number, hz: number) => 0.5 + 0.5 * Math.sin(t * hz * Math.PI * 2);

export interface SwellTiming {
    gap: [number, number];
    rise: [number, number];
    hold: [number, number];
    fall: [number, number];
}

// Swells that come now and then: a quiet gap, then up, held and back down, all times in seconds picked from ranges
export const swell = (ctx: AnimationContext, key: string, timing: SwellTiming) => {
    const { state, random, t } = ctx;
    const start = `${key}Start`;
    const rise = `${key}Rise`;
    const hold = `${key}Hold`;
    const fall = `${key}Fall`;

    const plan = (from: number) => {
        state[start] = from + pick(timing.gap, random);
        state[rise] = pick(timing.rise, random);
        state[hold] = pick(timing.hold, random);
        state[fall] = pick(timing.fall, random);
    };

    if (state[start] === undefined) plan(t - pick(timing.gap, random) * 0.6);

    if (t > state[start] + state[rise] + state[hold] + state[fall]) plan(t);

    const x = t - state[start];
    if (x < 0) return 0;
    if (x < state[rise]) return smooth(x / state[rise]);
    if (x < state[rise] + state[hold]) return 1;

    return 1 - smooth((x - state[rise] - state[hold]) / state[fall]);
};

// Smooth random wander between -1 and 1, `hz` new targets a second
export const jitter = (ctx: AnimationContext, key: string, hz: number) => {
    const { state, random, t } = ctx;
    const step = Math.floor(t * hz);

    if (state[`${key}Step`] !== step) {
        state[`${key}From`] = state[`${key}To`] ?? 0;
        state[`${key}To`] = random() * 2 - 1;
        state[`${key}Step`] = step;
    }

    const progress = smooth(t * hz - step);

    return state[`${key}From`] + (state[`${key}To`] - state[`${key}From`]) * progress;
};

// Eyelids that close for a moment now and then, heavier and longer when `heavy` is near 1
export const eyelids = (ctx: AnimationContext, gap: [number, number], heavy: number) =>
    swell(ctx, "blink", {
        gap,
        rise: [0.12 + heavy * 0.5, 0.2 + heavy * 0.8],
        hold: [0.05 + heavy * 0.4, 0.15 + heavy * 1.4],
        fall: [0.15 + heavy * 0.3, 0.25 + heavy * 0.6],
    });

// Strength-paced drowsy nods: rarer and lighter around mid strength, frequent and heavy near peak
export const nods = (ctx: AnimationContext, gap: [number, number], heavy: number) => {
    const s = Math.min(1, Math.max(0, ctx.strength));
    const pace = 1.45 - 0.6 * s;
    const h = heavy * (0.4 + 0.6 * s);

    return eyelids(ctx, [gap[0] * pace, gap[1] * pace], h);
};

// Lids that hang a little from the first dose, then nod shut now and then once the strength passes `nodFrom`
export const heavyLids = (ctx: AnimationContext, nodFrom: number, gap: [number, number], heavy: number) => {
    const s = Math.min(1, Math.max(0, ctx.strength));
    const droop = 0.06 + 0.1 * s;
    const nodding = smooth((s - nodFrom) / 0.2);

    return droop + (1 - droop) * nodding * nods(ctx, gap, heavy);
};

// Short bursts of rapid horizontal eye oscillation (MDMA eye-wiggles, PCP nystagmus)
export const nystagmus = (ctx: AnimationContext, gap: [number, number]) => {
    const burst = swell(ctx, "nystagmus", {
        gap,
        rise: [0.12, 0.22],
        hold: [0.3, 0.75],
        fall: [0.18, 0.3],
    });
    if (burst <= 0.001) return 0;

    return burst * (0.55 + 0.45 * wave(ctx.t, 7.5));
};

// Front-loaded head-rush surge: hits hard in the first second, then tapers with a light secondary throb
export const rushSurge = (t: number) => {
    const rise = smooth(t / 0.32);
    const decay = Math.exp(-Math.max(0, t - 0.45) * 0.42);
    const tail = 0.22 * wave(t, 1.35) * Math.exp(-t * 0.32);

    return Math.min(1, rise * decay + rise * tail);
};
