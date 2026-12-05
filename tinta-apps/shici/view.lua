-- SPDX-License-Identifier: AGPL-3.0-or-later
local Font = require("ui/font")
local Geom = require("ui/geometry")
local Widget = require("ui/widget/widget")
local TextWidget = require("ui/widget/textwidget")
local TextBoxWidget = require("ui/widget/textboxwidget")
local Draw = require("ui/draw")
local T = require("ui/theme")

local M = {}

local FALLBACK_FONT = "I.Ming-8.10.ttf"

local JUDOU_PUNCT = {
    ["，"] = true, ["。"] = true, ["、"] = true,
    ["？"] = true, ["！"] = true, ["；"] = true, ["："] = true,
}

local BRACKET_MAP = {
    ["「"] = "﹁", ["」"] = "﹂",
    ["『"] = "﹃", ["』"] = "﹄",
    ["（"] = "︵", ["）"] = "︶",
    ["・"] = "·",
}

local function serif_face(font_file, size)
    if font_file then
        local ok, face = pcall(Font.getFace, Font, font_file, size)
        if ok and face then return face end
    end
    local ok2, face2 = pcall(Font.getFace, Font, FALLBACK_FONT, size)
    if ok2 and face2 then return face2 end
    return Draw.face(size)
end

local function stext(font_file, str, size, bold, max_w, fg)
    return TextWidget:new{
        text = tostring(str or ""),
        face = serif_face(font_file, size or T.FONT_BODY),
        bold = bold or false,
        fgcolor = fg or Draw.BLACK,
        max_width = max_w and math.max(1, math.floor(max_w)) or nil,
    }
end

local function stextbox(font_file, str, size, w, h, bold, fg, align)
    return TextBoxWidget:new{
        text = tostring(str or ""),
        face = serif_face(font_file, size or T.FONT_BODY),
        bold = bold or false,
        fgcolor = fg or Draw.BLACK,
        width = math.max(1, math.floor(w)),
        height = h and math.max(1, math.floor(h)) or nil,
        height_overflow_show_ellipsis = h and true or nil,
        alignment = align or "left",
    }
end

local function utf8_chars(s)
    local out = {}
    for ch in tostring(s or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        out[#out + 1] = BRACKET_MAP[ch] or ch
    end
    return out
end

-- Attach punctuation to the preceding character (never takes its own cell)
local function tokenize_with_punct(s)
    local tokens = {}
    for _, ch in ipairs(utf8_chars(s)) do
        if JUDOU_PUNCT[ch] and #tokens > 0 then
            tokens[#tokens].punct = ch
        else
            tokens[#tokens + 1] = { ch = ch, punct = nil }
        end
    end
    return tokens
end

local function vcol_plain(font_file, chars, font_sz, cell_w, cell_h, bold, fg, gap_y)
    local items = {}
    for _, ch in ipairs(chars) do
        items[#items + 1] = Draw.box{
            w = cell_w, h = cell_h, align = "center", valign = "center",
            child = stext(font_file, ch, font_sz, bold, cell_w, fg),
        }
    end
    return Draw.vstack(items, gap_y or 0, "center")
end

-- 16x16 bitmap of the large-head tapered classical comma (matches HTML SVG)
local COMMA_ROWS = {
    { 7, 10 },
    { 6, 11 },
    { 5, 11 },
    { 5, 12 },
    { 5, 12 },
    { 5, 12 },
    { 6, 12 },
    { 7, 11 },
    { 8, 11 },
    { 8, 10 },
    { 7, 10 },
    { 6, 9 },
    { 5, 8 },
    { 4, 7 },
}

local JudouComma = Widget:extend{ size = 16, color = Draw.BLACK }
function JudouComma:getSize() return Geom:new{ w = self.size, h = self.size } end
function JudouComma:paintTo(bb, x, y)
    local s = self.size / 16
    local c = self.color
    for row_idx, span in ipairs(COMMA_ROWS) do
        local ry = math.floor(y + (row_idx + 1) * s)
        local rh = math.max(1, math.ceil(s))
        local rx = math.floor(x + span[1] * s)
        local rw = math.max(1, math.ceil((span[2] - span[1] + 1) * s))
        bb:paintRect(rx, ry, rw, rh, c)
    end
end

-- Unified classical 圈點 (hollow circle) for all sentence/clause punctuation
local function judou_widget(font_file, punct, font_sz, fg, bg)
    local slot_s = math.max(T.px(12), math.floor(font_sz * 0.54))
    local ring_s = math.max(T.px(10), math.floor(slot_s * 0.78))
    return Draw.box{
        w = slot_s, h = slot_s, align = "center", valign = "center",
        child = Draw.box{
            w = ring_s, h = ring_s,
            border = T.px1(2), border_color = fg,
            radius = math.floor(ring_s / 2),
            bg = bg,
        },
    }, slot_s
end

local function vcol_verse(font_file, tokens, font_sz, cell_w, cell_h, fg, bg)
    local items = {}
    for _, tok in ipairs(tokens) do
        local main_w = stext(font_file, tok.ch, font_sz, false, cell_w, fg)
        if tok.punct then
            local layers = Draw.Layers:new{ w = cell_w, h = cell_h }
            local box = Draw.box{ w = cell_w, h = cell_h, align = "center", valign = "center", child = main_w }
            local jw, slot_s = judou_widget(font_file, tok.punct, font_sz, fg, bg)
            layers[#layers + 1] = { widget = box, x = 0, y = 0 }
            -- Anchor 句讀 to the character's bottom-right corner (not the column edge!)
            local char_right = math.floor((cell_w + font_sz) / 2)
            local jx = math.min(cell_w - slot_s, math.max(0, char_right - math.floor(slot_s * 0.35)))
            local jy = math.max(0, cell_h - math.floor(slot_s * 0.85))
            layers[#layers + 1] = {
                widget = jw,
                x = jx,
                y = jy,
            }
            items[#items + 1] = layers
        else
            items[#items + 1] = Draw.box{
                w = cell_w, h = cell_h, align = "center", valign = "center",
                child = main_w,
            }
        end
    end
    return Draw.vstack(items, 0, "center")
end

-- Split long ci/qu at sentence-end or comma boundaries so no 1-2 char orphan cols occur
local function build_ci_cols(lines, cap)
    local full = table.concat(lines, "")
    local cols = {}
    local cur = {}
    local sents = {}
    local buf = {}
    for _, tok in ipairs(tokenize_with_punct(full)) do
        buf[#buf + 1] = tok
        if tok.punct == "。" or tok.punct == "？" or tok.punct == "！" then
            sents[#sents + 1] = buf
            buf = {}
        end
    end
    if #buf > 0 then sents[#sents + 1] = buf end

    for _, sent in ipairs(sents) do
        if #cur > 0 and #cur + #sent > cap then
            cols[#cols + 1] = cur
            cur = {}
        end
        if #sent <= cap then
            for _, tok in ipairs(sent) do cur[#cur + 1] = tok end
        else
            -- Split long sentence at comma/semicolon
            local cl = {}
            for _, tok in ipairs(sent) do
                cl[#cl + 1] = tok
                if tok.punct == "，" or tok.punct == "；" then
                    if #cur > 0 and #cur + #cl > cap then
                        cols[#cols + 1] = cur
                        cur = {}
                    end
                    for _, ct in ipairs(cl) do cur[#cur + 1] = ct end
                    cl = {}
                end
            end
            if #cl > 0 then
                if #cur > 0 and #cur + #cl > cap then
                    cols[#cols + 1] = cur
                    cur = {}
                end
                for _, ct in ipairs(cl) do cur[#cur + 1] = ct end
            end
        end
    end
    if #cur > 0 then cols[#cols + 1] = cur end
    return cols
end

local function build_body_cols(vm, max_chars_per_col)
    local lines = vm.content or {}
    local total_tokens = 0
    for _, l in ipairs(lines) do total_tokens = total_tokens + #tokenize_with_punct(l) end

    -- 1. Ultra-short poems (<= 36 chars, e.g. 五絕/七絕): 1 clause per column -> 4 cols
    if total_tokens <= 36 and #lines ~= 4 then
        local cols = {}
        for _, l in ipairs(lines) do
            local buf = {}
            for _, tok in ipairs(tokenize_with_punct(l)) do
                buf[#buf + 1] = tok
                if tok.punct then
                    cols[#cols + 1] = buf
                    buf = {}
                end
            end
            if #buf > 0 then cols[#cols + 1] = buf end
        end
        if #cols >= 3 then return cols, false end
    end

    -- 2. 4-line poems (4-line 絕句 or 4-couplet 律詩): 4 balanced columns
    if #lines == 4 and total_tokens <= 68 then
        local cols = {}
        for _, l in ipairs(lines) do
            cols[#cols + 1] = tokenize_with_punct(l)
        end
        return cols, false
    end

    -- 3. 2-couplet 絕句 returned as 2 strings: split at punctuation -> 4 columns
    if #lines == 2 and total_tokens <= 48 then
        local cols = {}
        for _, l in ipairs(lines) do
            local buf = {}
            for _, tok in ipairs(tokenize_with_punct(l)) do
                buf[#buf + 1] = tok
                if tok.punct then
                    cols[#cols + 1] = buf
                    buf = {}
                end
            end
            if #buf > 0 then cols[#cols + 1] = buf end
        end
        return cols, false
    end

    -- 4. Short ci / Shijing (37..58 chars): cap 11 chars/col so 2-3 char phrases merge cleanly
    if total_tokens <= 58 then
        return build_ci_cols(lines, 11), false
    end

    -- 5. Longer ci / ancient poems: flow at up to 15 chars/col
    local cap = math.min(max_chars_per_col, 15)
    return build_ci_cols(lines, cap), true
end

local function vseal(font_file, label, fg, bg, font_sz)
    local chars = utf8_chars(label)
    local cw = font_sz + T.px(8)
    local ch = font_sz + T.px(4)
    local col = vcol_plain(font_file, chars, font_sz, cw, ch, true, bg, T.px(1))
    return Draw.box{
        w = cw + T.px(4),
        h = #chars * ch + T.px(12),
        bg = fg,
        radius = T.px(2),
        align = "center",
        valign = "center",
        child = col,
    }
end

-- Clean double-line 烏絲欄 book layout
local function build_book_frame(ctx, w, h, vm, fg, bg, is_large)
    local ui = ctx.ui
    local font_file = vm.font_file
    local outer_b = T.px1(2)
    local gap_b = T.px(4)
    local inner_b = T.px1(1)
    local inner_w = w - 2 * (outer_b + gap_b + inner_b)
    local inner_h = h - 2 * (outer_b + gap_b + inner_b)

    -- 1. Left column (農曆月 · 節氣 + 印章)
    local left_w = is_large and T.px(54) or T.px(42)
    local seal_txt = vm.kind == "ci" and "暮詞" or "朝詩"
    local seal_w = vseal(font_file, seal_txt, fg, bg, is_large and T.fpx(19) or T.fpx(16))
    local lm_str = vm.lunar_month or ""
    if vm.solar_term and vm.solar_term ~= "" then
        lm_str = lm_str ~= "" and (lm_str .. " " .. vm.solar_term) or vm.solar_term
    end
    local lm_chars = utf8_chars(lm_str)
    local lm_sz = is_large and T.fpx(18) or T.fpx(15)
    local lm_col = #lm_chars > 0 and vcol_plain(font_file, lm_chars, lm_sz, left_w - T.px(8), lm_sz + T.px(4), false, fg, T.px(1)) or ui.space(1, 1)
    local lm_h = lm_col:getSize().h
    local seal_h = seal_w:getSize().h
    local left_pad_y = T.px(20)
    local left_col = ui.box{
        w = left_w, h = inner_h, pad_y = left_pad_y,
        child = ui.vstack({
            ui.box{ w = left_w, h = lm_h, align = "center", valign = "top", child = lm_col },
            ui.space(left_w, math.max(0, inner_h - 2 * left_pad_y - lm_h - seal_h)),
            ui.box{ w = left_w, h = seal_h, align = "center", valign = "bottom", child = seal_w },
        }, 0),
    }

    -- 2. Right title + author column: reserve author height FIRST so it NEVER clips!
    local auth_sz = is_large and T.fpx(21) or T.fpx(17)
    local auth_cell = auth_sz + T.px(4)
    local dyn_chars = utf8_chars(vm.dynasty or "")
    local auth_chars = utf8_chars(vm.author or "佚名")
    local author_all = {}
    for _, c in ipairs(dyn_chars) do author_all[#author_all + 1] = c end
    if #dyn_chars > 0 then author_all[#author_all + 1] = " " end -- full 1-char gap, same font size!
    for _, c in ipairs(auth_chars) do author_all[#author_all + 1] = c end
    local auth_col = vcol_plain(font_file, author_all, auth_sz, auth_sz + T.px(8), auth_cell, false, fg, T.px(1))
    local auth_h = auth_col:getSize().h

    local right_pad_y = T.px(20)
    local avail_title_h = math.max(T.px(120), inner_h - 2 * right_pad_y - auth_h - T.px(16))
    local t_chars = utf8_chars(vm.title or "")

    local title_w, title_block
    if #t_chars <= 8 then
        title_w = is_large and T.px(74) or T.px(56)
        local title_sz = is_large and (#t_chars <= 5 and T.fpx(36) or T.fpx(30)) or T.fpx(23)
        local title_cell = math.min(title_sz + T.px(6), math.floor(avail_title_h / math.max(1, #t_chars)))
        title_block = vcol_plain(font_file, t_chars, title_sz, title_w - T.px(8), title_cell, true, fg, T.px(1))
    else
        -- Long title -> prefer splitting at '·' so 詞牌 and 副題 stay intact on separate columns
        title_w = is_large and T.px(90) or T.px(68)
        local dot_pos = nil
        for i, ch in ipairs(t_chars) do
            if ch == "·" then dot_pos = i; break end
        end
        local c1, c2 = {}, {}
        if dot_pos and dot_pos > 1 and dot_pos < #t_chars then
            for k = 1, dot_pos - 1 do c1[#c1 + 1] = t_chars[k] end
            for k = dot_pos + 1, #t_chars do c2[#c2 + 1] = t_chars[k] end
        else
            local mid = math.ceil(#t_chars / 2)
            for k = 1, mid do c1[#c1 + 1] = t_chars[k] end
            for k = mid + 1, #t_chars do c2[#c2 + 1] = t_chars[k] end
        end
        local max_c = math.max(#c1, #c2)
        local title_sz = is_large and (max_c <= 8 and T.fpx(25) or T.fpx(21)) or T.fpx(18)
        local title_cell = math.min(title_sz + T.px(4), math.floor(avail_title_h / math.max(1, max_c)))
        local col_w_t = title_sz + T.px(8)
        local w1 = ui.box{ w = col_w_t, h = avail_title_h, valign = "top",
            child = vcol_plain(font_file, c1, title_sz, col_w_t, title_cell, true, fg, 0) }
        local w2 = ui.box{ w = col_w_t, h = avail_title_h, valign = "top",
            child = vcol_plain(font_file, c2, title_sz, col_w_t, title_cell, true, fg, 0) }
        title_block = ui.hstack({ w2, w1 }, T.px(4))
    end

    local tb_h = title_block:getSize().h
    local right_col = ui.box{
        w = title_w, h = inner_h, pad_y = right_pad_y,
        child = ui.vstack({
            ui.box{ w = title_w, h = tb_h, align = "center", valign = "top", child = title_block },
            ui.space(title_w, math.max(0, inner_h - 2 * right_pad_y - tb_h - auth_h)),
            ui.box{ w = title_w, h = auth_h, align = "center", valign = "bottom", child = auth_col },
        }, 0),
    }

    -- 3. Center 烏絲欄 columns (right-to-left)
    local avail_body_w = math.max(T.px(100), inner_w - left_w - title_w)
    local cols, is_long = build_body_cols(vm, 16)
    local max_len = 1
    for _, c in ipairs(cols) do if #c > max_len then max_len = #c end end

    local n_cols = math.max(1, #cols)
    local rule_w = T.px1(1)
    local col_w = math.max(T.px(26), math.floor((avail_body_w - (n_cols + 1) * rule_w) / n_cols))

    -- Pick font size from actual max_len per column (never shrink unnecessarily for is_long!)
    local font_sz
    if max_len <= 7 then
        font_sz = is_large and T.fpx(40) or T.fpx(28)
    elseif max_len <= 10 then
        font_sz = is_large and T.fpx(34) or T.fpx(24)
    elseif max_len <= 13 then
        font_sz = is_large and T.fpx(29) or T.fpx(21)
    else
        font_sz = is_large and T.fpx(26) or T.fpx(19)
    end
    -- Ensure font fits comfortably inside column width
    local max_by_w = math.max(T.fpx(18), col_w - T.px(8))
    if font_sz > max_by_w then font_sz = max_by_w end

    local top_margin = T.px(20)
    local bot_margin = T.px(16)
    local avail_v = inner_h - top_margin - bot_margin
    -- Expand cell_h gently to fill vertical space without over-stretching
    local ideal_cell = math.floor(avail_v * 0.86 / max_len)
    local min_cell = font_sz + T.px(4)
    local max_cell = font_sz + T.px(16)
    local cell_h = math.max(min_cell, math.min(max_cell, ideal_cell))
    if max_len * cell_h > avail_v then
        cell_h = math.max(font_sz + T.px(2), math.floor(avail_v / max_len))
    end

    local body_parts = { ui.fill(rule_w, inner_h, vm.inv) }
    for idx = n_cols, 1, -1 do
        local col_widget = vcol_verse(font_file, cols[idx], font_sz, col_w, cell_h, fg, bg)
        body_parts[#body_parts + 1] = ui.box{
            w = col_w, h = inner_h,
            align = "center",
            valign = "top",
            child = ui.vstack({ ui.space(col_w, top_margin), col_widget }, 0, "center"),
        }
        body_parts[#body_parts + 1] = ui.fill(rule_w, inner_h, vm.inv)
    end

    local used_body_w = n_cols * col_w + (n_cols + 1) * rule_w
    local extra = avail_body_w - used_body_w
    local row = ui.hstack({
        left_col,
        extra > 0 and ui.space(extra, inner_h) or ui.space(0, 0),
        ui.hstack(body_parts, 0),
        right_col,
    }, 0)

    local inner_box = ui.box{
        w = w - 2 * (outer_b + gap_b),
        h = h - 2 * (outer_b + gap_b),
        border = inner_b,
        border_color = fg,
        valign = "center",
        child = row,
    }

    return ui.box{
        w = w, h = h,
        bg = bg,
        border = outer_b,
        border_color = fg,
        pad_x = gap_b,
        pad_y = gap_b,
        align = "center",
        valign = "center",
        child = inner_box,
    }
end

local function widget_compact(ctx, box, vm, fg)
    local ui = ctx.ui
    local w = box.w
    local font_file = vm.font_file
    local tag = vm.kind == "ci" and "暮詞" or "朝詩"
    local auth_str = (vm.dynasty and vm.dynasty ~= "" and (vm.dynasty .. "　") or "") .. (vm.author or "")
    local header = ui.hstack({
        ui.box{ w = math.floor(w * 0.72), h = T.px(30), valign = "center",
            child = stext(font_file, vm.title .. "　" .. auth_str, T.fpx(22), true, math.floor(w * 0.72), fg) },
        ui.box{ w = w - math.floor(w * 0.72), h = T.px(30), align = "right", valign = "center",
            child = stext(font_file, (vm.lunar_month or "") .. " " .. tag, T.fpx(17), false, w - math.floor(w * 0.72), fg) },
    }, 0)
    local body_text = table.concat(vm.content, "\n")
    local body_h = math.max(T.px(48), box.h - T.px(42))
    return ui.vstack({
        header,
        ui.fill(w, T.px1(1), box.inv),
        ui.space(w, T.px(4)),
        stextbox(font_file, body_text, T.fpx(21), w, body_h, false, fg, "left"),
    }, T.px(3))
end

function M.widget(ctx, size, box, vm)
    local ui = ctx.ui
    local t = ctx.i18n.t
    local fg = ui.fg(box.inv)
    local bg = ui.bg(box.inv)

    if vm.empty then
        return ui.box{
            w = box.w, h = box.h, align = "center", valign = "center",
            child = ui.vstack({
                stext(vm.font_file, t("empty_title"), T.fpx(30), true, box.w, fg),
                ui.space(box.w, T.px(8)),
                stext(vm.font_file, t("empty_hint"), T.fpx(20), false, box.w, fg),
            }, T.px(4), "center"),
        }
    end

    if (box.rows or 2) <= 2 then
        return widget_compact(ctx, box, vm, fg)
    end
    local is_large = (box.cols or 4) >= 6 or (box.rows or 4) >= 6
    vm.inv = box.inv
    return build_book_frame(ctx, box.w, box.h, vm, fg, bg, is_large)
end

-- Pure fullscreen book page; tap anywhere toggles floating bottom overlay
function M.screen(ctx, box, vm, actions, overlay_open)
    local ui = ctx.ui
    local t = ctx.i18n.t
    local w = box.full_w or box.w
    local h = box.full_h or box.h
    local font_file = vm.font_file

    local main_card
    if vm.empty then
        main_card = ui.box{
            w = w, h = h, align = "center", valign = "center",
            border = T.BORDER, border_color = Draw.BLACK,
            on_tap = actions.toggle_overlay,
            child = ui.vstack({
                stext(font_file, t("empty_title"), T.fpx(36), true, w - T.px(24), Draw.BLACK),
                ui.space(w - T.px(24), T.px(10)),
                stext(font_file, t("empty_hint"), T.fpx(22), false, w - T.px(24), Draw.BLACK),
            }, T.px(6), "center"),
        }
    else
        vm.inv = false
        main_card = ui.box{
            w = w, h = h, on_tap = actions.toggle_overlay,
            child = build_book_frame(ctx, w, h, vm, Draw.BLACK, Draw.WHITE, true),
        }
    end

    if not overlay_open then
        return { body = main_card, no_header = true, fullscreen = true }
    end

    -- Floating touch-triggered bottom control bar
    local layers = Draw.Layers:new{ w = w, h = h }
    layers[#layers + 1] = { widget = main_card, x = 0, y = 0 }

    local ov_w = w - T.px(24)
    local ov_h = T.px(116)
    local btn_w = math.floor((ov_w - T.px(20) - T.px(12)) / 3)
    local btn_h = T.px(44)
    local row1 = ui.hstack({
        ui.box{ w = btn_w, h = btn_h, border = T.BORDER, radius = T.px(3), bg = Draw.WHITE,
            align = "center", valign = "center", on_tap = actions.reroll,
            child = stext(font_file, t("btn_reroll"), T.fpx(18), true, btn_w - T.px(4), Draw.BLACK) },
        ui.box{ w = btn_w, h = btn_h, border = T.BORDER, radius = T.px(3), bg = Draw.WHITE,
            align = "center", valign = "center", on_tap = actions.toggle_kind,
            child = stext(font_file, t("btn_switch"), T.fpx(18), true, btn_w - T.px(4), Draw.BLACK) },
        ui.box{ w = btn_w, h = btn_h, border = T.BORDER, radius = T.px(3), bg = Draw.WHITE,
            align = "center", valign = "center", on_tap = actions.cycle_font,
            child = stext(font_file, vm.font_label or "字體", T.fpx(18), true, btn_w - T.px(4), Draw.BLACK) },
    }, T.px(6))
    local half_w = math.floor((ov_w - T.px(20) - T.px(12)) / 3)
    local fav_label = vm.is_fav and t("btn_faved") or t("btn_fav")
    local row2 = ui.hstack({
        ui.box{ w = half_w, h = btn_h, border = T.BORDER, radius = T.px(3), bg = vm.is_fav and Draw.BLACK or Draw.WHITE,
            align = "center", valign = "center", on_tap = actions.toggle_fav,
            child = stext(font_file, fav_label, T.fpx(18), true, half_w - T.px(4), vm.is_fav and Draw.WHITE or Draw.BLACK) },
        ui.box{ w = half_w, h = btn_h, border = T.BORDER, radius = T.px(3), bg = Draw.WHITE,
            align = "center", valign = "center", on_tap = actions.open_favs,
            child = stext(font_file, t("btn_favs"), T.fpx(18), true, half_w - T.px(4), Draw.BLACK) },
        ui.box{ w = half_w, h = btn_h, border = T.BORDER, radius = T.px(3), bg = Draw.BLACK,
            align = "center", valign = "center", on_tap = actions.go_back,
            child = stext(font_file, t("btn_back"), T.fpx(18), true, half_w - T.px(4), Draw.WHITE) },
    }, T.px(6))

    local overlay = ui.box{
        w = ov_w, h = ov_h,
        bg = Draw.WHITE, border = T.BORDER, border_color = Draw.BLACK, radius = T.px(6),
        align = "center", valign = "center",
        child = ui.vstack({ row1, row2 }, T.px(6), "center"),
    }
    layers[#layers + 1] = { widget = overlay, x = T.px(12), y = h - ov_h - T.px(12) }
    return { body = layers, no_header = true, fullscreen = true }
end

function M.favorites_screen(ctx, box, favs, on_pick)
    local ui = ctx.ui
    local t = ctx.i18n.t
    if not favs or #favs == 0 then
        return {
            title = t("favs_title"),
            meta = "0",
            body = ui.box{
                w = box.w, h = box.h, align = "center", valign = "center",
                child = ui.textbox(t("favs_empty"), T.FONT_BODY, box.w - T.px(24), nil, false, Draw.BLACK, "center"),
            },
        }
    end
    local rows = {}
    for _, f in ipairs(favs) do
        local preview = f.content and f.content[1] or ""
        rows[#rows + 1] = {
            title = f.title or "無題",
            sub = (f.dynasty and f.dynasty ~= "" and (f.dynasty .. "　") or "") .. (f.author or "") .. " · " .. preview,
            right = f.kind == "ci" and "詞" or "詩",
            on_tap = function() on_pick(f) end,
        }
    end
    return {
        title = t("favs_title"),
        meta = tostring(#favs),
        body = ui.rows(box, rows),
    }
end

return M
