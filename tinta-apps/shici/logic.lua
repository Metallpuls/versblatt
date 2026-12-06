-- SPDX-License-Identifier: AGPL-3.0-or-later
-- Pure logic for Versblatt · 墨箋 (shici): no require, no KOReader, no ctx.
local M = {}

M.DEFAULT_URL = "https://poetry.palemoky.com"
M.DEFAULT_TZ = 8

M.FONTS = {
    { key = "iming",  file = "I.Ming-8.10.ttf",             label = "一點明體" },
    { key = "huiwen", file = "Huiwenmincho-improved.ttf", label = "匯文明朝" },
    { key = "noto",   file = "NotoSerifCJKtc-Regular.otf",  label = "思源宋體" },
}

local POEM_TYPES = {
    "%E4%BA%94%E8%A8%80%E7%B5%95%E5%8F%A5", -- 五言絕句
    "%E4%B8%83%E8%A8%80%E7%B5%95%E5%8F%A5", -- 七言絕句
    "%E4%BA%94%E8%A8%80%E5%BE%8B%E8%A9%A9", -- 五言律詩
    "%E4%B8%83%E8%A8%80%E5%BE%8B%E8%A9%A9", -- 七言律詩
    "%E8%A9%A9%E7%B6%93",                   -- 詩經
}

local CI_TYPES = {
    "%E5%AE%8B%E8%A9%9E",                   -- 宋詞
    "%E4%BA%94%E4%BB%A3%E8%A9%9E",          -- 五代詞
}

-- Offline curated fallback masterpieces
M.FALLBACK_POEMS = {
    { kind = "poem", title = "靜夜思", dynasty = "唐", author = "李白",
      content = { "牀前明月光，疑是地上霜。", "舉頭望明月，低頭思故鄉。" } },
    { kind = "poem", title = "楓橋夜泊", dynasty = "唐", author = "張繼",
      content = { "月落烏啼霜滿天，江楓漁火對愁眠。", "姑蘇城外寒山寺，夜半鐘聲到客船。" } },
    { kind = "poem", title = "山居秋暝", dynasty = "唐", author = "王維",
      content = { "空山新雨後，天氣晚來秋。", "明月松間照，清泉石上流。", "竹喧歸浣女，蓮動下漁舟。", "隨意春芳歇，王孫自可留。" } },
    { kind = "poem", title = "春曉", dynasty = "唐", author = "孟浩然",
      content = { "春眠不覺曉，處處聞啼鳥。", "夜來風雨聲，花落知多少。" } },
    { kind = "poem", title = "江雪", dynasty = "唐", author = "柳宗元",
      content = { "千山鳥飛絕，萬徑人蹤滅。", "孤舟簑笠翁，獨釣寒江雪。" } },
    { kind = "poem", title = "問劉十九", dynasty = "唐", author = "白居易",
      content = { "綠螘新醅酒，紅泥小火爐。", "晚來天欲雪，能飲一杯無。" } },
    { kind = "ci", title = "浣溪沙", dynasty = "宋", author = "晏殊",
      content = { "一曲新詞酒一杯，去年天氣舊亭臺。夕陽西下幾時回？", "無可奈何花落去，似曾相識燕歸來。小園香徑獨徘徊。" } },
    { kind = "ci", title = "如夢令", dynasty = "宋", author = "李清照",
      content = { "常記溪亭日暮，沈醉不知歸路。興盡晚回舟，誤入藕花深處。", "爭渡，爭渡，驚起一灘鷗鷺。" } },
    { kind = "ci", title = "水調歌頭", dynasty = "宋", author = "蘇軾",
      content = { "明月幾時有？把酒問青天。不知天上宮闕，今夕是何年。我欲乘風歸去，又恐瓊樓玉宇，高處不勝寒。起舞弄清影，何似在人間。", "轉朱閣，低綺戶，照無眠。不應有恨，何事長向別時圓？人有悲歡離合，月有陰晴圓缺，此事古難全。但願人長久，千里共嬋娟。" } },
    { kind = "ci", title = "虞美人", dynasty = "五代", author = "李煜",
      content = { "春花秋月何時了，往事知多少。小樓昨夜又東風，故國不堪回首月明中。", "雕欄玉砌應猶在，只是朱顏改。問君能有幾多愁，恰似一江春水向東流。" } },
}

-- Base: 2026-02-17 00:00:00 UTC = 2026 Lunar New Year (丙午年正月初一)
local LUNAR_BASE_TS = 1771286400
local LUNAR_2026_2031 = {
    0x06570, -- 2026
    0x0d4a0, -- 2027
    0x0da55, -- 2028 (leap 5)
    0x05aa0, -- 2029
    0x056a0, -- 2030
    0x0a6d3, -- 2031 (leap 3)
}
local LUNAR_MONTH_NAMES = {
    "正月", "二月", "三月", "四月", "五月", "六月",
    "七月", "八月", "九月", "十月", "冬月", "臘月",
}

local function lyear_days(info)
    local s = 348
    local bit = 0x8000
    while bit > 0x8 do
        if info % (bit * 2) >= bit then s = s + 1 end
        bit = math.floor(bit / 2)
    end
    local leap = info % 16
    if leap > 0 then
        s = s + (info >= 0x10000 and 30 or 29)
    end
    return s
end

local function has_bit(val, bit)
    return math.floor(val / bit) % 2 == 1
end

function M.lunar_month(now, tz_hours)
    local offset_s = M.tz(tz_hours) * 3600
    local local_ts = (now or 0) + offset_s
    local days = math.floor((local_ts - LUNAR_BASE_TS) / 86400)
    if days < 0 then return "" end
    local idx = 1
    while idx <= #LUNAR_2026_2031 do
        local yd = lyear_days(LUNAR_2026_2031[idx])
        if days < yd then break end
        days = days - yd
        idx = idx + 1
    end
    if idx > #LUNAR_2026_2031 then return "" end
    local info = LUNAR_2026_2031[idx]
    local leap = info % 16
    local is_leap = false
    local m = 1
    while m <= 12 do
        local md
        if leap > 0 and m == leap + 1 and not is_leap then
            m = m - 1
            is_leap = true
            md = (info >= 0x10000) and 30 or 29
        else
            local bit = math.floor(0x10000 / (2 ^ m))
            md = has_bit(info, bit) and 30 or 29
        end
        if days < md then break end
        days = days - md
        if is_leap and m == leap then is_leap = false end
        m = m + 1
    end
    local name = LUNAR_MONTH_NAMES[m] or ""
    if is_leap and name ~= "" then return "閏" .. name end
    return name
end

-- 24 Solar Terms approximation (accurate to ±1 day for 2000-2099)
local SOLAR_TERMS = {
    { m = 1,  d = 5,  name = "小寒" }, { m = 1,  d = 20, name = "大寒" },
    { m = 2,  d = 4,  name = "立春" }, { m = 2,  d = 19, name = "雨水" },
    { m = 3,  d = 6,  name = "驚蟄" }, { m = 3,  d = 21, name = "春分" },
    { m = 4,  d = 5,  name = "清明" }, { m = 4,  d = 20, name = "穀雨" },
    { m = 5,  d = 5,  name = "立夏" }, { m = 5,  d = 21, name = "小滿" },
    { m = 6,  d = 6,  name = "芒種" }, { m = 6,  d = 21, name = "夏至" },
    { m = 7,  d = 7,  name = "小暑" }, { m = 7,  d = 23, name = "大暑" },
    { m = 8,  d = 7,  name = "立秋" }, { m = 8,  d = 23, name = "處暑" },
    { m = 9,  d = 8,  name = "白露" }, { m = 9,  d = 23, name = "秋分" },
    { m = 10, d = 8,  name = "寒露" }, { m = 10, d = 23, name = "霜降" },
    { m = 11, d = 7,  name = "立冬" }, { m = 11, d = 22, name = "小雪" },
    { m = 12, d = 7,  name = "大雪" }, { m = 12, d = 22, name = "冬至" },
}

function M.solar_term(now, tz_hours)
    local offset = M.tz(tz_hours) * 3600
    local dt = os.date("!*t", (now or 0) + offset)
    local current = "冬至"
    for _, st in ipairs(SOLAR_TERMS) do
        if dt.month > st.m or (dt.month == st.m and dt.day >= st.d) then
            current = st.name
        end
    end
    return current
end

function M.utf8_len(s)
    if type(s) ~= "string" then return 0 end
    local _, count = s:gsub("[^\128-\191]", "")
    return count
end

function M.url_encode(s)
    if type(s) ~= "string" then return "" end
    return (s:gsub("([^A-Za-z0-9_%-%.~])", function(c)
        return string.format("%%%02X", string.byte(c))
    end))
end

function M.tz(v)
    local n = tonumber(v)
    if not n then return M.DEFAULT_TZ end
    if n < -12 then return -12 end
    if n > 14 then return 14 end
    return math.floor(n)
end

function M.font_info(key)
    for i, f in ipairs(M.FONTS) do
        if f.key == key then return f, i end
    end
    return M.FONTS[1], 1
end

function M.next_font_key(key)
    local _, idx = M.font_info(key)
    local nxt = (idx % #M.FONTS) + 1
    return M.FONTS[nxt].key
end

function M.slot_info(now, tz_hours)
    local offset = M.tz(tz_hours) * 3600
    local local_ts = (now or 0) + offset
    local dt = os.date("!*t", local_ts)
    local mins = dt.hour * 60 + dt.min
    if mins >= 13 * 60 + 30 then
        return {
            slot = string.format("%04d-%02d-%02d_pm", dt.year, dt.month, dt.day),
            kind = "ci",
            period = "pm",
        }
    elseif mins >= 8 * 60 + 30 then
        return {
            slot = string.format("%04d-%02d-%02d_am", dt.year, dt.month, dt.day),
            kind = "poem",
            period = "am",
        }
    else
        local prev = os.date("!*t", local_ts - 86400)
        return {
            slot = string.format("%04d-%02d-%02d_pm", prev.year, prev.month, prev.day),
            kind = "ci",
            period = "pm",
        }
    end
end

function M.url_for(kind, base_url, attempt, filter_char, filter_author)
    local base = type(base_url) == "string" and base_url ~= "" and base_url:gsub("/+$", "") or M.DEFAULT_URL
    local url = base .. "/api/poems/random?lang=zh-Hant"
    local has_custom = false
    if type(filter_char) == "string" and filter_char:gsub("%s+", "") ~= "" then
        url = url .. "&char=" .. M.url_encode(filter_char:gsub("%s+", ""))
        has_custom = true
    end
    if type(filter_author) == "string" and filter_author:gsub("%s+", "") ~= "" then
        url = url .. "&author=" .. M.url_encode(filter_author:gsub("%s+", ""))
        has_custom = true
    end
    if not has_custom then
        local idx = math.max(1, tonumber(attempt) or 1)
        if kind == "ci" then
            url = url .. "&type=" .. CI_TYPES[((idx - 1) % #CI_TYPES) + 1]
        else
            url = url .. "&type=" .. POEM_TYPES[((idx - 1) % #POEM_TYPES) + 1]
        end
    end
    return url
end

function M.clean_title(title)
    if type(title) ~= "string" or title == "" then return "無題" end
    local norm = title:gsub("・", "·")
    local parts = {}
    local pos = 1
    while pos <= #norm do
        local s_idx, e_idx = norm:find("·", pos, true)
        local seg = s_idx and norm:sub(pos, s_idx - 1) or norm:sub(pos)
        local s = seg:gsub("^%s+", ""):gsub("%s+$", "")
        if s ~= "" and parts[#parts] ~= s then
            parts[#parts + 1] = s
        end
        if not s_idx then break end
        pos = e_idx + 1
    end
    if #parts == 0 then return "無題" end
    return table.concat(parts, "·")
end

function M.parse(body)
    if type(body) ~= "table" or type(body.data) ~= "table" then
        return nil, "bad_response"
    end
    local d = body.data
    if type(d.content) ~= "table" or #d.content == 0 then
        return nil, "empty_content"
    end
    local lines = {}
    for _, line in ipairs(d.content) do
        if type(line) == "string" then
            local trimmed = line:gsub("^%s+", ""):gsub("%s+$", "")
            if trimmed ~= "" then
                lines[#lines + 1] = trimmed
            end
        end
    end
    if #lines == 0 then
        return nil, "empty_content"
    end
    local author = type(d.author) == "table" and type(d.author.name) == "string" and d.author.name or "佚名"
    local dynasty = type(d.dynasty) == "table" and type(d.dynasty.name) == "string" and d.dynasty.name or ""
    local type_name = type(d.type) == "table" and type(d.type.name) == "string" and d.type.name or ""
    local title = M.clean_title(d.title)
    return {
        id = d.id,
        title = title,
        content = lines,
        author = author,
        dynasty = dynasty,
        type_name = type_name,
    }
end

function M.fallback_entry(kind, seed, list)
    local src = (type(list) == "table" and #list > 0) and list or M.FALLBACK_POEMS
    local pool = {}
    for _, item in ipairs(src) do
        if item.kind == kind then pool[#pool + 1] = item end
    end
    if #pool == 0 then pool = src end
    local idx = ((tonumber(seed) or 0) % #pool) + 1
    local p = pool[idx]
    return {
        id = -idx,
        title = p.title,
        content = p.content,
        author = p.author,
        dynasty = p.dynasty,
        type_name = "",
    }
end

function M.total_chars(entry)
    local total = M.utf8_len(entry.title or "")
    for _, line in ipairs(entry.content or {}) do
        total = total + M.utf8_len(line)
    end
    return total
end

function M.is_short(entry, kind)
    local lines = #(entry.content or {})
    local chars = M.total_chars(entry)
    if kind == "ci" then
        return lines <= 10 and chars <= 105
    end
    return lines <= 8 and chars <= 95
end

function M.needs_refresh(cached, now, tz_hours)
    if type(cached) ~= "table" or not cached.slot then
        return true
    end
    local info = M.slot_info(now, tz_hours)
    return cached.slot ~= info.slot
end

function M.fav_key(entry)
    if type(entry) ~= "table" then return "" end
    return tostring(entry.title or "") .. "|" .. tostring(entry.author or "")
end

function M.is_fav(favs, entry)
    local k = M.fav_key(entry)
    if k == "|" then return false end
    for _, f in ipairs(favs or {}) do
        if M.fav_key(f) == k then return true end
    end
    return false
end

function M.toggle_fav(favs, entry)
    local out = {}
    local k = M.fav_key(entry)
    local removed = false
    for _, f in ipairs(favs or {}) do
        if M.fav_key(f) == k then
            removed = true
        else
            out[#out + 1] = f
        end
    end
    if not removed then
        table.insert(out, 1, {
            id = entry.id,
            title = entry.title,
            content = entry.content,
            author = entry.author,
            dynasty = entry.dynasty,
            kind = entry.kind,
        })
        if #out > 50 then out[51] = nil end
    end
    return out, not removed
end

function M.view_model(cached, now, tz_hours, font_key, favs)
    local info = M.slot_info(now, tz_hours)
    local lm = M.lunar_month(now, tz_hours)
    local st = M.solar_term(now, tz_hours)
    local fi = M.font_info(font_key)
    if type(cached) ~= "table" or type(cached.content) ~= "table" then
        return {
            empty = true,
            kind = info.kind,
            period = info.period,
            slot = info.slot,
            lunar_month = lm,
            solar_term = st,
            font_file = fi.file,
            font_label = fi.label,
            is_fav = false,
        }
    end
    return {
        empty = false,
        title = M.clean_title(cached.title),
        content = cached.content,
        dynasty = cached.dynasty or "",
        author = cached.author or "佚名",
        kind = cached.kind or info.kind,
        period = cached.period or info.period,
        slot = cached.slot or info.slot,
        lunar_month = lm,
        solar_term = st,
        font_file = fi.file,
        font_label = fi.label,
        is_fav = M.is_fav(favs, cached),
        at = cached.at,
    }
end

return M
