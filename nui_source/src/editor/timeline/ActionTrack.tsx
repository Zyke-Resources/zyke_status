import AddIcon from "@mui/icons-material/Add";
import DeleteIcon from "@mui/icons-material/Delete";
import { ButtonBase } from "@mui/material";
import { useRef } from "react";
import FxIconButton from "../controls/FxIconButton";
import { useCreator } from "../CreatorContext";
import { schema } from "../effects/schema";
import type { ActionType } from "../effects/types";
import { useTranslation } from "../Translation";
import ActionClip from "./ActionClip";
import { usePlace } from "./usePlace";
import { useScrub } from "./useScrub";

// Everything of one kind the effect does, each clip until the next takes over. A double-click adds one there
const ActionTrack = ({ type }: { type: ActionType }) => {
    const T = useTranslation();
    const { look, dose, selection, tab, addAction, removeActions, select } = useCreator();
    const box = useRef<HTMLDivElement>(null);
    const place = usePlace(box);
    const scrub = useScrub(place);
    const clips = (look?.actions ?? []).map((action, index) => ({ action, index })).filter(({ action }) => action.type === type).sort((a, b) => a.action.at - b.action.at);
    const isSelected = tab === "selected" && selection.kind === "action" && look?.actions[selection.index]?.type === type;
    const active = [...clips].reverse().find(({ action }) => action.at <= dose && (action.to === undefined || dose < action.to));

    return (
        <>
            <div className={`fx-track-head ${isSelected ? "is-selected" : ""}`}>
                <ButtonBase className="fx-track-name" onClick={() => select("action", (active ?? clips[0]).index)}>
                    <i style={{ background: schema[type].colour, opacity: active ? 1 : 0.25 }} />
                    {T(`fx:action:${type}`)}
                </ButtonBase>
                <FxIconButton label={T("fx:clip:add")} onClick={() => addAction(type, dose)}>
                    <AddIcon />
                </FxIconButton>
                <FxIconButton label={T("fx:clip:removeAll")} onClick={() => removeActions((action) => action.type === type)}>
                    <DeleteIcon />
                </FxIconButton>
            </div>
            <div ref={box} className={`fx-track ${isSelected ? "is-selected" : ""}`} onDoubleClick={(event) => event.target === event.currentTarget && addAction(type, place.x(event))} {...scrub}>
                {clips.map(({ action, index }, order) => (
                    <ActionClip key={index} action={action} index={index} next={clips[order + 1]?.action.at ?? 1} place={place} />
                ))}
                <i className="fx-playhead is-line" style={{ left: `${dose * 100}%` }} />
            </div>
        </>
    );
};

export default ActionTrack;
