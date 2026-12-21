// Every knob the shader passes read. A preset gives a value for each knob it uses at full strength, the compositor
// scales those by each layer's strength and adds the layers together within the caps below

export type Colour = [number, number, number];

export interface Params {
    // Picture effects, they read the game's picture
    blur: number;
    radial: number;
    zoom: number;
    breathe: number;
    wobble: number;
    drift: number;
    double: number;
    chroma: number;
    kaleido: number;
    trails: number;
    // Turns of the colour wheel, hueCycle is how far the hue swings back and forth
    hue: number;
    hueCycle: number;
    saturation: number;
    contrast: number;
    brightness: number;
    tint: number;
    // Overlays, drawn over the game picture or on their own when the picture can't be read
    vignette: number;
    tunnel: number;
    wash: number;
    pulse: number;
    pattern: number;
    snow: number;
    grain: number;
    leaks: number;
    flash: number;
    blink: number;
    blackout: number;
}

export type ParamKey = keyof Params;

export const paramKeys: ParamKey[] = [
    "blur", "radial", "zoom", "breathe", "wobble", "drift", "double", "chroma", "kaleido", "trails",
    "hue", "hueCycle", "saturation", "contrast", "brightness", "tint",
    "vignette", "tunnel", "wash", "pulse", "pattern", "snow", "grain", "leaks", "flash", "blink", "blackout",
];

export const pictureKeys: ParamKey[] = [
    "blur", "radial", "zoom", "breathe", "wobble", "drift", "double", "chroma", "kaleido", "trails",
];

// Lowest and highest sum of each knob over all layers, the hue wraps instead
const caps: Record<ParamKey, [number, number]> = {
    blur: [0, 1],
    radial: [0, 0.85],
    zoom: [-0.6, 1],
    breathe: [0, 1],
    wobble: [0, 1],
    drift: [0, 1],
    double: [0, 1],
    chroma: [0, 1],
    kaleido: [0, 0.85],
    trails: [0, 0.9],
    hue: [-1e9, 1e9],
    hueCycle: [-1, 1],
    saturation: [-1, 1.2],
    contrast: [-0.6, 0.7],
    brightness: [-0.7, 0.6],
    tint: [0, 0.85],
    vignette: [0, 1],
    tunnel: [0, 1],
    wash: [0, 0.75],
    pulse: [0, 0.85],
    pattern: [0, 0.85],
    snow: [0, 0.7],
    grain: [0, 0.7],
    leaks: [0, 0.9],
    flash: [0, 1],
    blink: [0, 1],
    blackout: [0, 1],
};

export const zeroParams = (): Params => {
    const params = {} as Params;

    for (const key of paramKeys) params[key] = 0;

    return params;
};

// Linear up to 70 % of the cap, then eased towards it, so one layer keeps its value and a pile of them stops short of
// a broken picture
const ease = (value: number, cap: number) => {
    if (cap <= 0) return 0;

    const knee = cap * 0.7;
    if (value <= knee) return value;

    const room = cap - knee;

    return knee + room * (1 - Math.exp(-(value - knee) / room));
};

// Knobs that have to reach their end: a blackout is black and a noir look has no colour left
const hardKeys: ParamKey[] = ["blackout", "flash", "blink"];

export const capParam = (key: ParamKey, value: number) => {
    const [low, high] = caps[key];

    if (hardKeys.includes(key)) return Math.min(high, value);
    if (key === "saturation" && value < 0) return Math.max(low, value);

    return value >= 0 ? ease(value, high) : -ease(-value, -low);
};

// Knobs that grade or light up the game's picture, drawn as see-through washes when the picture can't be read
const gradeKeys: ParamKey[] = [
    "hue", "hueCycle", "saturation", "contrast", "brightness", "tint", "wash", "pulse", "pattern", "snow", "grain", "leaks",
];

const isSet = (value: number) => Math.abs(value) > 0.002;

// Warps, blurs or trails, which need the picture drawn into a buffer first
export const hasPicture = (params: Params) => pictureKeys.some((key) => isSet(params[key]));

// Anything that reads the game's picture, grading included
export const needsGame = (params: Params) => hasPicture(params) || gradeKeys.some((key) => isSet(params[key]));

// Overlays with lines or dots a small canvas would soften. A picture that can't be read adds some of its own, see
// withoutPicture
const fineKeys: ParamKey[] = ["pattern", "snow", "grain"];
const fineStandIns: ParamKey[] = ["kaleido", "drift", "breathe", "wobble", "chroma"];

export const hasFineDetail = (params: Params, fallback: boolean) =>
    fineKeys.some((key) => isSet(params[key])) || (fallback && fineStandIns.some((key) => isSet(params[key])));

// Stand-ins for a player whose picture can't be read: what would have warped, blurred or smeared the world becomes
// a soft closing edge, patterns, light and static instead
export const withoutPicture = (params: Params, clock: number): Params => {
    const p = { ...params };
    // The stand-ins swell and ebb, a still edge would go unnoticed
    const sway = 0.75 + 0.25 * Math.sin(clock * 1.7);
    const add = (key: ParamKey, value: number) => {
        p[key] = capParam(key, p[key] + value);
    };

    add("vignette", sway * (0.8 * p.blur + 0.7 * p.radial + 0.6 * p.double + 0.6 * p.wobble + 0.6 * Math.abs(p.zoom)));
    add("pattern", 0.7 * p.kaleido + 0.4 * p.drift + 0.3 * p.breathe + 0.35 * p.wobble);
    add("leaks", sway * (0.4 * p.trails + 0.35 * p.double));
    add("grain", 0.5 * p.chroma);
    add("wash", 0.35 * p.blur);

    return p;
};
