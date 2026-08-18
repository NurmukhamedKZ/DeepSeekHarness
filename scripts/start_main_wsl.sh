#!/bin/bash
# ============================================================
#  ГЛАВНАЯ машина: llama-server на ПК (внутри WSL2)
#  Разбивает Qwen3.8-27B между 3060 (CUDA0) и Mac (RPC0).
#  Web UI: http://localhost:8080  (открывается с ПК или по сети)
# ============================================================
set -euo pipefail

SHA="af5172627d3513a7efed526b206dca9cd6536452"
BIN="$HOME/llama-pc/llama.cpp-$SHA/build/bin/llama-server"
MODEL="$HOME/llama-pc/models/Qwen3.8-27B-Q4_K_M.gguf"

MAC_IP="${MAC_IP:-192.168.1.249}"   # IP Mac'а (можно переопределить)
RPC_PORT="${RPC_PORT:-50052}"
PORT="${PORT:-8080}"

# КОНТЕКСТ: 65536 — безопасный дефолт для 12+12 GB GPU.
# Для 128K используйте: --cache-type-k q8_0 --cache-type-v q8_0 -c 131072
CTX="${CTX:-65536}"

# MTP: глубина 3 оптимальна при temperature 0 (бенчмарки).
# Если работаете при temperature > 0 — попробуйте 1 (быстрее).
DRAFT_MAX="${DRAFT_MAX:-3}"

exec "$BIN" \
    -m "$MODEL" \
    --rpc "$MAC_IP:$RPC_PORT" \
    -ngl 99 \
    -dev RPC0,CUDA0 \
    -ts 5,5 \
    -c "$CTX" \
    --flash-attn 1 \
    -ub 512 \
    --spec-type draft-mtp \
    --spec-draft-n-max "$DRAFT_MAX" \
    --host 0.0.0.0 \
    --port "$PORT"
