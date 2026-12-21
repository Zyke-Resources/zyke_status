import { vertexSource } from "./shaders";

export interface Program {
    program: WebGLProgram;
    uniform: (name: string) => WebGLUniformLocation | null;
}

const compile = (gl: WebGLRenderingContext, type: number, source: string) => {
    const shader = gl.createShader(type)!;

    gl.shaderSource(shader, source);
    gl.compileShader(shader);

    return shader;
};

// Hands the program to the browser to compile, asking for its state before it is done waits for it
export const startProgram = (gl: WebGLRenderingContext, fragmentSource: string) => {
    const program = gl.createProgram()!;

    gl.attachShader(program, compile(gl, gl.VERTEX_SHADER, vertexSource));
    gl.attachShader(program, compile(gl, gl.FRAGMENT_SHADER, fragmentSource));
    gl.bindAttribLocation(program, 0, "aPos");
    gl.linkProgram(program);

    return program;
};

export const finishProgram = (gl: WebGLRenderingContext, program: WebGLProgram): Program => {
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
        const logs = (gl.getAttachedShaders(program) ?? []).map((shader) => gl.getShaderInfoLog(shader));

        throw new Error([...logs, gl.getProgramInfoLog(program)].filter(Boolean).join(" ") || "link");
    }

    const locations = new Map<string, WebGLUniformLocation | null>();

    return {
        program,
        uniform: (name) => {
            if (!locations.has(name)) locations.set(name, gl.getUniformLocation(program, name));

            return locations.get(name)!;
        },
    };
};

export const createProgram = (gl: WebGLRenderingContext, fragmentSource: string) => finishProgram(gl, startProgram(gl, fragmentSource));

// One triangle strip over the whole target, attribute 0
export const bindQuad = (gl: WebGLRenderingContext) => {
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);
    gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
};

export interface Target {
    texture: WebGLTexture;
    framebuffer: WebGLFramebuffer;
    width: number;
    height: number;
}

export const createTarget = (gl: WebGLRenderingContext, width: number, height: number, type: number = gl.UNSIGNED_BYTE): Target => {
    const texture = gl.createTexture()!;

    gl.bindTexture(gl.TEXTURE_2D, texture);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, width, height, 0, gl.RGBA, type, null);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);

    const framebuffer = gl.createFramebuffer()!;

    gl.bindFramebuffer(gl.FRAMEBUFFER, framebuffer);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texture, 0);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);

    return { texture, framebuffer, width, height };
};

export const deleteTarget = (gl: WebGLRenderingContext, target: Target | null) => {
    if (!target) return;

    gl.deleteFramebuffer(target.framebuffer);
    gl.deleteTexture(target.texture);
};

// The type of a buffer that keeps values finer than the 256 steps of a colour, null on a client that can't draw to one
// or smooth it
export const halfFloatType = (gl: WebGLRenderingContext) => {
    const half = gl.getExtension("OES_texture_half_float");
    if (!half || !gl.getExtension("OES_texture_half_float_linear") || !gl.getExtension("EXT_color_buffer_half_float")) return null;

    const target = createTarget(gl, 4, 4, half.HALF_FLOAT_OES);

    gl.bindFramebuffer(gl.FRAMEBUFFER, target.framebuffer);

    const works = gl.checkFramebufferStatus(gl.FRAMEBUFFER) === gl.FRAMEBUFFER_COMPLETE;

    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    deleteTarget(gl, target);

    return works ? half.HALF_FLOAT_OES : null;
};
