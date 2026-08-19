# ============================================================
#  Сборка llama.cpp с CUDA + RPC на ПК (нативная Windows, MSVC)
#  Запускать в "x64 Native Tools Command Prompt for VS 2022"
#  или в обычном PowerShell, если cmake уже в PATH.
#
#  ТРЕБУЕТСЯ (заранее установить):
#  1) Visual Studio 2022 Build Tools  ->  workload "Desktop development with C++"
#  2) CUDA Toolkit 12.x от NVIDIA
#  3) cmake >= 3.24
#
#  Важно: коммит обязан совпадать с Mac-сборкой.
# ============================================================
$ErrorActionPreference = "Stop"

# --- cmake: use PATH if present, otherwise fall back to the copy bundled with VS 2022 ---
if (-not (Get-Command cmake -ErrorAction SilentlyContinue)) {
    $vsCmake = $null
    $searchRoot = "C:\Program Files\Microsoft Visual Studio\2022"
    if (-not (Test-Path $searchRoot)) {
        $vsWhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
        $searchRoot = if (Test-Path $vsWhere) { & $vsWhere -latest -property installationPath } else { $null }
    }
    if ($searchRoot) {
        $vsCmake = Get-ChildItem -LiteralPath $searchRoot -Recurse -Filter cmake.exe -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -match "CommonExtensions\\Microsoft\\CMake\\CMake\\bin" } |
            Select-Object -First 1
    }
    if (-not $vsCmake) { throw "cmake not found. Install cmake >= 3.24 or run from VS 2022 'x64 Native Tools Command Prompt'." }
    $env:Path = "$($vsCmake.DirectoryName);$env:Path"
    Write-Host "Using VS-bundled cmake: $($vsCmake.FullName)"
}

$sha = "af5172627d3513a7efed526b206dca9cd6536452"
$work = "$env:USERPROFILE\llama-pc"
$src  = "$work\llama.cpp-$sha"
New-Item -ItemType Directory -Force -Path $work | Out-Null

if (-not (Test-Path $src)) {
    Write-Host "[1/3] Downloading llama.cpp sources ($sha) ..."
    Push-Location $work
    Invoke-WebRequest -Uri "https://github.com/ggml-org/llama.cpp/archive/$sha.tar.gz" -OutFile "llama.cpp.tar.gz"
    tar -xzf "llama.cpp.tar.gz"
    Remove-Item "llama.cpp.tar.gz"
    Pop-Location
} else {
    Write-Host "[1/3] Sources already present at $src"
}

Set-Location $src
Write-Host "[2/3] Configuring (CUDA + RPC, Release) ..."
# Optional: -DCMAKE_CUDA_ARCHITECTURES=86 compiles only for this GPU (RTX 3060, sm_86)
# and cuts the CUDA build ~7x (default builds for 7 architectures). Add it if your GPU matches.
cmake -B build -DGGML_CUDA=ON -DGGML_RPC=ON -DCMAKE_BUILD_TYPE=Release
if ($LASTEXITCODE -ne 0) { throw "cmake configure failed" }

Write-Host "[3/3] Building ..."
cmake --build build --config Release
if ($LASTEXITCODE -ne 0) { throw "cmake build failed" }

Write-Host ""
Write-Host "DONE. Binaries:"
Get-ChildItem "$src\build\bin\Release" | Where-Object { $_.Name -match "llama-server|llama-bench|ggml-rpc-server" } | Select-Object Name, Length
