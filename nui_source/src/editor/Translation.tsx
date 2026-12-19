import { createContext, useContext, useEffect, useState, type ReactNode } from "react";
import { creatorApi } from "./api";

type Strings = Record<string, string | { msg: string }>;
export type Translate = (key: string, values?: (string | number)[]) => string;

const TranslationContext = createContext<Translate>((key) => key);

const StringsContext = createContext<Strings>({});

export const useStrings = () => useContext(StringsContext);

export const useTranslation = () => useContext(TranslationContext);

export const TranslationProvider = ({ children }: { children: ReactNode }) => {
    const [strings, setStrings] = useState<Strings>();

    useEffect(() => {
        void creatorApi.strings().then(setStrings);

        // zyke_lib sends the new strings when the player changes language
        const onMessage = ({ data }: MessageEvent) => data?.event === "zyke_lib:strings" && setStrings(data.data);

        window.addEventListener("message", onMessage);

        return () => window.removeEventListener("message", onMessage);
    }, []);

    if (!strings) return null;

    const translate: Translate = (key, values = []) => {
        const entry = strings[key];
        const text = typeof entry === "object" ? entry.msg : (entry ?? `MISSING TRANSLATION: ${key}`);
        const left = [...values];

        return text.replace(/%s/g, () => String(left.shift() ?? "")).replace(/%%/g, "%");
    };

    return (
        <StringsContext.Provider value={strings}>
            <TranslationContext.Provider value={translate}>{children}</TranslationContext.Provider>
        </StringsContext.Provider>
    );
};
