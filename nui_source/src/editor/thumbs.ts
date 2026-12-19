import { createComposer } from "../compose";
import { partsOf, type LivePart } from "../layers";
import type { LookLayer } from "../looks/types";
import { probeVerdict } from "../probe";
import { createRenderer, type Renderer } from "../renderer";
import { paintScene } from "./sampleScene";

// Small live pictures of looks, drawn one after another by a renderer they share: the admin's own view with the look on
// it, or a painted street when the game's picture can't be read. The one under the mouse moves at full speed

export const thumbSize: [number, number] = [240, 135];

export interface Thumb {
    canvas: HTMLCanvasElement;
    layers: LookLayer[];
    hovered: boolean;
}

interface Entry extends Thumb {
    parts: LivePart[];
    drawn: LookLayer[] | undefined;
    composer: ReturnType<typeof createComposer>;
    visible: boolean;
}

// Pictures drawn each frame next to the one under the mouse
const perFrame = 2;

const maxBlink = 0.55;

const entries = new Map<HTMLCanvasElement, Entry>();
const renderers = new Map<boolean, Renderer | null>();
const source = new Map<boolean, HTMLCanvasElement>();
let frameId = 0;
let turn = 0;

// Milliseconds between looks at whether FiveM has handed the thumbnails' renderer the game's picture
const checkGap = 300;
let hasGame = false;
let checkAt = 0;

const observer = new IntersectionObserver((seen) => {
    for (const item of seen) {
        const entry = entries.get(item.target as HTMLCanvasElement);

        if (entry) entry.visible = item.isIntersecting;
    }
});

const rendererFor = (sample: boolean) => {
    if (!renderers.has(sample)) {
        const canvas = document.createElement("canvas");
        const renderer = createRenderer(canvas, { size: thumbSize, sample });

        if (sample) renderer?.uploadGame(paintScene(thumbSize[0] * 2, thumbSize[1] * 2));

        source.set(sample, canvas);
        renderers.set(sample, renderer);
    }

    return renderers.get(sample);
};

// Until the picture is there its texture holds one blue pixel, and it is black on a client that can't read it
const checkGame = (now: number) => {
    if (hasGame || now < checkAt || probeVerdict() !== "picture") return;

    checkAt = now + checkGap;

    const pixels = rendererFor(false)?.readProbe();
    if (!pixels) return;

    for (let i = 0; i < pixels.length; i += 4) {
        const isSeed = pixels[i] === 0 && pixels[i + 1] === 0 && pixels[i + 2] === 255;

        if (!isSeed && pixels[i] + pixels[i + 1] + pixels[i + 2] > 9) hasGame = true;
    }
};

const drawEntry = (entry: Entry, now: number) => {
    const sample = !hasGame || probeVerdict() !== "picture";
    const renderer = rendererFor(sample);
    if (!renderer) return;

    if (entry.drawn !== entry.layers) {
        entry.parts = partsOf(entry.layers, 1, entry.parts);
        entry.drawn = entry.layers;
    }

    const frame = entry.composer.compose(entry.parts, now);

    // The renderer's last frame belongs to another thumbnail, so a trail is shown as a second image
    frame.params.double = Math.min(1, frame.params.double + frame.params.trails * 0.45);
    frame.params.trails = 0;

    // Closed eyes would leave the picture black
    frame.params.blink = Math.min(maxBlink, frame.params.blink);

    renderer.draw(frame, { game: true, fallback: false, probe: null, scale: 1 });
    entry.canvas.getContext("2d")?.drawImage(source.get(sample)!, 0, 0);
};

const tick = (now: number) => {
    frameId = requestAnimationFrame(tick);

    checkGame(now);

    const shown = [...entries.values()].filter((entry) => entry.visible);

    for (const entry of shown) if (entry.hovered) drawEntry(entry, now);

    for (let i = 0; i < Math.min(perFrame, shown.length); i++) {
        turn = (turn + 1) % shown.length;

        if (!shown[turn].hovered) drawEntry(shown[turn], now);
    }
};

export const addThumb = (thumb: Thumb) => {
    entries.set(thumb.canvas, { ...thumb, parts: [], drawn: undefined, composer: createComposer(), visible: false });
    observer.observe(thumb.canvas);

    if (!frameId) frameId = requestAnimationFrame(tick);

    return () => {
        entries.delete(thumb.canvas);
        observer.unobserve(thumb.canvas);

        if (entries.size > 0) return;

        cancelAnimationFrame(frameId);
        frameId = 0;
    };
};

export const updateThumb = (canvas: HTMLCanvasElement, change: Partial<Thumb>) => {
    const entry = entries.get(canvas);

    if (entry) Object.assign(entry, change);
};

// Frees the graphics card once the creator closes
export const dropThumbs = () => {
    for (const canvas of source.values()) canvas.getContext("webgl")?.getExtension("WEBGL_lose_context")?.loseContext();

    hasGame = false;

    renderers.clear();
    source.clear();
};
