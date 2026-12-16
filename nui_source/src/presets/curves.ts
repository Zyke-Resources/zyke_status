// Per-knob staging curves over a layer's strength (0 to 1), so low amounts look like an early stage of the high
// rather than a fainter copy of its peak

export interface Curve {
    // Strength where the knob begins to enter (default 0)
    from?: number;
    // Strength where it reaches full value (default 1)
    to?: number;
    // Exponent on the 0..1 ramp (> 1 enters late, < 1 enters early)
    power?: number;
    // When set, ramps quickly from 0 to `floor` over a narrow band past `from`, then eases to 1 at `to`
    // Used by knobs like eyelids that should stay off at low strength and close deeply once active
    floor?: number;
    // When set, the curve rises to 1 at `to` and falls back to 0 by `fallTo`
    fallTo?: number;
}

const smooth = (x: number) => {
    const t = Math.min(1, Math.max(0, x));

    return t * t * (3 - 2 * t);
};

// Enters at `from` and reaches 1 at `to`, with optional curvature
export const ramp = (from: number, to = 1, power = 1): Curve => ({ from, to, power });

// Enters immediately and plateaus early (good for crisp clarity or saturation at low doses)
export const early = (to = 0.6): Curve => ({ from: 0, to, power: 0.75 });

// Stays 0 below `from`, then opens smoothly to `floor` and reaches 1 at `to`
export const gate = (from: number, floor = 0.9, to = 0.9): Curve => ({ from, to, floor });

// Peaks in the middle and fades out again at higher strengths (e.g. low-dose clarity giving way to nausea)
export const bell = (from: number, peak: number, fallTo: number): Curve => ({ from, to: peak, fallTo });

export const evalCurve = (curve: Curve, strength: number): number => {
    const s = Math.min(1, Math.max(0, strength));
    const from = curve.from ?? 0;
    const to = curve.to ?? 1;

    if (s <= from) return 0;

    if (curve.fallTo !== undefined && s > to) {
        const span = Math.max(0.001, curve.fallTo - to);

        return 1 - smooth((s - to) / span);
    }

    if (curve.floor !== undefined) {
        const knee = Math.min(to, from + 0.07);
        if (s < knee) return curve.floor * smooth((s - from) / Math.max(0.001, knee - from));

        const span = Math.max(0.001, to - knee);

        return curve.floor + (1 - curve.floor) * Math.min(1, (s - knee) / span);
    }

    const span = Math.max(0.001, to - from);
    const t = Math.min(1, (s - from) / span);
    const power = curve.power ?? 1;

    return power === 1 ? t : Math.pow(t, power);
};
