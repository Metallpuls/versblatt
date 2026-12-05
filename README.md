# Versblatt · 墨箋

把老舊 Kindle 變成一張每日定時更新的古籍線裝詩詞墨水屏看板。  
A Tinta-for-KOReader app that turns an e-ink Kindle into a classical vertical-typeset Chinese poetry & *ci* frame.

---

## 功能特色 / Features

- **定時雙時段推送**：每天 **08:30** 推送「朝詩」（五/七言絕句、律詩、詩經短章），**13:30** 推送「暮詞」（宋詞短中調、五代詞），支持通過 Tinta 在休眠待機頁定時喚醒刷新。
- **古籍豎排烏絲欄**：右起左行豎排、雙線版框、全高烏絲欄格線、農曆月份與黑白印章（朝詩 / 暮詞），長標題自動折為雙欄防止作者出界，長詞按句智能斷欄。
- **仿古籍句讀**：句號（`○`）與逗號（`，`）貼合上一字右下角，不獨立佔用字格與行距。
- **純淨全屏與觸屏菜單**：隱藏頂部標題欄與按鈕，輕觸螢幕任意處彈出「換一首 / 切換詩詞 / 字體切換 / 收起」浮動操作欄。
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

請自行下載以下開源字體並放入 Kindle 的 `koreader/fonts/` 目錄（倉庫內不包含大體積字體二進制文件）：

1. **一點明體 (I.Ming)** — [ichitenfont/I.Ming](https://github.com/ichitenfont/I.Ming) (`I.Ming-8.10.ttf`)
2. **匯文明朝體 (Huiwenmincho Improved)** — [bosswnx/huiwenmincho-improved](https://github.com/bosswnx/huiwenmincho-improved) (`Huiwenmincho-improved.ttf`)
3. **思源宋體繁體 (Noto Serif CJK TC)** — [notofonts/noto-cjk](https://github.com/notofonts/noto-cjk) (`NotoSerifCJKtc-Regular.otf`)

---

## 技術棧 / Tech Stack

- **運行語言與平台**：Lua / LuaJIT（運行於 KOReader 進程與 Tinta 插件框架內）
- **繪圖與排版**：KOReader `Font` / `TextWidget` / `Blitbuffer` + 自研 UTF-8 豎排烏絲欄、句讀像素位圖與雙欄標題自適應算法
- **農曆計算**：純 Lua 實現 2026–2031 農曆月份查表與換算
- **網絡與緩存**：Tinta `ctx.net.get_json`（HTTPS REST API）、`ctx.cache` 持久化緩存與通知中心推送
- **原型預覽**：`preview/shici_preview.html`（1:1 600×800 HTML5 + CSS `writing-mode: vertical-rl` + SVG 句讀互動預覽）

---

## 安裝方式 / Installation

1. 確保 Kindle 已越獄並安裝 **KOReader** 與 **Tinta** 插件（`koreader/plugins/tinta.koplugin`）。
2. 將上述字體文件拷入 `koreader/fonts/`。
3. 將本倉庫的 `tinta-apps/shici/` 整個目錄拷入 `koreader/tinta-apps/shici/`。
4. 重啟 KOReader，進入 **工具 → 更多工具 → Tinta** 即可使用 **Versblatt · 墨箋**。

## License

[GNU AGPL-3.0](https://www.gnu.org/licenses/agpl-3.0.html)（與 KOReader / Tinta 一致）。
