import { useEffect, useState } from "react";
import { savedLooks } from "../looks/registry";
import { creatorApi } from "./api";
import type { CreatorEffects } from "./effects/types";

const nothing: CreatorEffects = { statuses: [], mixes: [], palettes: [], poses: [] };

// Everything that can be opened, asked for again whenever another admin or a save changes it
export const useEffects = () => {
    const [looks, setLooks] = useState(savedLooks);
    const [effects, setEffects] = useState(nothing);

    const refresh = async () => {
        const next = await creatorApi.effects().catch(() => nothing);

        setEffects(next);

        return next;
    };

    useEffect(() => {
        const onLooks = () => setLooks(savedLooks());
        const onEffects = () => void refresh();

        onEffects();
        window.addEventListener("looksChanged", onLooks);
        window.addEventListener("statusEffectsChanged", onEffects);

        return () => {
            window.removeEventListener("looksChanged", onLooks);
            window.removeEventListener("statusEffectsChanged", onEffects);
        };
    }, []);

    return { looks, effects, refresh };
};
