#!/usr/bin/env bash
# Build plugin/jsdraw.wasm (run inside WSL / Linux after setup-wsl.sh).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
TOOLS="${JSDRAW_TOOLS:-$HOME/.jsdraw-tools}"
OUT="$HERE/../plugin/jsdraw.wasm"
# Build outside the Windows mount: much faster and avoids file-locking issues.
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$HOME/.cache/jsdraw-target}"
export WASI_SDK="$TOOLS/wasi-sdk"
export CC_wasm32_wasip1="$WASI_SDK/bin/clang"
export AR_wasm32_wasip1="$WASI_SDK/bin/llvm-ar"

cd "$HERE"
cargo build --release --target wasm32-wasip1
RAW="$CARGO_TARGET_DIR/wasm32-wasip1/release/jsdraw.wasm"
mkdir -p "$(dirname "$OUT")"
# Replace every WASI import with a stub returning 0 (Typst plugins may not import anything else).
"$TOOLS/bin/wasi-stub" -r 0 "$RAW" -o "$OUT.stubbed"
"$TOOLS/binaryen/bin/wasm-opt" "$OUT.stubbed" -O3 --enable-bulk-memory --enable-nontrapping-float-to-int --enable-sign-ext -o "$OUT"
rm -f "$OUT.stubbed"
ls -la "$OUT"
