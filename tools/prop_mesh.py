"""Mesh kit for the treatment props (copied from zyke_partydrugs_assets/tools/pd_mesh.py, 2026-12-21): a mesh per material and the
shapes the props are made of.

Every shape writes vertices with a position, a normal, uvs in texture tiles and an ambient factor (0 to 1, which the
writer turns into vertex colour R and G, props.md "Vertex colour"). Faces are wound counter-clockwise seen from their
normal; `tri` checks each one against the normals it was given and flips it when it looks into the solid, and
`finish` asserts the result (props.md, "Check the winding in the build").

Shapes:
    lathe     a profile of (r, z) points turned about Z, whole or between two angles
    sweep     a closed 2D section carried along a 3D path (tubes, bars, rings)
    box       an oriented box, with a chamfer on its edges when asked
    prism     a 2D outline (simple polygon, any winding) extruded between two heights
    grid      a height field over a rectangle (sand, coal, water)
"""
import math

import numpy as np

TWO_PI = 2 * math.pi


def unit(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v)

    return v / n if (n > 1e-12) else v


def rot_z(a):
    c, s = math.cos(a), math.sin(a)

    return np.array([[c, -s, 0.0], [s, c, 0.0], [0.0, 0.0, 1.0]])


def rot_x(a):
    c, s = math.cos(a), math.sin(a)

    return np.array([[1.0, 0.0, 0.0], [0.0, c, -s], [0.0, s, c]])


def rot_y(a):
    c, s = math.cos(a), math.sin(a)

    return np.array([[c, 0.0, s], [0.0, 1.0, 0.0], [-s, 0.0, c]])


def frame_from(z_axis, hint=(0.0, 0.0, 1.0)):
    """A rotation whose third column is z_axis, its first as close to hint x z_axis as it gets"""
    z = unit(z_axis)
    h = np.asarray(hint, float)
    if (abs(np.dot(unit(h), z)) > 0.95):
        h = np.array([1.0, 0.0, 0.0]) if (abs(z[0]) < 0.9) else np.array([0.0, 1.0, 0.0])
    x = unit(np.cross(h, z))
    y = np.cross(z, x)

    return np.column_stack([x, y, z])


class Mesh:
    """One geometry: the faces of one material"""

    def __init__(self):
        self.p, self.n, self.uv, self.amb, self.idx = [], [], [], [], []
        self.t = None

    def __len__(self):
        return len(self.idx) // 3

    def v(self, p, n, uv, amb=1.0):
        self.p.append(np.asarray(p, float))
        self.n.append(unit(n))
        self.uv.append((float(uv[0]), float(uv[1])))
        self.amb.append(float(amb))

        return len(self.p) - 1

    def tri(self, a, b, c):
        """A face, turned so it agrees with its vertices' normals"""
        face = np.cross(self.p[b] - self.p[a], self.p[c] - self.p[a])
        if (np.dot(face, self.n[a] + self.n[b] + self.n[c]) < 0):
            b, c = c, b
        self.idx += [a, b, c]

    def quad(self, a, b, c, d):
        self.tri(a, b, c)
        self.tri(a, c, d)

    def extend(self, other, rot=None, at=None):
        rot = np.eye(3) if (rot is None) else rot
        at = np.zeros(3) if (at is None) else np.asarray(at, float)
        base = len(self.p)
        for p, n, uv, amb in zip(other.p, other.n, other.uv, other.amb):
            self.p.append(rot @ p + at)
            self.n.append(rot @ n)
            self.uv.append(uv)
            self.amb.append(amb)
        self.idx += [i + base for i in other.idx]

    def shade(self, fn):
        """Scales each vertex's ambient by fn(position): the occlusion of a hollow or an underside"""
        self.amb = [a * fn(p) for a, p in zip(self.amb, self.p)]

    def bounds(self):
        p = np.array(self.p)

        return p.min(0), p.max(0)

    def finish(self):
        """Tangents from the uvs, the handedness in w (props.md, Tangent handedness)"""
        p, uv = np.array(self.p), np.array(self.uv)
        tan, bit = np.zeros_like(p), np.zeros_like(p)
        for k in range(0, len(self.idx), 3):
            a, b, c = self.idx[k:k + 3]
            e1, e2 = p[b] - p[a], p[c] - p[a]
            face = np.cross(e1, e2)
            assert np.linalg.norm(face) < 1e-14 or np.dot(face, self.n[a] + self.n[b] + self.n[c]) > 0, f'triangle {k // 3} faces inward'
            d1, d2 = uv[b] - uv[a], uv[c] - uv[a]
            det = d1[0] * d2[1] - d2[0] * d1[1]
            if (abs(det) < 1e-14):
                continue
            r = 1.0 / det
            for i in (a, b, c):
                tan[i] += (e1 * d2[1] - e2 * d1[1]) * r
                bit[i] += (e2 * d1[0] - e1 * d2[0]) * r
        self.t = []
        for i, n in enumerate(self.n):
            t = tan[i] - n * np.dot(n, tan[i])
            if (np.linalg.norm(t) < 1e-9):
                t = np.cross(n, [0.0, 0.0, 1.0]) if (abs(n[2]) < 0.9) else np.cross(n, [1.0, 0.0, 0.0])
            t = unit(t)
            w = 1.0 if (np.dot(np.cross(n, t), bit[i]) >= 0) else -1.0
            self.t.append((t[0], t[1], t[2], w))


class Parts(dict):
    """A model's meshes by material name"""

    def __getitem__(self, mat):
        if (mat not in self):
            super().__setitem__(mat, Mesh())

        return super().__getitem__(mat)

    def extend(self, other, rot=None, at=None):
        for mat, mesh in other.items():
            self[mat].extend(mesh, rot, at)

    def triangles(self):
        return sum(len(m) for m in self.values())

    def bounds(self):
        lo, hi = np.full(3, 1e9), np.full(3, -1e9)
        for mesh in self.values():
            if (len(mesh)):
                a, b = mesh.bounds()
                lo, hi = np.minimum(lo, a), np.maximum(hi, b)

        return lo, hi


# Texture tile size in metres per material: uvs are written in tiles. Set by the texture module at import
TILE = {}
# The share of its round segments a mesh is built with: a module sets it below 1 while it builds a lower LOD
DETAIL = 1.0
# A worn-edge strip's v across a chamfer: paint at both rims of the strip texture, bare metal in its middle
EDGE_V = (0.14, 0.86)


def tiles(mat, metres):
    return metres / TILE.get(mat, 0.5)


def planar_uv(p, n, mat, offset=(0.0, 0.0)):
    """Box projection: the uv plane follows the normal's largest axis, v up on vertical faces"""
    a = np.abs(n)
    if (a[2] >= a[0] and a[2] >= a[1]):
        u, v = p[0], p[1]
    elif (a[0] >= a[1]):
        u, v = p[1] * np.sign(n[0] or 1.0), p[2]
    else:
        u, v = -p[0] * np.sign(n[1] or 1.0), p[2]

    return tiles(mat, u) + offset[0], tiles(mat, v) + offset[1]


def profile_normals(profile, hard):
    """Per profile point the normal before and after it, (dz, -dr) to the right of the walk, merged where the corner
    turns less than `hard` degrees"""
    seg = []
    for (r0, z0), (r1, z1) in zip(profile, profile[1:]):
        seg.append(unit((z1 - z0, -(r1 - r0))))
    before, after = [], []
    cos_hard = math.cos(math.radians(hard))
    for i in range(len(profile)):
        b = seg[i - 1] if (i > 0) else None
        a = seg[i] if (i < len(seg)) else None
        if (b is not None and a is not None and np.dot(b, a) >= cos_hard):
            m = unit(b + a)
            b = a = m
        before.append(b)
        after.append(a)

    return seg, before, after


def lathe(mesh, profile, mat, seg=32, a0=0.0, a1=TWO_PI, hard=35.0, amb=None, flat_uv=0.6, u_off=0.0, at=None, rot=None, angles=None):
    """The profile [(r, z), ...] turned about Z from a0 to a1 (or through the given angles, so rings of several
    lathes share their vertices' angles). Walk the profile with the solid on your left: its outside is to the right.
    A segment flatter than flat_uv (|dz| / length) is mapped from above, the others round the axis, with a whole
    number of tiles round a full turn so no seam shows"""
    if (angles is not None):
        angles = np.asarray(angles, float)
        a0, a1 = float(angles[0]), float(angles[-1])
    full = abs((a1 - a0) - TWO_PI) < 1e-9
    if (angles is None):
        count = max(3, int(round(seg * DETAIL * abs(a1 - a0) / TWO_PI)))
        angles = np.linspace(a0, a1, count + 1)
    count = len(angles) - 1
    rot = np.eye(3) if (rot is None) else rot
    at = np.zeros(3) if (at is None) else np.asarray(at, float)
    seg_n, before, after = profile_normals(profile, hard)
    length = 0.0
    for i in range(len(profile) - 1):
        (r0, z0), (r1, z1) = profile[i], profile[i + 1]
        seg_len = math.hypot(r1 - r0, z1 - z0)
        if (seg_len < 1e-9):
            continue
        n0, n1 = after[i], before[i + 1]
        flat = abs(z1 - z0) / seg_len < flat_uv
        r_mid = max((r0 + r1) / 2, 0.004)
        around = tiles(mat, TWO_PI * r_mid)
        around = max(1.0, round(around)) if (full) else around
        rows = []
        for (r, z, nn, s) in ((r0, z0, n0, length), (r1, z1, n1, length + seg_len)):
            row = []
            for a in angles:
                c, sn = math.cos(a), math.sin(a)
                p = np.array([r * c, r * sn, z])
                n = np.array([nn[0] * c, nn[0] * sn, nn[1]])
                if (flat):
                    uv = (tiles(mat, p[0]) + u_off, tiles(mat, p[1]))
                else:
                    uv = ((a - a0) / TWO_PI * around + u_off, tiles(mat, z if (abs(z1 - z0) > 0.8 * seg_len) else s))
                ambient = amb(p) if (callable(amb)) else (1.0 if (amb is None) else amb)
                row.append(mesh.v(rot @ p + at, rot @ n, uv, ambient))
            rows.append(row)
        for k in range(count):
            a, b = rows[0][k], rows[0][k + 1]
            c, d = rows[1][k + 1], rows[1][k]
            if (profile[i][0] < 1e-9):
                mesh.tri(a, c, d)
            elif (profile[i + 1][0] < 1e-9):
                mesh.tri(a, b, d)
            else:
                mesh.quad(a, b, c, d)
        length += seg_len


def ring_solid(mesh, r_in, r_out, z0, z1, mat, seg=32, a0=0.0, a1=TWO_PI, amb=None, at=None, rot=None, bevel=0.0, angles=None):
    """A ring of rectangular section (a hoop, a flange, a collar, a sector of one), its ends closed when it is not
    whole. bevel cuts the outer corners"""
    b = bevel
    if (r_in > 1e-6):
        profile = [(r_in, z0), (r_out - b, z0), (r_out, z0 + b), (r_out, z1 - b), (r_out - b, z1), (r_in, z1), (r_in, z0)]
    else:
        profile = [(0.0, z0), (r_out - b, z0), (r_out, z0 + b), (r_out, z1 - b), (r_out - b, z1), (0.0, z1)]
    if (b <= 0):
        profile = [p for k, p in enumerate(profile) if (k not in (2, 4))]
    lathe(mesh, profile, mat, seg, a0, a1, amb=amb, at=at, rot=rot, angles=angles)
    if (angles is not None):
        a0, a1 = float(angles[0]), float(angles[-1])
    if (abs((a1 - a0) - TWO_PI) < 1e-9):
        return
    rot = np.eye(3) if (rot is None) else rot
    at = np.zeros(3) if (at is None) else np.asarray(at, float)
    for a, sign in ((a0, -1.0), (a1, 1.0)):
        c, s = math.cos(a), math.sin(a)
        normal = rot @ (np.array([-s, c, 0.0]) * sign)
        pts = [rot @ np.array([r * c, r * s, z]) + at for r, z in profile[:-1 if (r_in > 1e-6) else len(profile)]]
        fan(mesh, pts, normal, mat, amb)


def circle(r, n, start=0.0):
    n = max(4, int(round(n * DETAIL)))

    return [(r * math.cos(start + TWO_PI * k / n), r * math.sin(start + TWO_PI * k / n)) for k in range(n)]


def rounded_rect(w, h, r, n=3):
    """A rectangle w x h centred on the origin with corners rounded by r, counter-clockwise"""
    pts = []
    for cx, cy, a in ((w / 2 - r, h / 2 - r, 0.0), (-w / 2 + r, h / 2 - r, 0.5 * math.pi), (-w / 2 + r, -h / 2 + r, math.pi), (w / 2 - r, -h / 2 + r, 1.5 * math.pi)):
        for k in range(n + 1):
            t = a + 0.5 * math.pi * k / n
            pts.append((cx + r * math.cos(t), cy + r * math.sin(t)))

    return pts


def path_frames(path, closed=False, up=None):
    """Rotation-minimising frames along a polyline: tangent, and two normals carried along from `up`"""
    path = [np.asarray(p, float) for p in path]
    count = len(path)
    tangents = []
    for i in range(count):
        if (closed):
            t = path[(i + 1) % count] - path[i - 1]
        elif (i == 0):
            t = path[1] - path[0]
        elif (i == count - 1):
            t = path[-1] - path[-2]
        else:
            t = unit(path[i + 1] - path[i]) + unit(path[i] - path[i - 1])
        tangents.append(unit(t))
    first = np.asarray(up if (up is not None) else (0.0, 0.0, 1.0), float)
    if (abs(np.dot(unit(first), tangents[0])) > 0.95):
        first = np.array([1.0, 0.0, 0.0]) if (abs(tangents[0][0]) < 0.9) else np.array([0.0, 1.0, 0.0])
    n1 = unit(first - tangents[0] * np.dot(first, tangents[0]))
    frames = []
    for i, t in enumerate(tangents):
        if (i > 0):
            n1 = unit(n1 - t * np.dot(n1, t))
        n2 = np.cross(t, n1)
        frames.append((t, n1, n2))

    return frames


def sweep(mesh, path, section, mat, closed=False, caps=(True, True), hard=40.0, amb=None, scale=None, up=None, u_off=0.0):
    """A closed 2D section [(a, b), ...] (counter-clockwise, a along n1 and b along n2) carried along the path. At a
    bend the section is widened by 1 / cos of half the bend, so a bar keeps its thickness round a corner. scale gives
    a factor per path point (a taper). uv: u round the section, v along the path"""
    path = [np.asarray(p, float) for p in path]
    frames = path_frames(path, closed, up)
    sec = [np.asarray(s, float) for s in section]
    m = len(sec)
    # The section's edge normals, merged at soft corners
    edge_n = []
    for k in range(m):
        d = sec[(k + 1) % m] - sec[k]
        edge_n.append(unit((d[1], -d[0])))
    cos_hard = math.cos(math.radians(hard))
    corner = []
    for k in range(m):
        b, a = edge_n[k - 1], edge_n[k]
        corner.append((unit(b + a), unit(b + a)) if (np.dot(b, a) >= cos_hard) else (b, a))
    perim = [0.0]
    for k in range(m):
        perim.append(perim[-1] + np.linalg.norm(sec[(k + 1) % m] - sec[k]))
    along = [0.0]
    for i in range(1, len(path)):
        along.append(along[-1] + np.linalg.norm(path[i] - path[i - 1]))
    count = len(path)
    rings = []
    for i in range(count):
        t, n1, n2 = frames[i]
        widen = 1.0
        if (0 < i < count - 1 or closed):
            d0 = unit(path[i] - path[i - 1])
            d1 = unit(path[(i + 1) % count] - path[i])
            widen = 1.0 / max(0.5, math.sqrt((1 + np.dot(d0, d1)) / 2))
        f = scale[i] if (scale is not None) else 1.0
        ring = []
        for k in range(m):
            a, b = sec[k] * f
            # Stretch only across the bend's plane: the part of the offset along the turn's direction
            off = n1 * a + n2 * b
            if (widen != 1.0):
                bend = unit(unit(path[(i + 1) % count] - path[i]) - unit(path[i] - path[i - 1]))
                off = off + bend * np.dot(off, bend) * (widen - 1.0)
            pos = path[i] + off
            nb, na = corner[k]
            ring.append((pos, n1 * nb[0] + n2 * nb[1], n1 * na[0] + n2 * na[1]))
        rings.append(ring)
    seg_count = count if (closed) else count - 1
    for i in range(seg_count):
        r0, r1 = rings[i], rings[(i + 1) % count]
        v0, v1 = tiles(mat, along[i]), tiles(mat, along[i + 1] if (i + 1 < count) else along[-1] + np.linalg.norm(path[0] - path[-1]))
        for k in range(m):
            j = (k + 1) % m
            u0, u1 = tiles(mat, perim[k]) + u_off, tiles(mat, perim[k + 1]) + u_off
            ambient = (lambda p: amb(p) if (callable(amb)) else (1.0 if (amb is None) else amb))
            a = mesh.v(r0[k][0], r0[k][2], (u0, v0), ambient(r0[k][0]))
            b = mesh.v(r0[j][0], r0[j][1], (u1, v0), ambient(r0[j][0]))
            c = mesh.v(r1[j][0], r1[j][1], (u1, v1), ambient(r1[j][0]))
            d = mesh.v(r1[k][0], r1[k][2], (u0, v1), ambient(r1[k][0]))
            mesh.quad(a, b, c, d)
    if (not closed):
        for which, ring, sign in ((0, rings[0], -1.0), (1, rings[-1], 1.0)):
            if (not caps[which]):
                continue
            t = frames[0 if (which == 0) else -1][0] * sign
            pts = [r[0] for r in ring]
            fan(mesh, pts, t, mat, amb)


def fan(mesh, pts, normal, mat, amb=None, centre=None):
    """A flat convex cap over a ring of points"""
    centre = np.mean(pts, axis=0) if (centre is None) else np.asarray(centre, float)
    ambient = (lambda p: amb(p) if (callable(amb)) else (1.0 if (amb is None) else amb))
    c = mesh.v(centre, normal, planar_uv(centre, normal, mat), ambient(centre))
    ids = [mesh.v(p, normal, planar_uv(p, normal, mat), ambient(p)) for p in pts]
    for i in range(len(ids)):
        mesh.tri(c, ids[i], ids[(i + 1) % len(ids)])


def box(mesh, lo, hi, mat, rot=None, at=None, chamfer=0.0, skip=(), amb=None, uv_off=(0.0, 0.0), edge=None, edge_mat=None):
    """A box from lo to hi in its own frame, then turned by rot and moved to at. With a chamfer every edge is cut at
    45 degrees by that much. skip names faces to leave out: '-x', '+x', '-y', '+y', '-z', '+z'. edge is another mesh
    for the chamfer strips and corners (material edge_mat): they are mapped along a worn-edge strip, u along the
    edge in tiles and v from EDGE_V[0] to EDGE_V[1] across it, so paint wears through on every edge"""
    rot = np.eye(3) if (rot is None) else rot
    at = np.zeros(3) if (at is None) else np.asarray(at, float)
    lo, hi = np.asarray(lo, float), np.asarray(hi, float)
    # A lower LOD's boxes keep plain corners: a chamfer is two thirds of a box's vertices
    c = chamfer if (DETAIL >= 0.6) else 0.0
    ambient = (lambda p: amb(p) if (callable(amb)) else (1.0 if (amb is None) else amb))

    def emit(corners, normal):
        world = [rot @ p + at for p in corners]
        n = rot @ normal
        # uv from the box's own frame, so a turned box keeps its grain
        ids = [mesh.v(w, n, planar_uv(p, normal, mat, uv_off), ambient(w)) for w, p in zip(world, corners)]
        for k in range(1, len(ids) - 1):
            mesh.tri(ids[0], ids[k], ids[k + 1])

    for axis in range(3):
        for side, name in ((0, '-'), (1, '+')):
            if (name + 'xyz'[axis] in skip):
                continue
            u, w = [a for a in range(3) if (a != axis)]
            normal = np.zeros(3)
            normal[axis] = 1.0 if (side) else -1.0
            fixed = hi[axis] if (side) else lo[axis]
            corners = []
            for cu, cw in ((0, 0), (1, 0), (1, 1), (0, 1)):
                p = np.zeros(3)
                p[axis] = fixed
                p[u] = (hi[u] - c) if (cu) else (lo[u] + c)
                p[w] = (hi[w] - c) if (cw) else (lo[w] + c)
                corners.append(p)
            emit(corners, normal)
    if (c <= 0):
        return
    # Edge strips and corner triangles
    for axis in range(3):
        u, w = [a for a in range(3) if (a != axis)]
        for su in (0, 1):
            for sw in (0, 1):
                normal = np.zeros(3)
                normal[u] = 1.0 if (su) else -1.0
                normal[w] = 1.0 if (sw) else -1.0
                normal = unit(normal)
                corners = []
                for along in (0, 1):
                    for which in (0, 1):
                        p = np.zeros(3)
                        p[axis] = (hi[axis] - c) if (along) else (lo[axis] + c)
                        if (which == 0):
                            p[u] = hi[u] if (su) else lo[u]
                            p[w] = (hi[w] - c) if (sw) else (lo[w] + c)
                        else:
                            p[u] = (hi[u] - c) if (su) else (lo[u] + c)
                            p[w] = hi[w] if (sw) else lo[w]
                        corners.append(p)
                if (edge is None):
                    emit([corners[0], corners[1], corners[3], corners[2]], normal)
                    continue
                n = rot @ normal
                ids = []
                for p, v in ((corners[0], EDGE_V[0]), (corners[1], EDGE_V[1]), (corners[3], EDGE_V[1]), (corners[2], EDGE_V[0])):
                    world = rot @ p + at
                    ids.append(edge.v(world, n, (tiles(edge_mat, p[axis]) + uv_off[0], v), ambient(world)))
                edge.quad(*ids)
    for sx in (0, 1):
        for sy in (0, 1):
            for sz in (0, 1):
                s = np.array([sx, sy, sz]) * 2 - 1
                corner = np.where(s > 0, hi, lo)
                # Each face's inset corner: moved in by the chamfer along the two axes in that face's plane
                pts = []
                for axis in range(3):
                    p = corner.copy()
                    for other in range(3):
                        if (other != axis):
                            p[other] -= s[other] * c
                    pts.append(p)
                if (edge is None):
                    emit(pts, unit(s))
                    continue
                n = rot @ unit(s)
                ids = [edge.v(rot @ p + at, n, (tiles(edge_mat, p[0] + p[1] + p[2]) + 0.02 * k, 0.5), ambient(rot @ p + at)) for k, p in enumerate(pts)]
                edge.tri(*ids)


def triangulate(poly):
    """Ear clipping of a simple polygon (any winding); returns index triples counter-clockwise"""
    pts = [np.asarray(p, float) for p in poly]
    area = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    order = list(range(len(pts))) if (area > 0) else list(range(len(pts)))[::-1]
    tris = []

    def inside(p, a, b, c):
        d1 = (p[0] - b[0]) * (a[1] - b[1]) - (a[0] - b[0]) * (p[1] - b[1])
        d2 = (p[0] - c[0]) * (b[1] - c[1]) - (b[0] - c[0]) * (p[1] - c[1])
        d3 = (p[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (p[1] - a[1])

        return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))

    guard = 0
    while (len(order) > 3 and guard < 10000):
        guard += 1
        for k in range(len(order)):
            i0, i1, i2 = order[k - 1], order[k], order[(k + 1) % len(order)]
            a, b, c = pts[i0], pts[i1], pts[i2]
            if ((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]) <= 1e-14):
                continue
            if (any(inside(pts[j], a, b, c) for j in order if (j not in (i0, i1, i2)))):
                continue
            tris.append((i0, i1, i2))
            order.pop(k)
            break
    tris.append(tuple(order))

    return tris


def prism(mesh, outline, z0, z1, mat, rot=None, at=None, caps=(True, True), hard=40.0, amb=None):
    """A 2D outline extruded from z0 to z1 in its own frame (x, y, z), then turned and moved"""
    rot = np.eye(3) if (rot is None) else rot
    at = np.zeros(3) if (at is None) else np.asarray(at, float)
    pts = [np.asarray(p, float) for p in outline]
    area = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    if (area < 0):
        pts = pts[::-1]
    ambient = (lambda p: amb(p) if (callable(amb)) else (1.0 if (amb is None) else amb))
    m = len(pts)
    edge_n = [unit((pts[(k + 1) % m][1] - pts[k][1], -(pts[(k + 1) % m][0] - pts[k][0]))) for k in range(m)]
    cos_hard = math.cos(math.radians(hard))
    perim = 0.0
    for k in range(m):
        j = (k + 1) % m
        seg_len = np.linalg.norm(pts[j] - pts[k])
        nk = edge_n[k]
        nb = unit(edge_n[k - 1] + nk) if (np.dot(edge_n[k - 1], nk) >= cos_hard) else nk
        na = unit(edge_n[(k + 1) % m] + nk) if (np.dot(edge_n[(k + 1) % m], nk) >= cos_hard) else nk
        ids = []
        for (p2, n2, s) in ((pts[k], nb, perim), (pts[j], na, perim + seg_len)):
            for z in (z0, z1):
                local = np.array([p2[0], p2[1], z])
                world = rot @ local + at
                ids.append(mesh.v(world, rot @ np.array([n2[0], n2[1], 0.0]), (tiles(mat, s), tiles(mat, z)), ambient(world)))
        mesh.quad(ids[0], ids[2], ids[3], ids[1])
        perim += seg_len
    for which, z, nz in ((0, z0, -1.0), (1, z1, 1.0)):
        if (not caps[which]):
            continue
        normal = rot @ np.array([0.0, 0.0, nz])
        ids = []
        for p2 in pts:
            world = rot @ np.array([p2[0], p2[1], z]) + at
            ids.append(mesh.v(world, normal, (tiles(mat, p2[0]), tiles(mat, p2[1])), ambient(world)))
        for a, b, c in triangulate([p[:2] for p in pts]):
            mesh.tri(ids[a], ids[b], ids[c])


def grid(mesh, x0, x1, y0, y1, nx, ny, height, mat, amb=None, rot=None, at=None):
    """A height field z = height(x, y) over a rectangle, normals from its slopes"""
    rot = np.eye(3) if (rot is None) else rot
    at = np.zeros(3) if (at is None) else np.asarray(at, float)
    xs, ys = np.linspace(x0, x1, nx + 1), np.linspace(y0, y1, ny + 1)
    hx, hy = (x1 - x0) / nx * 0.5, (y1 - y0) / ny * 0.5
    ambient = (lambda p: amb(p) if (callable(amb)) else (1.0 if (amb is None) else amb))
    ids = np.zeros((ny + 1, nx + 1), int)
    for j, y in enumerate(ys):
        for i, x in enumerate(xs):
            z = height(x, y)
            gx = (height(x + hx, y) - height(x - hx, y)) / (2 * hx)
            gy = (height(x, y + hy) - height(x, y - hy)) / (2 * hy)
            p = rot @ np.array([x, y, z]) + at
            ids[j, i] = mesh.v(p, rot @ unit((-gx, -gy, 1.0)), (tiles(mat, x), tiles(mat, y)), ambient(p))
    for j in range(ny):
        for i in range(nx):
            mesh.quad(ids[j, i], ids[j, i + 1], ids[j + 1, i + 1], ids[j + 1, i])


def arc_points(centre, radius, a0, a1, n, axis_u=(1.0, 0.0, 0.0), axis_v=(0.0, 1.0, 0.0)):
    centre, u, v = np.asarray(centre, float), np.asarray(axis_u, float), np.asarray(axis_v, float)

    return [centre + radius * (math.cos(a) * u + math.sin(a) * v) for a in np.linspace(a0, a1, n + 1)]


def fillet_path(points, radius, n=4):
    """A polyline with its corners rounded by arcs of the given radius"""
    n = max(1, int(round(n * DETAIL)))
    pts = [np.asarray(p, float) for p in points]
    out = [pts[0]]
    for i in range(1, len(pts) - 1):
        a, b, c = pts[i - 1], pts[i], pts[i + 1]
        d0, d1 = unit(b - a), unit(c - b)
        turn = math.acos(max(-1.0, min(1.0, float(np.dot(d0, d1)))))
        if (turn < 1e-3):
            out.append(b)
            continue
        back = radius * math.tan(turn / 2)
        back = min(back, 0.45 * np.linalg.norm(b - a), 0.45 * np.linalg.norm(c - b))
        p0, p1 = b - d0 * back, b + d1 * back
        for k in range(n + 1):
            t = k / n
            # A quadratic Bezier through the corner, close to an arc for these small turns
            out.append((1 - t) ** 2 * p0 + 2 * (1 - t) * t * b + t ** 2 * p1)
    out.append(pts[-1])

    return out



def bevel_ring(mesh, r0, z0, r1, z1, mat, seg=32, at=None, rot=None, amb=1.0):
    """A lathe's bevel between (r0, z0) and (r1, z1), walked with the solid on the left, mapped onto a worn-edge strip:
    u a whole number of tiles round, v across the bevel (EDGE_V)"""
    rot = np.eye(3) if (rot is None) else rot
    at = np.zeros(3) if (at is None) else np.asarray(at, float)
    nn = unit((z1 - z0, -(r1 - r0)))
    around = max(1.0, round(tiles(mat, TWO_PI * max(r0, r1))))
    rows = []
    for r, z, v in ((r0, z0, EDGE_V[0]), (r1, z1, EDGE_V[1])):
        row = []
        for k in range(seg + 1):
            a = TWO_PI * k / seg
            c, s = math.cos(a), math.sin(a)
            row.append(mesh.v(rot @ np.array([r * c, r * s, z]) + at, rot @ np.array([nn[0] * c, nn[0] * s, nn[1]]), (k / seg * around, v), amb))
        rows.append(row)
    for k in range(seg):
        mesh.quad(rows[0][k], rows[0][k + 1], rows[1][k + 1], rows[1][k])


def hexagon(af, start=0.0):
    """A hexagon by its width across the flats, counter-clockwise, a flat facing +X when start is 0"""
    r = af / 2 / math.cos(math.pi / 6)

    return [(r * math.cos(start + math.pi / 6 + TWO_PI * k / 6), r * math.sin(start + math.pi / 6 + TWO_PI * k / 6)) for k in range(6)]


# ---- Rounded outlines carried up a profile (copied from zyke_labkit_assets/tools/lk_scale.py) ----------------------------


def rrect(w, d, r, n=5, at=(0.0, 0.0)):
    """A rounded rectangle, counter-clockwise, always 4 * (n + 1) points so rings of different insets join up"""
    pts = rounded_rect(w, d, max(r, 1e-6), n)

    return np.array([(x + at[0], y + at[1]) for x, y in pts])


def outline_normals(pts):
    """Outward 2D normals of a counter-clockwise outline, per point (the mean of its two edges)"""
    nxt, prv = np.roll(pts, -1, axis=0), np.roll(pts, 1, axis=0)
    out = []
    for p, a, b in zip(pts, prv, nxt):
        e0, e1 = p - a, b - p
        n0 = np.array([e0[1], -e0[0]])
        n1 = np.array([e1[1], -e1[0]])
        n0 = n0 / (np.linalg.norm(n0) + 1e-12)
        n1 = n1 / (np.linalg.norm(n1) + 1e-12)
        n = n0 + n1
        if (np.linalg.norm(e0) < 1e-9):
            n = n1
        elif (np.linalg.norm(e1) < 1e-9):
            n = n0
        out.append(n / (np.linalg.norm(n) + 1e-12))

    return np.array(out)


def shell(mesh, outline, profile, mat, hard=35.0, amb=None, uv_of=None, at=None):
    """A wall carried up a profile [(inset, z), ...]: outline(inset) gives the ring at that inset (same point count at
    every inset). Walk the profile with the solid on your left (lathe's rule, r = -inset), so an outer wall is walked
    upward and a hole's wall downward. uv_of(i, j, s, t) overrides the tiled uvs (i the profile point, s metres round
    the ring, t metres along the profile)"""
    at = np.zeros(3) if (at is None) else np.asarray(at, float)
    prof = [(-inset, z) for inset, z in profile]
    _, before, after = profile_normals(prof, hard)
    rings = [outline(inset) for inset, _ in profile]
    normals = outline_normals(rings[0])
    count = len(rings[0])
    perim = [0.0]
    for j in range(count):
        perim.append(perim[-1] + float(np.linalg.norm(rings[0][(j + 1) % count] - rings[0][j])))
    along = 0.0
    for i in range(len(profile) - 1):
        seg = math.hypot(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1])
        if (seg < 1e-9):
            continue
        rows = []
        for k, nn, t in ((i, after[i], along), (i + 1, before[i + 1], along + seg)):
            row = []
            for j in range(count + 1):
                jj = j % count
                p = np.array([rings[k][jj][0], rings[k][jj][1], profile[k][1]]) + at
                n = np.array([normals[jj][0] * nn[0], normals[jj][1] * nn[0], nn[1]])
                uv = uv_of(k, j, perim[j], t) if (uv_of) else (tiles(mat, perim[j]), tiles(mat, t))
                a = amb(p) if (callable(amb)) else (1.0 if (amb is None) else amb)
                row.append(mesh.v(p, n, uv, a))
            rows.append(row)
        for j in range(count):
            a, b, c, d = rows[0][j], rows[0][j + 1], rows[1][j + 1], rows[1][j]
            for tri in ((a, b, c), (a, c, d)):
                e = np.cross(mesh.p[tri[1]] - mesh.p[tri[0]], mesh.p[tri[2]] - mesh.p[tri[0]])
                if (np.linalg.norm(e) > 1e-13):
                    mesh.tri(*tri)
        along += seg


def cap(mesh, pts, z, up, uv_of, amb=1.0, at=None):
    """A flat convex face over an outline, fanned from its middle"""
    at = np.zeros(3) if (at is None) else np.asarray(at, float)
    n = np.array([0.0, 0.0, 1.0 if (up) else -1.0])
    centre = np.mean(pts, axis=0)
    c = mesh.v(np.array([centre[0], centre[1], z]) + at, n, uv_of(centre[0], centre[1]), amb)
    ids = [mesh.v(np.array([p[0], p[1], z]) + at, n, uv_of(p[0], p[1]), amb) for p in pts]
    for k in range(len(ids)):
        mesh.tri(c, ids[k], ids[(k + 1) % len(ids)])


def quad_face(mesh, corners, uvs, amb=1.0, facing=None):
    """One flat quad from four corners in order round it, its normal from that order (counter-clockwise seen from
    the side it faces), mapped by explicit uvs: a decal, a label, a screen. facing asserts the side it must face"""
    c = [np.asarray(p, float) for p in corners]
    n = unit(np.cross(c[1] - c[0], c[3] - c[0]))
    assert facing is None or np.dot(n, facing) > 0.5, f'a quad faces {n}, not {facing}'
    ids = [mesh.v(p, n, uv, amb) for p, uv in zip(c, uvs)]
    mesh.quad(*ids)
