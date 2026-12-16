import type { Colour } from "./params";

// Checks whether this client's game picture can be read, once per page and again when a picture that passed turns
// black (DLSS switched on mid-session). While a check runs, the layer draws only overlays
// and a small square in the top right corner that swaps between magenta and green every frame:
// - the square showing up in the picture means the picture already holds our own layer (GTA V Enhanced), and every
//   picture effect would feed back into itself
// - a picture that stays black means DLSS
// - the blue seed pixel means FiveM never handed the picture over
// Each of them leaves this player on the overlays. A black picture is checked again later, in case the screen was
// only faded out at the time

export type Verdict = "unknown" | "picture" | "overlay";

export interface ProbeResult {
    verdict: Verdict;
    reason: string;
}

const magenta: Colour = [1, 0, 1];
const green: Colour = [0, 1, 0];
const frames = 14;
const blackRetrySeconds = 20;
const blackTries = 3;
// A picture that passed is sampled this often while effects read it, and this many black samples in a row check it again
const watchGap = 750;
const watchBlackSamples = 3;

let verdict: Verdict = "unknown";
let reason = "";
let seen = 0;
let magentaHits = 0;
let greenHits = 0;
let blackFrames = 0;
let seedFrames = 0;
let blackRounds = 0;
let retryAt = 0;
let watchAt = 0;
let watchBlack = 0;

const near = (pixels: Uint8Array, offset: number, colour: Colour) =>
    Math.abs(pixels[offset] - colour[0] * 255) < 48 &&
    Math.abs(pixels[offset + 1] - colour[1] * 255) < 48 &&
    Math.abs(pixels[offset + 2] - colour[2] * 255) < 48;

const allBlack = (pixels: Uint8Array) => {
    for (let i = 0; i < pixels.length; i += 4) {
        if (pixels[i] + pixels[i + 1] + pixels[i + 2] > 9) return false;
    }

    return true;
};

export const probeVerdict = () => verdict;

// The square's colour for this frame while a check runs, null when none is due
export const probeColour = (now: number): Colour | null => {
    if (verdict === "picture") return null;
    if (verdict === "overlay" && (retryAt === 0 || now < retryAt)) return null;

    if (verdict === "overlay") {
        verdict = "unknown";
        retryAt = 0;
    }

    return seen % 2 === 0 ? magenta : green;
};

// Reads what the picture held this frame, returns the result once the check is done
export const probeObserve = (pixels: Uint8Array, now: number): ProbeResult | null => {
    seen += 1;

    if (near(pixels, 0, magenta)) magentaHits += 1;
    if (near(pixels, 0, green)) greenHits += 1;

    let black = true;
    let seed = true;

    for (let i = 0; i < pixels.length; i += 4) {
        if (pixels[i] + pixels[i + 1] + pixels[i + 2] > 9) black = false;
        if (pixels[i] !== 0 || pixels[i + 1] !== 0 || pixels[i + 2] !== 255) seed = false;
    }

    if (black) blackFrames += 1;
    if (seed) seedFrames += 1;
    if (seen < frames) return null;

    if (magentaHits >= 2 && greenHits >= 2) {
        verdict = "overlay";
        reason = "feedback";
    } else if (seedFrames >= frames - 2) {
        verdict = "overlay";
        reason = "no picture";
    } else if (blackFrames >= frames - 2) {
        verdict = "overlay";
        reason = "black";
        blackRounds += 1;
        retryAt = blackRounds < blackTries ? now + blackRetrySeconds * 1000 : 0;
    } else {
        verdict = "picture";
        reason = "ok";
        blackRounds = 0;
    }

    seen = 0;
    magentaHits = 0;
    greenHits = 0;
    blackFrames = 0;
    seedFrames = 0;

    return { verdict, reason };
};

// Whether a picture that passed is due a sample this frame
export const watchDue = (now: number) => verdict === "picture" && now >= watchAt;

// Samples a picture that passed, a lasting black one starts the check again so its effects don't cover the screen in
// black
export const watchObserve = (pixels: Uint8Array, now: number) => {
    watchAt = now + watchGap;
    watchBlack = allBlack(pixels) ? watchBlack + 1 : 0;

    if (watchBlack < watchBlackSamples) return;

    watchBlack = 0;
    verdict = "unknown";
};

// For the dev page and the forced fallback
export const forceVerdict = (forced: Verdict, why: string) => {
    verdict = forced;
    reason = why;
    retryAt = 0;
};

export const probeReason = () => reason;
