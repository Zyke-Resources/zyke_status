import { useEffect, useRef, useState } from "react";
import type { Doc } from "./effects/types";
import { isSameDoc } from "./lookTools";

const steps = 60;
// Milliseconds within which edits of one control count as one step back, a drag always does however long it takes
const mergeWindow = 700;

// The effect being edited with the steps back and forward
export const useHistory = () => {
    const [doc, setDoc] = useState<Doc>();
    const [past, setPast] = useState<Doc[]>([]);
    const [future, setFuture] = useState<Doc[]>([]);
    const lastEdit = useRef({ key: "", at: 0 });
    // When the mouse button went down, undefined while it is up
    const pressedAt = useRef<number>();

    useEffect(() => {
        const press = () => void (pressedAt.current = Date.now());
        const release = () => void (pressedAt.current = undefined);

        window.addEventListener("pointerdown", press, true);
        window.addEventListener("pointerup", release, true);
        window.addEventListener("pointercancel", release, true);

        return () => {
            window.removeEventListener("pointerdown", press, true);
            window.removeEventListener("pointerup", release, true);
            window.removeEventListener("pointercancel", release, true);
        };
    }, []);

    const start = (next: Doc | undefined) => {
        lastEdit.current = { key: "", at: 0 };

        setDoc(next);
        setPast([]);
        setFuture([]);
    };

    // `key` names the control, so dragging a slider is one step back and not a hundred
    const edit = (next: Doc, key: string) => {
        if (!doc || isSameDoc(doc, next)) return;

        const now = Date.now();
        const { key: lastKey, at } = lastEdit.current;
        const isSameDrag = pressedAt.current !== undefined && at >= pressedAt.current;
        const isSameEdit = lastKey === key && (isSameDrag || now - at < mergeWindow);

        lastEdit.current = { key, at: now };

        if (!isSameEdit) setPast([...past, doc].slice(-steps));

        setFuture([]);
        setDoc(next);
    };

    const step = (from: Doc[], to: Doc[], setFrom: (list: Doc[]) => void, setTo: (list: Doc[]) => void) => {
        const target = from[from.length - 1];
        if (!doc || !target) return;

        lastEdit.current = { key: "", at: 0 };

        setFrom(from.slice(0, -1));
        setTo([...to, doc]);
        setDoc(target);

        return target;
    };

    return {
        doc, start, edit,
        // A save changes the name only, the steps back stay
        replace: setDoc,
        canUndo: past.length > 0,
        canRedo: future.length > 0,
        undo: () => step(past, future, setPast, setFuture),
        redo: () => step(future, past, setFuture, setPast),
    };
};
