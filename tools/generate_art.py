#!/usr/bin/env python3
"""
ROAD RIOT - original pixel-art generator.

Every sprite in the game is authored here, in code, so the art is 100% original,
reproducible and stylistically consistent (one shared palette, one lighting
direction: light from the upper-left, dark 1px outlines like 16-bit sprites).

Run from the project root:
    python3 tools/generate_art.py
Output goes to assets/sprites/. Requires Pillow (pip install pillow).

The generated PNGs are committed to the repo, so you only need to run this if
you want to change the art.
"""
import math
import os
import random

from PIL import Image

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")

# --------------------------------------------------------------------------
# Palette. The Sega Genesis could only show 9-bit colour (8 levels per
# channel), so every colour is snapped to those levels for an authentic feel.
# --------------------------------------------------------------------------
LEVELS = [0, 52, 87, 116, 144, 172, 206, 255]


def gen(r, g, b):
    """Snap an RGB colour to the nearest Genesis level per channel."""
    snap = lambda v: min(LEVELS, key=lambda lv: abs(lv - v))
    return (snap(r), snap(g), snap(b), 255)


CLEAR = (0, 0, 0, 0)
OUTLINE = gen(20, 20, 30)
BLACK = gen(0, 0, 0)
WHITE = gen(255, 255, 255)

GREEN_DK = gen(0, 60, 20)
GREEN = gen(30, 110, 40)
GREEN_MD = gen(60, 150, 50)
GREEN_LT = gen(130, 200, 70)
TRUNK_DK = gen(70, 40, 20)
TRUNK = gen(110, 70, 40)
TRUNK_LT = gen(150, 100, 60)

GREY_DK = gen(70, 70, 80)
GREY = gen(120, 120, 130)
GREY_LT = gen(180, 180, 190)

RED_DK = gen(120, 20, 20)
RED = gen(180, 40, 30)
RED_LT = gen(230, 90, 60)
BEIGE_DK = gen(150, 120, 80)
BEIGE = gen(200, 170, 120)
BEIGE_LT = gen(240, 220, 170)
BLUE_DK = gen(30, 50, 110)
BLUE = gen(60, 100, 180)
BLUE_LT = gen(120, 170, 230)
YELLOW = gen(250, 210, 40)
YELLOW_DK = gen(200, 140, 0)
WINDOW = gen(90, 160, 220)
WINDOW_LIT = gen(250, 230, 130)


class Canvas:
    """Tiny pixel canvas with the drawing helpers we need for sprites."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[CLEAR for _ in range(w)] for _ in range(h)]

    def put(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return CLEAR

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.put(xx, yy, c)

    def hline(self, x0, x1, y, c):
        for x in range(x0, x1 + 1):
            self.put(x, y, c)

    def vline(self, x, y0, y1, c):
        for y in range(y0, y1 + 1):
            self.put(x, y, c)

    def disc(self, cx, cy, r, fn):
        """Filled circle; fn(x, y, nx, ny) returns the colour, where nx/ny is
        the normalised position inside the circle (used for shading)."""
        for y in range(int(cy - r - 1), int(cy + r + 2)):
            for x in range(int(cx - r - 1), int(cx + r + 2)):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                if dx * dx + dy * dy <= r * r:
                    self.put(x, y, fn(x, y, dx / r, dy / r))

    def outline(self, c=OUTLINE):
        """Add a 1px dark outline around all opaque pixels (classic sprite look)."""
        src = [row[:] for row in self.px]
        for y in range(self.h):
            for x in range(self.w):
                if src[y][x][3] == 0:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        xx, yy = x + dx, y + dy
                        if 0 <= xx < self.w and 0 <= yy < self.h and src[yy][xx][3] != 0 and src[yy][xx] != c:
                            self.px[y][x] = c
                            break

    def blit_text(self, text, x, y, c, scale=1):
        cx = x
        for ch in text:
            glyph = FONT.get(ch.upper())
            if glyph is None:
                cx += 4 * scale
                continue
            for gy, row in enumerate(glyph):
                for gx, bit in enumerate(row):
                    if bit == "#":
                        self.rect(cx + gx * scale, y + gy * scale, scale, scale, c)
            cx += (len(glyph[0]) + 1) * scale

    def save(self, name):
        img = Image.new("RGBA", (self.w, self.h))
        img.putdata([p for row in self.px for p in row])
        path = os.path.join(OUT_DIR, name)
        img.save(path)
        print("wrote", os.path.relpath(path))


def text_width(text, scale=1):
    w = 0
    for ch in text:
        g = FONT.get(ch.upper())
        w += ((len(g[0]) if g else 3) + 1) * scale
    return w - scale


def dither(x, y, t):
    """Ordered 2x2 Bayer dither. Returns True if pixel should take the 2nd colour
    for a blend amount t in 0..1. Used for 16-bit style gradients."""
    bayer = ((0.125, 0.625), (0.875, 0.375))
    return t > bayer[y % 2][x % 2]


# --------------------------------------------------------------------------
# 5x7 pixel font (original), used for signs, banners and later the HUD font.
# --------------------------------------------------------------------------
FONT = {
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
    "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "I": ["###", ".#.", ".#.", ".#.", ".#.", ".#.", "###"],
    "J": ["..###", "...#.", "...#.", "...#.", "#..#.", "#..#.", ".##.."],
    "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
    "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
    "Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
    "W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"],
    "X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
    "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
    "Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
    "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
    "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
    "3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
    "4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
    "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
    "6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
    "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
    "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
    "9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
    "!": ["#", "#", "#", "#", "#", ".", "#"],
    "-": [".....", ".....", ".....", "#####", ".....", ".....", "....."],
    ":": [".", "#", ".", ".", ".", "#", "."],
    ".": [".", ".", ".", ".", ".", ".", "#"],
    "/": ["....#", "...#.", "...#.", "..#..", ".#...", ".#...", "#...."],
}


# --------------------------------------------------------------------------
# Scenery sprites
# --------------------------------------------------------------------------
def tree_pine(seed=1):
    rnd = random.Random(seed)
    w, h = 40, 84
    c = Canvas(w, h)
    cx = w // 2
    # trunk
    c.rect(cx - 3, h - 14, 6, 13, TRUNK)
    c.vline(cx - 3, h - 14, h - 2, TRUNK_LT)
    c.vline(cx + 2, h - 14, h - 2, TRUNK_DK)
    # foliage tiers, bottom to top, each a triangle overlapping the previous
    tiers = [(h - 12, 19, 22), (h - 28, 16, 20), (h - 42, 13, 18), (h - 55, 10, 16), (h - 66, 6, 14)]
    for base_y, half, height in tiers:
        for y in range(base_y - height, base_y):
            t = (y - (base_y - height)) / height  # 0 top -> 1 bottom
            hw = max(1, int(half * t + 0.5))
            for x in range(cx - hw, cx + hw + 1):
                rel = (x - cx) / max(1, hw)  # -1 left .. +1 right
                shade = 0.5 + rel * 0.5 + (1 - t) * -0.15 + rnd.uniform(-0.12, 0.12)
                if shade < 0.25:
                    col = GREEN_LT if dither(x, y, 0.5) else GREEN_MD
                elif shade < 0.5:
                    col = GREEN_MD
                elif shade < 0.8:
                    col = GREEN if not dither(x, y, (shade - 0.5) * 2) else GREEN_DK
                else:
                    col = GREEN_DK
                c.put(x, y, col)
        # jagged dark lower rim on each tier
        for x in range(cx - half, cx + half + 1, 2):
            c.put(x, base_y - 1, GREEN_DK)
    c.outline()
    return c


def tree_oak(seed=2):
    rnd = random.Random(seed)
    w, h = 56, 64
    c = Canvas(w, h)
    cx = w // 2
    # trunk with a couple of branches
    c.rect(cx - 3, 34, 7, h - 35, TRUNK)
    c.vline(cx - 3, 34, h - 2, TRUNK_LT)
    c.vline(cx + 3, 34, h - 2, TRUNK_DK)
    for i in range(6):
        c.put(cx - 4 - i, 38 - i, TRUNK)
        c.put(cx + 4 + i, 40 - i, TRUNK_DK)
    # canopy made of overlapping blobs, shaded with light from upper-left
    blobs = [(cx, 20, 16), (cx - 12, 26, 11), (cx + 12, 26, 11), (cx - 7, 12, 10), (cx + 8, 13, 10), (cx, 30, 10)]

    def shade(x, y, nx, ny):
        l = -(nx * 0.6 + ny * 0.8)  # light from up-left
        l += rnd.uniform(-0.25, 0.25)
        if l > 0.55:
            return GREEN_LT
        if l > 0.15:
            return GREEN_MD if not dither(x, y, 0.3) else GREEN_LT
        if l > -0.3:
            return GREEN
        return GREEN_DK if dither(x, y, 0.7) else GREEN

    for bx, by, br in blobs:
        c.disc(bx, by, br, shade)
    # leaf clumps: little dark crescents for texture
    for _ in range(40):
        x, y = rnd.randint(6, w - 7), rnd.randint(4, 38)
        if c.get(x, y)[3] and c.get(x, y + 1)[3]:
            c.put(x, y + 1, GREEN_DK)
    c.outline()
    return c


def bush(seed=3):
    rnd = random.Random(seed)
    c = Canvas(32, 16)

    def shade(x, y, nx, ny):
        l = -(nx * 0.5 + ny * 0.9) + rnd.uniform(-0.3, 0.3)
        return GREEN_LT if l > 0.5 else GREEN_MD if l > 0 else GREEN if l > -0.5 else GREEN_DK

    for bx, by, br in [(9, 10, 7), (17, 8, 8), (24, 11, 6)]:
        c.disc(bx, by, br, shade)
    c.rect(2, 15, 28, 1, CLEAR)
    c.outline()
    return c


def rock():
    c = Canvas(28, 16)

    def shade(x, y, nx, ny):
        l = -(nx * 0.7 + ny * 0.7)
        return GREY_LT if l > 0.4 else GREY if l > -0.3 else GREY_DK

    c.disc(11, 11, 9, shade)
    c.disc(19, 12, 6, shade)
    for x in range(28):
        c.put(x, 15, CLEAR)
    c.outline()
    return c


def house(wall, wall_dk, wall_lt, roof, roof_dk, seed=4, w=72, h=60):
    rnd = random.Random(seed)
    c = Canvas(w, h)
    wall_top = 26
    # walls: front face + darker right side face for depth
    side = 14
    c.rect(1, wall_top, w - side - 2, h - wall_top - 1, wall)
    c.rect(w - side - 1, wall_top + 2, side, h - wall_top - 3, wall_dk)
    # siding lines
    for y in range(wall_top + 3, h - 1, 4):
        c.hline(1, w - side - 2, y, wall_lt)
    # roof: trapezoid with shingle rows
    for y in range(4, wall_top + 1):
        t = (y - 4) / (wall_top - 4)
        inset = int((1 - t) * 14)
        for x in range(inset, w - side + 2 - inset):
            col = roof if (y // 3 + x // 6) % 2 else roof_dk
            if y % 3 == 0:
                col = roof_dk
            c.put(x, y, col)
        # side roof
        for x in range(w - side + 2 - inset, w - inset // 2):
            c.put(x, y, roof_dk)
    # chimney
    c.rect(14, 0, 6, 10, RED_DK)
    c.hline(13, 20, 0, GREY_DK)
    # windows
    for wx in (8, 38):
        c.rect(wx, wall_top + 8, 12, 10, GREY_DK)
        lit = rnd.random() < 0.5
        c.rect(wx + 1, wall_top + 9, 10, 8, WINDOW_LIT if lit else WINDOW)
        c.vline(wx + 6, wall_top + 9, wall_top + 16, GREY_DK)
        c.hline(wx + 1, wx + 10, wall_top + 13, GREY_DK)
        c.put(wx + 2, wall_top + 10, WHITE)
    # door
    c.rect(24, h - 20, 10, 19, TRUNK_DK)
    c.rect(25, h - 19, 8, 18, TRUNK)
    c.put(31, h - 10, YELLOW)
    c.outline()
    return c


def gas_station():
    w, h = 96, 58
    c = Canvas(w, h)
    # canopy on two pillars
    c.rect(2, 8, 60, 8, RED)
    c.hline(2, 61, 8, RED_LT)
    c.hline(2, 61, 15, RED_DK)
    c.blit_text("GAS", 20, 9, WHITE)
    for px in (8, 52):
        c.rect(px, 16, 4, h - 17, GREY_LT)
        c.vline(px + 3, 16, h - 2, GREY)
    # pump
    c.rect(26, h - 16, 10, 15, RED)
    c.rect(28, h - 14, 6, 4, GREY_DK)
    # shop building
    c.rect(62, 20, 32, h - 21, BEIGE)
    c.rect(62, 18, 33, 3, BEIGE_DK)
    c.rect(66, 28, 12, 10, GREY_DK)
    c.rect(67, 29, 10, 8, WINDOW_LIT)
    c.rect(81, h - 18, 9, 17, BLUE_DK)
    # tall price sign
    c.rect(70, 0, 20, 12, YELLOW)
    c.blit_text("24H", 71, 2, RED_DK)
    c.outline()
    return c


def tele_pole():
    c = Canvas(18, 88)
    c.rect(7, 4, 4, 84, TRUNK)
    c.vline(7, 4, 87, TRUNK_LT)
    c.vline(10, 4, 87, TRUNK_DK)
    c.rect(1, 8, 16, 3, TRUNK_DK)
    c.rect(1, 16, 16, 2, TRUNK_DK)
    for x in (2, 6, 11, 15):
        c.rect(x, 6, 2, 2, GREY_LT)
    c.outline()
    return c


def curve_sign(direction):
    """Yellow chevron warning sign on a post. direction -1 = left, 1 = right."""
    c = Canvas(26, 40)
    c.rect(12, 18, 3, 22, GREY)
    c.vline(12, 18, 39, GREY_LT)
    c.rect(1, 2, 24, 18, YELLOW)
    c.hline(1, 24, 2, gen(255, 240, 120))
    c.hline(1, 24, 19, YELLOW_DK)
    # two chevrons
    for k in (0, 8):
        for i in range(6):
            for t in range(3):
                if direction > 0:
                    x = 5 + k + i + t
                else:
                    x = 20 - k - i - t
                c.put(x, 5 + i, BLACK)
                c.put(x, 16 - i, BLACK)
    c.outline()
    return c


def billboard():
    w, h = 96, 56
    c = Canvas(w, h)
    for px in (14, 78):
        c.rect(px, 34, 4, h - 34, TRUNK)
        c.vline(px + 3, 34, h - 1, TRUNK_DK)
    c.rect(0, 0, w, 36, WHITE)
    c.rect(2, 2, w - 4, 32, BLUE_DK)
    # sunset stripes
    for i, col in enumerate((RED, RED_LT, YELLOW_DK, YELLOW)):
        c.rect(2, 22 + i * 3, w - 4, 3, col)
    title = "ROAD RIOT"
    c.blit_text(title, (w - text_width(title, 1)) // 2, 6, YELLOW)
    sub = "RIDE OR DIE"
    c.blit_text(sub, (w - text_width(sub)) // 2, 15, WHITE)
    c.outline()
    return c


def race_gantry(text):
    """Banner spanning the road (START / FINISH). Drawn centred on the road."""
    w, h = 200, 72
    c = Canvas(w, h)
    for px in (2, w - 8):
        c.rect(px, 8, 6, h - 8, GREY_LT)
        c.vline(px + 5, 8, h - 1, GREY_DK)
    # banner: checkered border rows around a red band with 2x-scaled text
    c.rect(0, 4, w, 28, BLACK)
    for x in range(0, w, 4):
        for y in (4, 28):
            col = WHITE if ((x // 4) + (y // 4)) % 2 == 0 else BLACK
            c.rect(x, y, 4, 4, col)
    c.rect(0, 8, w, 20, RED)
    c.hline(0, w - 1, 8, RED_LT)
    c.hline(0, w - 1, 27, RED_DK)
    c.blit_text(text, (w - text_width(text, 2)) // 2, 11, WHITE, scale=2)
    c.outline()
    return c


def cloud(w, h, seed):
    rnd = random.Random(seed)
    c = Canvas(w, h)
    base = h - 3
    x = 5
    while x < w - 5:
        r = rnd.randint(h // 4, h // 2)
        cx = min(max(x, r + 1), w - r - 2)
        cy = base - r + 2

        def shade(px, py, nx, ny):
            if ny > 0.45:
                return gen(170, 200, 230)
            if ny < -0.3 and nx < 0.2:
                return WHITE
            return gen(225, 235, 245) if not dither(px, py, 0.4) else WHITE

        c.disc(cx, cy, r, shade)
        x += rnd.randint(r, r + 6)
    c.rect(2, base, w - 4, 3, CLEAR)
    c.hline(3, w - 4, base - 1, gen(150, 180, 220))
    return c


# --------------------------------------------------------------------------
# Parallax background layers (horizontally tileable)
# --------------------------------------------------------------------------
def periodic_noise(x, period, octaves, seed):
    rnd = random.Random(seed)
    v = 0.0
    for o in range(octaves):
        f = 2 ** o
        phase = rnd.uniform(0, math.tau)
        amp = 1.0 / (1.5 ** o)
        v += amp * math.sin(math.tau * f * x / period + phase)
        v += amp * 0.5 * math.sin(math.tau * (f * 3) * x / period + phase * 2)
    return v


def bg_mountains():
    w, h = 512, 80
    c = Canvas(w, h)
    far = gen(110, 90, 150)
    far_lt = gen(150, 130, 190)
    snow = gen(230, 230, 250)
    near = gen(70, 60, 120)
    near_lt = gen(100, 90, 150)
    # far range
    heights = [int(h * 0.62 - 16 * periodic_noise(x, w, 4, 11)) for x in range(w)]
    for x in range(w):
        top = max(4, heights[x])
        slope = heights[(x + 1) % w] - heights[x - 1]
        for y in range(top, h):
            col = far_lt if slope > 0 else far
            if y - top < 4 and top < h * 0.5:
                col = snow
            elif y - top < 7 and top < h * 0.5 and dither(x, y, 0.5):
                col = snow
            c.put(x, y, col)
    # nearer darker range
    heights2 = [int(h * 0.85 - 14 * periodic_noise(x, w, 3, 23)) for x in range(w)]
    for x in range(w):
        slope = heights2[(x + 1) % w] - heights2[x - 1]
        for y in range(max(0, heights2[x]), h):
            c.put(x, y, near_lt if slope > 0 and y - heights2[x] < 6 else near)
    return c


def bg_hills():
    w, h = 512, 44
    c = Canvas(w, h)
    rnd = random.Random(5)
    hill = gen(40, 110, 60)
    hill_lt = gen(80, 150, 70)
    hill_dk = gen(20, 80, 50)
    heights = [int(h * 0.55 - 9 * periodic_noise(x, w, 3, 31)) for x in range(w)]
    for x in range(w):
        for y in range(heights[x], h):
            d = y - heights[x]
            col = hill_lt if d < 2 else hill if d < 12 or not dither(x, y, (d - 12) / 10) else hill_dk
            c.put(x, y, col)
    # tree line silhouettes on the hills
    x = 0
    while x < w:
        r = rnd.randint(2, 4)
        top = heights[x % w] - r
        for yy in range(top, top + 2 * r + 2):
            for xx in range(x - r, x + r + 1):
                if (xx - x) ** 2 + (yy - top - r) ** 2 <= r * r + 1:
                    c.put(xx % w, yy, hill_dk if xx > x else hill)
        x += rnd.randint(3, 9)
    return c


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    tree_pine(1).save("tree_pine.png")
    tree_oak(2).save("tree_oak.png")
    bush(3).save("bush.png")
    rock().save("rock.png")
    house(RED, RED_DK, RED_LT, GREY_DK, BLACK, seed=4).save("house_red.png")
    house(BEIGE, BEIGE_DK, BEIGE_LT, BLUE_DK, BLACK, seed=7).save("house_beige.png")
    gas_station().save("gas_station.png")
    tele_pole().save("tele_pole.png")
    curve_sign(-1).save("sign_left.png")
    curve_sign(1).save("sign_right.png")
    billboard().save("billboard.png")
    race_gantry("START").save("gantry_start.png")
    race_gantry("FINISH").save("gantry_finish.png")
    cloud(64, 20, 1).save("cloud_a.png")
    cloud(48, 16, 2).save("cloud_b.png")
    cloud(88, 24, 3).save("cloud_c.png")
    bg_mountains().save("bg_mountains.png")
    bg_hills().save("bg_hills.png")


if __name__ == "__main__":
    main()
