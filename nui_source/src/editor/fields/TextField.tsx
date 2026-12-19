import { useStrings } from "../Translation";

interface TextFieldProps {
    label: string;
    // A text, or the key of one in the locale files
    value: string;
    placeholder?: string;
    onChange: (value: string) => void;
}

// Shows what players read. A text of ours stays translated for every player until it is changed
const TextField = ({ label, value, placeholder, onChange }: TextFieldProps) => {
    const strings = useStrings();
    const entry = strings[value];
    const shown = typeof entry === "object" ? entry.msg : (entry ?? value);

    return (
        <label className="fx-field">
            <span>{label}</span>
            <textarea className="fx-input" rows={2} maxLength={200} value={shown} placeholder={placeholder} onChange={(event) => onChange(event.target.value)} />
        </label>
    );
};

export default TextField;
