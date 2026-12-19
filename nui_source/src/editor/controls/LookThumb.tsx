import { useEffect, useRef } from "react";
import type { LookLayer } from "../../looks/types";
import { addThumb, thumbSize, updateThumb } from "../thumbs";

const LookThumb = ({ layers, hovered }: { layers: LookLayer[]; hovered: boolean }) => {
    const canvas = useRef<HTMLCanvasElement>(null);

    useEffect(() => addThumb({ canvas: canvas.current!, layers, hovered }), []);

    useEffect(() => updateThumb(canvas.current!, { layers, hovered }), [layers, hovered]);

    return <canvas ref={canvas} className="fx-thumb" width={thumbSize[0]} height={thumbSize[1]} />;
};

export default LookThumb;
