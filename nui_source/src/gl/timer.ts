interface TimerExtension {
    TIME_ELAPSED_EXT: number;
    QUERY_RESULT_EXT: number;
    QUERY_RESULT_AVAILABLE_EXT: number;
    GPU_DISJOINT_EXT: number;
    createQueryEXT: () => WebGLQuery;
    beginQueryEXT: (target: number, query: WebGLQuery) => void;
    endQueryEXT: (target: number) => void;
    getQueryObjectEXT: (query: WebGLQuery, name: number) => number | boolean;
}

// Measures what the graphics card takes for a draw, one at a time. The answer comes some frames later and nothing waits
// for it. On a client that can't measure, begin always says no
export const createTimer = (gl: WebGLRenderingContext) => {
    const ext = gl.getExtension("EXT_disjoint_timer_query") as TimerExtension | null;
    let query: WebGLQuery | null = null;
    let pending = false;

    return {
        begin: () => {
            if (!ext || pending) return false;

            query ??= ext.createQueryEXT();
            ext.beginQueryEXT(ext.TIME_ELAPSED_EXT, query);
            pending = true;

            return true;
        },
        end: () => ext?.endQueryEXT(ext.TIME_ELAPSED_EXT),
        read: (): number | null => {
            if (!ext || !query || !pending || !ext.getQueryObjectEXT(query, ext.QUERY_RESULT_AVAILABLE_EXT)) return null;

            pending = false;

            // The card changed its clock in between, the time means nothing
            if (gl.getParameter(ext.GPU_DISJOINT_EXT)) return null;

            return Number(ext.getQueryObjectEXT(query, ext.QUERY_RESULT_EXT)) / 1e6;
        },
    };
};
