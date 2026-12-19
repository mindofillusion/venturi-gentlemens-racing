"""Propose VTC steering only, from one contrasted closed line. No ROM writes."""

import sys
from pathlib import Path
import numpy as np
from PIL import Image

STEP = 0.04712389


def silhouette(file):
    with Image.open(file) as im:
        if im.width * im.height > 24000000 or min(im.size) < 20:
            raise ValueError("dimensions")
        w, h = im.size
        im.thumbnail((720, 720), Image.Resampling.LANCZOS)
        rgba = im.convert("RGBA")
        light = Image.new("RGB", im.size, "white")
        light.paste(rgba, mask=rgba.getchannel("A"))
        a = np.asarray(light.convert("L"), float)
    if np.median(np.r_[a[:, 0], a[:, -1], a[0], a[-1]]) < 128:
        a = 255 - a
    if a.max() - a.min() < 90:
        raise ValueError("contraste")
    ink = a < (a.max() + a.min()) / 2
    if ink.mean() > 0.35 or ink.sum() < 60:
        raise ValueError("trait")
    return np.pad(ink, 2), complex(w / a.shape[1], h / a.shape[0])


def skeleton(b):
    # Zhang-Suen thinning, keep endpoints and topology.
    m = b.astype(np.uint8)
    for _ in range(90):
        changed = False
        for p in (0, 1):
            q = [
                m[:-2, 1:-1],
                m[:-2, 2:],
                m[1:-1, 2:],
                m[2:, 2:],
                m[2:, 1:-1],
                m[2:, :-2],
                m[1:-1, :-2],
                m[:-2, :-2],
            ]
            d = sum(q)
            rise = sum((1 - x) * y for x, y in zip(q, q[1:] + q[:1]))
            a, e, s, w = q[::2]
            safe = 1 - (a * w * (e | s) if p else e * s * (a | w))
            rm = (m[1:-1, 1:-1] * safe * (d >= 2) * (d <= 6) * (rise == 1)).astype(bool)
            if rm.any():
                m[1:-1, 1:-1][rm] = 0
                changed = True
        if not changed:
            break
    if m.sum() > 24000:
        raise ValueError("complexite")
    return {complex(x, y) for y, x in zip(*np.nonzero(m))}


def loop(points):
    # Ignore diagonal shortcuts at right angles. Remove spurs before ordering.
    dirs = (1, 1j, -1, -1j)
    graph = {}
    for z in points:
        ns = {z + d for d in dirs if z + d in points}
        ns.update(
            z + d + d * 1j
            for d in dirs
            if z + d + d * 1j in points
            and z + d not in points
            and z + d * 1j not in points
        )
        graph[z] = ns
    todo = [z for z in graph if len(graph[z]) < 2]
    while todo:
        z = todo.pop()
        for p in graph.pop(z, ()):
            graph[p].remove(z)
            if len(graph[p]) < 2:
                todo.append(p)
    cycles = []
    for first in sorted(graph, key=lambda x: (x.real, x.imag)):
        if first not in graph:
            continue
        todo = [first]
        path = []
        simple = True
        while todo:
            z = todo.pop()
            if z not in graph:
                continue
            ns = graph.pop(z)
            simple &= len(ns) == 2
            todo.extend(sorted(ns, key=lambda x: (x.real, x.imag)))
            path.append(z)
        if simple and len(path) > 60:
            cycles.append(path)
    cycles.sort(key=len, reverse=True)
    if not cycles or len(cycles) > 1 and len(cycles[1]) > 0.25 * len(cycles[0]):
        raise ValueError("boucle")
    a = np.array(cycles[0]) - 1.5 - 1.5j
    if len(a) < 0.55 * len(points):
        raise ValueError("ambigu")
    return a


def blur(a, s):
    r = int(np.ceil(3 * s))
    t = np.arange(-r, r + 1)
    weights = np.exp(-0.5 * (t / s) ** 2)
    return np.convolve(np.pad(a, r, mode="wrap"), weights / weights.sum(), "valid")


def propose(file, n, reverse=False):
    if not 24 <= n <= 256:
        raise ValueError("segments")
    mask, scale = silhouette(file)
    z = loop(skeleton(mask))
    z = z.real * scale.real + 1j * z.imag * scale.imag
    if (np.sum((z.conjugate() * np.roll(z, -1)).imag) < 0) != reverse:
        z = z[::-1]
    z = blur(z, max(1, len(z) / n * 0.24))
    z = np.r_[z, z[0]]
    arc = np.r_[0, np.cumsum(abs(np.diff(z)))]
    target = np.interp(np.linspace(0, arc[-1], n, endpoint=False), arc, z)
    tangent = np.angle(np.roll(target, -1) - np.roll(target, 1))
    bend = abs(np.angle(np.exp(1j * (tangent - np.roll(tangent, 1)))))
    first = int(np.argmin(blur(bend, 2)))
    target = np.roll(target, -first)
    tangent = np.roll(tangent, -first)
    # Midpoint integrator in plan.au3. Quantise headings, not independent bends.
    best = None
    for radius in (0.55, 1, 1.6, 2.5, 4):
        course = blur(np.exp(1j * tangent), radius)
        a = np.unwrap(np.angle(np.r_[course, course[0]]))
        if abs(abs(a[-1] - a[0]) - 2 * np.pi) > 0.01:
            continue
        for bias in np.arange(-0.45, 0.5, 0.1):
            h = np.rint((a - a[0]) / STEP + bias).astype(int)
            if abs(h[-1]) != 133:
                continue
            for _ in range(2):
                for j in range(1, n):
                    h[j] = max(h[j - 1] - 6, min(h[j - 1] + 6, h[j]))
                for j in range(n - 1, 0, -1):
                    h[j] = max(h[j + 1] - 6, min(h[j + 1] + 6, h[j]))
            curve = -np.diff(h)
            if abs(curve).max() > 6:
                continue
            p = np.r_[0, np.cumsum(np.exp(1j * (-0.42 + STEP * (h[1:] + h[:-1]) / 2)))]
            gap = abs(p[-1]) / n
            # Fit the image to the raw world coordinates. The optional visual
            # closure distributes the small remaining gap in the same way.
            path = p[:-1] - p[-1] * np.arange(n) / n
            z0 = target - target.mean()
            factor = np.vdot(z0, path - path.mean()) / np.vdot(z0, z0)
            offset = path.mean() - factor * target.mean()
            error = abs(path - offset - factor * target)
            score = (error.mean() + 0.4 * error.max()) / n + gap
            if best is None or score < best[0]:
                best = (score, curve, offset, factor, gap, error.max())
    if not best or best[4] > 0.08 or best[5] > 0.055 * n:
        raise ValueError("geometrie")
    _, curve, offset, factor, gap, err = best
    return dict(
        courbes=",".join(map(str, curve)),
        x=offset.real,
        y=offset.imag,
        zoom=abs(factor),
        angle=np.degrees(np.angle(factor)),
        ecart=err,
        fermeture=gap * n,
    )


if __name__ == "__main__":
    try:
        result = propose(sys.argv[1], int(sys.argv[2]), int(sys.argv[4]))
    except (OSError, ValueError, Image.DecompressionBombError) as e:
        print(e, file=sys.stderr)
        sys.exit(2)
    Path(sys.argv[3]).write_text(
        "[plan]\n" + "".join(f"{k}={v}\n" for k, v in result.items()), encoding="ascii"
    )
