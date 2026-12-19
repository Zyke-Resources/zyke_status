import { useEffect, useRef, useState } from "react";
import { useCreator } from "../CreatorContext";

// Seconds from no dose to a full one, and back again
const sweepSeconds = 8;

// Runs the dose up and down, so the whole effect can be watched building and wearing off
export const useSweep = () => {
    const { dose, setDose } = useCreator();
    const [isPlaying, setIsPlaying] = useState(false);
    const current = useRef(dose);
    const direction = useRef(1);

    current.current = dose;

    useEffect(() => {
        if (!isPlaying) return;

        let frame = 0;
        let last = performance.now();

        if (current.current >= 1) setDose((current.current = 0));

        direction.current = 1;

        const tick = (now: number) => {
            const next = current.current + (direction.current * (now - last)) / (sweepSeconds * 1000);

            if (next >= 1) direction.current = -1;
            if (next <= 0) direction.current = 1;

            last = now;
            current.current = Math.min(1, Math.max(0, next));

            setDose(current.current);

            frame = requestAnimationFrame(tick);
        };

        frame = requestAnimationFrame(tick);

        return () => cancelAnimationFrame(frame);
    }, [isPlaying]);

    return { isPlaying, toggle: () => setIsPlaying(!isPlaying) };
};
