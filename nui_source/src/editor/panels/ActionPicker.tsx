import { ButtonBase } from "@mui/material";
import { useCreator } from "../CreatorContext";
import { actionGroups, hasValue, schema } from "../effects/schema";
import { useTranslation } from "../Translation";

// What an effect can do to the player. A click puts it on the timeline where the line stands
const ActionPicker = () => {
    const T = useTranslation();
    const { look, dose, addAction } = useCreator();
    // At the very top nobody would reach it, so it starts a little below half
    const at = dose >= 1 ? 0.4 : dose;

    return (
        <>
            <p className="fx-hint">{T("fx:actions:hint")}</p>
            {actionGroups.map((group) => (
                <section key={group.id} className="fx-section">
                    <h3>{T(`fx:actions:${group.id}`)}</h3>
                    <div className="fx-actions">
                        {group.types.map((type) => (
                            <ButtonBase key={type} disabled={!hasValue(type) && look?.actions.some((action) => action.type === type && action.to === undefined)} onClick={() => addAction(type, at)}>
                                <i style={{ background: schema[type].colour }} />
                                <span>
                                    <b>{T(`fx:action:${type}`)}</b>
                                    <small>{T(`fx:action:${type}:hint`)}</small>
                                </span>
                            </ButtonBase>
                        ))}
                    </div>
                </section>
            ))}
        </>
    );
};

export default ActionPicker;
