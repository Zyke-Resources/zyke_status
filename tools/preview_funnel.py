#!/usr/bin/env python3
"""Textured previews of the funnel on the host (props.md, "Preview code-built geometry on the host"; adapted from
zyke_partydrugs_assets/tools/preview_partydrugs.py, 2026-12-21): front, three-quarter, top and back views.

    python3 tools/build_funnel.py && python3 tools/preview_funnel.py

A numpy z-buffer: back faces culled by winding as the game does, every material see-through and drawn in the game's
geometry order. The game's sun is harsher than this light: tones are judged by the sun gate, not here
"""
import math
import subprocess
from pathlib import Path

import numpy as np

import build_funnel as F

BLEND = {mat for mat, look in F.LOOKS.items() if (look.get('shader') == 'normal_spec_alpha')}
SUN = np.array([0.35, -0.6, 0.72])
SUN /= np.linalg.norm(SUN)


def load_png(path):
    info = subprocess.run(['identify', '-format', '%w %h', str(path)], capture_output=True, text=True, check=True).stdout.split()
    w, h = int(info[0]), int(info[1])
    raw = subprocess.run(['convert', str(path), '-depth', '8', 'rgba:-'], capture_output=True, check=True).stdout

    return np.frombuffer(raw, np.uint8).reshape(h, w, 4).astype(np.float32) / 255.0


def render(parts, tex, eye, target, fov, size):
    eye, target = np.asarray(eye, float), np.asarray(target, float)
    f = target - eye
    f /= np.linalg.norm(f)
    up = np.array([0.0, 0.0, 1.0]) if (abs(f[2]) < 0.95) else np.array([0.0, 1.0, 0.0])
    r = np.cross(f, up)
    r /= np.linalg.norm(r)
    u = np.cross(r, f)
    focal = size / (2 * math.tan(math.radians(fov / 2)))
    # A wall with a dark band behind the model, so what shows through the plastic can be judged
    colour = np.zeros((size, size, 3), np.float32)
    colour[...] = (0.50, 0.55, 0.60)
    colour[int(size * 0.55):int(size * 0.72)] = (0.22, 0.24, 0.27)
    depth = np.full((size, size), np.inf, np.float32)
    half = SUN - f
    half /= np.linalg.norm(half)
    order = [m for m in parts if (m not in BLEND)] + [m for m in parts if (m in BLEND)]
    for mat in order:
        mesh = parts[mat]
        if (not len(mesh)):
            continue
        img = tex[mat]
        look = F.LOOKS[mat]
        th, tw = img.shape[:2]
        p = np.array(mesh.p) - eye
        cam = np.stack([p @ r, p @ u, p @ f], axis=1)
        z_ok = cam[:, 2] > 0.002
        zc = np.where(z_ok, cam[:, 2], 0.002)
        sx = size / 2 + cam[:, 0] / zc * focal
        sy = size / 2 - cam[:, 1] / zc * focal
        n = np.array(mesh.n)
        uv = np.array(mesh.uv)
        amb = np.array(mesh.amb)
        blend = mat in BLEND
        for a, b, c in np.array(mesh.idx).reshape(-1, 3):
            if (not (z_ok[a] and z_ok[b] and z_ok[c])):
                continue
            # cull back faces by winding in screen space (counter-clockwise faces the camera)
            area = (sx[b] - sx[a]) * (sy[c] - sy[a]) - (sx[c] - sx[a]) * (sy[b] - sy[a])
            if (area >= 0):
                continue
            x0, x1 = int(max(0, math.floor(min(sx[a], sx[b], sx[c])))), int(min(size - 1, math.ceil(max(sx[a], sx[b], sx[c]))))
            y0, y1 = int(max(0, math.floor(min(sy[a], sy[b], sy[c])))), int(min(size - 1, math.ceil(max(sy[a], sy[b], sy[c]))))
            if (x1 < x0 or y1 < y0):
                continue
            yy, xx = np.mgrid[y0:y1 + 1, x0:x1 + 1].astype(np.float32) + 0.5
            w0 = ((sx[b] - xx) * (sy[c] - yy) - (sx[c] - xx) * (sy[b] - yy)) / area
            w1 = ((sx[c] - xx) * (sy[a] - yy) - (sx[a] - xx) * (sy[c] - yy)) / area
            w2 = 1 - w0 - w1
            inside = (w0 >= 0) & (w1 >= 0) & (w2 >= 0)
            if (not inside.any()):
                continue
            # perspective-correct weights
            q0, q1, q2 = w0 / cam[a, 2], w1 / cam[b, 2], w2 / cam[c, 2]
            qs = q0 + q1 + q2
            z = 1.0 / qs
            region = depth[y0:y1 + 1, x0:x1 + 1]
            vis = inside & (z < region)
            if (not vis.any()):
                continue
            q0, q1, q2 = q0 / qs, q1 / qs, q2 / qs
            tu = q0 * uv[a, 0] + q1 * uv[b, 0] + q2 * uv[c, 0]
            tv = q0 * uv[a, 1] + q1 * uv[b, 1] + q2 * uv[c, 1]
            px = (np.mod(tu, 1.0) * tw).astype(int).clip(0, tw - 1)
            py = (np.mod(tv, 1.0) * th).astype(int).clip(0, th - 1)
            texel = img[py, px]
            nn = q0[..., None] * n[a] + q1[..., None] * n[b] + q2[..., None] * n[c]
            nn /= np.linalg.norm(nn, axis=-1, keepdims=True) + 1e-9
            shade = q0 * amb[a] + q1 * amb[b] + q2 * amb[c]
            light = (0.36 + 0.14 * np.clip(-(nn @ f), 0, 1)) * shade + 0.72 * np.clip(nn @ SUN, 0, 1)
            gloss = np.clip(nn @ half, 0, 1) ** max(4.0, look.get('falloff', 10) * 0.5) * look.get('spec', 0.0) * 0.5
            shaded = texel[..., :3] * light[..., None] + gloss[..., None]
            out = colour[y0:y1 + 1, x0:x1 + 1]
            if (blend):
                al = np.clip(texel[..., 3:4], 0, 1)
                mixd = out * (1 - al) + shaded * al
                out[vis] = mixd[vis]
                # The game tests and writes depth in its alpha pass, geometry by geometry in order
                region[vis] = z[vis]
            else:
                out[vis] = shaded[vis]
                region[vis] = z[vis]

    return np.clip(colour * 255, 0, 255).astype(np.uint8)


def sheet(tiles, size, path, title, columns=None):
    files = []
    for k, img in enumerate(tiles):
        tile = path.with_name(f'_{path.stem}_{k}.ppm')
        tile.write_bytes(f'P6 {size} {size} 255\n'.encode() + img.tobytes())
        files.append(str(tile))
    subprocess.run(['montage', *files, '-tile', f'{columns or len(files)}x', '-geometry', '+2+2', '-title', title, str(path)], check=True)
    for f in files:
        Path(f).unlink()
    print(path)


def main():
    out = F.SOURCE / 'drafts'
    out.mkdir(parents=True, exist_ok=True)
    parts = F.funnel(48, 12, 1)
    tex = {mat: load_png(F.TEXTURES / f"{F.TXD}_{F.LOOKS[mat]['tex'].get('d', mat + '_d')}.png") for mat in parts}
    lo, hi = parts.bounds()
    centre = (lo + hi) / 2
    extent = float(np.linalg.norm(hi - lo)) / 2
    tiles = []
    for v in ((0.0, -1.0, 0.12), (0.75, -1.0, 0.7), (0.03, -0.35, 1.0), (-0.8, 1.0, -0.25)):
        d = np.asarray(v, float)
        d /= np.linalg.norm(d)
        tiles.append(render(parts, tex, centre + d * extent * 3.3, centre, 26.0, 620))
    sheet(tiles, 620, out / 'funnel.jpg', 'zyke_status_lavage_funnel: front, three-quarter, top, back', columns=2)


if (__name__ == '__main__'):
    main()
