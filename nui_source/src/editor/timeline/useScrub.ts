import { useRef, type PointerEvent } from "react";
import { useCreator } from "../CreatorContext";
import type { usePlace } from "./usePlace";

// Pixels the mouse may slip between press and release and still have tapped
const tapSlip = 4;

// Moves the dose shown to the mouse, for the ruler and every track under it. Empty space follows a drag, and a tap works
// on what stands in a track too, which keeps its drags to itself
export const useScrub = (place: ReturnType<typeof usePlace>) => {
    const { setDose } = useCreator();
    const pressedAt = useRef<number>();

    return {
        onPointerDownCapture: (event: PointerEvent) => {
            pressedAt.current = event.button === 0 ? event.clientX : undefined;
        },
        onPointerDown: (event: PointerEvent) => {
            if (event.button !== 0) return;

            event.currentTarget.setPointerCapture(event.pointerId);
            setDose(place.x(event));
        },
        onPointerMove: (event: PointerEvent) => {
            if (event.currentTarget.hasPointerCapture(event.pointerId)) setDose(place.x(event));
        },
        onPointerUp: (event: PointerEvent) => {
            if (pressedAt.current !== undefined && Math.abs(event.clientX - pressedAt.current) < tapSlip) setDose(place.x(event));

            pressedAt.current = undefined;
        },
    };
};
