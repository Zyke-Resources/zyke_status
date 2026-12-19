import type { LookLayer } from "../../looks/types";
import { presets } from "../../presets";

const spare = ["#4f8bff", "#ff4fd8", "#5dff7a", "#ff9a3c", "#a45cff", "#2fe6ff", "#ffe14a", "#ff6b6b"];

// The layer's own colour on the timeline, or the next of a set
export const layerColour = (layer: LookLayer, index: number) => {
    if (layer.colour && layer.colour !== "#000000") return layer.colour;
    if (layer.palette?.length) return layer.palette[0];

    const own = presets[layer.preset]?.colours;
    const colour = own?.tint ?? own?.wash;

    return colour ? `rgb(${colour.map((part) => Math.round(part * 255)).join()})` : spare[index % spare.length];
};
