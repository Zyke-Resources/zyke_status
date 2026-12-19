import { useEffect } from "react";
import type { LookLayer } from "../looks/types";
import { useCreator } from "./CreatorContext";
import type { EffectAction } from "./effects/types";

// A copied clip or layer, kept while the page lives so it can go into another effect
let copied: { action?: EffectAction; layer?: LookLayer } = {};

const isTyping = () => ["INPUT", "TEXTAREA", "SELECT"].includes(document.activeElement?.tagName ?? "") && (document.activeElement as HTMLInputElement).type !== "range";

export const useShortcuts = (onEscape: () => void) => {
    const { look, selection, tab, dose, undo, redo, insertAction, insertLayer, removeActions, removeLayer } = useCreator();

    useEffect(() => {
        const isPicked = tab === "selected";
        const action = isPicked && selection.kind === "action" ? look?.actions[selection.index] : undefined;
        const layer = isPicked && selection.kind === "layer" ? look?.layers[selection.index] : undefined;

        const paste = () => {
            if (copied.action && look?.kind === "status") insertAction({ ...copied.action, at: Math.max(0.01, dose), to: undefined });
            if (copied.layer && look && look.kind !== "mix") insertLayer(structuredClone(copied.layer), look.layers.length);
        };

        const onKey = (event: KeyboardEvent) => {
            if (event.key === "Escape") return onEscape();
            if (isTyping()) return;

            if (event.key === "Delete") {
                if (action) removeActions((_, index) => index === selection.index);
                if (layer) removeLayer(selection.index);
            }

            if (!event.ctrlKey) return;

            const key = event.key.toLowerCase();

            if (key === "z" && !event.shiftKey) undo();
            if (key === "y" || (key === "z" && event.shiftKey)) redo();
            if (key === "c" && (action || layer)) copied = { action, layer };
            if (key === "v") paste();
        };

        window.addEventListener("keydown", onKey);

        return () => window.removeEventListener("keydown", onKey);
    });
};
