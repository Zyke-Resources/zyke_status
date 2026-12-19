import { ButtonBase } from "@mui/material";
import { useState, type ReactNode } from "react";
import { useTranslation } from "../Translation";

export interface Choice {
    value: string;
    label: ReactNode;
}

interface ChoiceFieldProps {
    label?: string;
    value: string;
    choices: Choice[];
    // Takes a name that is not in the list
    isOpen?: boolean;
    onChange: (value: string) => void;
}

// A few known values as chips, and a field for any other one
const ChoiceField = ({ label, value, choices, isOpen, onChange }: ChoiceFieldProps) => {
    const T = useTranslation();
    const isKnown = choices.some((choice) => choice.value === value);
    const [isTyping, setIsTyping] = useState(!isKnown);

    return (
        <div className="fx-field">
            {label && <span>{label}</span>}
            <div className="fx-chips">
                {choices.map((choice) => {
                    const isActive = choice.value === value && !(isOpen && isTyping);

                    return (
                        <ButtonBase key={choice.value} aria-pressed={isActive} className={isActive ? "is-active" : ""} onClick={() => (setIsTyping(false), onChange(choice.value))}>
                            {choice.label}
                        </ButtonBase>
                    );
                })}
                {isOpen && (
                    <ButtonBase aria-pressed={isTyping} className={isTyping ? "is-active" : ""} onClick={() => setIsTyping(true)}>
                        {T("fx:other")}
                    </ButtonBase>
                )}
            </div>
            {isOpen && isTyping && <input className="fx-input" value={value} maxLength={80} spellCheck={false} onChange={(event) => onChange(event.target.value.trim())} />}
        </div>
    );
};

export default ChoiceField;
