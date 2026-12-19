import AddIcon from "@mui/icons-material/Add";
import DeleteIcon from "@mui/icons-material/Delete";
import DirectionsWalkIcon from "@mui/icons-material/DirectionsWalk";
import { ButtonBase } from "@mui/material";
import FxButton from "../controls/FxButton";
import FxIconButton from "../controls/FxIconButton";
import { useCreator } from "../CreatorContext";
import { minDose } from "../CreatorContext";
import { actionGroups, schema } from "../effects/schema";
import ActionFields from "../fields/ActionFields";
import { useTranslation } from "../Translation";
import MixSettingsSection from "./MixSettingsSection";
import ShareSection from "./ShareSection";

// What runs on top while a mix is on. Each kind once, and no damage or message of its own: the settings have those
const types = [...actionGroups.flatMap((group) => group.types).filter((type) => type !== "damage" && type !== "notification"), "screenEffect" as const];

// A mix has no dose of its own, so all of it fits one page without the timeline
const MixPanel = () => {
    const T = useTranslation();
    const { look, edit, editAction, removeActions, roam } = useCreator();
    if (!look?.mix) return null;

    const free = types.filter((type) => !look.actions.some((action) => action.type === type));

    return (
        <div className="fx-page">
            <MixSettingsSection />
            <section className="fx-section">
                <h3>{T("fx:mix:does")}</h3>
                {look.actions.map(({ type, value }, index) => (
                    <div key={type} className="fx-card">
                        <div className="fx-card-head">
                            <i style={{ background: schema[type].colour }} />
                            <b>{T(`fx:action:${type}`)}</b>
                            <FxIconButton label={T("fx:remove")} end onClick={() => removeActions((_, at) => at === index)}>
                                <DeleteIcon />
                            </FxIconButton>
                        </div>
                        <ActionFields type={type} value={value} onChange={(next, key) => editAction(index, { value: next }, key)} />
                    </div>
                ))}
                <div className="fx-chips">
                    {free.map((type) => (
                        <ButtonBase key={type} onClick={() => edit({ ...look, actions: [...look.actions, { type, at: minDose, value: structuredClone(schema[type].start) }] }, `add:${type}`)}>
                            <AddIcon />
                            {T(`fx:action:${type}`)}
                        </ButtonBase>
                    ))}
                </div>
                {look.actions.length > 0 && (
                    <FxButton icon={<DirectionsWalkIcon />} tone="blue" onClick={() => void roam()}>
                        {T("fx:try")}
                    </FxButton>
                )}
            </section>
            <ShareSection />
        </div>
    );
};

export default MixPanel;
