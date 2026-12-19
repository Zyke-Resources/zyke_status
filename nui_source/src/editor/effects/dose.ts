import type { Doc } from "./types";

// A place on the timeline as players see the value: a status that counts down goes from full on the left to empty
export const shownDose = (doc: Doc, dose: number) => Math.round((doc.isReversed ? 1 - dose : dose) * 100);

export const showDose = (doc: Doc, dose: number) => `${shownDose(doc, dose)}%`;

// "Dose" for what is taken, "Level" for a status that builds or drops by itself
export const doseKey = (doc: Doc) => (doc.kind === "status" && !doc.isTimed ? "fx:level" : "fx:dose");
