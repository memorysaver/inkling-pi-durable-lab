# Inkling 2 Mini 與 Pi Durable 的本機用量

2026-12-04 13:50（台北時間），Apple M2 Pro、19 核 GPU、32 GiB 統一記憶體。沿用 [兩段讀寫任務](../../README.md#pi-durable-連續讀寫檔案跑分)，使用 oMLX 0.8.5、Inkling 2 Mini oQ3e、Pi Durable 1.8.0、8K context、FP16 activations、MTP 關閉。測試端點有獨立的 SSD prefix cache，上限設為 1 GB。先載入模型，再讓全新 agent 在同一個 SQLite 對話連做兩段。兩個檔案都成功寫入並讀回。

## 記憶體

每 200 ms 使用 macOS `proc_pid_rusage(RUSAGE_INFO_V4)` 取 oMLX 與 Node 程序的 `ri_phys_footprint`。此指標包含計在程序下的 Metal 配置。待機列是該段取樣的中位數，任務列是該段最高樣本。合計採同一時間點的兩個程序值相加後取最大值。

| 階段 | oMLX | Pi Durable／Node | 兩者同時峰值 | 任務時間 |
|---|---:|---:|---:|---:|
| 服務待機，模型未載入 | 0.19 GiB | — | — | — |
| 模型預熱完成後待機 | 12.85 GiB | — | — | — |
| 第一段，寫入並讀回 `first.txt` | 15.17 GiB | 65.1 MiB | 15.22 GiB | 14.095 秒 |
| 第二段，同一會話讀寫 `second.txt` | 13.81 GiB | 69.6 MiB | 13.88 GiB | 14.176 秒 |
| 任務完成、Node 結束後待機 | 13.00 GiB | — | — | — |

oMLX 的核心程序生命週期峰值是 **15.20 GiB**。這次兩段各有 69 筆時間對齊的樣本。記憶體重跑時，第二段首次請求命中 1,096 個快取 tokens，並遇到 prefill 記憶體節流。這次任務時間反映當時的系統負載，前一筆獨立的速度跑分另外保留。全機 swap 使用量從約 17.94 GiB 升到 18.97 GiB，此數字涵蓋同時間的其他程序。

## 磁碟

使用 `du -sk` 量目錄配置的區塊。工作目錄總量包括舊實驗的快取和結果。APFS 的共享區塊、工作目錄外的共用套件快取，以及全機 swap 有各自的計量方式。

| 項目 | 實測占用 |
|---|---:|
| 模型目錄，含 tokenizer 和未啟用的 DSpark 草稿權重 | 12.76 GiB |
| 其中 DSpark 草稿權重 | 606 MiB |
| oMLX Python 環境 | 1.17 GiB |
| Node 依賴 | 138 MiB |
| 模型目錄和兩套執行依賴合計 | 14.07 GiB |
| 常駐服務當時的 SSD prefix cache | 965 MiB |
| 本次兩段任務的隔離 SSD prefix cache | 418 MiB |
| 本次會話 SQLite | 128 KiB |
| 本次兩個輸出檔的內容 | 各 11 bytes |
| 整個本機 repo 工作目錄，含所有本機 runtime | 15.99 GiB |
| 該磁碟卷量測後可用空間 | 約 4.1 GiB |

本機原始證據在 `.runtime/memory-bench-samples.jsonl`、`.runtime/memory-bench-agent.log` 與 `.runtime/memory-bench-server.log`。
