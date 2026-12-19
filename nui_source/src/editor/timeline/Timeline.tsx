import { ButtonBase } from "@mui/material";
import { useRef } from "react";
import AddIcon from "@mui/icons-material/Add";
import { useCreator } from "../CreatorContext";
import { doseKey, shownDose } from "../effects/dose";
import { schema } from "../effects/schema";
import type { ActionType } from "../effects/types";
import { useTranslation } from "../Translation";
import ActionTrack from "./ActionTrack";
import Track from "./Track";
import Transport from "./Transport";
import { usePlace } from "./usePlace";
import { useScrub } from "./useScrub";

const marks = [0, 0.25, 0.5, 0.75, 1];
const types = Object.keys(schema) as ActionType[];

// All of an effect over the dose: what it does to the player on top, what it draws on the screen under it. The line is
// the dose shown now
const Timeline = () => {
    const T = useTranslation();
    const { look, dose, setTab } = useCreator();
    const ruler = useRef<HTMLDivElement>(null);
    const scrub = useScrub(usePlace(ruler));
    if (!look) return null;

    const label = T(doseKey(look));
    const overdose = look.settings?.overdose;
    const rows = types.filter((type) => look.actions.some((action) => action.type === type));

    return (
        <section className="fx-timeline" aria-label={label}>
            <Transport />
            <div className="fx-tracks">
                <div className="fx-track-head is-ruler">{label}</div>
                <div ref={ruler} className="fx-ruler" {...scrub}>
                    {marks.map((mark) => (
                        <span key={mark} style={{ left: `${mark * 100}%` }}>
                            {shownDose(look, mark)}%
                        </span>
                    ))}
                    {overdose && <i className="fx-overdose" style={{ left: `${overdose.at}%` }} title={`${T("fx:section:overdose")}: ${overdose.at}%`} />}
                    <i className="fx-playhead" style={{ left: `${dose * 100}%` }} />
                </div>
                {rows.map((type) => (
                    <ActionTrack key={type} type={type} />
                ))}
                {rows.length > 0 && look.layers.length > 0 && <hr />}
                {look.layers.map((layer, index) => (
                    <Track key={index} layer={layer} index={index} />
                ))}
            </div>
            <ButtonBase className="fx-add-track" onClick={() => setTab("add")}>
                <AddIcon />
                {T(look.kind === "look" ? "fx:add" : "fx:tab:add")}
            </ButtonBase>
        </section>
    );
};

export default Timeline;
