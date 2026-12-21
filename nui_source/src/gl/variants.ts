import { createProgram, finishProgram, startProgram, type Program } from "./program";

// Parts of the last pass a look may do without. REST is everything rare: the hue, the probe square and the overlays of a
// client without the picture
// Switched off with a uniform they still cost as much as switched on, Direct3D works them out and throws them away.
// Leaving their code out makes the pass up to twice as fast
export type Part = "GRAIN" | "SNOW" | "PATTERN" | "LEAKS" | "BLINK" | "REST";

export type Variants = (parts: Part[]) => Program;

const everyPart: Part[] = ["GRAIN", "SNOW", "PATTERN", "LEAKS", "BLINK", "REST"];

// The shader made for just the parts a frame uses. The browser compiles each one on the side, until it is ready the
// whole shader draws the same picture
export const createVariants = (gl: WebGLRenderingContext, source: string): Variants => {
    const sourceWith = (parts: Part[]) => parts.map((part) => `#define ${part}\n`).join("") + source;
    const whole = createProgram(gl, sourceWith(everyPart));
    const parallel = gl.getExtension("KHR_parallel_shader_compile");
    const ready = new Map<string, Program>();
    const compiling = new Map<string, WebGLProgram>();

    return (parts) => {
        // Without the extension a new variant would hold the page up while it compiles
        if (!parallel || parts.length === everyPart.length) return whole;

        const key = parts.join();
        const known = ready.get(key);
        if (known) return known;

        const started = compiling.get(key);

        if (!started) {
            compiling.set(key, startProgram(gl, sourceWith(parts)));
        } else if (gl.getProgramParameter(started, parallel.COMPLETION_STATUS_KHR)) {
            const program = gl.getProgramParameter(started, gl.LINK_STATUS) ? finishProgram(gl, started) : whole;

            ready.set(key, program);

            return program;
        }

        return whole;
    };
};
