import { useEffect, useState } from "react";

interface NumberFieldProps {
    label?: string;
    value: number;
    min: number;
    max: number;
    unit?: string;
    onChange: (value: number) => void;
}

const show = (value: number) => String(value >= 10 ? Math.round(value * 10) / 10 : Math.round(value * 100) / 100);

// A typed number. Half a number while typing is fine, the last good one stays until the field is left
const NumberField = ({ label, value, min, max, unit, onChange }: NumberFieldProps) => {
    const [text, setText] = useState(show(value));
    const [isEditing, setIsEditing] = useState(false);

    useEffect(() => {
        if (!isEditing) setText(show(value));
    }, [value, isEditing]);

    const change = (next: string) => {
        setText(next);

        const number = Number(next.replace(",", "."));
        if (next.trim() !== "" && Number.isFinite(number)) onChange(Math.min(max, Math.max(min, number)));
    };

    return (
        <label className="fx-number">
            {label && <span>{label}</span>}
            <span className="fx-number-box">
                <input className="fx-input" inputMode="decimal" value={text} onFocus={() => setIsEditing(true)} onBlur={() => setIsEditing(false)} onChange={(event) => change(event.target.value)} />
                {unit && <small>{unit}</small>}
            </span>
        </label>
    );
};

export default NumberField;
