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

## Pi Durable 連續讀寫檔案跑分

在 M2 Pro 32 GiB 上跑連續讀寫任務，實測最快的設定是 **關閉 MTP、開啟 SSD prefix cache、使用 FP16 activations**。模型預熱後，兩段任務合計中位數 **17.60 秒**，第二段約 **0.86 秒收到首 token、7.89 秒完成**。MTP 開關、快取和 activation dtype 的對照見 [M2 Pro 加速實測與建議](docs/setup/2026-12-04-acceleration-benchmark.md)。

2026-12-04 13:44（台北時間）在 M2 Pro 19 核 GPU／32 GB、oMLX 0.8.5、Inkling 2 Mini oQ3e、Pi Durable 1.8.0 實測一次。使用套件的 `CodingTools`、`NodeExecutionEnv`、SQLite，沒有額外 system prompt。8K context、FP16 activations、MTP 關閉、prefix cache 開啟。先用無關短請求載入模型，整段預熱 **16.63 秒**，其中引擎回報模型載入 **8.61 秒**。接著建立全新 agent 和對話，初始化 **25 ms**。

兩個任務在同一個 Node 程序、同一段 SQLite 對話連續提交。每段都實際執行 `write`、`read`，最後回傳並驗證檔案內容。任務總時間從 `submit` 之前計到 SQLite 提交結束，包含三次模型請求、兩次工具執行及 harness 等待。

| 任務 | 結果 | 任務總時間 | 第一次呼叫的應用端 TTFT | 實算輸入 tokens 合計 | Prefill 近似時間合計 | 生成速度 |
|---|---|---:|---:|---:|---:|---:|
| 全新對話 | 寫入並讀回 `first.txt` | 11.602 秒 | 3.386 秒 | 1,099 | 5.36 秒 | 23.2 tok/s |
| 同一對話續跑 | 寫入並讀回 `second.txt` | 8.942 秒 | 1.497 秒 | 217 | 3.38 秒 | 25.5 tok/s |

| 任務／模型請求 | 輸入／快取 tokens | 引擎回報 prompt eval | 有效 prefill | 生成 tokens／速度 |
|---|---:|---:|---:|---:|
| 1／產生 write 呼叫 | 971／0 | 3.29 秒 | 295.3 tok/s | 75／23.4 tok/s |
| 1／產生 read 呼叫 | 1,058／970 | 1.15 秒 | 76.4 tok/s | 29／22.5 tok/s |
| 1／最終回覆 | 1,097／1,057 | 0.92 秒 | 43.5 tok/s | 37／23.5 tok/s |
| 2／產生 write 呼叫 | 1,188／1,096 | 1.42 秒 | 64.9 tok/s | 71／25.0 tok/s |
| 2／產生 read 呼叫 | 1,271／1,187 | 0.86 秒 | 98.1 tok/s | 29／25.4 tok/s |
| 2／最終回覆 | 1,311／1,270 | 1.10 秒 | 37.2 tok/s | 39／26.3 tok/s |

oMLX 把引擎端首 token 時間當作 streaming 的 `prompt_eval_duration`，所以它是 prefill 的近似值，包含首 token 及引擎開銷。有效 prefill 只計未命中的 tokens；短續跑仍有固定開銷，因此 tok/s 會下降，即使首 token 更早到達。整段生成速度以輸出 tokens 合計除以引擎的生成時間合計，並計入推理 tokens。第二段首次請求有 prefill 記憶體節流。上表為初次單輪測量，後續的三輪中位數與快取對照見本節開頭的加速報告。

原始紀錄位於 `.runtime/file-agent-benchmark.log`、`.runtime/file-agent-benchmark-server.log`、`.runtime/file-agent-benchmark-prewarm.log`。

## 授權

本 repo 的程式與文件採用 [MIT License](LICENSE)。模型權重由上游模型倉庫提供，授權請見 [Inkling 2 Mini 模型卡](https://huggingface.co/thinkingmachines/Inkling-2-Mini)。

## 資源用量

同一組讀寫任務的 RAM 峰值、模型與依賴大小，以及 SQLite 和 SSD 快取開銷，見 [M2 Pro 記憶體與磁碟實測](docs/setup/2026-12-04-memory-and-disk.md)。
