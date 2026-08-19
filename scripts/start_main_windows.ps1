# ============================================================
#  ГЛАВНАЯ машина: llama-server на ПК (нативная Windows)
#  Разбивает Qwen3.8-27B между 3060 (CUDA0) и Mac (RPC0).
#  Web UI: http://localhost:8080
# ============================================================
$ErrorActionPreference = "Stop"

$sha   = "af5172627d3513a7efed526b206dca9cd6536452"
$server = "$env:USERPROFILE\llama-pc\llama.cpp-$sha\build\bin\Release\llama-server.exe"
# Модель хранится вне C: (на C: не хватает места). Переопределить: $env:MODEL_ROOT="E:\models"
$modelRoot = if ($env:MODEL_ROOT) { $env:MODEL_ROOT } else { "D:\llama-pc" }
$model  = Join-Path $modelRoot "models\Qwen3.8-27B-Q4_K_M.gguf"

$macIp    = if ($env:MAC_IP) { $env:MAC_IP } else { "192.168.1.249" }
$rpcPort  = if ($env:RPC_PORT) { $env:RPC_PORT } else { "50052" }
$port     = if ($env:PORT) { $env:PORT } else { "8080" }
$ctx      = if ($env:CTX) { $env:CTX } else { "65536" }
$draftMax = if ($env:DRAFT_MAX) { $env:DRAFT_MAX } else { "3" }
$rpcTarget = "${macIp}:${rpcPort}"

if (-not (Test-Path $server)) { throw "Not found: $server (build first with setup_pc_windows.ps1)" }
if (-not (Test-Path $model))  { throw "Not found: $model (download with download_model.ps1)" }

& $server `
    -m $model `
    --rpc $rpcTarget `
    -ngl 99 `
    -dev RPC0,CUDA0 `
    -ts 5,5 `
    -c $ctx `
    --flash-attn 1 `
    -ub 512 `
    --spec-type draft-mtp `
    --spec-draft-n-max $draftMax `
    --host 0.0.0.0 `
    --port $port
