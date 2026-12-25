# 山海墨契

水墨風 2.5D 卡牌領地桌遊（Godot 4.5，1920×1080，電腦與手機瀏覽器都能玩）。全八章故事、24 個題款、18 個里程碑、兩個結局，外加兩人連線對戰（四張地圖，另有 1～2 位電腦對手）。單人對局每回合自動暫存，關掉網頁也能從標題「接著玩」。

**直接玩（手機、電腦都可以，手機請橫拿）：https://unicornwall-chen.github.io/shanhai-moqi/**

![山海墨契](web/cover.jpg)

## 用 Godot 開啟

1. 安裝 Godot 4.5（標準版，不用 .NET 版）。
2. 按綠色的 **Code → Download ZIP** 後解壓縮，或用 `git clone`。
3. 在 Godot 按「匯入」，選 `project.godot`。第一次會匯入圖片和音樂，跑完再按 F5。

## 發佈

推到 `main` 分支後，Actions 會先自動打完第一章、跑一次暫存測試，沒有錯誤才匯出並發佈到 Pages（Settings → Pages → Source 要選 GitHub Actions）。想在自己電腦匯出：`tools/build_web.sh <godot 執行檔>`，結果在 `build/web`。

## 換上正式美術與音樂

同檔名覆蓋即可，程式不用改。

| 內容 | 位置 | 規格 |
|---|---|---|
| 神獸 | `art/creatures/<卡號>.png` | 正方形、去背、面朝左、腳底在 87% 高度 |
| 人物 | `art/characters/<代號>.png` | 正方形、去背、正面全身 |
| 人物其他角度 | `<代號>_34.png`、`_side.png`（面朝左）、`_back.png` | 有就用，沒有就用正面轉身代替 |
| 人物表情 | `<代號>_proud.png`、`_yield.png` | 對手贏、對手輸時的對話立繪 |
| 法器與符咒 | `art/cards/<卡號>.jpg` | 640×516，鋪滿圖框 |
| 八章畫卷 | `art/ui/ground_1.jpg`～`ground_8.jpg` | 3:2，2048×1365 |
| 棋盤建築 | `art/scene/bld_gate.png` 等 | 用 `tools/intake_building.py` 收圖：去背、挖空、對齊台基；印門匾額的字由遊戲寫上 |
| 連線地圖 | `art/ui/ground_11.jpg`～`ground_14.jpg` | 3:2，2048×1365 |
| 結局大圖 | `art/ui/cg_normal.jpg`、`cg_true.jpg` | 16:9，沒有就略過 |
| 配樂 | `audio/music/`：`bgm_title`、`bgm_ch1`～`bgm_ch8`、`bgm_battle`、`bgm_final`、`bgm_end`、`bgm_true`、`win`、`lose`（.mp3） | 用 `tools/music.py` 處理，會算好循環點 |

換完圖後執行 `python3 tools/relief.py`，會重算立體厚度與選章縮圖。全部提示詞在 `提示詞全集.md`。

換配樂：把下載的檔案改成上表的代號放進一個資料夾，執行 `python3 tools/music.py 資料夾 bgm_ch1`（只做指定的幾首）。新曲子的速度不同時，先改 `tools/music.py` 最上面 `PLAN` 裡那一行。網頁版不會一次下載全部配樂，播到哪首才抓哪首。

## 程式

| 檔案 | 內容 |
|---|---|
| `scripts/Match.gd` | 規則核心，不含畫面，數值都在最上面的常數 |
| `scripts/Story.gd` | 八章的棋盤、機關、對話、題款、結局台詞；改關卡只要改這裡 |
| `scripts/Album.gd` | 《山海契譜》卡牌冊：45 張卡的說明、用法、來歷（文字在 `data/lore.json`） |
| `scripts/Save.gd` | 存檔、對局暫存、里程碑、骰子造型 |
| `scripts/Menu.gd` | 標題、選章、準備、結算、里程碑、結局畫面 |
| `scripts/AI.gd` | 電腦對手 |
| `scripts/Online.gd` | 連線對戰：兩邊跑同一局、只交換決定，斷線重連會快轉補上 |
| `scripts/Views.gd` | 不演出的對局畫面（重連快轉用） |
| `web/net.js`、`web/peerjs.min.js` | 連線傳輸：Claude 頁面用 room 功能，其他網站用 WebRTC（PeerJS 公用配對伺服器） |
| `scripts/Sfx.gd` | 音效與配樂：章節曲被戰鬥打斷會接回原處，戰鬥曲每場從不同段落開始 |
| `web/music.js` | 網頁版配樂：需要時下載、解碼、無縫循環、淡入淡出 |
| `web/shell.html`、`web/loading.jpg`、`web/cover.jpg` | 網頁版的載入畫面與分享縮圖（縮圖用 `tools/covershot.tscn` 重拍） |
| `scripts/Fit.gd` | 畫面自適應：依螢幕比例放大介面、展開版面、避開瀏海；選單尺寸一律以 1920×1080 設計，由 `Menu._s()` 換算 |
| `web/fit.js`、`tools/patch_index.py` | 網頁層：直拿時畫面轉 90 度填滿、全螢幕、瀏海寬度 |
| `scripts/InkTitle.gd` | 標題：墨滴逐字落下成字 |
| `shaders/title_bg.gdshader`、`shaders/cloud.gdshader` | 標題背景：流動的霧與飄動的雲 |
| `tools/make_clouds.py` | 產生標題的雲與霧區遮罩；換 `title_bg.jpg` 後要重跑 |
| `tools/build_web.sh` | 匯出網頁版 |
| `scripts/Board3D.gd` | 畫卷棋盤、立牌、鏡頭 |
| `scripts/Figure.gd` | 立體人物：用厚度圖把插圖撐成模型 |
| `scripts/Dice3D.gd` | 3D 骰子 |
| `scripts/Battle3D.gd` | 戰鬥舞台、五行攻擊、卡片消逝 |
| `scripts/Hud.gd`、`scripts/Main.gd` | 介面、流程、玩家操作 |
| `tools/build_cards.py` | 改卡片數值後執行，產生 `data/cards.json` |
| `tools/cutout.py` | 白底圖去背（有雲氣或淡墨加 `--soft`，白衣角色加 `--white`，深色長髮加 `--gap`） |
| `tools/intake.py` | 收正式人物圖：統一身高、去背、放進專案並重算立體圖 |
| `tools/intake_beast.py` | 收正式神獸圖：檔名用卡號或中文名，自動置中、統一大小、去背、重算立體圖 |
| `tools/intake_ground.py` | 收正式棋盤畫卷：放大到規格、加卷名與印章、產生選章縮圖 |
| `tools/relief.py` | 由插圖算出立體厚度圖；換了神獸或角色圖之後要跑一次 |
| `tools/prompts.py` | 產生 `提示詞全集.md` |
| `tools/make_grounds.py` | 舊的暫代畫卷，已換上正式圖，不要再執行 |
| `tools/chshot.tscn`、`tools/menushot.tscn` | 逐章、逐頁截圖檢查 |
| `tools/cardshot.tscn` | 全部卡面一覽 |
| `tools/intake_card.py` | 收正式法器與符咒插圖：置中、統一大小、紙底延伸成圖框比例 |
| `tools/intake_scene.py` | 收正式立體擺設、山屏、標題、卡背、圖示、結局大圖 |
| `tools/music.py` | 收正式配樂：統一音量、做成無縫循環、寫入 `data/music.json` |
| `tools/make_audio.py` | 產生音效 `audio/*.ogg` |
| `tools/intake_building.py` | 收正式棋盤建築 |
| `tools/slim.py` | 控制網頁版大小：換圖後跑一次再匯入 |
| `tools/perf.tscn` | 量測各畫面的繪製負擔 |
| `tools/make_fonts.py` | 改文案後執行，重新抽字型（原始字型放 `fonts/src/`） |
| `tools/sim.tscn`、`tools/simon.tscn`、`tools/lensim.tscn` | 電腦對電腦批次對局：八章、連線地圖、長度與難度 |
| `tools/taptest.tscn` | 點選測試：八張棋盤上每塊亮起的地都要點得到 |
| `tools/albumshot.tscn` | 契譜截圖，並檢查文字有沒有超出版面 |
| `tools/savetest.tscn` | 對局暫存：從中途接回，結果要和一口氣打完相同 |
| `tools/saveshot.tscn` | 暫存相關畫面截圖 |
| `tools/nettest.tscn` | 模擬掉包、斷線、重連，確認兩邊結果相同 |
| `tools/netshot.tscn` | 連線各頁截圖 |

## 連線對戰

推到 GitHub Pages 後就能用，不必自己架伺服器：一人開房間拿到四位數房號，另一人輸入房號。配對走 PeerJS 的公用伺服器，對戰資料由兩支手機直接互傳；少數公司網路會擋，換行動網路再試。

PeerJS 為 MIT 授權。

字型：霞鶩文楷 TC、Yuji Boku，皆為 SIL Open Font License。
