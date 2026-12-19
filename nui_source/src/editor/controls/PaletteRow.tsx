import AddIcon from "@mui/icons-material/Add";
import DeleteIcon from "@mui/icons-material/Delete";
import { useState } from "react";
import { useTranslation } from "../Translation";
import ColourPicker from "./ColourPicker";
import { swatches } from "./colour";

const maxColours = 8;

// The colours a pulse runs through, in order. An empty list leaves the preset its own
const PaletteRow = ({ value = [], onChange }: { value?: string[]; onChange: (palette: string[] | undefined) => void }) => {
    const T = useTranslation();
    const [open, setOpen] = useState<number>();
    const picked = open !== undefined ? value[open] : undefined;

    const add = () => {
        setOpen(value.length);
        onChange([...value, swatches[(value.length * 3) % 8]]);
    };

    const remove = () => {
        const left = value.filter((_, at) => at !== open);

        setOpen(undefined);
        onChange(left.length > 0 ? left : undefined);
    };

    return (
        <div className="fx-colour">
            <div className="fx-colour-head">
                <span>{T("fx:palette")}</span>
            </div>
            <div className="fx-palette">
                {value.map((hex, at) => (
                    <button key={at} type="button" className={`fx-chip-colour ${open === at ? "is-open" : ""}`} style={{ background: hex }} aria-label={hex} onClick={() => setOpen(open === at ? undefined : at)} />
                ))}
                {value.length < maxColours && (
                    <button type="button" className="fx-chip-colour is-add" aria-label={T("fx:palette:add")} onClick={add}>
                        <AddIcon />
                    </button>
                )}
                {picked && (
                    <button type="button" className="fx-link fx-link-red" onClick={remove}>
                        <DeleteIcon />
                        {T("fx:remove")}
                    </button>
                )}
            </div>
            {picked && <ColourPicker key={open} value={picked} onChange={(hex) => onChange(value.map((old, at) => (at === open ? hex : old)))} />}
        </div>
    );
};

export default PaletteRow;
