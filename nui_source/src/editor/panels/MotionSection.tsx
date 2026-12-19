import { ButtonBase } from "@mui/material";
import type { Motion, MotionKind } from "../../looks/types";
import FxSlider, { asPercent } from "../controls/FxSlider";
import { useTranslation } from "../Translation";

const kinds: MotionKind[] = ["steady", "pulse", "heartbeat", "flicker", "swell"];

// One beat of each motion, drawn in a 40 by 16 box
const shapes: Record<MotionKind, string> = {
    steady: "M0 5H40",
    pulse: "M0 13C7 13 7 3 13 3S20 13 26 13S33 3 40 3",
    heartbeat: "M0 12H7L10 2L14 13L18 6L21 12H40",
    flicker: "M0 9L4 3L8 12L12 6L16 13L20 4L24 10L28 2L32 12L36 7L40 11",
    swell: "M0 13H12C19 13 19 3 25 3S31 13 40 13",
};

const start: Record<MotionKind, number> = { steady: 1, pulse: 0.5, heartbeat: 1.2, flicker: 2, swell: 0.3 };

// A rhythm for the whole layer, over the preset's own animation
const MotionSection = ({ motion, onChange }: { motion?: Motion; onChange: (motion: Motion | undefined) => void }) => {
    const T = useTranslation();
    const kind = motion?.kind ?? "steady";

    return (
        <section className="fx-section">
            <h3>{T("fx:section:motion")}</h3>
            <div className="fx-motions">
                {kinds.map((entry) => (
                    <ButtonBase key={entry} className={entry === kind ? "is-active" : ""} onClick={() => onChange(entry === "steady" ? undefined : { kind: entry, rate: start[entry], depth: motion?.depth ?? 0.7 })}>
                        <svg viewBox="-1 0 42 16" aria-hidden="true">
                            <path d={shapes[entry]} />
                        </svg>
                        {T(`fx:motion:${entry}`)}
                    </ButtonBase>
                ))}
            </div>
            {motion && (
                <>
                    <FxSlider label={T("fx:motion:rate")} value={motion.rate} min={0.05} max={3} step={0.05} format={(rate) => T("fx:motion:perSecond", [rate.toFixed(2)])} onChange={(rate) => onChange({ ...motion, rate })} />
                    <FxSlider label={T("fx:motion:depth")} value={motion.depth} min={0} max={1} format={asPercent} onChange={(depth) => onChange({ ...motion, depth })} />
                </>
            )}
        </section>
    );
};

export default MotionSection;
