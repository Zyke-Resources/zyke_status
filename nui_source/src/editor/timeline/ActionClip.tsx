import { useRef, type PointerEvent } from "react";
import { minDose, useCreator } from "../CreatorContext";
import { showDose } from "../effects/dose";
import { schema } from "../effects/schema";
import { summaryOf } from "../effects/summary";
import type { EffectAction } from "../effects/types";
import { useStrings, useTranslation } from "../Translation";
import { round, type usePlace } from "./usePlace";

type Grip = "start" | "body" | "end";

interface ActionClipProps {
    action: EffectAction;
    index: number;
    // Where the next one of its kind takes over, 1 without one
    next: number;
    place: ReturnType<typeof usePlace>;
}

// One thing the effect does, from the dose it starts at. Its body moves it, its edges change where it starts and ends
const ActionClip = ({ action, index, next, place }: ActionClipProps) => {
    const T = useTranslation();
    const strings = useStrings();
    const { look, tab, selection, select, editAction } = useCreator();
    const drag = useRef<{ from: number; at: number; end: number; hasEnd: boolean; grip: Grip }>();
    const { type, at, to } = action;
    const isMoment = type === "notification";
    const end = Math.max(at, Math.min(next, isMoment ? 1 : (to ?? 1)));
    const isSelected = tab === "selected" && selection.kind === "action" && selection.index === index;

    const grab = (grip: Grip) => (event: PointerEvent<Element>) => {
        event.stopPropagation();
        event.currentTarget.setPointerCapture(event.pointerId);
        drag.current = { from: place.x(event), at, end: to ?? end, hasEnd: to !== undefined, grip };
        select("action", index);
    };

    const move = (event: PointerEvent) => {
        if (!drag.current || !event.buttons) return;

        event.stopPropagation();

        const { from, at: oldAt, end: oldEnd, hasEnd, grip } = drag.current;
        const shift = place.x(event) - from;
        if (Math.abs(shift) < 0.003) return;

        const start = Math.min(1, Math.max(minDose, round(oldAt + shift)));

        // Let go at the next one or the top it has no end of its own
        if (grip === "end") {
            const stop = Math.max(at + minDose, round(oldEnd + shift));

            return editAction(index, { to: stop >= Math.min(next, 1) ? undefined : stop }, "drag");
        }

        if (grip === "start") return editAction(index, { at: hasEnd ? Math.min(start, oldEnd - minDose) : start }, "drag");

        const stop = hasEnd ? round(oldEnd + start - oldAt) : 1;

        editAction(index, { at: start, to: stop < 1 ? stop : undefined }, "drag");
    };

    const summary = summaryOf(action, T, strings);
    const grips = { onPointerMove: move };

    return (
        <div
            className={`fx-clip ${isSelected ? "is-selected" : ""} ${isMoment ? "is-moment" : ""} ${to !== undefined ? "has-end" : ""}`}
            style={{ left: `min(${at * 100}%, 100% - 0.8rem)`, width: `${(end - at) * 100}%`, "--clip": schema[type].colour } as React.CSSProperties}
            title={`${showDose(look!, at)}  ${summary}`}
            onPointerDown={grab("body")}
            {...grips}
        >
            <span>{summary}</span>
            <i className="is-start" onPointerDown={grab("start")} {...grips} />
            {!isMoment && <i className="is-end" onPointerDown={grab("end")} {...grips} />}
        </div>
    );
};

export default ActionClip;
