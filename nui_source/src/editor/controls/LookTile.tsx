import { ButtonBase } from "@mui/material";
import { useMemo, useState, type ReactNode } from "react";
import type { LookLayer } from "../../looks/types";
import LookThumb from "./LookThumb";

interface LookTileProps {
    title: string;
    sub?: ReactNode;
    layers: LookLayer[];
    disabled?: boolean;
    onHover?: (hovered: boolean) => void;
    onClick: () => void;
}

// A look as a small live picture with its name
const LookTile = ({ title, sub, layers, disabled, onHover, onClick }: LookTileProps) => {
    const [hovered, setHovered] = useState(false);
    const key = JSON.stringify(layers);
    const steady = useMemo(() => layers, [key]);

    const hover = (next: boolean) => {
        setHovered(next);
        onHover?.(next);
    };

    return (
        <ButtonBase className="fx-tile" disabled={disabled} onMouseEnter={() => hover(true)} onMouseLeave={() => hover(false)} onClick={onClick}>
            <LookThumb layers={steady} hovered={hovered} />
            <span className="fx-tile-text">
                <b>{title}</b>
                {sub}
            </span>
        </ButtonBase>
    );
};

export default LookTile;
