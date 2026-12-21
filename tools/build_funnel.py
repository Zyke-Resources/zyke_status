"""Builds zyke_status_lavage_funnel, the funnel the stomach pump's tube hangs from: a clear polyethylene funnel with a
rolled rim, a hang tab, printed millilitre marks and a barbed spout for the tube.

    python3 tools/build_funnel.py        # textures, XML, gtafiles convert and stream/

The origin is where the neck meets the cone, where the fingers hold it, the mouth up +Z and the spout down -Z, so the
tube end sits at (0, 0, -0.05) (PumpProps.tubeTop)"""
import math
import subprocess
from pathlib import Path

import numpy as np

import prop_mesh as M
from prop_xml import convert, drawable_xml, place, write_dds, ytd_xml, ytyp_xml

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / '_source'
OUT = SOURCE / 'build'
TEXTURES = SOURCE / 'textures'
NAME = 'zyke_status_lavage_funnel'
TXD = NAME
YTYP = 'zyke_status_props'

# The cone, metres: the outer face from the neck to the rim, the wall and the bore through the spout
NECK_Z, NECK_R = 0.006, 0.0105
TOP_Z, TOP_R = 0.092, 0.0738
WALL = 0.0015
BORE = 0.0063
TIP_Z = -0.056
BEAD = 0.0023

# Printed marks: the volume each line stands for, and the angle the strip faces (-Y)
MARKS = (100, 200, 300, 400)
MARK_ANGLE = -math.pi / 2
MARK_SPAN = math.radians(48)

# A see-through shell: the inner faces in their own geometry ahead of the outer ones (props.md, closed alpha shells)
CLEAR = {'shader': 'normal_spec_alpha', 'spec': 0.9, 'falloff': 140, 'fresnel': 0.95, 'bump': 0.25, 'tex': {'n': 'flat_n', 's': 'gloss_s'}}
LOOKS = {
    'clear_in': dict(CLEAR, spec=0.45, falloff=80, tex={'d': 'clear_d', 'n': 'flat_n', 's': 'gloss_s'}),
    'clear': CLEAR,
    'rim': CLEAR,
    'marks': dict(CLEAR, spec=0.3, falloff=40),
}


def outer_r(z):
    """The outer face's radius at a height on the cone, with the neck's soft flare into it"""
    t = (z - NECK_Z) / (TOP_Z - NECK_Z)
    flare = 0.0022 * max(0.0, 1.0 - t * 6.0) ** 2

    return NECK_R + (TOP_R - NECK_R) * max(0.0, t) + flare


def cone_profile(n):
    zs = [NECK_Z + (TOP_Z - NECK_Z) * (k / n) ** 1.15 for k in range(n + 1)]

    return [(outer_r(z), z) for z in zs]


def bead_profile(n):
    """The rolled rim: from under the cone's outer face, round the outside and over the top to the inner face"""
    centre = TOP_R
    z = TOP_Z + 0.0012
    angles = [math.radians(-105 + (180 + 105) * k / n) for k in range(n + 1)]

    return [(centre + BEAD * math.cos(a), z + BEAD * math.sin(a)) for a in angles]


def spout_profile(barbs):
    """The outside from the tip up to the neck: three barbs the tube is pushed over, then the shaft"""
    tip = [(BORE, TIP_Z), (0.0070, TIP_Z), (0.0076, TIP_Z + 0.0012)]
    if (not barbs):
        return tip + [(0.0084, -0.028), (NECK_R, -0.006), (outer_r(NECK_Z), NECK_Z)]
    ridges = [(0.0089, -0.0462), (0.0078, -0.0461), (0.0091, -0.0372), (0.0079, -0.0371), (0.0093, -0.0282), (0.0083, -0.0281)]

    return tip + ridges + [(0.0090, -0.024), (0.0096, -0.010), (NECK_R, -0.005), (outer_r(NECK_Z), NECK_Z)]


def inner_profile(n, bead_end):
    """The inside from the rim down to the tip, walked downward so it faces the axis"""
    zs = [TOP_Z + 0.0012 - (TOP_Z + 0.0012 - NECK_Z) * (k / n) for k in range(1, n + 1)]
    cone = [bead_end] + [(outer_r(min(z, TOP_Z)) - WALL - (0.0004 if (z < NECK_Z + 0.004) else 0.0), z) for z in zs]

    return cone + [(BORE + 0.0006, NECK_Z - 0.008), (BORE, -0.012), (BORE, TIP_Z)]


def tab(parts, seg):
    """The flat hang tab on the rim with its hole, a thumb's width, on the far side from the marks"""
    hole_r, centre = 0.0052, TOP_R + 0.0150
    half, out = 0.0115, 0.0
    z0, z1 = TOP_Z + 0.0002, TOP_Z + 0.0022

    def inside(x, y):
        # x runs out from the hole's centre, away from the funnel
        if (x < -(centre - TOP_R)):
            return False
        if (x > out):
            return math.hypot(x - out, y) <= half

        return abs(y) <= half

    def cast(a):
        lo, hi = 0.0, 0.05
        for _ in range(30):
            mid = (lo + hi) / 2
            lo, hi = (mid, hi) if (inside(mid * math.cos(a), mid * math.sin(a))) else (lo, mid)

        return lo

    corner = math.atan2(half, -(centre - TOP_R))
    angles = sorted({*(2 * math.pi * k / seg for k in range(seg)), corner, 2 * math.pi - corner})
    rot = M.rot_z(math.pi / 2)
    at = rot @ np.array([centre, 0.0, 0.0])
    outer = [(cast(a) * math.cos(a), cast(a) * math.sin(a)) for a in angles]
    inner = [(hole_r * math.cos(a), hole_r * math.sin(a)) for a in angles]
    mesh = parts['rim']
    count = len(angles)
    for k in range(count):
        j = (k + 1) % count
        for z, up in ((z1, 1.0), (z0, -1.0)):
            quad = [outer[k], outer[j], inner[j], inner[k]]
            ids = [mesh.v(rot @ np.array([x, y, z]) + at, (0.0, 0.0, up), (x / 0.05, y / 0.05)) for x, y in quad]
            mesh.quad(*ids)
        for ring, sign in ((outer, 1.0), (inner, -1.0)):
            (x0, y0), (x1, y1) = ring[k], ring[j]
            normal = rot @ (M.unit((y1 - y0, -(x1 - x0), 0.0)) * sign)
            ids = [mesh.v(rot @ np.array([x, y, z]) + at, normal, (u / 4, z / 0.05)) for x, y, z, u in
                   ((x0, y0, z0, 0), (x1, y1, z0, 1), (x1, y1, z1, 1), (x0, y0, z1, 0))]
            mesh.quad(*ids)


def ribs(parts):
    """Three thin air ribs from the shaft up onto the cone, so a funnel stood in a neck never seals it"""
    shaft = spout_profile(True)
    skin = [(z, r) for r, z in shaft if (z > -0.025)]
    section = [(-0.0006, -0.0006), (0.0007, -0.0006), (0.0007, 0.0006), (-0.0006, 0.0006)]
    for a in (math.radians(30), math.radians(150), math.radians(90)):
        path = []
        for z in np.linspace(-0.022, 0.034, 15):
            r = (outer_r(z) if (z >= NECK_Z) else float(np.interp(z, *zip(*skin)))) + 0.0006
            path.append((r * math.cos(a), r * math.sin(a), z))
        M.sweep(parts['rim'], path, section, 'rim', up=(math.cos(a), math.sin(a), 0.0), scale=[0.55] + [1.0] * 11 + [0.85, 0.6, 0.3])


def mark_height(volume):
    """The height the liquid stands at, measured up the inside of the cone from the neck"""
    r0 = outer_r(NECK_Z + 0.02) - WALL - 0.02 * (TOP_R - NECK_R) / (TOP_Z - NECK_Z)
    slope = (TOP_R - NECK_R) / (TOP_Z - NECK_Z)
    target = volume * 1e-6
    h = ((target * 3 * slope / math.pi) + r0 ** 3) ** (1 / 3) - r0

    return NECK_Z + h / slope


# The strip of the cone the marks are printed on, bottom and top
MARK_Z = (mark_height(MARKS[0]) - 0.008, mark_height(MARKS[-1]) + 0.011)


def marks_strip(parts, seg, rows):
    """A skin just proud of the outer face, its own uvs 0..1 over the printed sheet"""
    mesh = parts['marks']
    slope = (TOP_R - NECK_R) / (TOP_Z - NECK_Z)
    grid = []
    for i in range(rows + 1):
        z = MARK_Z[0] + (MARK_Z[1] - MARK_Z[0]) * i / rows
        r = outer_r(z) + 0.00025
        row = []
        for k in range(seg + 1):
            a = MARK_ANGLE - MARK_SPAN / 2 + MARK_SPAN * k / seg
            n = M.unit((math.cos(a), math.sin(a), -slope))
            row.append(mesh.v((r * math.cos(a), r * math.sin(a), z), n, (k / seg, 1.0 - i / rows)))
        grid.append(row)
    for i in range(rows):
        for k in range(seg):
            mesh.quad(grid[i][k], grid[i][k + 1], grid[i + 1][k + 1], grid[i + 1][k])


def funnel(seg, rows, detail):
    """One level of detail. The inner faces go in first, so their geometry draws first"""
    parts = M.Parts()
    bead = bead_profile(max(4, rows))
    M.lathe(parts['clear_in'], inner_profile(rows, bead[-1]), 'clear_in', seg=seg, flat_uv=0.2)
    M.lathe(parts['clear'], spout_profile(detail >= 1) + cone_profile(rows)[1:] + [bead[0]], 'clear', seg=seg, flat_uv=0.2, hard=40.0)
    M.lathe(parts['rim'], bead, 'rim', seg=seg, flat_uv=0.2, hard=60.0)
    # The open tip's face
    M.lathe(parts['clear'], [(BORE, TIP_Z), (0.0070, TIP_Z)], 'clear', seg=seg)
    if (detail >= 1):
        tab(parts, max(12, seg // 2))
        ribs(parts)
        marks_strip(parts, 8, 10)

    return parts


def noise(n, seed, cells):
    """A soft tiling noise, 0 to 1"""
    rng = np.random.default_rng(seed)
    coarse = rng.random((cells, cells))
    xs = np.arange(n) * cells / n
    i = xs.astype(int)
    f = xs - i
    f = f * f * (3 - 2 * f)
    a = coarse[i % cells][:, i % cells] * (1 - f) + coarse[i % cells][:, (i + 1) % cells] * f
    b = coarse[(i + 1) % cells][:, i % cells] * (1 - f) + coarse[(i + 1) % cells][:, (i + 1) % cells] * f

    return a * (1 - f[:, None]) + b * f[:, None]


def sheet(colour, alpha, n=128, seed=7):
    """See-through plastic: a near white tint, faint moulding haze and two soft bands of reflection round it"""
    _, xx = np.mgrid[0:n, 0:n] / n
    band = np.exp(-(np.sin(math.pi * (xx - 0.18)) / 0.09) ** 2) + 0.5 * np.exp(-(np.sin(math.pi * (xx - 0.64)) / 0.05) ** 2)
    haze = noise(n, seed, 16) - 0.5
    img = np.zeros((n, n, 4), np.float32)
    img[..., :3] = np.asarray(colour, np.float32) + (10 * band + 5 * haze)[..., None]
    img[..., 3] = alpha + 34 * band + 12 * haze

    return img


def marks_sheet(w=256, h=512):
    """The printed volume lines with their numbers, dark blue grey on nothing"""
    ink = 'rgba(46,70,108,0.9)'
    ops = ['-stroke', ink, '-strokewidth', '7']
    text = []
    for volume in MARKS:
        y = round((1 - (mark_height(volume) - MARK_Z[0]) / (MARK_Z[1] - MARK_Z[0])) * h)
        ops += ['-draw', f'line 24,{y} 112,{y}']
        text += ['-annotate', f'+128+{y + 14}', str(volume)]
        if (volume != MARKS[-1]):
            y_half = round((1 - (mark_height(volume + 50) - MARK_Z[0]) / (MARK_Z[1] - MARK_Z[0])) * h)
            ops += ['-strokewidth', '4', '-draw', f'line 24,{y_half} 68,{y_half}', '-strokewidth', '7']
    text += ['-annotate', f'+128+{round((1 - (mark_height(MARKS[-1]) - MARK_Z[0]) / (MARK_Z[1] - MARK_Z[0])) * h) - 26}', 'ml']
    cmd = ['convert', '-size', f'{w}x{h}', 'xc:none', *ops, '-stroke', 'none', '-fill', ink, '-font', 'DejaVu-Sans-Bold',
           '-pointsize', '40', *text, '-depth', '8', 'rgba:-']
    out = subprocess.run(cmd, capture_output=True, check=True).stdout
    img = np.frombuffer(out, np.uint8).reshape(h, w, 4).astype(np.float32)
    # The clear parts keep the ink's colour, so the small mips do not fade to black
    img[img[..., 3] == 0, :3] = (46, 70, 108)

    return img


def textures():
    flat = np.zeros((64, 64, 3), np.float32) + (128, 128, 255)
    haze = noise(64, 3, 8) - 0.5
    flat[..., 0] += 5 * haze
    flat[..., 1] += 5 * np.roll(haze, 17, 0)
    maps = {
        # The alpha pass draws darker than its map, so the plastic is stored near white (props.md)
        'clear_in_d': sheet((228, 237, 242), 46, seed=11),
        'clear_d': sheet((232, 240, 244), 66),
        'rim_d': sheet((236, 243, 247), 148, seed=5),
        'marks_d': marks_sheet(),
        'flat_n': flat,
        'gloss_s': np.zeros((64, 64, 3), np.float32) + 214,
    }
    entries = {}
    for key, img in maps.items():
        usage = {'n': 'NORMAL', 's': 'SPECULAR'}.get(key[-1], 'DIFFUSE')
        name = f'{TXD}_{key}'
        entries[name] = (usage, *write_dds(img, OUT / TXD / f'{name}.dds', TEXTURES / f'{name}.png'))
    ytd_xml(OUT, TXD, entries)

    return OUT / f'{TXD}.ytd.xml'


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    TEXTURES.mkdir(parents=True, exist_ok=True)
    (OUT / TXD).mkdir(exist_ok=True)
    lods = {'High': funnel(48, 12, 1), 'Med': funnel(24, 6, 1), 'Low': funnel(12, 3, 0)}
    collision = [{'type': 'Cylinder', 'radius': 0.050, 'half_height': 0.048, 'material': 'plastic_hollow',
                  'rot': M.rot_x(math.pi / 2), 'at': (0.0, 0.0, 0.048)},
                 {'type': 'Cylinder', 'radius': 0.011, 'half_height': 0.028, 'material': 'plastic',
                  'rot': M.rot_x(math.pi / 2), 'at': (0.0, 0.0, -0.028)}]
    sources = [textures()]
    box = drawable_xml(OUT, NAME, TXD, lods, LOOKS, {'High': 20, 'Med': 50, 'Low': 120}, (255, 255, 0, 255), collision)
    sources.append(OUT / f'{NAME}.ydr.xml')
    ytyp_xml(OUT, YTYP, [(NAME, box, 60, 32, True, TXD)])
    sources.append(OUT / f'{YTYP}.ytyp.xml')
    convert(sources, OUT / 'game')
    for built in (OUT / 'game').iterdir():
        place(built, ROOT / 'stream' / built.name)
    for lod, parts in lods.items():
        print(lod, parts.triangles(), 'triangles', {mat: len(mesh) for mat, mesh in parts.items()})
    print('box', box['lo'].round(4), box['hi'].round(4), 'mass', box['collision']['mass_kg'])


if (__name__ == '__main__'):
    main()
