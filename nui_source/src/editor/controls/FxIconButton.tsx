import { ButtonBase } from "@mui/material";
import type { PointerEventHandler, ReactNode } from "react";

interface FxIconButtonProps {
    label: string;
    active?: boolean;
    disabled?: boolean;
    // The label opens to the left, for a button near the screen's right edge
    end?: boolean;
    onClick?: () => void;
    onPointerDown?: PointerEventHandler;
    children: ReactNode;
}

const FxIconButton = ({ label, active, disabled, end, onClick, onPointerDown, children }: FxIconButtonProps) => (
    <span className={`fx-tip ${end ? "is-end" : ""}`} data-tip={label}>
        <ButtonBase className={`fx-icon-button ${active ? "is-active" : ""}`} aria-label={label} aria-pressed={active} disabled={disabled} onClick={onClick} onPointerDown={onPointerDown}>
            {children}
        </ButtonBase>
    </span>
);

export default FxIconButton;
