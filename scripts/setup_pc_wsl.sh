#!/bin/bash
# ============================================================
#  Сборка llama.cpp с CUDA + RPC на ПК (Windows, внутри WSL2)
#  Запускать внутри WSL2 (Ubuntu) на ПК с RTX 3060.
#  Использует ТОТ ЖЕ коммит, что собран на Mac — билды обязаны совпадать.
# ============================================================
set -euo pipefail

SHA="af5172627d3513a7efed526b206dca9cd6536452"   # llama.cpp master от 2026-08-18
WORK="$HOME/llama-pc"
SRC_DIR="$WORK/llama.cpp-$SHA"

mkdir -p "$WORK"
cd "$WORK"

if [ ! -d "$SRC_DIR" ]; then
    echo "[1/3] Downloading llama.cpp sources ($SHA) ..."
    curl -L -o llama.cpp.tar.gz "https://github.com/ggml-org/llama.cpp/archive/${SHA}.tar.gz"
    tar xzf llama.cpp.tar.gz
    rm -f llama.cpp.tar.gz
else
    echo "[1/3] Sources already present at $SRC_DIR"
fi

cd "$SRC_DIR"

echo "[2/3] Configuring build (CUDA + RPC, Release) ..."
cmake -B build -DGGML_CUDA=ON -DGGML_RPC=ON -DCMAKE_BUILD_TYPE=Release

echo "[3/3] Building (this takes a while) ..."
cmake --build build --config Release -j"$(nproc)"

echo ""
echo "DONE. Binaries:"
ls -la "$SRC_DIR/build/bin/" | grep -E "llama-server|llama-bench|ggml-rpc-server"
