import { forceVerdict } from "./probe";
import type { Renderer } from "./renderer";

// Browser preview without the game: a screenshot stands in for the game's picture and the query string adds layers,
// ?img=<url>&layers=lsd:0.8,drunk:0.5&fallback=1
export const runDev = (handle: (message: never) => void, getRenderer: () => Renderer | null | undefined) => {
    const query = new URLSearchParams(location.search);
    const send = handle as (message: object) => void;
    const image = new Image();

    forceVerdict(query.get("fallback") ? "overlay" : "picture", "dev");

    image.onload = () => {
        getRenderer()?.uploadGame(image);

        for (const entry of (query.get("layers") ?? "").split(",").filter(Boolean)) {
            const [preset, strength] = entry.split(":");

            send({ action: "add", id: `dev:${preset}`, preset, strength: Number(strength ?? 1), fadeIn: 0 });
        }
    };

    image.src = query.get("img") ?? "";
    document.body.style.background = `url(${image.src}) center / 100% 100%`;
};
