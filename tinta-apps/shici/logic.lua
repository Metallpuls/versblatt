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

-- Curated short-form types (URL-encoded UTF-8)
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

function M.utf8_len(s)
    if type(s) ~= "string" then return 0 end
    local _, count = s:gsub("[^\128-\191]", "")
    return count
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

-- Schedule:
--   08:30 .. 13:29 -> today's "am" (poem)
--   13:30 .. 23:59 -> today's "pm" (ci)
--   00:00 .. 08:29 -> yesterday's "pm" (ci)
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

function M.url_for(kind, base_url, attempt)
    local base = type(base_url) == "string" and base_url ~= "" and base_url:gsub("/+$", "") or M.DEFAULT_URL
    local idx = math.max(1, tonumber(attempt) or 1)
    if kind == "ci" then
        local t = CI_TYPES[((idx - 1) % #CI_TYPES) + 1]
        return base .. "/api/poems/random?lang=zh-Hant&type=" .. t
    end
    local t = POEM_TYPES[((idx - 1) % #POEM_TYPES) + 1]
    return base .. "/api/poems/random?lang=zh-Hant&type=" .. t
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
    local title = type(d.title) == "string" and d.title ~= "" and d.title or "無題"
    return {
        id = d.id,
        title = title,
        content = lines,
        author = author,
        dynasty = dynasty,
        type_name = type_name,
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

function M.view_model(cached, now, tz_hours, font_key)
    local info = M.slot_info(now, tz_hours)
    local lm = M.lunar_month(now, tz_hours)
    local fi = M.font_info(font_key)
    if type(cached) ~= "table" or type(cached.content) ~= "table" then
        return {
            empty = true,
            kind = info.kind,
            period = info.period,
            slot = info.slot,
            lunar_month = lm,
            font_file = fi.file,
            font_label = fi.label,
        }
    end
    return {
        empty = false,
        title = cached.title or "無題",
        content = cached.content,
        dynasty = cached.dynasty or "",
        author = cached.author or "佚名",
        kind = cached.kind or info.kind,
        period = cached.period or info.period,
        slot = cached.slot or info.slot,
        lunar_month = lm,
        font_file = fi.file,
        font_label = fi.label,
        at = cached.at,
    }
end

return M
