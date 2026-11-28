"""jsdraw test suite (needs: typst on PATH, Python 3 with Pillow).

    python tests/run_tests.py            run everything
    python tests/run_tests.py --update   regenerate the reference PNGs in tests/ref/
    python tests/run_tests.py visual     only one group: visual | errors | backends

Groups
  visual    tests/visual/*.typ and examples/*.typ are compiled (default backend) to PNG and compared
            with tests/ref/<name>.png (blur-tolerant pixel comparison, see compare_backends.py).
  errors    every tests/errors/*.typ must FAIL to compile, and stderr must contain the text after
            `// expect:` on its first line (`\\n` stands for a newline).
  backends  every visual test and example compiled with the CeTZ and with the SVG backend
            must give equivalent images (tests/compare_backends.py).
"""
import glob
import os
import subprocess
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compare_backends as cb  # noqa: E402

ROOT = cb.ROOT
OUT = os.path.join(ROOT, "tests", "out")
REF = os.path.join(ROOT, "tests", "ref")
PPI = 110


def typst(*args):
    return subprocess.run(["typst", "compile", "--root", ROOT, *args], capture_output=True, text=True)


def visual_files():
    return sorted(glob.glob(os.path.join(ROOT, "tests", "visual", "*.typ"))) + \
        sorted(glob.glob(os.path.join(ROOT, "examples", "*.typ")))


def run_visual(update):
    os.makedirs(os.path.join(OUT, "visual"), exist_ok=True)
    os.makedirs(REF, exist_ok=True)
    fails = 0
    for f in visual_files():
        name = os.path.splitext(os.path.basename(f))[0]
        out = os.path.join(OUT, "visual", name + ".png")
        ref = os.path.join(REF, name + ".png")
        r = typst("--ppi", str(PPI), f, out)
        if r.returncode != 0:
            print(f"  FAIL visual/{name}: compile error\n{r.stderr}")
            fails += 1
            continue
        if update or not os.path.exists(ref):
            Image.open(out).save(ref)
            print(f"  REF  visual/{name}: reference written")
            continue
        a, b = Image.open(ref).convert("RGB"), Image.open(out).convert("RGB")
        if a.size != b.size:
            print(f"  FAIL visual/{name}: size {b.size} != reference {a.size}")
            fails += 1
            continue
        bad = cb.blurred_bad_share(a, b)
        ok = bad <= cb.MAX_BAD
        print(f"  {'ok  ' if ok else 'FAIL'} visual/{name}  ({bad:.3%} pixels differ)")
        fails += not ok
    return fails


def run_errors():
    fails = 0
    for f in sorted(glob.glob(os.path.join(ROOT, "tests", "errors", "*.typ"))):
        name = os.path.basename(f)
        first = open(f, encoding="utf8").readline()
        assert first.startswith("// expect:"), f"{name}: first line must be `// expect: ...`"
        expect = first[len("// expect:"):].strip().replace("\\n", "\n")
        r = typst(f, os.path.join(OUT, "error.pdf"))
        if r.returncode == 0:
            print(f"  FAIL errors/{name}: compiled without error")
            fails += 1
        elif expect not in r.stderr:
            print(f"  FAIL errors/{name}: expected {expect!r}, got:\n{r.stderr}")
            fails += 1
        else:
            print(f"  ok   errors/{name}")
    return fails


def run_backends():
    os.makedirs(cb.OUT, exist_ok=True)
    fails = 0
    for f in visual_files():
        r = cb.compare(f)
        print(f"  {'ok  ' if r['ok'] else 'FAIL'} backends/{r['name']}  (cetz {r['ta']:.2f}s, svg {r['tb']:.2f}s, "
              f"{r['bad']:.3%} pixels differ)")
        fails += not r["ok"]
    return fails


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    update = "--update" in sys.argv
    groups = args or ["visual", "errors", "backends"]
    total = 0
    for g in groups:
        print(f"[{g}]")
        total += {"visual": lambda: run_visual(update), "errors": run_errors, "backends": run_backends}[g]()
    print("\nALL TESTS PASSED" if total == 0 else f"\n{total} TEST(S) FAILED")
    sys.exit(1 if total else 0)


if __name__ == "__main__":
    main()
