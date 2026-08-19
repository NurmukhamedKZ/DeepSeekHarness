# Run Qwen3.8-27B on Mac (Metal) + RTX 3060 (CUDA) via llama.cpp RPC

Связка двух машин через llama.cpp **GGML RPC**: **Mac с Metal = воркер**, **ПК с RTX 3060 (CUDA) = главная машина**.
Модель Qwen3.8-27B (Q4_K_M, ~16 GB) не влезает в 12 GB одной 3060 — делим слои по сети, без выгрузки в системную RAM.

> Архитектура гибридная (dense): поэтому секвенциальный RPC-сплит даёт выигрыш именно для неё. Для MoE смысла мало (см. ниже).

---

## TL;DR — минимальный запуск

**Шаг 1. Mac (воркер):**
```bash
# клонируй репозиторий куда удобно, например в ~/DeepSeekHarness
git clone https://github.com/NurmukhamedKZ/DeepSeekHarness.git
cd DeepSeekHarness
./scripts/start_worker.sh
# → ggml-rpc-server на 0.0.0.0:50052, device MTL0
```

**Шаг 2. ПК (главная):**
1. Установи **CUDA Toolkit 12.x** + **VS 2022 Build Tools** (нативный Windows) ИЛИ зайди в **WSL2** с CUDA-драйвером.
2. Собери llama.cpp: `setup_pc_windows.ps1` (Windows) или `setup_pc_wsl.sh` (WSL).
3. Скачай модель: `download_model.ps1` → `C:\Users\You\llama-pc\models\`.
4. Запусти: `start_main_windows.ps1` (Windows) или `start_main_wsl.sh` (WSL).

Web UI: `http://localhost:8080` (на ПК) или `http://<ip-пк>:8080` (по сети).

---

## Установка на Mac с нуля

Если на Mac ещё нет собранного llama.cpp с RPC — сделай это один раз:

### 1. Предусловия

```bash
# cmake (для сборки)
brew install cmake
# git уже есть на macOS
```

### 2. Клонируй репозиторий (в нём лежат скрипты)

```bash
git clone https://github.com/NurmukhamedKZ/DeepSeekHarness.git
cd DeepSeekHarness
```

### 3. Собери llama.cpp с RPC + Metal

Скрипт сам скачает исходники **зафиксированного коммита `af51726`** (master от 2026-08-18) и соберёт бинарники. Коммит обязан совпадать с ПК-сборкой.

```bash
./scripts/setup_mac.sh
```

Бинарники появятся в `llama.cpp/build/bin/`: `llama-server`, `llama-bench`, `ggml-rpc-server`.

> Если бинарь собран не на этом Mac — пересобери локально. Мetal-билд привязан к машине.

### 4. Запусти воркер

```bash
./scripts/start_worker.sh
```

Оставь терминал открытым. Этот процесс отдаёт GPU-вычисления Mac главной машине (ПК).

> Проверь IP Mac, он нужен для ПК-скриптов:
> ```bash
> ipconfig getifaddr en0   # или en1
> ```

---

## Запуск `setup_pc_windows.ps1` на ПК

Скрипт — это сборка llama.cpp с CUDA и RPC. Запускается **двойным кликом или из PowerShell**, но сначала установи зависимости.

### Что нужно установить заранее (один раз)

1. **Visual Studio 2022 Build Tools** → при установке выбери workload **"Desktop development with C++"** (ставит MSVC-компилятор).
2. **NVIDIA CUDA Toolkit 12.x** — скачай с https://developer.nvidia.com/cuda-downloads (под твой Windows). При установке CUDA найдёт Visual Studio сама.
3. **Git for Windows** (опционально, если будешь ставить через git).

### Как запустить скрипт

**Способ A — из обычного PowerShell:**
```powershell
# 1. Скопируй папку scripts/ на ПК, например в C:\llama-pc\
# 2. Разреши запуск скриптов (один раз, от имени админа):
Set-ExecutionPolicy -Scope Process Bypass

# 3. Запусти:
cd C:\llama-pc
.\setup_pc_windows.ps1
```

**Способ B — из "x64 Native Tools Command Prompt for VS 2022":**
(меню Пуск → Visual Studio 2022 → x64 Native Tools Command Prompt)
```cmd
cd C:\llama-pc
powershell -ExecutionPolicy Bypass -File .\setup_pc_windows.ps1
```
Этот вариант надёжнее — в нём уже прописаны пути к MSVC и cmake.

> Не нажимай Enter в середине — скрипт качает исходники (~37 MB) и собирает всё сам. Готово, когда увидишь список `llama-server`, `llama-bench`, `ggml-rpc-server`.

### Что делает скрипт

1. Скачивает исходники llama.cpp коммита `af51726` в `%USERPROFILE%\llama-pc\`.
2. `cmake -B build -DGGML_CUDA=ON -DGGML_RPC=ON -DCMAKE_BUILD_TYPE=Release`.
3. Собирает. Бинарники: `%USERPROFILE%\llama-pc\llama.cpp-af51726...\build\bin\Release\`.

**Если сборка упала с "CUDA not found"** — перезапусти терминал после установки CUDA, чтобы подхватились переменные окружения, и проверь: `nvcc --version`.

---

## Скрипты

| Скрипт | Машина | Назначение |
|---|---|---|
| `scripts/setup_mac.sh` | Mac | Сборка llama.cpp RPC+Metal (коммит `af51726`) |
| `scripts/start_worker.sh` | Mac | RPC-воркер: `ggml-rpc-server -d MTL0` на порту 50052 |
| `scripts/setup_pc_windows.ps1` | ПК/Windows | Сборка llama.cpp CUDA+RPC (MSVC) |
| `scripts/setup_pc_wsl.sh` | ПК/WSL2 | Сборка llama.cpp CUDA+RPC (Linux) |
| `scripts/download_model.ps1` | ПК | Скачать Qwen3.8-27B Q4_K_M (~16 GB) |
| `scripts/start_main_windows.ps1` | ПК/Windows | llama-server, сплит 3060 + Mac, Web UI :8080 |
| `scripts/start_main_wsl.sh` | ПК/WSL2 | То же для WSL2 |
| `scripts/bench_wsl.sh` | ПК/WSL2 | Подбор разбиения `-ts` через llama-bench |

---

## Важные правила (иначе не заработает)

1. **Коммит llama.cpp ОДИНАКОВЫЙ на обеих машинах** — `af51726` (master от 2026-08-18). Разные билды выглядят как сетевая ошибка.
2. **На Mac воркеру обязателен `-d MTL0`** — без него Mac рекламирует `BLAS: Accelerate` и главная падает. Уже вписано в `start_worker.sh`.
3. **Хвост модели (последние слои + head) должен быть на ГЛАВНОЙ машине (ПК).** Порядок в `-dev RPC0,CUDA0` = ПК последним = хвост на CUDA0. Если поставить Mac последним — вектор логитов (~250k чисел) едет по сети на каждый токен и скорость падает.
4. **RPC-сервер БЕЗ аутентификации.** Только LAN, файрвол на 50052, не root, не в интернет.

---

## Тюнинг

- `-ts 5,5` — деление слоёв (RPC0:5, CUDA0:5). Подбери через `bench_wsl.sh` (6,4 / 5,5 / 4,6).
- `-c 65536` — контекст 64K, безопасно для 12+12 GB. Для 128K добавь `--cache-type-k q8_0 --cache-type-v q8_0 -c 131072` (квантованный KV, ~вдвое больше контекста).
- MTP (доп. скорость): `--spec-type draft-mtp --spec-draft-n-max 3`.
  - Глубина 3 оптимальна при **temperature 0** (бенчмарки).
  - При **temperature > 0** принятие хуже — попробуй `--spec-draft-n-max 1`.
  - MTP забирает ~1 GB на второй контекст и сидит в хвосте — порядок `-dev` ещё важнее.
  - Флаги между билдами плавают: `--draft-max` в этой версии заменён на `--spec-draft-n-max`.

---

## Ожидаемые числа (по видео автора, аналогичное железо)

| Конфиг | t/s |
|---|---|
| 3060 одна, слои в RAM | ~7 |
| 3060 + Mac, до настройки | ~14 |
| 3060 + Mac, порядок исправлен | ~16 |
| + MTP | ~22 (пустой контекст) / ~19.5 (контекст растёт) |

> ВАЖНО: у автора видео Mac был **24 GB**. У тебя **16 GB** → GPU видит ~12 GB (75% по умолчанию).
> Поэтому 128K F16 контекст не влезет — используй 64K или квантованный KV.
> Поднять лимит GPU на Mac (опционально): `sudo sysctl iogpu.wired_limit_mb=14000` (выше 14 GB на 16 GB-машине не оставляй).

---

## Когда это НЕ имеет смысла

- **Dense-модель, которая влезает в одну карту** — потеряешь ~40% скорости на сеть.
- **MoE, который почти влезает** — выигрыш только на длинных контекстах (prefill лучше), генерация ≈ то же.
- **MoE, который не влезает никуда** — будешь упираться в диск, GPU простаивают, RPC не поможет.
