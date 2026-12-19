import { schema } from "../effects/schema";
import type { ActionType, ActionValue } from "../effects/types";
import ActionField from "./ActionField";
import ReactionFields from "./ReactionFields";

interface ActionFieldsProps {
    type: ActionType;
    value: ActionValue;
    // `key` names the changed setting, for the steps back
    onChange: (value: ActionValue, key: string) => void;
}

const ActionFields = ({ type, value, onChange }: ActionFieldsProps) => {
    if (type === "reaction") return <ReactionFields value={value} onChange={(next) => onChange(next, "reaction")} />;

    return (
        <>
            {schema[type].fields.map((field) => (
                <ActionField key={field.key} field={field} hidesLabel={field.label === `fx:action:${type}`} value={value[field.key]} onChange={(next) => onChange({ ...value, [field.key]: next }, field.key)} />
            ))}
        </>
    );
};

export default ActionFields;
