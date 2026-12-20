import ContentCopyIcon from "@mui/icons-material/ContentCopy";
import DeleteIcon from "@mui/icons-material/Delete";
import DirectionsWalkIcon from "@mui/icons-material/DirectionsWalk";
import FxButton from "../controls/FxButton";
import FxSlider from "../controls/FxSlider";
import { minDose, useCreator } from "../CreatorContext";
import { showDose } from "../effects/dose";
import { canTry, hasValue, schema } from "../effects/schema";
import ActionFields from "../fields/ActionFields";
import FxSwitch from "../fields/FxSwitch";
import { useTranslation } from "../Translation";

// The clip picked on the timeline: when it runs and what it does
const ActionPanel = ({ index }: { index: number }) => {
    const T = useTranslation();
    const { look, editAction, insertAction, removeActions, roam } = useCreator();
    const action = look?.actions[index];
    if (!look || !action) return <p className="fx-empty">{T("fx:selected:none")}</p>;

    const { type, at, to, value } = action;
    const format = (dose: number) => showDose(look, dose);
    const isMoment = type === "notification";

    return (
        <div className="fx-page" key={index}>
            <h2 className="fx-title">
                <i style={{ background: schema[type].colour }} />
                {T(`fx:action:${type}`)}
            </h2>
            <p className="fx-hint">{T(`fx:action:${type}:hint`)}</p>
            <section className="fx-section">
                <FxSlider label={T("fx:point:start")} value={at} min={minDose} max={1} format={format} onChange={(next) => editAction(index, { at: next, to: to !== undefined && to <= next ? undefined : to })} />
                {!isMoment && <FxSwitch label={T("fx:ends")} checked={to !== undefined} onChange={(on) => editAction(index, { to: on ? Math.min(0.99, at + 0.2) : undefined })} />}
                {to !== undefined && !isMoment && <FxSlider label={T("fx:point:end")} value={to} min={minDose} max={0.99} format={format} onChange={(next) => editAction(index, { to: Math.max(at + 0.01, next) })} />}
            </section>
            {hasValue(type) && (
                <section className="fx-section">
                    <h3>{T("fx:section:does")}</h3>
                    <ActionFields type={type} value={value} onChange={(next, key) => editAction(index, { value: next }, key)} />
                </section>
            )}
            <div className="fx-row">
                {canTry(type) && (
                    <FxButton icon={<DirectionsWalkIcon />} tone="blue" onClick={() => void roam(action)}>
                        {T("fx:try")}
                    </FxButton>
                )}
                <FxButton icon={<ContentCopyIcon />} onClick={() => insertAction({ ...action, at: Math.min(1, at + 0.1), to: undefined })}>
                    {T("fx:duplicate")}
                </FxButton>
                <FxButton icon={<DeleteIcon />} onClick={() => removeActions((_, at) => at === index)}>
                    {T("fx:remove")}
                </FxButton>
            </div>
        </div>
    );
};

export default ActionPanel;
