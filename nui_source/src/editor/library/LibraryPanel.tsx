import { useEffect, useState } from "react";
import Segmented from "../controls/Segmented";
import { preview } from "../engine";
import { useTranslation } from "../Translation";
import LooksPage from "./LooksPage";
import MixesPage from "./MixesPage";
import StatusesPage from "./StatusesPage";

type Page = "drugs" | "statuses" | "mixes" | "looks";

const pages: { value: Page; label: string }[] = [
    { value: "drugs", label: "fx:group:drugs" },
    { value: "statuses", label: "fx:group:statuses" },
    { value: "mixes", label: "fx:library:mixes" },
    { value: "looks", label: "fx:library:looks" },
];
// Kept while the creator is open, so coming back from an effect lands where it was opened
let lastPage: Page = "drugs";

// The first page: every effect there is, ours and the admins' own
const LibraryPanel = () => {
    const T = useTranslation();
    const [page, setPage] = useState(lastPage);

    useEffect(() => preview.setDose(1), []);

    return (
        <>
            <div className="fx-tabs">
                <Segmented value={page} onChange={(next) => setPage((lastPage = next))} items={pages.map(({ value, label }) => ({ value, label: T(label) }))} />
            </div>
            <div className="fx-content" key={page}>
                <div className="fx-page">
                    {page === "looks" ? <LooksPage /> : page === "mixes" ? <MixesPage /> : <StatusesPage isDrugs={page === "drugs"} />}
                </div>
            </div>
        </>
    );
};

export default LibraryPanel;
