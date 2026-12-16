declare function GetParentResourceName(): string;

// Sends to the resource's NUI callbacks, nothing in a plain browser
export const post = (name: string, data: unknown) => {
    if (typeof GetParentResourceName !== "function") return;

    void fetch(`https://${GetParentResourceName()}/${name}`, {
        method: "POST",
        headers: { "Content-Type": "application/json; charset=UTF-8" },
        body: JSON.stringify(data),
    }).catch(() => undefined);
};
