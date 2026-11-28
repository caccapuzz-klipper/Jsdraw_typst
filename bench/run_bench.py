"""Benchmark `typst compile` times for jsdraw (needs typst on PATH).

    python bench/run_bench.py [--runs 3]

Each measurement is a fresh `typst compile` process (no warm cache between runs); the
median of --runs runs is reported. Results are printed and written to bench/RESULTS.md.
"""
import os
import platform
import statistics
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORK = os.path.join(ROOT, "bench", "work")
RUNS = int(sys.argv[sys.argv.index("--runs") + 1]) if "--runs" in sys.argv else 3

# Workloads: JS that draws exactly N primitives.
WORKLOADS = {
    # all lines, one style set once (cheapest per primitive)
    "linee": """
style({ width: 0.3, stroke: "#334" });
for (let i = 0; i < N; i++) {
  const a = i * 2.39996, r = Math.sqrt(i / N) * 5;
  line(r * Math.cos(a), r * Math.sin(a), r * Math.cos(a) + 0.2, r * Math.sin(a) + 0.2);
}""",
    # mixed primitives, every one with its own options object and transforms
    "misto": """
const pal = ["#1f77b4", "#ff7f0e", "#2ca02c", "#d62728", "#9467bd", "#8c564b", "#e377c2", "#7f7f7f"];
for (let i = 0; i < N; i++) {
  const a = i * 2.39996, r = Math.sqrt(i / N) * 5, x = r * Math.cos(a), y = r * Math.sin(a), c = pal[i % 8];
  switch (i % 4) {
    case 0: line(x, y, x + 0.2, y + 0.1, { stroke: c, width: 0.5 }); break;
    case 1: circle(x, y, 0.06, { fill: c, stroke: null }); break;
    case 2: push(); translate(x, y); rotate(i); rect(-0.05, -0.05, 0.1, 0.1, { stroke: c }); pop(); break;
    case 3: bezier(x, y, x + 0.1, y + 0.2, x + 0.2, y, { stroke: c, width: 0.4 }); break;
  }
}""",
}
SIZES = [10, 1000, 10000]


def write(name, text):
    path = os.path.join(WORK, name)
    with open(path, "w", encoding="utf8") as f:
        f.write(text)
    return path


def time_compile(path):
    times = []
    for _ in range(RUNS):
        t = time.perf_counter()
        r = subprocess.run(["typst", "compile", "--root", ROOT, path, os.path.join(WORK, "out.pdf")],
                           capture_output=True, text=True)
        times.append(time.perf_counter() - t)
        if r.returncode != 0:
            raise RuntimeError(f"{path}:\n{r.stderr}")
    return statistics.median(times)


def figure_doc(js, n, backend):
    js = js.replace("N", str(n)).replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    return ('#import "/lib.typ": jsdraw\n#set page(width: auto, height: auto, margin: 5mm)\n'
            f'#jsdraw(unit: 1cm, render: "{backend}", threshold: 1000000, "{js}")\n')


def engine_doc(js, n):
    js = js.replace("N", str(n)).replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    return f'#import "/lib.typ": jsdraw-eval\n#jsdraw-eval("{js}").cmds.len()\n'


def main():
    os.makedirs(WORK, exist_ok=True)
    ver = subprocess.run(["typst", "--version"], capture_output=True, text=True).stdout.strip()
    lines = [f"# jsdraw benchmark", "",
             f"{ver}, {platform.system()} {platform.release()}, {platform.processor() or platform.machine()}, "
             f"median of {RUNS} fresh `typst compile` runs (PDF output).", ""]

    # fixed costs
    fixed = [
        ("documento vuoto", "Ciao\n"),
        ("import di CeTZ 0.5.3", '#import "@preview/cetz:0.5.3"\nCiao\n'),
        ("import di jsdraw (plugin + CeTZ)", '#import "/lib.typ": jsdraw\nCiao\n'),
        ("motore JS: `run-js(\"1\")`", '#import "/lib.typ": run-js\n#run-js("1")\n'),
        ("motore JS + shim, figura vuota", '#import "/lib.typ": jsdraw-eval\n#jsdraw-eval("").count\n'),
        ("1 cerchio, backend cetz", '#import "/lib.typ": jsdraw\n#jsdraw(render: "cetz", "circle(0,0,1)")\n'),
        ("1 cerchio, backend svg", '#import "/lib.typ": jsdraw\n#jsdraw(render: "svg", "circle(0,0,1)")\n'),
    ]
    lines += ["## Costo fisso", "", "| documento | tempo |", "|---|---:|"]
    print("fixed costs")
    for label, doc in fixed:
        t = time_compile(write("fixed.typ", doc))
        print(f"  {label:<40} {t * 1000:7.0f} ms")
        lines.append(f"| {label} | {t * 1000:.0f} ms |")

    lines += ["", "## Tempo per numero di primitive", "",
              "Colonna *motore JS*: solo esecuzione del codice e trasferimento dei comandi a Typst (`jsdraw-eval`), "
              "senza rendering.", "",
              "| carico | primitive | motore JS | backend cetz | backend svg | cetz / svg |",
              "|---|---:|---:|---:|---:|---:|"]
    print("scaling")
    for wname, js in WORKLOADS.items():
        for n in SIZES:
            te = time_compile(write("engine.typ", engine_doc(js, n)))
            tc = time_compile(write("cetz.typ", figure_doc(js, n, "cetz")))
            ts = time_compile(write("svg.typ", figure_doc(js, n, "svg")))
            print(f"  {wname:<6} {n:>6}: engine {te:6.2f}s  cetz {tc:6.2f}s  svg {ts:6.2f}s")
            lines.append(f"| {wname} | {n:,} | {te:.2f} s | {tc:.2f} s | {ts:.2f} s | {tc / ts:.1f}× |".replace(",", "."))
    with open(os.path.join(ROOT, "bench", "RESULTS.md"), "w", encoding="utf8") as f:
        f.write("\n".join(lines) + "\n")
    print("\nwritten bench/RESULTS.md")


if __name__ == "__main__":
    main()
