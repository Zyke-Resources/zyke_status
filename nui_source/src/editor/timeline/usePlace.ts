import type { RefObject } from "react";

// Doses a dragged point stops at
const snap = 0.01;

export const clamp = (value: number) => Math.min(1, Math.max(0, value));
export const round = (value: number) => Math.round(Math.round(value / snap) * snap * 100) / 100;

// Where the mouse is in a track, 0 to 1 from its left and its top
export const usePlace = (box: RefObject<HTMLElement>) => {
    const rect = () => box.current!.getBoundingClientRect();

    return {
        x: (event: { clientX: number }) => clamp((event.clientX - rect().left) / rect().width),
        y: (event: { clientY: number }) => clamp((event.clientY - rect().top) / rect().height),
    };
};
