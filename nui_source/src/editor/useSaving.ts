import { useState } from "react";
import { creatorApi, type Reply } from "./api";
import { isUnnamed, mixDoc, nameStatus, statusDoc, toLook, toMix, toStatus } from "./effects/docs";
import type { CreatorEffects, Doc } from "./effects/types";
import { nameFor } from "./lookTools";
import { useTranslation } from "./Translation";

interface Notice {
    tone: "success" | "error";
    text: string;
}

interface SavingProps {
    doc?: Doc;
    lookNames: string[];
    effects: CreatorEffects;
    refresh: () => Promise<CreatorEffects>;
    replace: (doc: Doc) => void;
    open: (doc: Doc | undefined, saved?: Doc) => void;
}

// Saving, resetting and deleting, each kind of effect through its own call
export const useSaving = ({ doc, lookNames, effects, refresh, replace, open }: SavingProps) => {
    const T = useTranslation();
    // The effect as it was last saved, undefined for one that never was
    const [saved, setSaved] = useState<Doc>();
    const [notice, setNotice] = useState<Notice>();
    const [isBusy, setIsBusy] = useState(false);

    const fail = (error?: string) => setNotice({ tone: "error", text: T(error ?? "fx:error:failed") });

    const run = async (call: Promise<Reply>) => {
        setIsBusy(true);

        const reply = await call;

        setIsBusy(false);

        if (!reply.ok) fail(reply.error);

        return reply.ok;
    };

    const store = (next: Doc): Promise<Reply> => {
        if (next.kind === "status") return creatorApi.saveStatus(toStatus(next), !saved);
        if (next.kind === "mix") return creatorApi.saveMix(toMix(next), !saved);

        return creatorApi.save(toLook(next), saved?.name);
    };

    const save = async () => {
        if (!doc || isBusy) return;

        const next = { ...doc };

        if (next.isOwn) next.label = doc.label.trim() || T("fx:untitled");
        if (next.kind === "look") next.name = saved?.name ?? nameFor(next.label, lookNames);
        else if (isUnnamed(next)) next.name = nameStatus(next, effects);

        if (!(await run(store(next)))) return;

        replace(next);
        setSaved(next);
        setNotice({ tone: "success", text: T("fx:saved") });
    };

    // Back to the config files, or gone for good when the effect was made here
    const reset = async () => {
        if (!saved) return;

        const { kind, name, isOwn } = saved;
        const call = kind === "look" ? creatorApi.remove(name) : kind === "mix" ? creatorApi.resetMix(name) : creatorApi.resetStatus(name);
        if (!(await run(call))) return;
        if (isOwn) return open(undefined);

        const { statuses, mixes } = await refresh();
        const status = kind === "status" && statuses.find((entry) => entry.name === name);
        const mix = kind === "mix" && mixes.find((entry) => entry.name === name);
        const next = status ? statusDoc(status) : mix ? mixDoc(mix) : undefined;

        open(next, next);
        setNotice({ tone: "success", text: T("fx:reset:done") });
    };

    return { saved, setSaved, notice, setNotice, isBusy, fail, save, reset };
};
