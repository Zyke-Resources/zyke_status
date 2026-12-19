import type { CSSProperties } from "react";
import ResetButton from "./ResetButton";

interface FxSliderProps {
    label: string;
    value: number;
    min: number;
    max: number;
    step?: number;
    // Shows a reset once the value is another
    normal?: number;
    format: (value: number) => string;
    onChange: (value: number) => void;
}

export const asPercent = (value: number) => `${Math.round(value * 100)}%`;
export const asTimes = (value: number) => `${value.toFixed(2)}×`;

const FxSlider = ({ label, value, min, max, step = 0.01, normal, format, onChange }: FxSliderProps) => {
    const at = (point: number) => ((Math.min(max, Math.max(min, point)) - min) / (max - min)) * 100;
    // The bar starts where the value does nothing, in the middle for one that goes both ways
    const origin = min < 0 ? at(0) : 0;
    const style = { "--from": `${Math.min(origin, at(value))}%`, "--to": `${Math.max(origin, at(value))}%` } as CSSProperties;

    return (
        <label className="fx-slider">
            <span className="fx-slider-head">
                <span>{label}</span>
                <span className="fx-slider-value">
                    {normal !== undefined && <ResetButton visible={Math.abs(value - normal) > 0.001} onClick={() => onChange(normal)} />}
                    {format(value)}
                </span>
            </span>
            <input type="range" min={min} max={max} step={step} value={value} style={style} onChange={(event) => onChange(Number(event.target.value))} />
        </label>
    );
};

export default FxSlider;
