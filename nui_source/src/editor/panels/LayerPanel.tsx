import type { DoseWindow, LookLayer } from "../../looks/types";
import { customPreset } from "../../looks/types";
import TimelineIcon from "@mui/icons-material/Timeline";
import ColourRow from "../controls/ColourRow";
import FxButton from "../controls/FxButton";
import FxSlider, { asPercent, asTimes } from "../controls/FxSlider";
import PaletteRow from "../controls/PaletteRow";
import { useCreator } from "../CreatorContext";
import { presetLabel, usesColour, usesEdge, usesPalette, usesPattern } from "../lookTools";
import { useTranslation } from "../Translation";
import KnobSliders from "./KnobSliders";
import MotionSection from "./MotionSection";

// The four points closest to a free shape
const windowOf = ({ points = [], dose }: LookLayer): DoseWindow => {
    const top = Math.max(...points.map(([, level]) => level));
    const full = points.filter(([, level]) => level >= top - 0.01).map(([at]) => at);
    const [last, lastLevel] = points[points.length - 1] ?? [1, 1];

    return full.length > 0 ? [points[0][0], full[0], lastLevel > 0 ? 1 : full[full.length - 1], lastLevel > 0 ? 1 : last] : dose;
};

// Everything about the layer picked on the timeline. Only what its preset has is shown
const LayerPanel = () => {
    const T = useTranslation();
    const { look, selection, editLayer } = useCreator();
    const selected = selection.index;
    const layer = look?.layers[selected];
    if (!layer) return <p className="fx-empty">{T("fx:selected:none")}</p>;

    const set = (change: Partial<LookLayer>) => editLayer(selected, change);
    const hasColours = usesColour(layer) || usesPalette(layer) || usesEdge(layer);

    return (
        <div className="fx-page" key={selected}>
            <h2 className="fx-title">{layer.preset === customPreset ? T("fx:custom") : presetLabel(layer.preset)}</h2>
            <section className="fx-section">
                <FxSlider label={T("fx:strength")} value={layer.strength} min={0} max={1} format={asPercent} onChange={(strength) => set({ strength })} />
                <FxSlider label={T("fx:speed")} value={layer.speed ?? 1} min={0.1} max={3} normal={1} format={asTimes} onChange={(speed) => set({ speed })} />
                {!layer.points && <FxSlider label={T("fx:ease")} value={layer.ease ?? 1} min={0.2} max={2} step={0.05} normal={1} format={asTimes} onChange={(ease) => set({ ease })} />}
                {layer.points && (
                    <FxButton icon={<TimelineIcon />} onClick={() => set({ points: undefined, dose: windowOf(layer) })}>
                        {T("fx:points:simple")}
                    </FxButton>
                )}
                {usesPattern(layer) && <FxSlider label={T("fx:geometry")} value={layer.geometry ?? 0.5} min={0} max={1} format={asPercent} onChange={(geometry) => set({ geometry })} />}
            </section>
            {hasColours && (
                <section className="fx-section">
                    <h3>{T("fx:section:colours")}</h3>
                    {usesColour(layer) && <ColourRow label={T("fx:colour")} value={layer.colour} onChange={(colour) => set({ colour })} />}
                    {usesEdge(layer) && <ColourRow label={T("fx:colour:edge")} value={layer.edge} onChange={(edge) => set({ edge })} />}
                    {usesPalette(layer) && <PaletteRow value={layer.palette} onChange={(palette) => set({ palette })} />}
                </section>
            )}
            <MotionSection motion={layer.motion} onChange={(motion) => set({ motion })} />
            <KnobSliders layer={layer} onChange={(mix) => set({ mix })} />
        </div>
    );
};

export default LayerPanel;
