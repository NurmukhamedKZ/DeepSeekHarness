#!/bin/bash
# ============================================================
#  Сборка llama.cpp с RPC + Metal на Mac (macOS, arm64)
#  Скачивает исходники зафиксированного коммита и собирает.
#  Коммит обязан совпадать с ПК-сборкой (af51726).
# ============================================================
set -euo pipefail

SHA="af5172627d3513a7efed526b206dca9cd6536452"   # llama.cpp master от 2026-08-18
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC_DIR="$ROOT/llama.cpp"

if [ ! -f "$SRC_DIR/CMakeLists.txt" ]; then
    echo "[1/3] Downloading llama.cpp sources ($SHA) ..."
    cd "$ROOT"
    curl -L -o llama.cpp.tar.gz "https://github.com/ggml-org/llama.cpp/archive/${SHA}.tar.gz"
    tar xzf llama.cpp.tar.gz
    mv "llama.cpp-$SHA" "$SRC_DIR"
    rm -f llama.cpp.tar.gz
else
    echo "[1/3] Sources already present at $SRC_DIR"
fi

cd "$SRC_DIR"

echo "[2/3] Configuring build (RPC + Metal, Release) ..."
cmake -B build -DGGML_RPC=ON -DGGML_METAL=ON -DCMAKE_BUILD_TYPE=Release

echo "[3/3] Building ..."
cmake --build build --config Release -j"$(sysctl -n hw.ncpu)" --target llama-server llama-bench ggml-rpc-server llama-cli

echo ""
echo "DONE. Binaries:"
ls -la "$SRC_DIR/build/bin/" | grep -E "llama-server|llama-bench|ggml-rpc-server|llama-cli"
