"""Original tileable hand-painted surface maps for Saina's continuous estate."""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1] / "assets" / "estate-surface"
ROOT.mkdir(parents=True, exist_ok=True)
N = 512
Y, X = np.indices((N, N), dtype=np.float32) / N


def noise(frequency, rng):
    """Periodic smooth value noise; no hard seams at material borders."""
    data = rng.random((frequency, frequency))
    x, y = X * frequency, Y * frequency
    ix, iy = x.astype(int), y.astype(int)
    tx, ty = x - ix, y - iy
    tx = tx * tx * (3 - 2 * tx)
    ty = ty * ty * (3 - 2 * ty)
    nx, ny = (ix + 1) % frequency, (iy + 1) % frequency
    return ((1-ty) * ((1-tx)*data[iy,ix] + tx*data[iy,nx])
            + ty * ((1-tx)*data[ny,ix] + tx*data[ny,nx])) - .5


def save(name, color):
    color = np.clip(color, 0, 255).astype(np.uint8)
    Image.fromarray(color).save(ROOT / (name + ".webp"), format="WEBP", quality=89, method=6)


def variation(rng):
    return 25*noise(3, rng) + 19*noise(9, rng) + 14*noise(27, rng) + 13*noise(81, rng) + rng.normal(0, 2, X.shape)


def mortar(tile_u, tile_v, edge, wave):
    d = np.minimum.reduce([tile_u, 1-tile_u, tile_v, 1-tile_v])
    return np.clip((d + wave*.028-edge)/.047, 0, 1)


def tiles(name, colors, grout, columns, rows, seed, stagger=.5, edge=.018):
    rng = np.random.default_rng(seed)
    gx, gy = X * columns, Y * rows
    sy = np.floor(gy)
    gx = gx + (sy % 2) * stagger
    sx = np.floor(gx)
    row_color = rng.integers(0, len(colors), (rows, columns))
    base = np.asarray(colors)[row_color[sy.astype(int) % rows, sx.astype(int) % columns]].astype(float)
    frac_x, frac_y = gx - sx, gy - sy
    m = mortar(frac_x, frac_y, edge, noise(29, rng))
    rough = variation(rng)[..., None]
    bevel = np.minimum(np.minimum(frac_x, frac_y), .12) / .12
    relief = np.where(bevel < .8, (1-bevel)*9, 0)
    blended = (base + relief[..., None] + rough) * m[..., None] + (np.asarray(grout)+rough*.61) * (1-m[..., None])
    save(name, blended)


def grass():
    rng = np.random.default_rng(251)
    broad = np.clip(.46 + noise(3, rng) + .67 * noise(8, rng), 0, 1)[..., None]
    shadow = np.array([47, 74, 37])
    sun = np.array([101, 131, 54])
    ground = shadow * broad + sun * (1-broad)
    fibre = variation(rng) * .96
    grit = rng.random(X.shape)
    ground += fibre[..., None]
    ground[grit > .990] += np.array([27, 29, 10])
    ground[grit < .013] -= np.array([13, 15, 9])
    save("garden", ground)


def timber():
    rng = np.random.default_rng(717)
    p = X * 7
    boards = np.floor(p).astype(int)
    tones = np.array([[157,94,49],[133,78,41],[170,105,58],[149,87,45],[139,84,49],[162,100,59],[148,84,41]])
    grain = 8 * np.sin((p + noise(6, rng)*.22) * 35 * np.pi) + 7 * noise(45, rng)
    value = variation(rng)*.48 + grain
    shade = tones[boards] + value[..., None]
    slit = np.minimum(p-boards, boards+1-p)
    shade[slit < .023] *= .54
    save("walnut", shade)


def plaster():
    rng = np.random.default_rng(934)
    pigment = np.array([203, 172, 133])
    beauty = variation(rng) * .7 + 18*noise(5,rng)
    bloom = np.sin(X*12*np.pi + noise(5,rng)) * np.sin(Y*12*np.pi + noise(5,rng))
    save("lime", pigment + (beauty + bloom*3)[...,None])


def road():
    rng = np.random.default_rng(414)
    grey = variation(rng) * .85 + rng.normal(0, 6, X.shape) + noise(2, rng) * 8
    save("road", np.array([83,91,90]) + grey[..., None])


grass()
plaster()
timber()
road()
tiles("limestone", [(192,174,145),(174,151,122),(201,189,168),(207,187,154),(185,166,146)], (116,109,96), 6, 6, 631, .5)
tiles("terracotta", [(172,117,77),(180,129,96),(158,108,79),(196,143,99),(155,107,75)], (96,75,59), 5, 10, 671, .5)
tiles("courtyard", [(204,188,163),(147,169,145),(177,191,166),(221,208,182),(197,185,154)], (110,116,100), 7, 7, 995, 0)

def pool():
    rng = np.random.default_rng(136)
    high = np.array([85, 147, 151])
    low = np.array([35, 91, 105])
    wave = .50 + noise(4, rng)*.9
    primary = np.sin((X*7 + Y*4 + noise(4,rng)*.31)*2*np.pi)
    cross = np.sin((X*3 - Y*8 + noise(9,rng)*.23)*2*np.pi)
    highlight = np.power((primary+cross+2.0) * .25, 6) * 58
    save("howz", low + (high-low) * wave[...,None] + highlight[...,None])


def fabric():
    rng = np.random.default_rng(202)
    fibres = np.sin(X*128*np.pi) * 3 + np.sin(Y*106*np.pi) * 2
    shade = np.array([203, 172, 155]) + (fibres + variation(rng)*.43)[...,None]
    save("weave", shade)

pool()
fabric()
