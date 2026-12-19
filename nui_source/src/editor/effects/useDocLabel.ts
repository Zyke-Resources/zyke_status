import { useCreator } from "../CreatorContext";
import { useTranslation } from "../Translation";
import { mixLabel, statusLabel } from "./names";
import type { Doc } from "./types";

// The name an effect is shown by: the one it was given, or ours
export const useDocLabel = (doc: Doc | undefined) => {
    const T = useTranslation();
    const { effects } = useCreator();
    if (!doc) return "";
    if (doc.isOwn) return doc.label || T("fx:untitled");

    return doc.kind === "mix" ? mixLabel(doc.name, effects) : statusLabel(doc.name, effects, T);
};
