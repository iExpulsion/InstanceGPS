"""Ground height from AzerothCore's terrain files (maps/<map><gx><gy>.map, written by its map_extractor), as the
server reads them (src/server/game/Grids/GridTerrainData.cpp). The collision files (vmaps) hold only buildings and
objects, so on open ground only these know where the floor is."""
import os, struct

SIZE_OF_GRIDS = 533.33333
MAP_RESOLUTION = 128
MAGIC, VERSION = b'MAPS', 9
NO_HEIGHT, AS_INT16, AS_INT8 = 0x1, 0x2, 0x4
HOLETAB_H = (0x1111, 0x2222, 0x4444, 0x8888)
HOLETAB_V = (0x000F, 0x00F0, 0x0F00, 0xF000)


class Tile:
    def __init__(self, path):
        data = open(path, 'rb').read()
        head = struct.unpack_from('<4s10I', data, 0)
        if head[0] != MAGIC or head[1] != VERSION:
            raise ValueError('%s: not a version %d map file' % (path, VERSION))
        height_off, holes_off, holes_size = head[5], head[9], head[10]
        self.flat, self.v9, self.v8, self.scale, self.holes = None, None, None, 1.0, None
        if height_off:
            magic, flags, base, top = struct.unpack_from('<4sIff', data, height_off)
            o = height_off + 16
            self.base = base
            if flags & NO_HEIGHT:
                self.flat = base
            else:
                fmt, size, self.scale = ('H', 2, (top - base) / 65535) if flags & AS_INT16 else \
                    ('B', 1, (top - base) / 255) if flags & AS_INT8 else ('f', 4, 1.0)
                self.v9 = struct.unpack_from('<%d%s' % (129 * 129, fmt), data, o)
                self.v8 = struct.unpack_from('<%d%s' % (128 * 128, fmt), data, o + 129 * 129 * size)
                if fmt == 'f':
                    self.base = 0.0
        if holes_off and holes_size:
            self.holes = struct.unpack_from('<256H', data, holes_off)

    def hole(self, row, col):
        if not self.holes:
            return False
        cell_row, cell_col = row // 8, col // 8
        hole_row, hole_col = row % 8 // 2, (col - cell_col * 8) // 2
        return bool(self.holes[cell_row * 16 + cell_col] & HOLETAB_H[hole_col] & HOLETAB_V[hole_row])

    def height(self, x, y):
        if self.flat is not None:
            return self.flat
        if self.v9 is None:
            return None
        x = MAP_RESOLUTION * (32 - x / SIZE_OF_GRIDS)
        y = MAP_RESOLUTION * (32 - y / SIZE_OF_GRIDS)
        xi, yi = int(x), int(y)
        x, y = x - xi, y - yi
        xi &= MAP_RESOLUTION - 1
        yi &= MAP_RESOLUTION - 1
        if self.hole(xi, yi):
            return None
        v9, i = self.v9, xi * 129 + yi
        h5 = 2 * self.v8[xi * 128 + yi]
        if x + y < 1:
            if x > y:
                h1, h2 = v9[i], v9[i + 129]
                a, b, c = h2 - h1, h5 - h1 - h2, h1
            else:
                h1, h3 = v9[i], v9[i + 1]
                a, b, c = h5 - h1 - h3, h3 - h1, h1
        else:
            if x > y:
                h2, h4 = v9[i + 129], v9[i + 130]
                a, b, c = h2 + h4 - h5, h4 - h2, h5 - h4
            else:
                h3, h4 = v9[i + 1], v9[i + 130]
                a, b, c = h4 - h3, h3 + h4 - h5, h5 - h4
        return (a * x + b * y + c) * self.scale + self.base


class Terrain:
    """Ground heights of one map; height(x, y) is None where there's no terrain (no tile, or a hole in it)."""

    def __init__(self, maps_dir, mapid):
        self.dir, self.mapid, self.tiles = maps_dir, mapid, {}
        self.ok = bool(maps_dir) and os.path.isdir(maps_dir)

    def tile(self, gx, gy):
        key = (gx, gy)
        if key not in self.tiles:
            path = os.path.join(self.dir, '%03d%02d%02d.map' % (self.mapid, gx, gy))
            self.tiles[key] = Tile(path) if self.ok and os.path.isfile(path) else None
        return self.tiles[key]

    def height(self, x, y):
        t = self.tile(int(32 - x / SIZE_OF_GRIDS), int(32 - y / SIZE_OF_GRIDS))
        return t.height(x, y) if t else None
