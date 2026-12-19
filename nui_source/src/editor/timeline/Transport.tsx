import CasinoIcon from "@mui/icons-material/Casino";
import CompareIcon from "@mui/icons-material/Compare";
import DirectionsWalkIcon from "@mui/icons-material/DirectionsWalk";
import LayersClearIcon from "@mui/icons-material/LayersClear";
import PauseIcon from "@mui/icons-material/Pause";
import PlayArrowIcon from "@mui/icons-material/PlayArrow";
import RedoIcon from "@mui/icons-material/Redo";
import UndoIcon from "@mui/icons-material/Undo";
import { useEffect, useState } from "react";
import FxIconButton from "../controls/FxIconButton";
import { useCreator } from "../CreatorContext";
import { preview } from "../engine";
import { showDose } from "../effects/dose";
import { shuffledLayers } from "../lookTools";
import { useTranslation } from "../Translation";
import { useSweep } from "./useSweep";

// Playing the dose up and down, stepping back, and the ways to look at the preview
const Transport = () => {
    const T = useTranslation();
    const { look, dose, canUndo, canRedo, undo, redo, setLayers, select, roam } = useCreator();
    const sweep = useSweep();
    const [isFallback, setIsFallback] = useState(false);
    const [isComparing, setIsComparing] = useState(false);

    useEffect(() => preview.setFallback(isFallback), [isFallback]);

    // Held, not switched: letting go anywhere brings the effect back
    useEffect(() => {
        preview.setCompare(isComparing);

        if (!isComparing) return;

        const release = () => setIsComparing(false);

        window.addEventListener("pointerup", release);

        return () => window.removeEventListener("pointerup", release);
    }, [isComparing]);

    useEffect(
        () => () => {
            preview.setCompare(false);
            preview.setFallback(false);
        },
        [],
    );

    return (
        <div className="fx-transport">
            <FxIconButton label={T(sweep.isPlaying ? "fx:pause" : "fx:play")} active={sweep.isPlaying} onClick={sweep.toggle}>
                {sweep.isPlaying ? <PauseIcon /> : <PlayArrowIcon />}
            </FxIconButton>
            <b className="fx-dose">{look && showDose(look, dose)}</b>
            <span className="fx-gap" />
            <FxIconButton label={T("fx:undo")} disabled={!canUndo} onClick={undo}>
                <UndoIcon />
            </FxIconButton>
            <FxIconButton label={T("fx:redo")} disabled={!canRedo} onClick={redo}>
                <RedoIcon />
            </FxIconButton>
            {look?.kind === "look" && (
                <FxIconButton label={T("fx:shuffle")} onClick={() => (setLayers(shuffledLayers(), `shuffle:${Date.now()}`), select("layer", 0))}>
                    <CasinoIcon />
                </FxIconButton>
            )}
            <span className="fx-gap" />
            <FxIconButton label={T("fx:compare")} active={isComparing} onPointerDown={() => setIsComparing(true)}>
                <CompareIcon />
            </FxIconButton>
            <FxIconButton label={T("fx:fallback")} active={isFallback} onClick={() => setIsFallback(!isFallback)}>
                <LayersClearIcon />
            </FxIconButton>
            <FxIconButton label={T("fx:roam")} end onClick={() => void roam()}>
                <DirectionsWalkIcon />
            </FxIconButton>
        </div>
    );
};

export default Transport;
