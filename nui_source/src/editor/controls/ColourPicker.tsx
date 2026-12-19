import { useEffect, useRef, useState, type PointerEvent } from "react";
import { isHex, swatches, toHex, toHsv, type Hsv } from "./colour";

// Saturation and brightness on the square, the hue under it, a hex field and quick colours
const ColourPicker = ({ value, onChange }: { value: string; onChange: (hex: string) => void }) => {
    const [hsv, setHsv] = useState<Hsv>(() => toHsv(value));
    const [text, setText] = useState(value);
    const square = useRef<HTMLDivElement>(null);

    useEffect(() => {
        setText(value);

        // Kept when it already gives this colour, black and grey have no hue of their own
        setHsv((current) => (toHex(current) === value.toLowerCase() ? current : toHsv(value)));
    }, [value]);

    const change = (next: Hsv) => {
        setHsv(next);
        onChange(toHex(next));
    };

    const drag = (event: PointerEvent<HTMLDivElement>) => {
        if (event.type === "pointerdown") event.currentTarget.setPointerCapture(event.pointerId);
        if (!event.buttons || !square.current) return;

        const box = square.current.getBoundingClientRect();
        const share = (point: number, start: number, size: number) => Math.min(1, Math.max(0, (point - start) / size));

        change([hsv[0], share(event.clientX, box.left, box.width), 1 - share(event.clientY, box.top, box.height)]);
    };

    return (
        <div className="fx-picker">
            <div ref={square} className="fx-picker-square" style={{ backgroundColor: toHex([hsv[0], 1, 1]) }} onPointerDown={drag} onPointerMove={drag}>
                <i style={{ left: `${hsv[1] * 100}%`, top: `${(1 - hsv[2]) * 100}%`, background: value }} />
            </div>
            <input type="range" className="fx-picker-hue" min={0} max={0.999} step={0.001} value={hsv[0]} onChange={(event) => change([Number(event.target.value), hsv[1], hsv[2]])} />
            <div className="fx-picker-row">
                <input
                    className="fx-input"
                    value={text}
                    maxLength={7}
                    spellCheck={false}
                    onChange={(event) => {
                        setText(event.target.value);

                        if (isHex(event.target.value)) onChange(event.target.value.toLowerCase());
                    }}
                    onBlur={() => setText(value)}
                />
                {swatches.map((hex) => (
                    <button key={hex} type="button" className="fx-swatch" style={{ background: hex }} aria-label={hex} onClick={() => onChange(hex)} />
                ))}
            </div>
        </div>
    );
};

export default ColourPicker;
