import type { Frame } from "./compose";
import { createGameTexture, createPlainTexture } from "./gl/gameTexture";
import { bindQuad, createProgram, createTarget, deleteTarget, halfFloatType, type Program, type Target } from "./gl/program";
import { blurSource, cleanSource, downSource, finalSource, noiseSource, pictureSource, probeSource, radialSource } from "./gl/shaders";
import { createTimer } from "./gl/timer";
import { createVariants, type Part, type Variants } from "./gl/variants";
import { hasPicture, needsGame, withoutPicture, type Colour } from "./params";

// The passes of one frame: a copy of the game's picture without holes, small buffers with the noise, the pull towards
// the middle and the blur, then the warped picture, its grade and the overlays straight onto the canvas. Only a look with
// trails needs the picture in a buffer of the full size first, to smear the next frame with. Each pass runs only when a
// knob it draws is set

export interface DrawOptions {
    // The game's picture may be read this frame
    game: boolean;
    // The picture can't be read on this client, its effects are drawn as overlays instead
    fallback: boolean;
    probe: Colour | null;
    // Share of the screen's size the canvas is drawn at, the page stretches it back
    scale: number;
    // Measures what the graphics card takes for the draw
    timed?: boolean;
}

const probeSize = 6;
// Rows of the noise buffer. The noise scales with the screen, so more pixels need no more rows
const noiseRows = 360;
// Seconds between two draws at the rate the trails were tuned at, any other rate leaves trails of the same length
const trailStep = 1 / 90;
// Share of the frame before that the strongest trail keeps in each of those steps
const trailKeep = 0.88;

export interface Renderer {
    draw: (frame: Frame, options: DrawOptions) => void;
    // Milliseconds the graphics card took for a draw since the last call, null without a new one
    cost: () => number | null;
    readProbe: () => Uint8Array;
    release: () => void;
    uploadGame: (source: TexImageSource) => void;
}

export interface RendererOptions {
    // Fixed size in pixels, the whole window without one
    size?: [number, number];
    // A picture of ours in place of the game's
    sample?: boolean;
}

export const createRenderer = (canvas: HTMLCanvasElement, { size, sample }: RendererOptions = {}): Renderer | null => {
    const gl = canvas.getContext("webgl", {
        alpha: true,
        premultipliedAlpha: true,
        antialias: false,
        depth: false,
        stencil: false,
        preserveDrawingBuffer: false,
        powerPreference: "high-performance",
    });
    if (!gl) return null;

    const noiseType = halfFloatType(gl);
    const smallNoise = noiseType === null ? "" : "#define SMALL_NOISE\n";
    const noise = noiseType === null ? null : createProgram(gl, noiseSource);
    // A picture of ours never has holes
    const clean = sample ? null : createProgram(gl, cleanSource);
    const picture = createProgram(gl, smallNoise + pictureSource);
    const down = createProgram(gl, downSource);
    const blur = createProgram(gl, blurSource);
    const final = createVariants(gl, smallNoise + finalSource);
    const radial = createProgram(gl, radialSource);
    const probe = createProgram(gl, probeSource);
    const timer = createTimer(gl);
    // Made for the first look that needs it, it takes the longest of all to compile
    let warpFinal: Variants | null = null;

    bindQuad(gl);
    gl.disable(gl.BLEND);

    const gameTexture = sample ? createPlainTexture(gl) : createGameTexture(gl);
    // What the passes read, the clean copy while a look needs the game's picture
    let gamePic = gameTexture;
    const cleans: [Target | null, Target | null] = [null, null];
    let cleanIndex = 0;
    let hadClean = false;
    const pics: [Target | null, Target | null] = [null, null];
    let picIndex = 0;
    let hadTrails = false;
    let softPic: Target | null = null;
    let pull: Target | null = null;
    let blurA: Target | null = null;
    let blurB: Target | null = null;
    let noiseTarget: Target | null = null;
    let probeTarget: Target | null = null;
    let frameCount = 0;

    const resize = (scale: number) => {
        const ratio = (window.devicePixelRatio || 1) * scale;
        const width = size ? size[0] : Math.max(1, Math.round(window.innerWidth * ratio));
        const height = size ? size[1] : Math.max(1, Math.round(window.innerHeight * ratio));

        if (canvas.width !== width || canvas.height !== height) {
            canvas.width = width;
            canvas.height = height;
        }
    };

    const fit = (target: Target | null, width: number, height: number, type?: number) => {
        if (target && target.width === width && target.height === height) return target;

        deleteTarget(gl, target);

        return createTarget(gl, width, height, type);
    };

    const bindTexture = (unit: number, texture: WebGLTexture, program: Program, name: string) => {
        gl.activeTexture(gl.TEXTURE0 + unit);
        gl.bindTexture(gl.TEXTURE_2D, texture);
        gl.uniform1i(program.uniform(name), unit);
    };

    const drawTo = (target: Target | null, width: number, height: number) => {
        gl.bindFramebuffer(gl.FRAMEBUFFER, target ? target.framebuffer : null);
        gl.viewport(0, 0, width, height);
        gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
    };

    const drawClean = () => {
        if (!clean) return;

        const { width, height } = canvas;
        const prev = cleans[1 - cleanIndex];
        const current = fit(cleans[cleanIndex], width, height);
        const goesOn = hadClean && prev !== null && prev.width === width && prev.height === height;

        cleans[cleanIndex] = current;

        gl.useProgram(clean.program);
        bindTexture(0, gameTexture, clean, "uGame");
        bindTexture(1, goesOn ? prev!.texture : gameTexture, clean, "uPrev");
        gl.uniform1f(clean.uniform("uHasPrev"), goesOn ? 1 : 0);
        drawTo(current, width, height);

        gamePic = current.texture;
        hadClean = true;
        cleanIndex = 1 - cleanIndex;
    };

    // The drift's and the flowing pattern's noise, both in one small buffer
    const drawNoise = (frame: Frame, aspect: number, drift: boolean, veins: boolean) => {
        if (!noise || noiseType === null || (!drift && !veins)) return;

        const height = Math.min(noiseRows, canvas.height);
        const width = Math.max(1, Math.round(height * aspect));

        noiseTarget = fit(noiseTarget, width, height, noiseType);

        gl.useProgram(noise.program);
        gl.uniform2f(noise.uniform("uAspect"), aspect, 1);
        gl.uniform1f(noise.uniform("uTime"), frame.clock);
        gl.uniform1f(noise.uniform("uDrift"), drift ? 1 : 0);
        gl.uniform1f(noise.uniform("uVeins"), veins ? 1 : 0);
        drawTo(noiseTarget, width, height);
    };

    // Any texture will do for a look that reads no noise
    const bindNoise = (program: Program) => {
        if (noise) bindTexture(2, noiseTarget ? noiseTarget.texture : gamePic, program, "uNoise");
    };

    const drawPull = (frame: Frame) => {
        const width = Math.max(1, Math.round(canvas.width / 2));
        const height = Math.max(1, Math.round(canvas.height / 2));

        pull = fit(pull, width, height);

        gl.useProgram(radial.program);
        bindTexture(0, gamePic, radial, "uGame");
        gl.uniform1f(radial.uniform("uRadial"), frame.params.radial);
        drawTo(pull, width, height);
    };

    // What the program in use needs to draw the scene
    const setScene = (program: Program, frame: Frame, aspect: number) => {
        const p = frame.params;
        const u = program.uniform;

        bindTexture(0, gamePic, program, "uGame");
        bindTexture(3, p.radial > 0 && pull ? pull.texture : gamePic, program, "uPull");
        bindNoise(program);
        gl.uniform2f(u("uAspect"), aspect, 1);
        gl.uniform1f(u("uTime"), frame.clock);
        gl.uniform1f(u("uBreathe"), p.breathe);
        gl.uniform1f(u("uWobble"), p.wobble);
        gl.uniform1f(u("uDrift"), p.drift);
        gl.uniform1f(u("uZoom"), p.zoom);
        gl.uniform1f(u("uDouble"), p.double);
        gl.uniform1f(u("uChroma"), p.chroma);
        gl.uniform1f(u("uRadial"), p.radial);
        gl.uniform1f(u("uKaleido"), p.kaleido);
        gl.uniform1f(u("uRows"), canvas.height);
    };

    // The scene with the trail of the frames before it
    const drawTrails = (frame: Frame, aspect: number) => {
        const { width, height } = canvas;
        const prev = pics[1 - picIndex];
        const current = fit(pics[picIndex], width, height);
        const goesOn = hadTrails && prev !== null && prev.width === width && prev.height === height;

        pics[picIndex] = current;

        gl.useProgram(picture.program);
        setScene(picture, frame, aspect);
        bindTexture(1, goesOn ? prev!.texture : gamePic, picture, "uPrev");
        gl.uniform1f(picture.uniform("uTrails"), goesOn ? (frame.params.trails * trailKeep) ** (frame.seconds / trailStep) : 0);
        drawTo(current, width, height);

        hadTrails = true;
        picIndex = 1 - picIndex;

        return current;
    };

    // The scene at half the size, for a blur of a look without trails
    const drawSoft = (frame: Frame, aspect: number) => {
        const width = Math.max(1, Math.round(canvas.width / 2));
        const height = Math.max(1, Math.round(canvas.height / 2));

        softPic = fit(softPic, width, height);

        gl.useProgram(picture.program);
        setScene(picture, frame, aspect);
        bindTexture(1, gamePic, picture, "uPrev");
        gl.uniform1f(picture.uniform("uTrails"), 0);
        drawTo(softPic, width, height);

        return softPic;
    };

    const drawBlur = (source: Target, amount: number) => {
        const width = Math.max(1, Math.round(canvas.width / 4));
        const height = Math.max(1, Math.round(canvas.height / 4));
        const spread = 1 + amount * 2;

        blurA = fit(blurA, width, height);
        blurB = fit(blurB, width, height);

        gl.useProgram(down.program);
        bindTexture(0, source.texture, down, "uSource");
        gl.uniform2f(down.uniform("uTexel"), 0.25 / width, 0.25 / height);
        drawTo(blurA, width, height);

        gl.useProgram(blur.program);
        bindTexture(0, blurA.texture, blur, "uSource");
        gl.uniform2f(blur.uniform("uStep"), spread / width, 0);
        drawTo(blurB, width, height);

        bindTexture(0, blurB.texture, blur, "uSource");
        gl.uniform2f(blur.uniform("uStep"), 0, spread / height);
        drawTo(blurA, width, height);

        return blurA;
    };

    // The parts of the last pass this frame can't do without
    const partsFor = ({ params: p }: Frame, options: DrawOptions) => {
        const parts: Part[] = [];

        if (p.grain > 0) parts.push("GRAIN");
        if (p.snow > 0) parts.push("SNOW");
        if (p.pattern > 0) parts.push("PATTERN");
        if (p.leaks > 0) parts.push("LEAKS");
        if (p.blink > 0.001) parts.push("BLINK");
        if (!options.game || options.probe || p.hue !== 0 || p.hueCycle !== 0) parts.push("REST");

        return parts;
    };

    // Without a source the pass warps the game's picture itself
    const drawFinal = (frame: Frame, options: DrawOptions, source: WebGLTexture | null, blurred: Target | null, aspect: number) => {
        const p = frame.params;
        const variants = source ? final : (warpFinal ??= createVariants(gl, `#define WARPS\n${smallNoise}${finalSource}`));
        const program = variants(partsFor(frame, options));
        const u = program.uniform;

        gl.useProgram(program.program);

        if (source) {
            bindTexture(0, source, program, "uPic");
            bindNoise(program);
        } else {
            setScene(program, frame, aspect);
        }

        bindTexture(1, blurred ? blurred.texture : gamePic, program, "uBlur");
        gl.uniform1f(u("uPicture"), options.game ? 1 : 0);
        gl.uniform1f(u("uBlurAmt"), blurred ? Math.min(1, p.blur * 1.15) : 0);
        gl.uniform2f(u("uAspect"), aspect, 1);
        gl.uniform2f(u("uRes"), canvas.width, canvas.height);
        gl.uniform1f(u("uTime"), frame.clock);
        gl.uniform1f(u("uFrame"), frameCount % 997);
        gl.uniform1f(u("uHue"), p.hue + p.hueCycle * Math.sin(frame.clock * 0.35));
        gl.uniform1f(u("uSat"), p.saturation);
        gl.uniform1f(u("uContrast"), p.contrast);
        gl.uniform1f(u("uBright"), p.brightness);
        gl.uniform1f(u("uTintAmt"), p.tint);
        gl.uniform3fv(u("uTint"), frame.tint);
        gl.uniform1f(u("uPulse"), p.pulse);
        gl.uniform3fv(u("uPulseColour"), frame.pulse);
        gl.uniform1f(u("uWash"), p.wash);
        gl.uniform3fv(u("uWashColour"), frame.wash);
        gl.uniform1f(u("uPattern"), p.pattern);
        gl.uniform1f(u("uPatternStyle"), frame.patternStyle);
        gl.uniform1f(u("uLeaks"), p.leaks);
        gl.uniform1f(u("uGrain"), p.grain);
        gl.uniform1f(u("uSnow"), p.snow);
        gl.uniform1f(u("uVignette"), p.vignette);
        gl.uniform3fv(u("uVigColour"), frame.vignette);
        gl.uniform1f(u("uTunnel"), p.tunnel);
        gl.uniform1f(u("uFlash"), p.flash);
        gl.uniform3fv(u("uFlashColour"), frame.flash);
        gl.uniform1f(u("uBlink"), p.blink);
        gl.uniform1f(u("uBlackout"), p.blackout);
        gl.uniform1f(u("uProbeOn"), options.probe ? 1 : 0);
        gl.uniform3fv(u("uProbeColour"), options.probe ?? [0, 0, 0]);
        gl.uniform4f(
            u("uProbe"),
            1 - (probeSize + 2) / canvas.width,
            1 - (probeSize + 2) / canvas.height,
            1 - 2 / canvas.width,
            1 - 2 / canvas.height,
        );
        drawTo(null, canvas.width, canvas.height);
    };

    return {
        draw: (frame, options) => {
            resize(options.scale);
            frameCount += 1;

            const aspect = canvas.width / canvas.height;
            // A small picture shows the scene even when nothing in the look reads it
            const game = options.game && (!!size || needsGame(frame.params));
            const drawn = options.fallback ? { ...frame, params: withoutPicture(frame.params, frame.clock) } : frame;
            const warps = game && hasPicture(frame.params);
            const trails = warps && frame.params.trails > 0.002;
            const blurs = warps && frame.params.blur > 0.002;
            const timing = options.timed === true && timer.begin();

            if (game) {
                drawClean();
            } else {
                gamePic = gameTexture;
                hadClean = false;
            }

            let source: WebGLTexture | null = warps ? null : gamePic;
            let blurred: Target | null = null;

            drawNoise(frame, aspect, warps && frame.params.drift > 0, drawn.params.pattern > 0 && drawn.patternStyle < 0.99);

            if (warps && frame.params.radial > 0) drawPull(frame);

            if (trails) {
                const pic = drawTrails(frame, aspect);

                source = pic.texture;
                if (blurs) blurred = drawBlur(pic, frame.params.blur);
            } else {
                hadTrails = false;
                if (blurs) blurred = drawBlur(drawSoft(frame, aspect), frame.params.blur);
            }

            drawFinal(drawn, { ...options, game }, source, blurred, aspect);

            if (timing) timer.end();
        },
        cost: timer.read,
        // The probe square's spot and five points spread over the screen, as RGBA bytes
        readProbe: () => {
            const corner = probeSize / 2 + 2;
            const points = new Float32Array([
                1 - corner / canvas.width, 1 - corner / canvas.height,
                0.25, 0.25, 0.75, 0.25, 0.25, 0.75, 0.75, 0.75, 0.5, 0.5,
            ]);

            probeTarget = fit(probeTarget, 6, 1);

            gl.useProgram(probe.program);
            bindTexture(0, gameTexture, probe, "uGame");
            gl.uniform2fv(probe.uniform("uPoints"), points);
            drawTo(probeTarget, 6, 1);

            const pixels = new Uint8Array(6 * 4);

            gl.readPixels(0, 0, 6, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixels);
            gl.bindFramebuffer(gl.FRAMEBUFFER, null);

            return pixels;
        },
        release: () => {
            deleteTarget(gl, cleans[0]);
            deleteTarget(gl, cleans[1]);
            deleteTarget(gl, pics[0]);
            deleteTarget(gl, pics[1]);
            deleteTarget(gl, softPic);
            deleteTarget(gl, pull);
            deleteTarget(gl, blurA);
            deleteTarget(gl, blurB);
            deleteTarget(gl, noiseTarget);
            deleteTarget(gl, probeTarget);

            cleans[0] = null;
            cleans[1] = null;
            gamePic = gameTexture;
            hadClean = false;
            pics[0] = null;
            pics[1] = null;
            softPic = null;
            pull = null;
            blurA = null;
            blurB = null;
            noiseTarget = null;
            probeTarget = null;
            hadTrails = false;

            gl.bindFramebuffer(gl.FRAMEBUFFER, null);
            gl.viewport(0, 0, canvas.width, canvas.height);
            gl.clearColor(0, 0, 0, 0);
            gl.clear(gl.COLOR_BUFFER_BIT);
        },
        uploadGame: (source) => {
            gl.bindTexture(gl.TEXTURE_2D, gameTexture);
            gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, true);
            gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, source);
        },
    };
};
