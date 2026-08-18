#!/bin/bash
# ============================================================
#  Qwen3.8-27B RPC worker — запускать на Mac (M4, Metal)
#  Эта машина "одалживает" свои GPU-вычисления главной машине (ПК).
#  Безопасность: сервер БЕЗ аутентификации — только локальная сеть!
#  Если порт открыт в интернет, вас используют чужие.
# ============================================================
set -euo pipefail

BIN="/Users/nurma/vscode_projects/DeepSeekHarness/llama.cpp/build/bin"
HOST="0.0.0.0"
PORT="${1:-50052}"

echo "Starting RPC worker on ${HOST}:${PORT} (device MTL0 = Apple M4)"
echo "Press Ctrl+C to stop."
exec "$BIN/ggml-rpc-server" -H "$HOST" -p "$PORT" -d MTL0
