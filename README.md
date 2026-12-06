# Versblatt · 墨箋

把老舊 Kindle 變成一張每日定時更新的古籍線裝詩詞墨水屏看板。  
A Tinta-for-KOReader app that turns an e-ink Kindle into a classical vertical-typeset Chinese poetry & *ci* frame.

---

## 功能特色 / Features

- **定時雙時段推送**：每天 **08:30** 推送「朝詩」（五/七言絕句、律詩、詩經短章），**13:30** 推送「暮詞」（宋詞短中調、五代詞），支持通過 Tinta 在休眠待機頁定時喚醒刷新。
- **100% 純淨全屏與休眠待機頁**：配合 `tinta-patch/screen.lua` 與 `tinta-patch/sleepscreen.lua` 補丁，無論是在應用全屏賞析頁還是進入系統休眠待機狀態，均隱藏頂部狀態欄、應用標題欄與底部導航欄，整塊 `600×800` 螢幕只留純粹書頁；賞析頁輕觸螢幕任意處才彈出浮動操作欄。
- **古籍豎排烏絲欄**：右起左行豎排、雙線版框、全高烏絲欄格線、自動去重詞牌名（合併 `A·A·B` 為 `A·B`）、長標題自動折為雙欄防止作者出界、長詞按句智能斷欄。
- **古籍圈點斷句**：所有逗號、問號、感嘆號與句號統一繪製為細邊空心小圓圈（`○`），緊貼上一字右下角，不獨立佔用字格與行距。
- **農曆與二十四節氣**：左欄純 Lua 本地計算並顯示農曆月份與當前節氣（如 `十月 小雪`），搭配黑白印章（朝詩 / 暮詞）。
- **收藏夾（墨箋集）與離線兜底**：支援本地持久化收藏（最多 50 首），斷網或首次啟動時自動從內置 100 首精選詩詞（50 首唐詩 + 50 首宋詞/五代詞）兜底顯示。
- **飛花令與詩人專題**：可在設置中選填單字（如 `月`、`雪`）或指定詩人（如 `蘇軾`、`李白`）進行篩選。
- **三款傳統襯線字體即時切換**：一點明體 / 匯文明朝體 / 思源宋體。

---

## 致謝與使用的開源項目 / Upstream Repositories

| 項目 / Project | 倉庫 / Repository | 用途 / Role |
|---|---|---|
| **Tinta for KOReader** | [henriquefps/tinta-koreader](https://github.com/henriquefps/tinta-koreader) | 墨水屏桌面與休眠調度平台（App API v1） |
| **KOReader** | [koreader/koreader](https://github.com/koreader/koreader) | 底層電子書閱讀器運行環境、字體與繪圖引擎 |
| **Chinese Poetry API (詩泉)** | [palemoky/chinese-poetry-api](https://github.com/palemoky/chinese-poetry-api) | 提供繁體古詩詞 REST API（`https://poetry.palemoky.com`） |
| **WinterBreak2** | [KindleModding/Winterbreak2](https://github.com/KindleModding/Winterbreak2) | Kindle 越獄方案 |

---

## 使用的字體 / Fonts

以下三款均為免費開源字體，請自行下載並放入 Kindle 的 `koreader/fonts/` 目錄（倉庫內不包含大體積字體二進制文件）：

1. **一點明體 (I.Ming)** — [ichitenfont/I.Ming](https://github.com/ichitenfont/I.Ming) (`I.Ming-8.10.ttf`, IPA Open Font License v1.0)
2. **匯文明朝體 (Huiwenmincho Improved)** — [bosswnx/huiwenmincho-improved](https://github.com/bosswnx/huiwenmincho-improved) (`Huiwenmincho-improved.ttf`, CC0 1.0 Public Domain)
3. **思源宋體繁體 (Noto Serif CJK TC)** — [notofonts/noto-cjk](https://github.com/notofonts/noto-cjk) (`NotoSerifCJKtc-Regular.otf`, SIL Open Font License 1.1)

---

## 技術棧 / Tech Stack

- **運行語言與平台**：Lua / LuaJIT（運行於 KOReader 進程與 Tinta 插件框架內）
- **繪圖與排版**：KOReader `Font` / `TextWidget` / `Blitbuffer` + 自研 UTF-8 豎排烏絲欄、統一圈點幾何繪製與雙欄標題自適應算法
- **歷法計算**：純 Lua 實現 2026–2031 農曆月份查表與二十四節氣換算
- **網絡與存儲**：Tinta `ctx.net.get_json`（HTTPS REST API）、`ctx.cache` 緩存、`ctx.data` 收藏夾持久化與通知中心推送
- **原型預覽**：`preview/shici_preview.html`（1:1 600×800 HTML5 + CSS `writing-mode: vertical-rl` + SVG 圈點互動預覽）

---

## 安裝方式 / Installation

1. 確保 Kindle 已越獄並安裝 **KOReader** 與 **Tinta** 插件（`koreader/plugins/tinta.koplugin`）。
2. 將上述三款字體文件拷入 `koreader/fonts/`。
3. 將本倉庫的 `tinta-apps/shici/` 整個目錄拷入 `koreader/tinta-apps/shici/`。
4. *(可選，開啟 100% 純淨全屏與全屏休眠頁)* 將 `tinta-patch/screen.lua` 與 `tinta-patch/sleepscreen.lua` 覆蓋至 `koreader/plugins/tinta.koplugin/ui/`，並在 Tinta 休眠佈局中加入 `shici`。
5. 建議在 Tinta 主頁關閉常駐 Wi-Fi（定時喚醒時 Tinta 會自動臨時連網刷新並隨即斷開），搭配 `idle_mode = battery` 與 `wake = schedule` 可獲得最佳續航。
6. 重啟 KOReader，進入 **工具 → 更多工具 → Tinta** 即可使用 **Versblatt · 墨箋**。

## License

[GNU AGPL-3.0](https://www.gnu.org/licenses/agpl-3.0.html)（與 KOReader / Tinta 一致）。
