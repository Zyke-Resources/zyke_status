// A painted street at dusk, for thumbnails on a client whose picture can't be read and on the dev page
export const paintScene = (width: number, height: number) => {
    const canvas = document.createElement("canvas");
    const ctx = canvas.getContext("2d")!;
    const horizon = height * 0.62;

    canvas.width = width;
    canvas.height = height;

    const sky = ctx.createLinearGradient(0, 0, 0, horizon);

    sky.addColorStop(0, "#2a3f74");
    sky.addColorStop(0.6, "#b8708a");
    sky.addColorStop(1, "#f6b877");
    ctx.fillStyle = sky;
    ctx.fillRect(0, 0, width, horizon);

    ctx.fillStyle = "#ffe6b0";
    ctx.beginPath();
    ctx.arc(width * 0.62, horizon * 0.82, height * 0.09, 0, Math.PI * 2);
    ctx.fill();

    // Heights of the towers, the same street every time
    const towers = [0.5, 0.34, 0.68, 0.42, 0.78, 0.3, 0.25, 0.55, 0.4, 0.72, 0.46, 0.6];
    const step = width / towers.length;

    towers.forEach((tall, index) => {
        const top = horizon - tall * horizon * 0.85;

        ctx.fillStyle = index % 2 ? "#26304a" : "#313a56";
        ctx.fillRect(index * step, top, step * 0.94, horizon - top);
        ctx.fillStyle = "#ffd98a";

        for (let y = top + 6; y < horizon - 6; y += height * 0.06) {
            for (let x = 0; x < 3; x++) {
                if ((index * 7 + x * 3 + Math.round(y)) % 4 < 2) ctx.fillRect(index * step + step * (0.14 + x * 0.27), y, step * 0.12, height * 0.022);
            }
        }
    });

    ctx.fillStyle = "#3a3d42";
    ctx.fillRect(0, horizon, width, height - horizon);
    ctx.fillStyle = "#6d7178";
    ctx.beginPath();
    ctx.moveTo(width * 0.47, horizon);
    ctx.lineTo(width * 0.53, horizon);
    ctx.lineTo(width * 0.95, height);
    ctx.lineTo(width * 0.05, height);
    ctx.fill();

    ctx.strokeStyle = "#f2e6b8";
    ctx.lineWidth = Math.max(1, width * 0.008);
    ctx.setLineDash([height * 0.06, height * 0.05]);
    ctx.beginPath();
    ctx.moveTo(width * 0.5, horizon);
    ctx.lineTo(width * 0.5, height);
    ctx.stroke();

    ctx.fillStyle = "#c23b3b";
    ctx.fillRect(width * 0.62, height * 0.72, width * 0.16, height * 0.1);
    ctx.fillStyle = "#8fc1e0";
    ctx.fillRect(width * 0.65, height * 0.67, width * 0.1, height * 0.06);

    return canvas;
};
