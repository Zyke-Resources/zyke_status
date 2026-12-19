import type { NotificationValue } from "../effects/types";
import ChoiceField from "../fields/ChoiceField";
import TextField from "../fields/TextField";
import { useTranslation } from "../Translation";

const tones = ["info", "success", "error"];

// The message of a mix or a drop, which has no place on the timeline
const NotificationFields = ({ value, onChange }: { value: NotificationValue; onChange: (value: NotificationValue) => void }) => {
    const T = useTranslation();

    return (
        <>
            <TextField label={T("fx:field:text")} value={value.value} onChange={(text) => onChange({ ...value, value: text })} />
            <ChoiceField label={T("fx:field:tone")} value={value.type ?? "info"} choices={tones.map((tone) => ({ value: tone, label: T(`fx:tone:${tone}`) }))} onChange={(type) => onChange({ ...value, type })} />
        </>
    );
};

export default NotificationFields;
