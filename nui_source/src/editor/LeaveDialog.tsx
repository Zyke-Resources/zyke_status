import WarningAmberIcon from "@mui/icons-material/WarningAmber";
import FxButton from "./controls/FxButton";
import { useTranslation } from "./Translation";

const LeaveDialog = ({ onKeep, onLeave }: { onKeep: () => void; onLeave: () => void }) => {
    const T = useTranslation();

    return (
        <div className="fx-dialog">
            <div className="fx-dialog-box">
                <h2>
                    <WarningAmberIcon />
                    {T("fx:leave:title")}
                </h2>
                <p>{T("fx:leave:desc")}</p>
                <div className="fx-row">
                    <FxButton onClick={onKeep}>{T("fx:leave:keep")}</FxButton>
                    <FxButton tone="red" onClick={onLeave}>
                        {T("fx:leave:discard")}
                    </FxButton>
                </div>
            </div>
        </div>
    );
};

export default LeaveDialog;
