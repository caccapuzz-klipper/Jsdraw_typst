#!/usr/bin/env bash
# One-time toolchain setup for building jsdraw.wasm (run inside WSL / Linux).
# Installs: rust target wasm32-wasip1, wasi-sdk (clang for QuickJS), wasi-stub, binaryen (wasm-opt).
set -euo pipefail

TOOLS="${JSDRAW_TOOLS:-$HOME/.jsdraw-tools}"
WASI_SDK_VERSION="${WASI_SDK_VERSION:-}"
BINARYEN_VERSION="${BINARYEN_VERSION:-}"
mkdir -p "$TOOLS"
cd "$TOOLS"

rustup target add wasm32-wasip1

latest_tag() { curl -fsSL "https://api.github.com/repos/$1/releases/latest" | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -1; }

if [ ! -d wasi-sdk ]; then
  tag="${WASI_SDK_VERSION:-$(latest_tag WebAssembly/wasi-sdk)}"      # e.g. wasi-sdk-27
  num="${tag#wasi-sdk-}"
  url="https://github.com/WebAssembly/wasi-sdk/releases/download/$tag/wasi-sdk-$num.0-x86_64-linux.tar.gz"
  echo "Downloading $url"
  curl -fL "$url" -o wasi-sdk.tgz
  mkdir wasi-sdk && tar -xzf wasi-sdk.tgz -C wasi-sdk --strip-components=1 && rm wasi-sdk.tgz
fi

if [ ! -d binaryen ]; then
  tag="${BINARYEN_VERSION:-$(latest_tag WebAssembly/binaryen)}"     # e.g. version_123
  url="https://github.com/WebAssembly/binaryen/releases/download/$tag/binaryen-$tag-x86_64-linux.tar.gz"
  echo "Downloading $url"
  curl -fL "$url" -o binaryen.tgz
  mkdir binaryen && tar -xzf binaryen.tgz -C binaryen --strip-components=1 && rm binaryen.tgz
fi

if [ ! -x bin/wasi-stub ]; then
  if [ ! -d wasm-minimal-protocol ]; then
    git clone --depth=1 https://github.com/typst-community/wasm-minimal-protocol
  fi
  cargo install --locked --root "$TOOLS" --path wasm-minimal-protocol/crates/wasi-stub
fi

echo "--- versions"
"$TOOLS/wasi-sdk/bin/clang" --version | head -1
"$TOOLS/binaryen/bin/wasm-opt" --version
ls -la "$TOOLS/bin/wasi-stub"
