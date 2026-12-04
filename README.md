# Inkling 2 Mini × Pi Durable

本機 agent 實驗。oMLX 在 Apple Silicon GPU 上跑 Inkling 2 Mini，Pi Durable 1.8.0 透過 localhost 串流連接模型。SQLite 保存對話和工具任務。所有工具只操作內建的虛構庫存與工作項目。

## 啟動

需要 Apple Silicon、Node.js 24 以上、uv 和 Python 3.12。模型權重約 13.7 GB。模型、Python 環境、快取、SQLite 和執行紀錄放在 Git 忽略的 `.runtime/`。

```sh
npm ci --ignore-scripts
scripts/setup-model.sh
scripts/serve.sh
```

伺服器只在 `127.0.0.1:18765` 提供服務。預設 context 8,192、每輪最多 512 個輸出 tokens、單請求，並啟用 FP16 activations。基準設定關閉 MTP。此下載版本含 DSpark 權重，可在停止伺服器後把 `.runtime/omlx/model_settings.json` 的 `mtp_enabled` 改成 `true`，重啟後用新的 run ID 做對照。

## 叫用 agent

在第二個終端機執行。整套測試每一項都啟動新的 Node 程序。

```sh
scripts/run-suite.sh
npm run lab -- smoke my-first-run
```

- `smoke` 驗證固定文字回覆。
- `generate` 生成 12 句，讓生成速度有較長的樣本。
- `tool` 要求呼叫虛構庫存工具，並驗證 SQLite 確實存了一次成功的工具結果。
- `remember` 和 `recall` 以兩個程序打開同一份 SQLite，驗證重開後仍可回答上一輪內容。
- `park` 等待虛構工作進入已提交的休眠 checkpoint 才關閉程序。用同一 run ID 執行 `resume`，它從 SQLite 找回原提交，等待工具完成並驗證最後回覆。
- `warm` 和 `cached` 用兩個對話送入相同長 system prompt 和工具定義，各附不同的短使用者訊息。比較 JSON 日誌中的 `cachedTokens` 和 `firstTokenMs`。這個測試會觀察並回報實際快取命中量。

使用新的 run ID 重跑同一情境。固定 run ID 保留相同會話的 request ID，因此已完成的提交會直接取回既有結果。

每次模型請求會回報 `firstTokenMs`、`firstVisibleTextMs`、輸入與快取 tokens、輸出 tokens，以及由串流時間估算的生成速度。工具呼叫會另記錄，整個 agent 回合可能包含多個模型請求。第一次請求的 TTFT 可能包含模型載入。

```sh
npm run check
sh -n scripts/setup-model.sh scripts/serve.sh scripts/run-suite.sh
sibyl check
```

## 本機實測

2026-12-04 在 Apple M2 Pro（19 核 GPU、32 GB 統一記憶體）以 oMLX 0.8.5 跑完整套情境。庫存查詢回傳 `17`；重開程序後取回 `ORCHID-731`；同一筆休眠提交從 checkpoint 恢復後回傳 `DONE-583`。

| 測試 | 輸入 tokens | 快取命中 | 首 token | 首個可見文字 |
|---|---:|---:|---:|---:|
| 初次請求，含模型載入 | 286 | 0 | 24.48 秒 | 25.36 秒 |
| 模型已載入，生成 310 tokens | 312 | 0 | 1.68 秒 | 5.69 秒 |
| 長 system prompt，首次送出 | 3,900 | 0 | 15.78 秒 | 18.60 秒 |
| 同一長前綴，追加另一則短訊息 | 3,899 | 2,048 | 8.35 秒 | 10.73 秒 |

310-token 樣本約 29.1 tok/s，包含 provider 計入輸出的 reasoning tokens。長 prompt 樣本的 prefill 觸發 oMLX 記憶體節流。這次使用單次樣本，原始紀錄在 `.runtime/live-suite.log` 和 `.runtime/serve.log`。

本機背景服務使用當前登入工作階段的 launchd job `local.inkling-pi-durable-lab.omlx`。要改用前景模式或變更模型設定，先執行 `launchctl remove local.inkling-pi-durable-lab.omlx`，再從 repo 目錄執行 `scripts/serve.sh`。
