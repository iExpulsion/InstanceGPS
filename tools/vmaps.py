"""Read AzerothCore vmaps (the server's collision geometry: WMO walls and floors, doodads) and test whether a
straight line between two points is clear, as the server's line of sight does (VMapMgr2::isInLineOfSight).

Files (AzerothCore src/common/Collision, VMAP_4.8): <map>_xx_yy.vmtile = magic, spawn count, then per spawn a
ModelSpawn (flags, adt id, id, position, rotation in degrees, scale, bounds when flagged, name) and its tree index;
<name>.vmo = magic, "WMOD" root id, "GMOD" groups (bounds, flags, "VERT" vertices, "TRIM" triangles, "MBIH" tree,
"LIQU" liquid), "GBIH". The trees are skipped: rays are tested against spawn and group bounds, then triangles
(numpy). Positions are in the server's internal frame: (mid - x, mid - y, z)."""
import glob, math, os, struct

import numpy as np

MAGIC = b'VMAP_4.8'
MOD_M2, MOD_HAS_BOUND = 1, 4
MID = 0.5 * 64 * 533.3333
# yards above the ledge: a body stands KNEE to BODY tall; a jump clears what's under JUMP_CLEAR (a player's jump peaks
# about 1.64 yd up: launch speed 7.96 yd/s against gravity 19.29), with a body's height clear over it
KNEE, BODY = 0.7, 1.8
JUMP_CLEAR = 1.4
# yards: the grid of spawn bounds a ray looks up its candidates in (a map has up to ~15,000 spawns; a ray is short)
CELL = 32.0


def to_internal(p):
    return (MID - p[0], MID - p[1], p[2])


def _rot(rx, ry, rz):
    """G3D Matrix3::fromEulerAnglesZYX(pi * rot.y / 180, pi * rot.x / 180, pi * rot.z / 180)."""
    z, y, x = math.radians(ry), math.radians(rx), math.radians(rz)
    cz, sz, cy, sy, cx, sx = math.cos(z), math.sin(z), math.cos(y), math.sin(y), math.cos(x), math.sin(x)
    Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    Ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    return Rz @ (Ry @ Rx)


class _Reader:
    def __init__(self, data):
        self.b, self.o = data, 0

    def take(self, fmt):
        v = struct.unpack_from('<' + fmt, self.b, self.o)
        self.o += struct.calcsize('<' + fmt)
        return v

    def chunk(self, tag):
        got = self.b[self.o:self.o + len(tag)]
        self.o += len(tag)
        if got != tag:
            raise ValueError('expected %r, got %r at %d' % (tag, got, self.o))

    def skip_bih(self):
        self.o += 24
        n, = self.take('I')
        self.o += 4 * n
        n, = self.take('I')
        self.o += 4 * n


def _read_model(path):
    """[(bound lo, bound hi, triangles as (n, 3, 3) array)] per group with geometry."""
    r = _Reader(open(path, 'rb').read())
    r.chunk(MAGIC)
    r.chunk(b'WMOD')
    r.take('II')   # chunk size, root WMO id
    groups = []
    if r.b[r.o:r.o + 4] != b'GMOD':
        return groups
    r.chunk(b'GMOD')
    count, = r.take('I')
    for _ in range(count):
        lo, hi = r.take('3f'), r.take('3f')
        r.take('II')   # MOGP flags, group WMO id
        r.chunk(b'VERT')
        r.take('I')
        nv, = r.take('I')
        if not nv:
            continue
        verts = np.frombuffer(r.b, np.float32, nv * 3, r.o).reshape(nv, 3)
        r.o += 12 * nv
        r.chunk(b'TRIM')
        r.take('I')
        nt, = r.take('I')
        tris = np.frombuffer(r.b, np.uint32, nt * 3, r.o).reshape(nt, 3)
        r.o += 12 * nt
        r.chunk(b'MBIH')
        r.skip_bih()
        r.chunk(b'LIQU')
        size, = r.take('I')
        r.o += size
        if nt:
            groups.append((np.array(lo), np.array(hi), verts[tris].astype(np.float64)))
    return groups


def _ray_box(o, d, lo, hi, tmax):
    """Whether o + t d (0 <= t <= tmax) passes through the box."""
    t0, t1 = 0.0, tmax
    for k in range(3):
        if abs(d[k]) < 1e-12:
            if o[k] < lo[k] or o[k] > hi[k]:
                return False
        else:
            a, b = (lo[k] - o[k]) / d[k], (hi[k] - o[k]) / d[k]
            if a > b:
                a, b = b, a
            t0, t1 = max(t0, a), min(t1, b)
            if t0 > t1:
                return False
    return True


def _ray_tris(o, d, tris, tmax):
    """The nearest hit along o + t d within (0, tmax) on any triangle, or None (both faces count, as the server's)."""
    v0, e1, e2 = tris[:, 0], tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]
    p = np.cross(d, e2)
    a = np.einsum('ij,ij->i', e1, p)
    ok = np.abs(a) > 1e-5
    f = np.where(ok, 1.0 / np.where(ok, a, 1.0), 0.0)
    s = o - v0
    u = f * np.einsum('ij,ij->i', s, p)
    q = np.cross(s, e1)
    v = f * (q @ d)
    t = f * np.einsum('ij,ij->i', e2, q)
    hit = ok & (u >= 0) & (u <= 1) & (v >= 0) & (u + v <= 1) & (t > 0) & (t < tmax)
    return float(t[hit].min()) if hit.any() else None


class VMap:
    """One map's collision: every model spawned in its tiles (or the one global model of an untiled map), and its
    terrain (terrain.Terrain) when given, for floors on open ground."""

    def __init__(self, vmap_dir, mapid, terrain=None):
        self.dir, self.spawns, self.models, self.terrain = vmap_dir, {}, {}, terrain
        tiles = glob.glob(os.path.join(vmap_dir, '%03d_*.vmtile' % mapid))
        for path in tiles:
            r = _Reader(open(path, 'rb').read())
            r.chunk(MAGIC)
            n, = r.take('I')
            for _ in range(n):
                spawn = self._spawn(r)
                r.take('I')   # tree index
                self.spawns[spawn['id']] = spawn
        if not tiles:
            tree = os.path.join(vmap_dir, '%03d.vmtree' % mapid)
            if os.path.exists(tree):
                r = _Reader(open(tree, 'rb').read())
                r.chunk(MAGIC)
                tiled, = r.take('B')
                r.chunk(b'NODE')
                r.skip_bih()
                r.chunk(b'GOBJ')
                if not tiled and r.o < len(r.b):
                    spawn = self._spawn(r)
                    self.spawns[spawn['id']] = spawn
        self.ok = bool(self.spawns)
        # each bounded spawn under every CELL its bounds cover; spawns without bounds are tested by every ray
        self.cells, self.unbounded = {}, []
        for s in self.spawns.values():
            if s['bound'] is None:
                self.unbounded.append(s)
            else:
                lo, hi = s['bound']
                for cx in range(int(lo[0] // CELL), int(hi[0] // CELL) + 1):
                    for cy in range(int(lo[1] // CELL), int(hi[1] // CELL) + 1):
                        self.cells.setdefault((cx, cy), []).append(s)

    @staticmethod
    def _spawn(r):
        flags, _adt, sid = r.take('IHI')
        pos, rot, (scale,) = r.take('3f'), r.take('3f'), r.take('f')
        bound = (r.take('3f'), r.take('3f')) if flags & MOD_HAS_BOUND else None
        n, = r.take('I')
        name = r.b[r.o:r.o + n].decode('latin-1')
        r.o += n
        R = _rot(*rot)
        return {'id': sid, 'flags': flags, 'pos': np.array(pos), 'inv': R.T, 'scale': scale, 'name': name,
                'bound': (np.array(bound[0]), np.array(bound[1])) if bound else None}

    def _model(self, name):
        if name not in self.models:
            path = os.path.join(self.dir, name + '.vmo')
            self.models[name] = _read_model(path) if os.path.exists(path) else []
        return self.models[name]

    def hit(self, a, b, ignore_m2=False):
        """Distance from a to the first collision on the straight line to b (WoW coordinates), or None if clear."""
        o, e = np.array(to_internal(a), float), np.array(to_internal(b), float)
        L = float(np.linalg.norm(e - o))
        if L < 1e-6:
            return None
        d = (e - o) / L
        # the spawns in the cells the ray's box covers, each once
        near = {s['id']: s for s in self.unbounded}
        for cx in range(int(min(o[0], e[0]) // CELL), int(max(o[0], e[0]) // CELL) + 1):
            for cy in range(int(min(o[1], e[1]) // CELL), int(max(o[1], e[1]) // CELL) + 1):
                for s in self.cells.get((cx, cy), ()):
                    near[s['id']] = s
        best = None
        for s in near.values():
            if ignore_m2 and s['flags'] & MOD_M2:
                continue
            if s['bound'] is not None and not _ray_box(o, d, s['bound'][0], s['bound'][1], L):
                continue
            mo = s['inv'] @ (o - s['pos']) / s['scale']
            md = s['inv'] @ d
            ml = (best if best is not None else L) / s['scale']
            for lo, hi, tris in self._model(s['name']):
                if _ray_box(mo, md, lo, hi, ml):
                    t = _ray_tris(mo, md, tris, ml)
                    if t is not None:
                        ml = t
                        best = t * s['scale']
        return best

    def clear(self, a, b, ignore_m2=False):
        return self.hit(a, b, ignore_m2) is None

    def down(self, x, y, top, bottom):
        """The height of the first floor straight down from top to bottom at (x, y), collision or terrain, or None."""
        t = self.hit((x, y, top), (x, y, bottom))
        h = top - t if t is not None else None
        ground = self.terrain.height(x, y) if self.terrain else None
        if ground is not None and bottom <= ground <= top and (h is None or ground > h):
            h = ground
        return h

    def drop_ok(self, edge, land, depth=None):
        """Whether a ledge the navmesh found (edge middle, landing just past it; WoW coordinates) is a real way down:
        'drop', 'jump' (over something at the edge no higher than JUMP_CLEAR) or False. From half a yard back to 2 yd
        past the edge, a body's height above the edge (or above what's jumped) is clear, and straight down from 1.5 yd
        past it the first floor (collision or terrain) is the landing (no floor between: a wall with a lower room
        behind it, Scholomance's library over Jandice's room). Errs toward no: a rocky lip sloping off first fails.
        depth: the landing is a water surface, and the first floor down is the bed at least this far under it."""
        nx, ny = land[0] - edge[0], land[1] - edge[1]
        L = math.hypot(nx, ny)
        if L <= 1e-3:
            return False
        nx, ny = nx / L, ny / L

        def clear(h):
            return self.clear((edge[0] - 0.5 * nx, edge[1] - 0.5 * ny, edge[2] + h),
                              (edge[0] + 2 * nx, edge[1] + 2 * ny, edge[2] + h))
        x, y = edge[0] + 1.5 * nx, edge[1] + 1.5 * ny
        if depth is None:
            floor = self.down(x, y, edge[2] + 1.0, land[2] - 3)
            lands = floor is not None and abs(floor - land[2]) <= 1.5
        else:
            floor = self.down(x, y, edge[2] + 1.0, land[2] - depth - 30)
            lands = floor is not None and floor <= land[2] - depth
        kind = False
        if lands:
            if all(clear(h) for h in (KNEE, 1.0, 1.25, 1.5, BODY)):
                kind = 'drop'
            elif all(clear(JUMP_CLEAR + h / 4) for h in range(1, int(BODY * 4) + 1)):
                kind = 'jump'
        return kind
