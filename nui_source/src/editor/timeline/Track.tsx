import ContentCopyIcon from "@mui/icons-material/ContentCopy";
import DeleteIcon from "@mui/icons-material/Delete";
import VisibilityIcon from "@mui/icons-material/Visibility";
import VisibilityOffIcon from "@mui/icons-material/VisibilityOff";
import { ButtonBase } from "@mui/material";
import { doseLevel } from "../../looks/motion";
import { customPreset, type LookLayer } from "../../looks/types";
import FxIconButton from "../controls/FxIconButton";
import { useCreator } from "../CreatorContext";
import { presetLabel } from "../lookTools";
import { useTranslation } from "../Translation";
import DoseShape from "./DoseShape";
import { layerColour } from "./layerColour";

const Track = ({ layer, index }: { layer: LookLayer; index: number }) => {
    const T = useTranslation();
    const { selection, dose, isFull, tab, select: selectItem, editLayer, insertLayer, removeLayer } = useCreator();
    const isSelected = tab === "selected" && selection.kind === "layer" && selection.index === index;
    const colour = layerColour(layer, index);

    const select = () => selectItem("layer", index);

    return (
        <>
            <div className={`fx-track-head ${isSelected ? "is-selected" : ""} ${layer.muted ? "is-muted" : ""}`}>
                <ButtonBase className="fx-track-name" onClick={select}>
                    {/* As full as the layer is at this dose */}
                    <i style={{ background: colour, opacity: 0.25 + 0.75 * doseLevel(layer, dose) * layer.strength }} />
                    {layer.preset === customPreset ? T("fx:custom") : presetLabel(layer.preset)}
                </ButtonBase>
                <FxIconButton label={T(layer.muted ? "fx:layer:show" : "fx:layer:hide")} onClick={() => editLayer(index, { muted: layer.muted ? undefined : true })}>
                    {layer.muted ? <VisibilityOffIcon /> : <VisibilityIcon />}
                </FxIconButton>
                <FxIconButton label={T("fx:layer:copy")} disabled={isFull} onClick={() => insertLayer(structuredClone(layer), index + 1)}>
                    <ContentCopyIcon />
                </FxIconButton>
                <FxIconButton label={T("fx:remove")} onClick={() => removeLayer(index)}>
                    <DeleteIcon />
                </FxIconButton>
            </div>
            <DoseShape layer={layer} colour={colour} isSelected={isSelected} onSelect={select} onChange={(next) => editLayer(index, next)} />
        </>
    );
};

export default Track;
