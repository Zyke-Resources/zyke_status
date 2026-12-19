import { useCreator } from "./CreatorContext";
import { doseKey, showDose } from "./effects/dose";
import { useTranslation } from "./Translation";

// Over the view while walking around: how far along the effect is and the way back. A mix has no dose
const RoamBar = () => {
    const T = useTranslation();
    const { look, dose } = useCreator();

    return (
        <div className="fx-roam">
            {look && look.kind !== "mix" && (
                <div className="fx-roam-dose">
                    <span>{T(doseKey(look))}</span>
                    <div className="fx-roam-track">
                        <i style={{ width: showDose(look, dose) }} />
                    </div>
                    <b>{showDose(look, dose)}</b>
                </div>
            )}
            <p>{T("fx:roam:hint")}</p>
        </div>
    );
};

export default RoamBar;
