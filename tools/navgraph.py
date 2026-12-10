"""A coarse walkable graph of an instance, for the addon to track which walkable layer the player is on.

The client gives addons no height, and one map level can hold several walkable layers (Scholomance's entrance
corridor runs over the room below it). The player can't change layers without walking the stairs between them, so
the addon follows the player from node to node of this graph (Nav.lua) and knows the layer by continuity.

Nodes: the navmesh polygons reachable from the routes, cut into CELL-yard grid cells, kept within CORRIDOR yards of a
route (outdoor-sized maps such as Durnholde had 65,000 nodes, most where no one goes, which cost the addon memory and
time); the pieces of linked polygons in one cell within LAYER yards of height make one node, so stacked layers in a
cell are separate nodes with no edge between them. Edges: polygon links (inside a polygon and across its portals), the build's walk links and bridges
(not teleports: the addon finds the player again after one), and one-way drops off the edge of a layer onto one up
to DROP yards below."""
import collections, math

import navmesh

CELL = 12.0
LAYER = 6.0
DROP = 15.0
EDGE_STEP = 4.0       # yards between samples along a polygon's edges, so thin corridors reach every cell
VERTEX_SNAP = 6.0     # yards: a route vertex this far from the navmesh gets no node
CORRIDOR = 60.0       # yards (2D) from a route's walked segments that the graph covers


def seg_dist(px, py, a, b):
    """2D distance from (px, py) to segment a-b."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    L2 = dx * dx + dy * dy
    t = 0.0 if L2 == 0 else max(0.0, min(1.0, ((px - a[0]) * dx + (py - a[1]) * dy) / L2))
    return math.hypot(a[0] + t * dx - px, a[1] + t * dy - py)


def corridor_test(routes, width=CORRIDOR):
    """A function telling whether WoW point (x, y) is within `width` yards of a walked route segment (teleports left
    out: they'd cover everything between their ends)."""
    buckets = collections.defaultdict(list)
    for R in routes:
        p, tele = R['poly'], set(R.get('tele') or ())
        for i in range(len(p) - 1):
            if i + 1 in tele:   # Lua segment i + 1 is a teleport
                continue
            a, b = p[i], p[i + 1]
            for gx in range(int(min(a[0], b[0]) // width) - 1, int(max(a[0], b[0]) // width) + 2):
                for gy in range(int(min(a[1], b[1]) // width) - 1, int(max(a[1], b[1]) // width) + 2):
                    buckets[(gx, gy)].append((a, b))

    def near(x, y):
        return any(seg_dist(x, y, a, b) <= width for a, b in buckets.get((int(x // width), int(y // width)), ()))
    return near


def build(M, routes, floor_of, cell=CELL, corridor=CORRIDOR):
    """routes: the build's route records (poly = WoW x, y, z points). Returns {'nodes': [(x, y, z, mask)], 'cells'
    (each node's grid cell; a cell's nodes are numbered together, lowest first),
    'edges': [(a, b)] (1-based; b negative for a one-way a -> -b), 'vnode': [[node or 0 per vertex] per route],
    'stacked': cells with two or more nodes, 'nonode': route vertices without a node}."""
    P = M.polys
    router = getattr(M, 'router', None)
    # the router's ledge hops are left out: the graph finds its own drops below, from every ledge
    ledges = getattr(router, 'drop', {})
    extra = {u: [v for v in vs if (u, v) not in ledges] for u, vs in router.extra.items()} if router else {}
    kind = {e: k for e, k in router.kind.items() if e not in ledges} if router else {}

    seeds = set()
    for R in routes:
        for p in R['poly']:
            i = M.find_poly(navmesh.wow_to_rc(p), VERTEX_SNAP)
            if i is not None:
                seeds.add(i)
    reach, stack = set(seeds), list(seeds)
    while stack:
        u = stack.pop()
        for v in list(P[u].links) + list(extra.get(u, ())):
            if v not in reach:
                reach.add(v)
                stack.append(v)

    def cell_of(x, y):
        return int(math.floor(x / cell)), int(math.floor(y / cell))

    # pieces: (poly, cell) -> [sum x, sum y, sum z, count] in WoW coordinates
    pieces = {}
    for i in sorted(reach):
        p = P[i]
        if len(p.verts) < 3:
            continue
        cx, cz = p.center[0], p.center[2]
        pts = [(cx, cz)]
        for gx in range(int(math.floor(p.bmin[2] / cell)), int(math.floor(p.bmax[2] / cell)) + 1):
            for gy in range(int(math.floor(p.bmin[0] / cell)), int(math.floor(p.bmax[0] / cell)) + 1):
                rz, rx = (gx + 0.5) * cell, (gy + 0.5) * cell
                if M._inside(p, rx, rz):
                    pts.append((rx, rz))
        vs = p.verts
        for e in range(len(vs)):
            a, c = vs[e], vs[(e + 1) % len(vs)]
            k = max(1, int(math.hypot(c[0] - a[0], c[2] - a[2]) // EDGE_STEP))
            for j in range(k):
                t = (j + 0.5) / k
                sx, sz = a[0] + (c[0] - a[0]) * t, a[2] + (c[2] - a[2]) * t
                dx, dz = cx - sx, cz - sz
                d = math.hypot(dx, dz)
                if d > 1e-6:
                    m = min(1.0, 0.5 * d)
                    sx, sz = sx + dx / d * m, sz + dz / d * m
                pts.append((sx, sz))
        for rx, rz in pts:
            h = M._height(p, rx, rz)
            key = (i,) + cell_of(rz, rx)
            acc = pieces.setdefault(key, [0.0, 0.0, 0.0, 0])
            acc[0] += rz
            acc[1] += rx
            acc[2] += h
            acc[3] += 1
    if corridor:
        near = corridor_test(routes, corridor)
        pieces = {k: a for k, a in pieces.items() if near(a[0] / a[3], a[1] / a[3])}

    def mean(key):
        a = pieces[key]
        return a[0] / a[3], a[1] / a[3], a[2] / a[3]

    # nodes: per cell, pieces of linked polygons within LAYER yards of the group's lowest
    by_cell = collections.defaultdict(list)
    for key in pieces:
        by_cell[key[1:]].append(key)
    groups = []
    for c in sorted(by_cell):
        keys = sorted(by_cell[c], key=lambda k: (mean(k)[2], k[0]))
        local = []
        for k in keys:
            h, poly = mean(k)[2], k[0]
            join = None
            for g in local:
                if h - g['min'] <= LAYER and any(q in P[poly].links or poly in P[q].links for q in g['polys']):
                    join = g
                    break
            if join is None:
                join = {'cell': c, 'min': h, 'polys': set(), 'pieces': []}
                local.append(join)
            join['polys'].add(poly)
            join['pieces'].append(k)
        groups.extend(local)
    gid = {k: n for n, g in enumerate(groups) for k in g['pieces']}
    by_poly = collections.defaultdict(list)
    for k in sorted(pieces):
        by_poly[k[0]].append(k)

    def nearest(poly, x, y, z):
        """The piece of `poly` nearest WoW point (x, y, z)."""
        best = None
        for k in by_poly[poly]:
            mx, my, mz = mean(k)
            d = math.hypot(mx - x, my - y) + 2 * abs(mz - z)
            if best is None or d < best[0]:
                best = (d, k)
        return best[1]

    edges = set()

    def add(u, v):
        if u != v:
            edges.add((u, v))

    # inside a polygon: its pieces in neighboring cells, then any parts still apart by their nearest pieces
    for poly, ks in by_poly.items():
        if len(ks) < 2:
            continue
        comp = {k: k for k in ks}

        def root(k):
            while comp[k] != k:
                comp[k] = comp[comp[k]]
                k = comp[k]
            return k
        for a in range(len(ks)):
            for b in range(a + 1, len(ks)):
                ka, kb = ks[a], ks[b]
                if max(abs(ka[1] - kb[1]), abs(ka[2] - kb[2])) <= 1:
                    add(gid[ka], gid[kb])
                    add(gid[kb], gid[ka])
                    comp[root(ka)] = root(kb)
        while len({root(k) for k in ks}) > 1:
            r0 = root(ks[0])
            best = None
            for ka in ks:
                if root(ka) != r0:
                    continue
                for kb in ks:
                    if root(kb) == r0:
                        continue
                    (ax, ay, _), (bx, by, _) = mean(ka), mean(kb)
                    d = math.hypot(ax - bx, ay - by)
                    if best is None or d < best[0]:
                        best = (d, ka, kb)
            _, ka, kb = best
            add(gid[ka], gid[kb])
            add(gid[kb], gid[ka])
            comp[root(kb)] = r0

    # across portals (one-way where the navmesh links one way: off-mesh connections)
    for u in sorted(reach):
        if u not in by_poly:
            continue
        for v, (l, r) in P[u].links.items():
            if v in reach and v in by_poly:
                x, y, z = navmesh.rc_to_wow(tuple((l[k] + r[k]) / 2 for k in range(3)))
                add(gid[nearest(u, x, y, z)], gid[nearest(v, x, y, z)])
    # walk links and bridges
    for (a, b), (k, pa, pb) in sorted(kind.items()):
        if k != 'tele' and a in by_poly and b in by_poly:
            add(gid[nearest(a, *navmesh.rc_to_wow(pa))], gid[nearest(b, *navmesh.rc_to_wow(pb))])
    # drops: off an open edge of a layer onto one below it
    for poly, edge, j, land in M.drops(DROP, keep=by_poly):
        add(gid[nearest(poly, *navmesh.rc_to_wow(edge))], gid[nearest(j, *navmesh.rc_to_wow(land))])

    # a cell's groups at one height that meet through a neighbor (polygons the navmesh cut apart around a pillar)
    # are one node; stacked layers never share a neighbor without an edge between them
    groups, edges, moved = merge_level(groups, edges, pieces)
    gid = {k: moved[n] for k, n in gid.items()}
    # node positions and level masks
    nodes = []
    for g in groups:
        sx = sy = sz = 0.0
        n = 0
        mask = 0
        for k in g['pieces']:
            acc = pieces[k]
            sx, sy, sz, n = sx + acc[0], sy + acc[1], sz + acc[2], n + acc[3]
            mask |= floor_of(mean(k))
        # kept inside its cell, so the addon finds the cell from the position (build.py packs whole yards)
        cx, cy = g['cell']
        x = min(max(sx / n, cx * cell), cx * cell + cell - 0.01)
        y = min(max(sy / n, cy * cell), cy * cell + cell - 0.01)
        nodes.append((x, y, sz / n, mask))
    # number the nodes by place (cell, then height), so the output is stable
    order = sorted(range(len(groups)), key=lambda n: (groups[n]['cell'], groups[n]['min']))
    renum = {old: new + 1 for new, old in enumerate(order)}
    nodes = [nodes[old] for old in order]
    cells = [groups[old]['cell'] for old in order]
    out_edges = []
    for u, v in sorted(edges):
        a, b = renum[u], renum[v]
        if (v, u) in edges:
            if a < b:
                out_edges.append((a, b))
        else:
            out_edges.append((a, -b))
    out_edges.sort(key=lambda e: (e[0], abs(e[1])))

    vnode, nonode = [], 0
    for R in routes:
        vn = []
        for p in R['poly']:
            i = M.find_poly(navmesh.wow_to_rc(p), VERTEX_SNAP)
            if i is not None and i in by_poly:
                vn.append(renum[gid[nearest(i, p[0], p[1], p[2])]])
            else:
                vn.append(0)
                nonode += 1
        vnode.append(vn)
    per_cell = collections.Counter(g['cell'] for g in groups)
    return {'nodes': nodes, 'cells': cells, 'edges': out_edges, 'vnode': vnode,
            'stacked': sum(1 for n in per_cell.values() if n > 1), 'nonode': nonode}


def merge_level(groups, edges, pieces):
    """Merge groups of one cell whose pieces all lie within LAYER yards of height and that are joined directly
    or share a neighbor. Returns the new groups and edges (renumbered, no self-loops)."""
    def heights(g):
        return [pieces[k][2] / pieces[k][3] for k in g['pieces']]
    nbr = collections.defaultdict(set)
    for u, v in edges:
        nbr[u].add(v)
        nbr[v].add(u)
    parent = list(range(len(groups)))
    lo = [min(heights(g)) for g in groups]
    hi = [max(heights(g)) for g in groups]

    def root(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    by_cell = collections.defaultdict(list)
    for n, g in enumerate(groups):
        by_cell[g['cell']].append(n)
    for c, ns in by_cell.items():
        changed = True
        while changed:
            changed = False
            for i in range(len(ns)):
                for j in range(i + 1, len(ns)):
                    a, b = root(ns[i]), root(ns[j])
                    if a == b or max(hi[a], hi[b]) - min(lo[a], lo[b]) > LAYER:
                        continue
                    na = {x for m in ns if root(m) == a for x in nbr[m]}
                    nb = {x for m in ns if root(m) == b for x in nbr[m]}
                    ma = {m for m in ns if root(m) == a}
                    mb = {m for m in ns if root(m) == b}
                    if na & mb or nb & ma or (na & nb) - ma - mb:
                        parent[b] = a
                        lo[a], hi[a] = min(lo[a], lo[b]), max(hi[a], hi[b])
                        changed = True
    new_of, out = {}, []
    for n, g in enumerate(groups):
        r = root(n)
        if r not in new_of:
            new_of[r] = len(out)
            out.append({'cell': g['cell'], 'min': lo[r], 'pieces': []})
        out[new_of[r]]['pieces'].extend(g['pieces'])
    new_edges = set()
    for u, v in edges:
        a, b = new_of[root(u)], new_of[root(v)]
        if a != b:
            new_edges.add((a, b))
    return out, new_edges, [new_of[root(n)] for n in range(len(groups))]
