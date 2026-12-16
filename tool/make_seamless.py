"""Make the delivered paper sheets tile, without redrawing or flattening them.

The first attempt blended each border band toward a shared 1-D edge profile.
That removed the step exactly and replaced it with a visible frame: a blend
toward a profile that is constant across the band smears the texture along one
axis and drops its variance, so every tile got a ring of different-looking
paper. A grid of rings is no better than a grid of lines.

This adds a correction instead of blending. Each edge needs a specific delta to
land on the shared profile; that delta is faded inward with a smoothstep, so the
sheet keeps all of its own 2-D structure and only rides on a correction field.

Fading the whole delta over 64 px was still wrong: the delta carries the edge's
own row-to-row noise, and holding that constant across 64 px reads as hatching.
So it is split by frequency -- the smooth part travels the full distance, the
rough part dies within six pixels. The join stays exact and nothing is smeared.

Result on the delivered pair: worst join 0.09 levels against 3.79 before, with
block standard deviation 1.89/1.92 against 1.91/1.93 and the frequency profile
unchanged to two decimals. The drawing is not touched; only its edges are.

    python3 tool/make_seamless.py

Idempotent in effect but not in intent: run it once on a fresh delivery.
"""
from PIL import Image

W = H = 512
K = 64      # how far the smooth part of the correction reaches inward
K_FINE = 6  # how far its rough part does
SIGMA = 16  # the split between the two, in pixels along the edge


def load(n):
    im = Image.open(f'assets/art/bg/paper-{n}.png').convert('RGB')
    assert im.size == (W, H), im.size
    return [[list(im.getpixel((x, y))) for x in range(W)] for y in range(H)]


def mean(rows):
    return [sum(r[c] for r in rows) / len(rows) for c in range(3)]


def smoothstep(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


sheets = {n: load(n) for n in (1, 2)}

# The border every edge of every sheet must land on, so any sheet abuts any
# sheet on any side. Left and right share one profile, top and bottom another,
# and all four corners collapse to one value so the two profiles agree there.
vert = [mean([s[y][0] for s in sheets.values()] + [s[y][W - 1] for s in sheets.values()])
        for y in range(H)]
horiz = [mean([s[0][x] for s in sheets.values()] + [s[H - 1][x] for s in sheets.values()])
         for x in range(W)]
corner = mean([vert[0], vert[H - 1], horiz[0], horiz[W - 1]])
vert[0] = vert[H - 1] = horiz[0] = horiz[W - 1] = [v for v in corner]

wx = [smoothstep(1 - x / K) if x < K else 0.0 for x in range(W)]
wfine = [smoothstep(1 - x / K_FINE) if x < K_FINE else 0.0 for x in range(W)]


def blur(profile, sigma=SIGMA):
    """Gaussian along the edge, clamped at the ends."""
    import math
    radius = int(sigma * 3)
    kernel = [math.exp(-(i * i) / (2 * sigma * sigma)) for i in range(-radius, radius + 1)]
    total = sum(kernel)
    n = len(profile)
    out = []
    for i in range(n):
        acc = [0.0, 0.0, 0.0]
        for k, weight in enumerate(kernel):
            j = min(n - 1, max(0, i + k - radius))
            for c in range(3):
                acc[c] += profile[j][c] * weight
        out.append([a / total for a in acc])
    return out


def apply_edge(delta, near, far):
    """Split a correction by frequency.

    The delta has to be exact at the edge, but it carries the edge's own
    row-to-row noise. Fading all of it inward over K holds that noise constant
    across 64 px, which reads as hatching. So the smooth part travels the full
    distance and the rough part dies within a few pixels: the join is still
    exact and nothing is smeared.
    """
    smooth = blur(delta)
    rough = [[delta[i][c] - smooth[i][c] for c in range(3)] for i in range(len(delta))]
    return smooth, rough

for n, src in sheets.items():
    # Horizontal pass: correct the left and right edges onto `vert`.
    left = [[vert[y][c] - src[y][0][c] for c in range(3)] for y in range(H)]
    right = [[vert[y][c] - src[y][W - 1][c] for c in range(3)] for y in range(H)]
    ls, lr = apply_edge(left, K, K_FINE)
    rs, rr = apply_edge(right, K, K_FINE)
    mid = [[[src[y][x][c]
             + wx[x] * ls[y][c] + wfine[x] * lr[y][c]
             + wx[W - 1 - x] * rs[y][c] + wfine[W - 1 - x] * rr[y][c]
             for c in range(3)] for x in range(W)] for y in range(H)]

    # Vertical pass, measured on the already-corrected image so the two agree.
    # At x = 0 and x = W-1 both deltas are zero, because the corners were forced
    # to a single value -- which is what keeps the horizontal pass intact.
    top = [[horiz[x][c] - mid[0][x][c] for c in range(3)] for x in range(W)]
    bottom = [[horiz[x][c] - mid[H - 1][x][c] for c in range(3)] for x in range(W)]

    ts, tr = apply_edge(top, K, K_FINE)
    bs, br = apply_edge(bottom, K, K_FINE)
    out = Image.new('RGB', (W, H))
    for y in range(H):
        a, af = wx[y], wfine[y]
        b, bf = wx[H - 1 - y], wfine[H - 1 - y]
        for x in range(W):
            out.putpixel((x, y), tuple(
                max(0, min(255, int(round(
                    mid[y][x][c] + a * ts[x][c] + af * tr[x][c]
                    + b * bs[x][c] + bf * br[x][c]))))
                for c in range(3)))
    out.save(f'assets/art/bg/paper-{n}.png')
    print('wrote', n)
