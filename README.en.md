[中文](README.md) | **English**

# Versblatt · 墨箋

Turn an old e-ink Kindle into a serene, scheduled classical Chinese poetry desk frame.  
A Tinta-for-KOReader app featuring traditional vertical typesetting, lunar calendar & solar terms, offline curation, and a 100% pure full-screen sleep display.

<p align="center">
  <img src="docs/preview-kindle.jpg" width="380" alt="Versblatt · 墨箋 on Kindle 8">
</p>

---

## Features

- **Twice-Daily Scheduled Delivery**: Fetches a morning poem ("朝詩" — 5/7-char *jueju*, *lüshi*, or *Shijing*) at **08:30** and an afternoon *ci* ("暮詞" — Song *ci* or Five Dynasties *ci*) at **13:30**, refreshing automatically during Tinta's scheduled wake-ups.
- **100% Pure Full-Screen & Sleep Display**: With the bundled `tinta-patch/screen.lua` and `tinta-patch/sleepscreen.lua` patches (for **Tinta v0.1.1**), both the app view and the sleep screen hide the top status bar, app header, and bottom navigation bar—leaving only the classical book page across the entire `600×800` screen. Tap anywhere in the app view to toggle the floating action bar.
- **Traditional Vertical Woodblock Layout**: Right-to-left vertical columns with double-line book borders, full-height column rules (烏絲欄), automatic deduplication of repeated *ci* titles (`A·A·B` → `A·B`), smart two-column wrapping for long titles, and natural sentence/clause breaks for *ci*.
- **Classical *Judou* Punctuation (`○`)**: Unifies commas, periods, question marks, and exclamation marks into crisp hollow circles tucked cleanly at the bottom-right corner of characters without taking extra line height.
- **Lunar Month & 24 Solar Terms**: Pure Lua calculation displaying the current Chinese lunar month and solar term (e.g., `十月 小雪`) alongside a black-and-white seal (`朝詩` / `暮詞`).
- **Favorites ("墨箋集") & 100-Poem Offline Library**: Persist up to 50 favorite works locally and fall back seamlessly to 100 curated offline poems and *ci* (50 poems + 50 *ci*, ~21 KB) when offline.
- **Keyword & Poet Filters**: Optional single-character ("飛花令", e.g. `月`, `雪`) or poet name filters in app settings.
- **Instant 3-Font Switching**: Switch between **I.Ming**, **Huiwenmincho Improved**, and **Noto Serif CJK TC** directly from the floating menu.

---

## Upstream Repositories & Credits

| Project | Repository | Role |
|---|---|---|
| **Tinta for KOReader** | [henriquefps/tinta-koreader](https://github.com/henriquefps/tinta-koreader) | E-ink dashboard platform & sleep/RTC wake scheduler (App API v1) |
| **KOReader** | [koreader/koreader](https://github.com/koreader/koreader) | Underlying e-reader runtime, FreeType font & blitbuffer engine |
| **Chinese Poetry API (詩泉)** | [palemoky/chinese-poetry-api](https://github.com/palemoky/chinese-poetry-api) | Public Traditional Chinese poetry REST API (`https://poetry.palemoky.com`) |

---

## Fonts

All three fonts are free and open-source. Download them and place them into `koreader/fonts/` on your device (font binaries are excluded from this repository):

1. **I.Ming (一點明體)** — [ichitenfont/I.Ming](https://github.com/ichitenfont/I.Ming) (`I.Ming-8.10.ttf`, IPA Open Font License v1.0)
2. **Huiwenmincho Improved (匯文明朝體)** — [bosswnx/huiwenmincho-improved](https://github.com/bosswnx/huiwenmincho-improved) (`Huiwenmincho-improved.ttf`, CC0 1.0 Public Domain)
3. **Noto Serif CJK TC (思源宋體繁體)** — [notofonts/noto-cjk](https://github.com/notofonts/noto-cjk) (`NotoSerifCJKtc-Regular.otf`, SIL Open Font License 1.1)

---

## Tech Stack

- **Runtime**: Lua / LuaJIT running inside KOReader and the Tinta plugin framework
- **Rendering**: KOReader `Font`, `TextWidget`, and `Blitbuffer` with custom UTF-8 vertical column layout, unified geometric *judou* (`○`), and adaptive two-column title wrapping
- **Calendar**: Pure Lua lunar month lookup (2026–2031) and 24 solar terms calculation
- **Networking & Storage**: Tinta `ctx.net.get_json` (HTTPS), `ctx.cache`, `ctx.data` persistent favorites, and notification center
- **Interactive Prototype**: `preview/shici_preview.html` (1:1 `600×800` HTML5 + CSS `writing-mode: vertical-rl` + SVG preview)

---

## Installation

1. Ensure **KOReader** and **Tinta (`v0.1.1`)** (`koreader/plugins/tinta.koplugin`) are installed on your device.
2. Download the three open-source fonts above into `koreader/fonts/`.
3. Download the latest archive from [Releases](https://github.com/Metallpuls/versblatt/releases) and copy `tinta-apps/shici/` into `koreader/tinta-apps/shici/`.
4. *(Optional, for 100% pure full-screen app & sleep display)* Copy `tinta-patch/screen.lua` and `tinta-patch/sleepscreen.lua` into `koreader/plugins/tinta.koplugin/ui/`.
5. Restart KOReader and open **Tools → More tools → Tinta** to launch **Versblatt · 墨箋**.

---

## Recommended Tinta Settings

For an ultra-low-power, paper-like desk setup (~4–5 mA in deep sleep):

1. **Navigation & Home (`System → General` / `Menu → Organize home`)**
   - Set Language to `English` and Navigation to **`Gestures only`**.
   - Place `Versblatt · 墨箋` on Home as **`4x4`**.
2. **Sleep & Scheduled Wake (`System → Sleep`)**
   - **Sleep automatically**: **`on battery only`** (or `always`; suspends after 5 min idle).
   - **Refresh the screen**: **`by schedule`** (periodic daytime wake-ups; zero wake-ups between `23:00` and `07:30`).
   - **Sleep layout**: Include **`shici`** in the Sleep layout so `tinta-patch/sleepscreen.lua` renders it full-screen (`600×800`) on sleep.
3. **Wi-Fi Power Saving (Important)**
   - Turn **off** persistent Wi-Fi on Tinta's Home/Quick settings. Tinta will automatically enable Wi-Fi briefly at **08:30** and **13:30** to fetch new poems and turn it right back off before returning to sleep.
4. **App Settings (`System → Apps → Versblatt · 墨箋`)**
   - **Font**: Default serif font (can also be cycled live via the touch overlay).
   - **Character / Author Filter**: Optional single-character or poet filter; leave blank for random curated genres.
   - **Timezone (UTC+)**: Default `8`.
   - **Refresh interval**: Default `30 min` (will not overwrite the current poem within the same morning/afternoon window).

## License

[GNU AGPL-3.0](LICENSE), matching KOReader and Tinta.
