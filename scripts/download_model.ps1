# ============================================================
#  Скачивание модели Qwen3.8-27B Q4_K_M (~16 GB) на ПК
#  Запускать на ПК: в PowerShell (Windows) или в WSL2 (bash).
#  Файл нужен только главной машине (ПК), Mac получит веса по сети.
# ============================================================
$ErrorActionPreference = "Stop"

$url = "https://huggingface.co/unsloth/Qwen3.8-27B-GGUF/resolve/main/Qwen3.8-27B-Q4_K_M.gguf"
# Обязательно вне C: (на C: не хватает места). Переопределить: $env:MODEL_ROOT="E:\models"
$modelRoot = if ($env:MODEL_ROOT) { $env:MODEL_ROOT } else { "D:\llama-pc" }
$dir = Join-Path $modelRoot "models"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$out  = Join-Path $dir "Qwen3.8-27B-Q4_K_M.gguf"

if (Test-Path $out) {
    $size = (Get-Item $out).Length
    if ($size -ge 16000000000) {
        Write-Host "Model already downloaded: $out ($([math]::Round($size/1GB,1)) GB)"
        exit 0
    }
    Write-Host "File exists but looks incomplete ($([math]::Round($size/1GB,1)) GB), re-downloading..."
    Remove-Item $out
}

Write-Host "Downloading Qwen3.8-27B Q4_K_M (~16 GB) ..."
Write-Host "  $url"

# curl.exe есть в Windows 10/11 из коробки. -L = следовать редиректам HF.
& curl.exe -L --fail --retry 5 -C - -o $out $url
if ($LASTEXITCODE -ne 0) { throw "Download failed (curl exit $LASTEXITCODE)" }

$size = (Get-Item $out).Length
Write-Host "DONE: $out ($([math]::Round($size/1GB,1)) GB)"
