import { useRef, type PointerEvent } from "react";
import { doseLevel } from "../../looks/motion";
import type { DosePoint, DoseWindow, LookLayer } from "../../looks/types";
import { useCreator } from "../CreatorContext";
import { useTranslation } from "../Translation";
import { clamp, round, usePlace } from "./usePlace";
import { useScrub } from "./useScrub";

interface DoseShapeProps {
    layer: LookLayer;
    colour: string;
    isSelected: boolean;
    onSelect: () => void;
    onChange: (change: Pick<LookLayer, "dose" | "points">) => void;
}

const names = ["start", "full", "fade", "end"];

// Doses the bent way up to full is drawn at
const bends = [0.06, 0.15, 0.3, 0.5, 0.75];

// Moves one point, the ones it meets go along
const movePoint = (dose: DoseWindow, index: number, to: number): DoseWindow =>
    dose.map((value, at) => (at === index ? to : at < index ? Math.min(value, to) : Math.max(value, to))) as DoseWindow;

const outline = (layer: LookLayer, y: (level: number) => number) => {
    const { dose, points } = layer;
    if (points) return [[points[0][0], 100], ...points.map(([at, level]) => [at, y(level)]), [points[points.length - 1][0], y(points[points.length - 1][1])], [1, y(points[points.length - 1][1])], [1, 100]];

    const [start, full, fade, end] = dose;
    const way = (layer.ease ?? 1) === 1 ? [] : bends.map((share) => start + (full - start) * share).map((at) => [at, y(doseLevel(layer, at))]);

    return [[start, 100], ...way, [full, y(1)], [fade, y(1)], [end, 100], ...(end >= 1 && fade >= 1 ? [[1, 100]] : [])];
};

// How a layer comes in, stays and goes over the dose. Its points drag on their own, the shape itself as a whole
const DoseShape = ({ layer, colour, isSelected, onSelect, onChange }: DoseShapeProps) => {
    const T = useTranslation();
    const { dose: now } = useCreator();
    const box = useRef<HTMLDivElement>(null);
    const place = usePlace(box);
    const scrub = useScrub(place);
    const drag = useRef<{ from: number; dose: DoseWindow; points?: DosePoint[]; point?: number }>();
    const { dose, strength, points } = layer;
    const scale = 92 * Math.max(0.12, strength);
    const y = (level: number) => 100 - scale * level;

    const grab = (point?: number) => (event: PointerEvent<Element>) => {
        event.stopPropagation();
        event.currentTarget.setPointerCapture(event.pointerId);
        drag.current = { from: place.x(event), dose, points, point };
        onSelect();
    };

    const move = (event: PointerEvent) => {
        if (!drag.current || !event.buttons) return;

        const { from, dose: old, points: oldPoints, point } = drag.current;
        const at = place.x(event);
        if (point === undefined && Math.abs(at - from) < 0.003) return;

        if (oldPoints) {
            if (point !== undefined) {
                const low = oldPoints[point - 1]?.[0] ?? 0;
                const high = oldPoints[point + 1]?.[0] ?? 1;
                const level = round(clamp((100 - place.y(event) * 100) / scale));

                return onChange({ dose: old, points: oldPoints.map((entry, index) => (index === point ? [Math.min(high, Math.max(low, round(at))), level] : entry)) });
            }

            const shift = Math.max(-oldPoints[0][0], Math.min(1 - oldPoints[oldPoints.length - 1][0], at - from));

            return onChange({ dose: old, points: oldPoints.map(([x, level]) => [clamp(round(x + shift)), level]) });
        }

        if (point !== undefined) return onChange({ dose: movePoint(old, point, round(at)) });

        // A layer that stays to the top has its last points past the edge, so it only moves its start
        const shift = Math.max(-old[0], Math.min(1 - old[3], at - from));

        onChange({ dose: old.map((value) => clamp(round(value + shift))) as DoseWindow });
    };

    const handles = points
        ? points.map(([at, level]) => ({ at, top: y(level), isLow: level < 0.05, label: `${Math.round(at * 100)}%: ${Math.round(level * 100)}%` }))
        : dose.map((at, index) => ({ at, top: index === 0 || index === 3 ? 100 : y(1), isLow: index === 0 || index === 3, label: `${T(`fx:point:${names[index]}`)}: ${Math.round(at * 100)}%` }));

    return (
        <div ref={box} className={`fx-track ${isSelected ? "is-selected" : ""} ${layer.muted ? "is-muted" : ""}`} {...scrub}>
            <svg viewBox="0 0 100 100" preserveAspectRatio="none">
                <polygon points={outline(layer, y).map(([x, height]) => `${x * 100},${height}`).join(" ")} style={{ fill: colour, stroke: colour }} onPointerDown={grab()} onPointerMove={move} />
            </svg>
            {handles.map(({ at, top, isLow, label }, index) => (
                <button key={index} type="button" className={`fx-point ${isLow ? "is-low" : ""}`} style={{ left: `${at * 100}%`, top: `${top}%`, background: colour }} aria-label={label} title={label} onPointerDown={grab(index)} onPointerMove={move} />
            ))}
            <i className="fx-playhead is-line" style={{ left: `${now * 100}%` }} />
        </div>
    );
};

export default DoseShape;
