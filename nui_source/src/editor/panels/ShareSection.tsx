import CheckIcon from "@mui/icons-material/Check";
import ContentCopyIcon from "@mui/icons-material/ContentCopy";
import DeleteIcon from "@mui/icons-material/Delete";
import FileUploadIcon from "@mui/icons-material/FileUpload";
import RestoreIcon from "@mui/icons-material/Restore";
import { useState } from "react";
import FxButton from "../controls/FxButton";
import { useCreator } from "../CreatorContext";
import { copyOf } from "../effects/docs";
import { useDocLabel } from "../effects/useDocLabel";
import { useTranslation } from "../Translation";

// The page has no clipboard access in the game, a selected field still copies
const copyText = (text: string) => {
    const field = document.createElement("textarea");

    field.value = text;
    document.body.append(field);
    field.select();
    document.execCommand("copy");
    field.remove();
};

// Making another one of it, taking it to another server, and the way back
const ShareSection = () => {
    const T = useTranslation();
    const { look, saved, effects, open, reset, isBusy } = useCreator();
    const label = useDocLabel(look);
    const [isCopied, setIsCopied] = useState(false);
    if (!look) return null;

    const { kind, layers, actions, settings, mix, isOwn } = look;
    const entry = kind === "mix" ? effects.mixes.find(({ name }) => name === look.name) : effects.statuses.find(({ name }) => name === look.name);

    const share = () => {
        copyText(JSON.stringify(kind === "look" ? { label, layers } : { kind, label, layers, actions, settings, mix }));
        setIsCopied(true);
        setTimeout(() => setIsCopied(false), 2000);
    };

    return (
        <section className="fx-section">
            <h3>{T("fx:section:share")}</h3>
            <p className="fx-hint">{T("fx:share:hint")}</p>
            <div className="fx-buttons">
                <FxButton icon={<ContentCopyIcon />} onClick={() => open(copyOf(look, T("fx:copyName", [label]).slice(0, 40)))}>
                    {T("fx:duplicate")}
                </FxButton>
                <FxButton icon={isCopied ? <CheckIcon /> : <FileUploadIcon />} onClick={share}>
                    {T(isCopied ? "fx:share:copied" : "fx:share:copy")}
                </FxButton>
                {saved && isOwn && (
                    <FxButton icon={<DeleteIcon />} tone="red" confirm disabled={isBusy} onClick={() => void reset()}>
                        {T("fx:delete")}
                    </FxButton>
                )}
                {!isOwn && entry?.isChanged && (
                    <FxButton icon={<RestoreIcon />} tone="orange" confirm disabled={isBusy} onClick={() => void reset()}>
                        {T("fx:reset:default")}
                    </FxButton>
                )}
            </div>
        </section>
    );
};

export default ShareSection;
