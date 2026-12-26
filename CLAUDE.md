# DICE FIGHT — 給 Claude 的專案說明

每次開始工作前先讀這份。專案負責人是 hungyoo（PM 轉職中、正在學 Vibe Coding），由他做決定。

## 溝通

- **一律用繁體中文回覆**，用詞照台灣習慣。
- 對方不是工程師：說明白話、少用術語；要他操作時，一步一步寫清楚點哪裡。
- 改完畫面類的東西，盡量附截圖或說明要怎麼確認。

## GitHub 規則（很重要）

| 儲存庫 | 用途 |
|---|---|
| `hungyoo/DiceFight-Dev`（私人） | **日常開發都推這裡** |
| `hungyoo/DiceFight`（公開） | 給大家試玩，**不要動** |

- **只有他說「上傳到 GitHub」才推**，推到 DiceFight-Dev。改完不要自動推。
- **只有他說「發佈到公開版」才推公開版。**
- 推之前先 `git fetch` / `git pull`，他有時會從自己電腦推 commit。
- 推完確認公開版沒有被動到。
- commit 訊息用中文，說明這次改了什麼。

## 這個專案是什麼

瀏覽器上的 1v1「卡牌 + 骰子 + 猜拳」格鬥遊戲，正在改成橫向故事 RPG（之後有抽角色），目標上架 Steam、可能也上手機。

- 主角「[主角]」墜入黑暗虛無，和異我「赤羽」（英文 Red Wing）並肩作戰。
- 序章三場戰鬥：黑雲魔物 → 影觸 → 黑暗魔王。
- 每回合：雙方出拳（✌️ 剪刀 atk／✋ 布 grb／✊ 石頭 def）並擲點數骰 → 克制的一方成為進攻方（同拳比點數，再一樣就平手）→ 進攻方用「行動點數」當預算出牌（1→2、2→3、1→2→3 的升冪會觸發升冪技能）→ 防守方蓋牌選減傷 → 一起揭露結算。
- 卡片有出牌技能（進攻時）和減傷技能（防守時）；主角技能「觀察」可看穿對手出拳三回合。

## 資料夾

```
/            網頁版（目前可玩的版本）
  index.html, main.js
  data/      遊戲資料：cards.js 卡片、characters.js 角色怪物、skills.js、heroSkills.js、story.js 劇本、changelog.js 版本紀錄
  data/lang/ en.js 英文版
  core/      規則引擎（不碰畫面）：rules.js、battle.js、ai.js、stage.js
  systems/   i18n.js 多語系與自動縮字、save、audio…
  scenes/    battle 戰鬥、story 劇情、hub 主畫面、legacy 舊模式
  art/       美術圖（webp）
/godot/      Godot 4 改寫版（進行中）
```

### 網頁版

- 一般 script 標籤依序載入、共用全域變數（順序見 index.html）。
- 畫面以設計稿 2561×1440 為座標，縮放到 844×475 的舞台。
- **改版本**：`data/changelog.js` 的 `VERSION` 改掉，並在 `CHANGELOG=[` 後面最前面加一筆（中文說明這次改了什麼）。
- 中文字串在英文版由 `systems/i18n.js` 自動換成 `data/lang/en.js` 的對照；組合句用 `TL('中文','English')`。

### Godot 版（`godot/`）

- Godot **4.8**、GDScript、相容模式（gl_compatibility）。設計解析度 2560×1440、視窗 1280×720、stretch=canvas_items。
- `data/*.json`：卡片、角色、技能資料，由網頁版的 `data/*.js` 匯出，兩邊要一致。
- `data/story.json`：序章劇本，由網頁版 `data/story.js` 轉出來。**改了劇本後重跑**：`godot --headless --path godot -s res://tests/tools/export_story.gd -- <story.js 完整路徑>`（加 `--check` 只比對）。劇情畫面在 `scenes/story/story.tscn`，程式在 `scripts/story/`。
- `scripts/core/`：規則引擎，**跟網頁版 core/ 逐行對應、結果必須一致**
  - `game_data.gd`（自動載入 `GameData`）：讀 JSON、規則參數、TYPES
  - `battle.gd`（`Battle`）：戰鬥流程，phase 依序 CHOOSE → ROLLED → PLAY → BLOCK → RESOLVE → ROUND_END（或 GAME_OVER）
  - `fighter.gd`（`Fighter`）、`battle_ai.gd`（`BattleAI`）、`dice.gd`（`Dice`）
- `scenes/main.tscn`：目前的起始畫面（環境測試）。`scenes/battle/battle.tscn`：戰鬥畫面（程式在 `scripts/battle/`）。`scenes/dev/battle_dev.tscn`：戰鬥測試（可選怪物、血量、技能，F1 收放測試選單）。`scenes/dev/battle_sim.tscn`：開發用的文字版規則試玩。
- `art/`：從網頁版複製來的美術圖，**新圖兩邊都要放**。

#### 測試

- 規則比對測試：Godot 打開 `tests/test_battle.tscn` 按 F6，輸出應為「全部一致 ✓」。
  命令列：`godot --headless --path godot res://tests/test_battle.tscn`
- 原理：`tests/tools/gen_fixtures.js`（用 Node 跑網頁版規則）產生 `tests/fixtures/battle_js.json`，Godot 版用同樣的亂數（`tests/test_dice.gd`）重跑逐回合比對。**改了規則，兩邊都要改，再重新產生資料並跑測試。**
  `node godot/tests/tools/gen_fixtures.js 100`
- 注意：自動載入（GameData）在 `-s` 腳本模式下讀不到，所以測試寫成場景來跑。
- 比對 AI 分數時，小數加減順序要跟網頁版一樣，不然平手時會選到不同的牌。

## Godot 改寫進度

| 步驟 | 內容 | 狀態 |
|---|---|---|
| 1 | 建立專案、環境測試畫面 | ✅ 完成 |
| 2 | 遊戲資料、戰鬥規則、電腦 AI、規則比對測試、文字版試玩 | ✅ 完成 |
| 3 | 戰鬥畫面：手牌、猜拳、出牌、結算、攻擊特效；主角技能「觀察」、輔助技能「洞悉」「預判」、魔王變身 | ✅ 完成 |
| 4 | 劇情對話、對戰前畫面、勝利與通關畫面 | ✅ 完成 |
| 5 | 主畫面、存檔、音效、英文版（tr()）、卡牌與規則頁 | ⬜ 下一步 |
| 6 | 匯出 Windows 執行檔（專案設定要打開 include_text_server_data，中文換行才不會讓標點跑到行首）、試玩 | ⬜ |

刻意沒搬的：舊版四位角色輪流上場的換人規則（劇情模式只有赤羽一人出戰）。

## 其他

- 網頁試玩版也放在 claude.ai 的一個 artifact 上，只能從 claude.ai 的對話更新，VS Code 裡的 Claude Code 改不到。
- 劇本與技能卡數值另外有表格（在 claude.ai），劇本表「序章」分頁有英文台詞欄。
