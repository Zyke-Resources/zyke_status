import type { Frame } from "./compose";
import { createGameTexture, createPlainTexture } from "./gl/gameTexture";
import { bindQuad, createProgram, createTarget, deleteTarget, type Program, type Target } from "./gl/program";
import { blurSource, downSource, finalSource, pictureSource, probeSource } from "./gl/shaders";
import { hasPicture, needsGame, withoutPicture, type Colour } from "./params";

// The passes of one frame: the game's picture warped into a buffer that also keeps the trail, a quarter size blur of
// it, then the grade and overlays onto the canvas. Each pass runs only when a knob it draws is set

export interface DrawOptions {
    // The game's picture may be read this frame
    game: boolean;
    // The picture can't be read on this client, its effects are drawn as overlays instead
    fallback: boolean;
    probe: Colour | null;
    // Share of the screen's size the picture pass runs at
    scale: number;
}

const probeSize = 6;

export interface Renderer {
    draw: (frame: Frame, options: DrawOptions) => void;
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

    const picture = createProgram(gl, pictureSource);
    const down = createProgram(gl, downSource);
    const blur = createProgram(gl, blurSource);
    const final = createProgram(gl, finalSource);
    const probe = createProgram(gl, probeSource);

    bindQuad(gl);
    gl.disable(gl.BLEND);

    const gameTexture = sample ? createPlainTexture(gl) : createGameTexture(gl);
    const pics: [Target | null, Target | null] = [null, null];
    let picIndex = 0;
    let hadTrails = false;
    let blurA: Target | null = null;
    let blurB: Target | null = null;
    let probeTarget: Target | null = null;
    let frameCount = 0;

    const resize = () => {
        const ratio = window.devicePixelRatio || 1;
        const width = size ? size[0] : Math.max(1, Math.round(window.innerWidth * ratio));
        const height = size ? size[1] : Math.max(1, Math.round(window.innerHeight * ratio));

        if (canvas.width !== width || canvas.height !== height) {
            canvas.width = width;
            canvas.height = height;
        }
    };

    const fit = (target: Target | null, width: number, height: number) => {
        if (target && target.width === width && target.height === height) return target;

        deleteTarget(gl, target);

        return createTarget(gl, width, height);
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

    const drawPicture = (frame: Frame, aspect: number, scale: number) => {
        const p = frame.params;
        const width = Math.max(1, Math.round(canvas.width * scale));
        const height = Math.max(1, Math.round(canvas.height * scale));
        const prev = pics[1 - picIndex];
        const current = fit(pics[picIndex], width, height);
        const trails = hadTrails && p.trails > 0.002 && prev !== null && prev.width === width;

        pics[picIndex] = current;

        gl.useProgram(picture.program);
        bindTexture(0, gameTexture, picture, "uGame");
        bindTexture(1, trails ? prev!.texture : gameTexture, picture, "uPrev");
        gl.uniform2f(picture.uniform("uAspect"), aspect, 1);
        gl.uniform1f(picture.uniform("uTime"), frame.clock);
        gl.uniform1f(picture.uniform("uBreathe"), p.breathe);
        gl.uniform1f(picture.uniform("uWobble"), p.wobble);
        gl.uniform1f(picture.uniform("uDrift"), p.drift);
        gl.uniform1f(picture.uniform("uZoom"), p.zoom);
        gl.uniform1f(picture.uniform("uDouble"), p.double);
        gl.uniform1f(picture.uniform("uChroma"), p.chroma);
        gl.uniform1f(picture.uniform("uRadial"), p.radial);
        gl.uniform1f(picture.uniform("uKaleido"), p.kaleido);
        gl.uniform1f(picture.uniform("uTrails"), p.trails);
        gl.uniform1f(picture.uniform("uHasPrev"), trails ? 1 : 0);
        drawTo(current, width, height);

        hadTrails = p.trails > 0.002;
        picIndex = 1 - picIndex;

        return current;
    };

    const drawBlur = (source: Target, amount: number) => {
        const width = Math.max(1, Math.round(source.width / 4));
        const height = Math.max(1, Math.round(source.height / 4));
        const spread = 1 + amount * 2;

        blurA = fit(blurA, width, height);
        blurB = fit(blurB, width, height);

        gl.useProgram(down.program);
        bindTexture(0, source.texture, down, "uSource");
        gl.uniform2f(down.uniform("uTexel"), 1 / source.width, 1 / source.height);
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

    const drawFinal = (frame: Frame, options: DrawOptions, source: WebGLTexture, blurred: Target | null, aspect: number) => {
        const p = frame.params;
        const u = final.uniform;

        gl.useProgram(final.program);
        bindTexture(0, source, final, "uPic");
        bindTexture(1, blurred ? blurred.texture : source, final, "uBlur");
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
            resize();
            frameCount += 1;

            const aspect = canvas.width / canvas.height;
            // A small picture shows the scene even when nothing in the look reads it
            const game = options.game && (!!size || needsGame(frame.params));
            let source = gameTexture;
            let blurred: Target | null = null;

            if (game && hasPicture(frame.params)) {
                const pic = drawPicture(frame, aspect, options.scale);

                source = pic.texture;
                if (frame.params.blur > 0.002) blurred = drawBlur(pic, frame.params.blur);
            } else {
                hadTrails = false;
            }

            const drawn = options.fallback ? { ...frame, params: withoutPicture(frame.params, frame.clock) } : frame;

            drawFinal(drawn, { ...options, game }, source, blurred, aspect);
        },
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
            deleteTarget(gl, pics[0]);
            deleteTarget(gl, pics[1]);
            deleteTarget(gl, blurA);
            deleteTarget(gl, blurB);
            deleteTarget(gl, probeTarget);

            pics[0] = null;
            pics[1] = null;
            blurA = null;
            blurB = null;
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
