import RestartAltIcon from "@mui/icons-material/RestartAlt";
import { useState } from "react";
import { useTranslation } from "../Translation";
import ColourPicker from "./ColourPicker";

interface ColourRowProps {
    label: string;
    // Without one the preset's own colour is drawn
    value?: string;
    onChange: (hex: string | undefined) => void;
}

const ColourRow = ({ label, value, onChange }: ColourRowProps) => {
    const T = useTranslation();
    const [isOpen, setIsOpen] = useState(false);

    return (
        <div className="fx-colour">
            <div className="fx-colour-head">
                <span>{label}</span>
                {value && (
                    <button type="button" className="fx-link" onClick={() => (setIsOpen(false), onChange(undefined))}>
                        <RestartAltIcon />
                        {T("fx:colour:reset")}
                    </button>
                )}
                <button type="button" className={`fx-chip-colour ${value ? "" : "is-empty"}`} aria-label={label} style={{ background: value }} onClick={() => setIsOpen(!isOpen)} />
            </div>
            {isOpen && <ColourPicker value={value ?? "#ff4fd8"} onChange={onChange} />}
        </div>
    );
};

export default ColourRow;
