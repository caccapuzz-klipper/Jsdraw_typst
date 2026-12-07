"""Build the folder to submit to typst/packages, and check it.

    python tools/package.py            build dist/preview/<name>/<version>/ and check it
    python tools/package.py --no-compile   skip the test compilation

The folder contains only what the package needs at compile time plus its documentation and licenses.
Copy it to packages/preview/<name>/<version>/ of your fork of https://github.com/typst/packages.

Checks:
  * typst.toml has the fields Typst Universe requires, and a short description;
  * every relative path used by the .typ files (imports, plugin(), read()) exists in the folder;
  * README.md imports "@preview/<name>:<version>" (not "@local", not another version);
  * README.md links a tag or commit, not a moving branch (main/master) of the repository;
  * no excluded/development file slipped in (.git, tests, wasm sources, ...);
  * when `typst` is on the PATH: every ```typ example of README.md that imports the package compiles
    against the built folder (`typst compile --package-path dist`).
Exit status 1 if a check fails.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile

try:
    import tomllib
except ImportError:  # Python < 3.11
    tomllib = None

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# What goes into the published package (everything else stays in the repository only).
INCLUDE = ["typst.toml", "lib.typ", "src", "js", "plugin", "README.md", "LICENSE", "LICENSES"]
FORBIDDEN = [".git", "wasm", "tests", "bench", "examples", "tools", "install-local.ps1", ".gitignore",
             ".gitattributes", "dist"]


def read_manifest():
    text = open(os.path.join(ROOT, "typst.toml"), encoding="utf8").read()
    if tomllib:
        return tomllib.loads(text)["package"]
    pkg = {}  # minimal fallback: key = "string" / key = [ "a", "b" ]
    for m in re.finditer(r'^(\w+)\s*=\s*(".*?"|\[.*?\])\s*$', text, re.M | re.S):
        v = m.group(2)
        pkg[m.group(1)] = re.findall(r'"(.*?)"', v) if v.startswith("[") else v[1:-1]
    return pkg


def check_manifest(pkg, errors):
    for k in ["name", "version", "entrypoint", "authors", "license", "description"]:
        if not pkg.get(k):
            errors.append(f"typst.toml: missing '{k}' (required by Typst Universe)")
    name, desc = pkg.get("name", ""), pkg.get("description", "")
    if "typst" in name.lower():
        errors.append("typst.toml: the package name must not contain 'typst'")
    if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", name):
        errors.append(f"typst.toml: the name {name!r} must be kebab-case")
    if not re.fullmatch(r"\d+\.\d+\.\d+", pkg.get("version", "")):
        errors.append("typst.toml: the version must be MAJOR.MINOR.PATCH")
    if len(desc) > 80:
        errors.append(f"typst.toml: description is {len(desc)} characters; keep it short (~40-60)")
    if re.search(r"\b(typst|package)\b", desc, re.I) or re.match(r"(a|an|the)\s", desc, re.I):
        errors.append("typst.toml: the description should not say 'Typst'/'package' or start with an article")
    if not pkg.get("repository"):
        errors.append("typst.toml: add 'repository' (reviewers check the sources of the .wasm plugin)")
    if not os.path.isfile(os.path.join(ROOT, "LICENSE")):
        errors.append("LICENSE file missing (it must be named exactly LICENSE)")


def build(pkg):
    out = os.path.join(ROOT, "dist", "preview", pkg["name"], pkg["version"])
    if os.path.isdir(out):
        shutil.rmtree(out)
    os.makedirs(out)
    for it in INCLUDE:
        src = os.path.join(ROOT, it)
        if os.path.isdir(src):
            shutil.copytree(src, os.path.join(out, it), ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
        elif os.path.isfile(src):
            shutil.copy2(src, os.path.join(out, it))
    return out


def check_folder(out, pkg, errors):
    for f in FORBIDDEN:
        if os.path.exists(os.path.join(out, f)):
            errors.append(f"{f} must not be in the published folder")
    if not os.path.isfile(os.path.join(out, pkg.get("entrypoint", "lib.typ"))):
        errors.append("the entrypoint is missing from the folder")
    # relative paths used by the Typst sources
    pat = re.compile(r'(?:#import|#include|plugin|read|image|json|toml|yaml|csv|cbor)\(?\s*"([^"@][^"]*)"')
    for dirpath, _, files in os.walk(out):
        for fn in files:
            if not fn.endswith(".typ"):
                continue
            path = os.path.join(dirpath, fn)
            for ref in pat.findall(open(path, encoding="utf8").read()):
                target = os.path.normpath(os.path.join(out, ref.lstrip("/")) if ref.startswith("/")
                                          else os.path.join(dirpath, ref))
                if not os.path.exists(target):
                    errors.append(f"{os.path.relpath(path, out)} uses {ref!r}, which is not in the folder")
    readme = open(os.path.join(out, "README.md"), encoding="utf8").read()
    spec = f'@preview/{pkg["name"]}:{pkg["version"]}'
    for m in re.finditer(r'"@(\w+)/' + re.escape(pkg["name"]) + r':([\d.]+)"', readme):
        if f'@{m.group(1)}/{pkg["name"]}:{m.group(2)}' != spec:
            errors.append(f"README.md imports {m.group(0)}; use \"{spec}\"")
    if spec not in readme:
        errors.append(f'README.md never shows #import "{spec}"')
    # links to a moving branch: the linked file may no longer match this version (use a tag or commit)
    for m in re.finditer(r"https://github\.com/[^/\s)]+/[^/\s)]+/(?:blob|tree)/(main|master)/[^\s)]*", readme):
        errors.append(f"README.md links the default branch ({m.group(0)}); link a tag such as "
                      f"v{pkg['version']} or a commit instead")
    # relative links in the README do not work on Typst Universe for excluded files
    for link in re.findall(r"\]\(([^)#:]+)\)", readme):
        if not os.path.exists(os.path.join(out, link)):
            errors.append(f"README.md links {link!r}, which is not in the package (use a full URL)")


def compile_examples(pkg, errors):
    if shutil.which("typst") is None:
        print("  (typst not on PATH: README examples not compiled)")
        return
    readme = open(os.path.join(ROOT, "README.md"), encoding="utf8").read()
    spec = f'@preview/{pkg["name"]}:{pkg["version"]}'
    # fenced ```typ / ````typ blocks: the closing fence has exactly the opening's backticks
    fences = re.finditer(r"^(`{3,})typ\n(.*?)^\1[ \t]*$", readme, re.S | re.M)
    blocks = []
    for m in fences:
        b = m.group(2)
        if spec in b: blocks.append(b)
        elif re.search(r"#(show: )?jsdraw", b):   # snippet without import: add it
            blocks.append(f'#import "{spec}": *\n' + b)
    with tempfile.TemporaryDirectory() as tmp:
        for i, b in enumerate(blocks):
            src = os.path.join(tmp, f"example{i}.typ")
            open(src, "w", encoding="utf8").write("#set page(width: auto, height: auto, margin: 5mm)\n" + b)
            r = subprocess.run(["typst", "compile", "--package-path", os.path.join(ROOT, "dist"), src,
                                os.path.join(tmp, f"example{i}.pdf")], capture_output=True, text=True)
            if r.returncode != 0:
                errors.append(f"README example {i + 1} does not compile against the built package:\n{r.stderr}")
            else:
                print(f"  ok   README example {i + 1} compiles")


def main():
    pkg = read_manifest()
    errors = []
    check_manifest(pkg, errors)
    out = build(pkg)
    print(f"built {os.path.relpath(out, ROOT)}")
    check_folder(out, pkg, errors)
    if "--no-compile" not in sys.argv:
        compile_examples(pkg, errors)
    size = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(out) for f in fs)
    print(f"  {size / 1e6:.2f} MB")
    for e in errors:
        print("  FAIL " + e)
    print("ALL CHECKS PASSED" if not errors else f"{len(errors)} CHECK(S) FAILED")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
