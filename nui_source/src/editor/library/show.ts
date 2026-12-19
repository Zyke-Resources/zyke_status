import type { LookLayer } from "../../looks/types";
import { preview } from "../engine";

// The mouse over a tile shows it on the whole screen
export const showOnHover = (layers: LookLayer[]) => (on: boolean) => preview.show(on ? { name: "", label: "", layers } : undefined);
