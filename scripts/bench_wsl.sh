#!/bin/bash
# ============================================================
#  Быстрый бенчмарк RPC-связки (llama-bench) на ПК (WSL2).
#  Помогает подобрать -ts (распределение слоёв) до запуска сервера.
#  Тестирует: pp (prefill) и tg (generation) на пустом контексте.
# ============================================================
set -euo pipefail

SHA="af5172627d3513a7efed526b206dca9cd6536452"
BENCH="$HOME/llama-pc/llama.cpp-$SHA/build/bin/llama-bench"
MODEL="$HOME/llama-pc/models/Qwen3.8-27B-Q4_K_M.gguf"

MAC_IP="${MAC_IP:-192.168.1.249}"
RPC_PORT="${RPC_PORT:-50052}"

echo "Splits to test: 6,4 / 5,5 / 4,6"
for split in "6,4" "5,5" "4,6"; do
    echo ""
    echo "================= -ts $split ================="
    "$BENCH" -m "$MODEL" -rpc "$MAC_IP:$RPC_PORT" -ngl 99 -dev RPC0,CUDA0 -ts "$split" -p 32 -n 32 -r 1 2>&1 | grep -E "tg|pp" | tail -6
done
