import { ButtonBase } from "@mui/material";
import { useEffect, useState, type ReactNode } from "react";
import { useTranslation } from "../Translation";

interface FxButtonProps {
    icon?: ReactNode;
    tone?: "grey" | "blue" | "green" | "red" | "orange";
    disabled?: boolean;
    // Asks for a second click first
    confirm?: boolean;
    wide?: boolean;
    onClick: () => void;
    children: ReactNode;
}

// Milliseconds the second click is waited for
const confirmWindow = 4000;

const FxButton = ({ icon, tone = "grey", disabled, confirm, wide, onClick, children }: FxButtonProps) => {
    const T = useTranslation();
    const [isAsking, setIsAsking] = useState(false);

    useEffect(() => {
        if (!isAsking) return;

        const timer = setTimeout(() => setIsAsking(false), confirmWindow);

        return () => clearTimeout(timer);
    }, [isAsking]);

    const click = () => {
        if (confirm && !isAsking) return setIsAsking(true);

        setIsAsking(false);
        onClick();
    };

    return (
        <ButtonBase className={`fx-button fx-tone-${tone} ${wide ? "is-wide" : ""}`} disabled={disabled} onClick={click}>
            {icon}
            <span>{isAsking ? T("fx:confirm") : children}</span>
        </ButtonBase>
    );
};

export default FxButton;
