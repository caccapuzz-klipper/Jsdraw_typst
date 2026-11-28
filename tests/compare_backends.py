"""Compile each document with the CeTZ and the SVG backend and compare the PNGs.

Usage:  python tests/compare_backends.py [files...]     (default: examples/*.typ tests/visual/*.typ)

For every file it writes  tests/out/compare/<name>-cetz.png, -svg.png and -diff.png
and prints image sizes and the share of pixels that differ by more than a threshold.
A figure passes when both images have the same size and, after a 1 px Gaussian blur of both
images (which hides sub-pixel anti-aliasing differences between Typst's own curves and the SVG
rasterizer), fewer than MAX_BAD of the pixels differ by more than STRONG in some channel.
A missing, misplaced (> ~1 px) or wrongly colored primitive still shows up clearly.
Exit code 1 if any file fails.
"""
import glob
import os
import subprocess
import sys
import time

from PIL import Image, ImageChops, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "tests", "out", "compare")
PPI = 150
STRONG = 64          # channel difference (after blur) considered "strong"
MAX_BAD = 0.0005     # max share of strongly different pixels (0.05 %)
BLUR = 1.0           # Gaussian blur radius in px applied before comparing


def maxdiff(x, y):
    """Per-pixel maximum channel difference (grayscale image)."""
    r, g, bl = ImageChops.difference(x, y).split()
    return ImageChops.lighter(ImageChops.lighter(r, g), bl)


def blurred_bad_share(a, b):
    """Share of pixels that still differ strongly after blurring both images."""
    mx = maxdiff(a.filter(ImageFilter.GaussianBlur(BLUR)), b.filter(ImageFilter.GaussianBlur(BLUR)))
    return sum(mx.histogram()[STRONG:]) / (a.size[0] * a.size[1])


def compile_png(src, backend, dst):
    t = time.perf_counter()
    r = subprocess.run(
        ["typst", "compile", "--root", ROOT, "--input", "jsdraw-render=" + backend, "--ppi", str(PPI), src, dst],
        capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(f"{src} [{backend}] failed:\n{r.stderr}")
    return time.perf_counter() - t


def compare(src):
    name = os.path.splitext(os.path.basename(src))[0]
    a_path = os.path.join(OUT, f"{name}-cetz.png")
    b_path = os.path.join(OUT, f"{name}-svg.png")
    ta = compile_png(src, "cetz", a_path)
    tb = compile_png(src, "svg", b_path)
    a = Image.open(a_path).convert("RGB")
    b = Image.open(b_path).convert("RGB")
    if a.size != b.size:
        return dict(name=name, ok=False, size=(a.size, b.size), bad=1.0, ta=ta, tb=tb)
    total = a.size[0] * a.size[1]
    raw = maxdiff(a, b).histogram()
    any_diff = sum(raw[8:]) / total                       # any visible raw difference
    mx = maxdiff(a.filter(ImageFilter.GaussianBlur(BLUR)), b.filter(ImageFilter.GaussianBlur(BLUR)))
    bad = sum(mx.histogram()[STRONG:]) / total
    # visual diff: differences in red on a light version of the cetz image
    vis = Image.blend(a, Image.new("RGB", a.size, "white"), 0.7)
    vis.paste((255, 0, 0), mask=mx.point(lambda v: 255 if v >= STRONG else 0))
    vis.save(os.path.join(OUT, f"{name}-diff.png"))
    return dict(name=name, ok=bad <= MAX_BAD, size=a.size, bad=bad, any=any_diff, ta=ta, tb=tb)


def main():
    os.makedirs(OUT, exist_ok=True)
    files = sys.argv[1:] or sorted(glob.glob(os.path.join(ROOT, "examples", "*.typ")) +
                                   glob.glob(os.path.join(ROOT, "tests", "visual", "*.typ")))
    failed = 0
    print(f"{'file':<22} {'size (px)':<14} {'raw>8':>8} {'blur>64':>8} {'cetz s':>7} {'svg s':>7}  result")
    for f in files:
        r = compare(f)
        size = f"{r['size'][0]}x{r['size'][1]}" if isinstance(r["size"][0], int) else f"{r['size'][0]}!={r['size'][1]}"
        print(f"{r['name']:<22} {size:<14} {r.get('any', 1.0):>8.3%} {r['bad']:>8.3%} {r['ta']:>7.2f} {r['tb']:>7.2f}  "
              f"{'OK' if r['ok'] else 'FAIL'}")
        failed += not r["ok"]
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
