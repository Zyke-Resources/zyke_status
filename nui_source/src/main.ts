import { composeFrame, pauseClock } from "./compose";
import { hear, stopHeard, turnHeard, type Heard } from "./hear";
import { addLayer, clearLayers, hasLayers, refreshLayers, removeLayer, setLayer, type LayerInput } from "./layers";
import { setDraft, setLooks, setStatusLooks } from "./looks/registry";
import type { Look } from "./looks/types";
import { post } from "./nui";
import { needsGame } from "./params";
import { forceVerdict, probeColour, probeObserve, probeVerdict, watchDue, watchObserve } from "./probe";
import { presetNames } from "./presets";
import { createRenderer, type Renderer } from "./renderer";

// The visual layer: one canvas over the game that draws every active layer, and nothing at all while none is active

interface Setup {
    gamePicture: boolean | "auto";
    pictureScale: number;
}

type Message =
    | { action: "hello" }
    | ({ action: "add" } & LayerInput)
    | ({ action: "set" } & Partial<LayerInput> & { id: string })
    | { action: "remove"; id: string; fadeOut?: number }
    | { action: "clear"; fadeOut?: number }
    | ({ action: "setup" } & Setup)
    | { action: "hide"; hidden: boolean }
    | { action: "looks"; looks: Look[] }
    | { action: "statusLooks"; looks: Look[] }
    | { action: "statusEffectsChanged" }
    | { action: "testLook"; name: string; look: Look }
    | ({ action: "hear" } & Heard)
    | { action: "turnHeard"; angle: number }
    | { action: "stopHeard" }
    | { action: "openCreator" }
    | { action: "closeCreator" };

// Least milliseconds between two draws. The page runs at the monitor's refresh rate, often far above the game's, and
// every draw costs the graphics card the same. Overlays without the game's picture move slowly and need fewer
const PICTURE_GAP = 6.4;
const OVERLAY_GAP = 13;

const canvas = document.getElementById("layer") as HTMLCanvasElement;
const setup: Setup = { gamePicture: "auto", pictureScale: 1 };
let hidden = false;
// The creator draws the fallback on request, and has the picture checked before a layer needs it
let creatorOpen = false;
let forcedFallback = false;
let renderer: Renderer | null | undefined;
let running = false;
let frameId = 0;
let drawnAt = 0;
let drawGap = 0;

const getRenderer = () => {
    if (renderer === undefined) {
        try {
            renderer = createRenderer(canvas);
        } catch (error) {
            renderer = null;
            post("visualsMode", { picture: false, reason: `webgl: ${String(error)}` });
        }
    }

    return renderer;
};

const stop = () => {
    if (!running) return;

    running = false;
    cancelAnimationFrame(frameId);
    renderer?.release();
    pauseClock();
    canvas.style.display = "none";
};

const tick = (frameAt: number) => {
    if (!running) return;

    if (frameAt - drawnAt < drawGap) {
        frameId = requestAnimationFrame(tick);

        return;
    }

    drawnAt = frameAt;

    const now = performance.now();
    const { frame, live } = composeFrame(now);
    const gl = getRenderer();

    if (!live || !gl) {
        stop();

        return;
    }

    const unchecked = creatorOpen && probeVerdict() === "unknown";
    const wantsGame = setup.gamePicture !== false && !forcedFallback && (unchecked || needsGame(frame.params));
    drawGap = wantsGame ? PICTURE_GAP : OVERLAY_GAP;

    const probe = wantsGame ? probeColour(now) : null;
    const game = wantsGame && !probe && probeVerdict() === "picture";

    const fallback = forcedFallback || setup.gamePicture === false || probeVerdict() === "overlay";

    gl.draw(frame, { game, fallback, probe, scale: setup.pictureScale });

    if (probe) {
        const result = probeObserve(gl.readProbe(), now);

        if (result) post("visualsMode", { picture: result.verdict === "picture", reason: result.reason });
    }

    if (game && watchDue(now)) watchObserve(gl.readProbe(), now);

    frameId = requestAnimationFrame(tick);
};

const start = () => {
    if (running || hidden || !hasLayers()) return;

    running = true;
    canvas.style.display = "block";
    frameId = requestAnimationFrame(tick);
};

// Once on load and again when Lua asks, whichever of the two came up last
const sayReady = () => post("visualsReady", { presets: presetNames() });

const openCreator = async () => {
    creatorOpen = true;

    const creator = await import("./editor/mount");

    if (!creatorOpen) return;

    creator.openCreator({
        refresh: () => {
            refreshLayers(performance.now());
            start();
        },
        handle: (message: object) => handle(message as Message),
        setFallback: (forced: boolean) => {
            forcedFallback = forced;
        },
    });
};

const closeCreator = async () => {
    creatorOpen = false;
    forcedFallback = false;

    (await import("./editor/mount")).closeCreator();
};

const handle = (message: Message) => {
    const now = performance.now();

    switch (message.action) {
        case "hello":
            sayReady();

            return;
        case "hear":
            void hear(message);

            return;
        case "turnHeard":
            turnHeard(message.angle);

            return;
        case "stopHeard":
            stopHeard();

            return;
        case "add":
            if (!addLayer(message, now)) post("visualsUnknown", { id: message.id, preset: message.preset });
            break;
        case "set":
            setLayer(message, now);
            break;
        case "remove":
            removeLayer(message.id, message.fadeOut, now);
            break;
        case "clear":
            clearLayers(message.fadeOut ?? 0, now);
            break;
        case "setup":
            setup.gamePicture = message.gamePicture;
            setup.pictureScale = Math.min(1, Math.max(0.25, message.pictureScale || 1));

            if (setup.gamePicture === false) forceVerdict("overlay", "config");
            break;
        case "hide":
            hidden = message.hidden;
            break;
        case "looks":
            setLooks(message.looks);
            refreshLayers(now);
            window.dispatchEvent(new Event("looksChanged"));
            break;
        case "statusLooks":
            setStatusLooks(message.looks);
            refreshLayers(now);
            break;
        case "statusEffectsChanged":
            window.dispatchEvent(new Event("statusEffectsChanged"));

            return;
        case "testLook":
            setDraft(message.name, message.look);
            refreshLayers(now);
            break;
        case "openCreator":
            void openCreator();
            break;
        case "closeCreator":
            void closeCreator();
            break;
    }

    if (hidden) stop();
    else start();
};

window.addEventListener("message", (event: MessageEvent<Message>) => {
    if (!event.data || typeof event.data !== "object" || !("action" in event.data)) return;

    handle(event.data);
});

canvas.addEventListener("webglcontextlost", (event) => {
    event.preventDefault();
    stop();
    renderer = undefined;
});

canvas.addEventListener("webglcontextrestored", () => start());

if (import.meta.env.DEV) void import("./dev").then((dev) => dev.runDev(handle, getRenderer));

sayReady();
