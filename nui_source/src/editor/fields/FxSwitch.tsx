interface FxSwitchProps {
    label: string;
    hint?: string;
    checked: boolean;
    onChange: (checked: boolean) => void;
}

const FxSwitch = ({ label, hint, checked, onChange }: FxSwitchProps) => (
    <button type="button" role="switch" aria-checked={checked} className={`fx-switch ${checked ? "is-on" : ""}`} onClick={() => onChange(!checked)}>
        <span>
            {label}
            {hint && <small>{hint}</small>}
        </span>
        <i />
    </button>
);

export default FxSwitch;
