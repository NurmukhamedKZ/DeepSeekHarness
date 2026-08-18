# Run Qwen3.8-27B on Mac M4 (16GB) + RTX 3060 (12GB) via llama.cpp RPC

Связка двух машин: **Mac M4 16GB (Metal) = воркер**, **PC с RTX 3060 12GB (CUDA) = главная машина**.
Модель (Q4_K_M, ~16 GB) не влезает в 12 GB одной карты — делим слои по сети.

## TL;DR — как запустить

**Шаг 1. Mac (воркер):**
```bash
~/vscode_projects/DeepSeekHarness/scripts/start_worker.sh
# → ggml-rpc-server на 0.0.0.0:50052, device MTL0
```

**Шаг 2. ПК (главная):**
1. Установи **CUDA Toolkit 12.x** + **VS 2022 Build Tools** (если нативный Windows)
   ИЛИ зайди в **WSL2** с CUDA-драйвером.
2. Собери llama.cpp: `setup_pc_windows.ps1` (или `setup_pc_wsl.sh` в WSL)
3. Скачай модель: `download_model.ps1` → положи в `~/llama-pc/models/`
4. Запусти: `start_main_windows.ps1` (или `start_main_wsl.sh`)

Web UI: `http://localhost:8080` (на ПК) или `http://<ip-пк>:8080` (по сети).

## Важные правила (иначе не заработает)

1. **Коммит llama.cpp ОДИНАКОВЫЙ на обеих машинах** — `af51726` (master от 2026-08-18).
   Разные билды выглядят как сетевая ошибка.
2. **На Mac воркеру обязателен `-d MTL0`** — без него Mac рекламирует `BLAS: Accelerate` и главная падает.
3. **Хвост модели (последние слои + head) должен быть на ГЛАВНОЙ машине (ПК)**.
   Порядок в `-dev RPC0,CUDA0` = ПК последним = хвост на CUDA0. Если поставить Mac последним —
   вектор логитов (~250k чисел) едет по сети на каждый токен и скорость падает.
4. **RPC-сервер БЕЗ аутентификации.** Только LAN, файрвол на 50052, не root, не в интернет.

## Тюнинг

- `-ts 5,5` — деление слоёв (RPC0:5, CUDA0:5). Подбери через `bench_wsl.sh` (6,4 / 5,5 / 4,6).
- `-c 65536` — контекст 64K, безопасно для 12+12 GB. Для 128K добавь
  `--cache-type-k q8_0 --cache-type-v q8_0 -c 131072` (квантованный KV, ~вдвое больше контекста).
- MTP (доп. скорость): `--spec-type draft-mtp --spec-draft-n-max 3`.
  - Глубина 3 оптимальна при **temperature 0** (бенчмарки).
  - При **temperature > 0** принятие хуже — попробуй `--spec-draft-n-max 1`.
  - MTP забирает ~1 GB на второй контекст и сидит в хвосте — порядок `-dev` ещё важнее.
  - Флаги между билдами плавают: `--draft-max` в этой версии заменён на `--spec-draft-n-max`.

## Ожидаемые числа (по видео автора, аналогичное железо)

| Конфиг | t/s |
|---|---|
| 3060 одна, слои в RAM | ~7 |
| 3060 + Mac, до настройки | ~14 |
| 3060 + Mac, порядок исправлен | ~16 |
| + MTP | ~22 (пустой контекст) / ~19.5 (контекст растёт) |

> ВАЖНО: у автора Mac был **24 GB**. У тебя **16 GB** → доступно GPU ~12 GB (75% по умолчанию).
> Поэтому 128K F16 контекст не влезет — используй 64K или квантованный KV.
> Поднять лимит GPU на Mac (опционально): `sudo sysctl iogpu.wired_limit_mb=14000`
> (выше 14 GB на 16 GB-машине не оставляй — системе не хватит).

## Структура

```
scripts/
  start_worker.sh        # Mac: RPC-воркер (ggml-rpc-server, -d MTL0)
  start_main_windows.ps1 # ПК: llama-server нативный Windows
  start_main_wsl.sh      # ПК: llama-server в WSL2
  setup_pc_windows.ps1   # ПК: сборка CUDA+RPC (MSVC)
  setup_pc_wsl.sh        # ПК: сборка CUDA+RPC (WSL2)
  download_model.ps1     # ПК: скачать Q4_K_M (~16 GB)
  bench_wsl.sh           # ПК: подбор -ts через llama-bench
```
