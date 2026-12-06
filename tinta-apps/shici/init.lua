-- SPDX-License-Identifier: AGPL-3.0-or-later
local Logic = require("apps/shici/logic")
local Strings = require("apps/shici/strings")
local View = require("apps/shici/view")
local ok_fb, Fallback = pcall(require, "apps/shici/fallback")
if not ok_fb or type(Fallback) ~= "table" then Fallback = nil end

local overlay_open = false

local function fetch_short_entry(ctx, kind, base_url, seed, fchar, fauthor)
    local best, last_err = nil, "unreachable"
    for i = 1, 3 do
        local url = Logic.url_for(kind, base_url, (seed or 0) + i, fchar, fauthor)
        local body, err = ctx.net.get_json(url)
        if not body then
            last_err = err or "unreachable"
            break
        end
        local parsed, why = Logic.parse(body)
        if parsed then
            if Logic.is_short(parsed, kind) then
                return parsed, nil
            end
            if not best or Logic.total_chars(parsed) < Logic.total_chars(best) then
                best = parsed
            end
        else
            last_err = why or "bad_response"
        end
    end
    if best then return best, nil end
    return nil, last_err
end

local function save_and_notify(ctx, entry, slot, kind, period, now, notify_user)
    entry.slot = slot
    entry.kind = kind
    entry.period = period
    entry.at = now
    ctx.cache:put(entry)
    if notify_user then
        local preview = entry.content[1] or ""
        if entry.content[2] then preview = preview .. " " .. entry.content[2] end
        ctx.notify{
            key = "shici:" .. slot,
            type = "new_shici",
            title = entry.title .. " · " .. entry.author,
            body = preview,
            route = { "main" },
        }
    end
end

return {
    id = "shici",
    name = "Versblatt · 墨箋",
    names = { en = "Versblatt · 墨箋", pt = "Versblatt · 墨箋" },
    short = "墨箋",
    description = Strings.en.description,
    version = 4,
    api = 1,
    sizes = { "4x4", "4x2", "2x4" },
    net = true,
    defaults = { interval = 1800 },

    settings = {
        { key = "font", label = Strings.en.set_font, type = "choice", default = "iming",
          choices = {
              { value = "iming",  label = "一點明體" },
              { value = "huiwen", label = "匯文明朝體" },
              { value = "noto",   label = "思源宋體" },
          } },
        { key = "filter_char", label = Strings.en.set_char, type = "text", default = "" },
        { key = "filter_author", label = Strings.en.set_author, type = "text", default = "" },
        { key = "tz_offset", label = Strings.en.set_tz, type = "number", default = Logic.DEFAULT_TZ, min = -12, max = 14 },
        { key = "url", label = Strings.en.set_url, type = "url", default = Logic.DEFAULT_URL },
    },
    notifications = {
        { type = "new_shici", label = Strings.en.notif_new },
    },
    strings = Strings,

    refresh = function(ctx, done)
        local now = ctx.now()
        local tz = Logic.tz(ctx.settings:get("tz_offset"))
        local cached = ctx.cache:get()
        if not Logic.needs_refresh(cached, now, tz) then
            return done(true)
        end

        local info = Logic.slot_info(now, tz)
        if not ctx.net then
            if not cached then
                save_and_notify(ctx, Logic.fallback_entry(info.kind, now, Fallback), info.slot, info.kind, info.period, now, false)
            end
            return done(false, "unreachable")
        end

        local entry, err = fetch_short_entry(ctx, info.kind, ctx.settings:get("url"), now,
            ctx.settings:get("filter_char"), ctx.settings:get("filter_author"))
        if not entry then
            if not cached then
                save_and_notify(ctx, Logic.fallback_entry(info.kind, now, Fallback), info.slot, info.kind, info.period, now, false)
            end
            return done(false, err)
        end

        save_and_notify(ctx, entry, info.slot, info.kind, info.period, now, true)
        done(true)
    end,

    widget = function(ctx, size, box)
        local now = ctx.now()
        local tz = Logic.tz(ctx.settings:get("tz_offset"))
        local fk = ctx.settings:get("font")
        local cached = ctx.cache:get()
        if not cached then
            local info = Logic.slot_info(now, tz)
            cached = Logic.fallback_entry(info.kind, now, Fallback)
        end
        local vm = Logic.view_model(cached, now, tz, fk, ctx.data:get("favorites"))
        return View.widget(ctx, size, box, vm)
    end,

    screens = {
        main = function(ctx, args, box)
            local now = ctx.now()
            local tz = Logic.tz(ctx.settings:get("tz_offset"))
            local fk = ctx.settings:get("font")
            local cached = ctx.cache:get()
            if not cached then
                local info = Logic.slot_info(now, tz)
                cached = Logic.fallback_entry(info.kind, now, Fallback)
                save_and_notify(ctx, cached, info.slot, info.kind, info.period, now, false)
            end
            local favs = ctx.data:get("favorites") or {}
            local vm = Logic.view_model(cached, now, tz, fk, favs)

            local function fetch_now(target_kind)
                local info = Logic.slot_info(now, tz)
                local period = target_kind == "ci" and "pm" or "am"
                if not ctx.net then
                    ctx.toast(ctx.i18n.t("net_err"))
                    save_and_notify(ctx, Logic.fallback_entry(target_kind, now + math.random(1, 99), Fallback), info.slot, target_kind, period, now, false)
                    overlay_open = false
                    ctx.redraw()
                    return
                end
                ctx.toast(ctx.i18n.t("loading"))
                local entry, err = fetch_short_entry(ctx, target_kind, ctx.settings:get("url"), now + math.random(1, 99),
                    ctx.settings:get("filter_char"), ctx.settings:get("filter_author"))
                if not entry then
                    ctx.toast(ctx.i18n.t("net_err"))
                    entry = Logic.fallback_entry(target_kind, now + math.random(1, 99), Fallback)
                end
                save_and_notify(ctx, entry, info.slot, target_kind, period, now, false)
                overlay_open = false
                ctx.redraw()
            end

            return View.screen(ctx, box, vm, {
                reroll = function() fetch_now(vm.kind) end,
                toggle_kind = function() fetch_now(vm.kind == "ci" and "poem" or "ci") end,
                cycle_font = function()
                    ctx.settings:set("font", Logic.next_font_key(fk))
                    ctx.redraw()
                end,
                toggle_fav = function()
                    local next_favs, added = Logic.toggle_fav(favs, cached)
                    ctx.data:set("favorites", next_favs)
                    ctx.toast(ctx.i18n.t(added and "fav_added" or "fav_removed"))
                    ctx.redraw()
                end,
                open_favs = function()
                    overlay_open = false
                    ctx.open("favorites")
                end,
                toggle_overlay = function()
                    overlay_open = not overlay_open
                    ctx.redraw()
                end,
                go_back = function()
                    overlay_open = false
                    ctx.back()
                end,
            }, overlay_open)
        end,

        favorites = function(ctx, args, box)
            local favs = ctx.data:get("favorites") or {}
            return View.favorites_screen(ctx, box, favs, function(picked)
                local now = ctx.now()
                local tz = Logic.tz(ctx.settings:get("tz_offset"))
                local info = Logic.slot_info(now, tz)
                local k = picked.kind or info.kind
                local period = k == "ci" and "pm" or "am"
                save_and_notify(ctx, {
                    id = picked.id,
                    title = picked.title,
                    content = picked.content,
                    author = picked.author,
                    dynasty = picked.dynasty,
                }, info.slot, k, period, now, false)
                ctx.back()
            end)
        end,
    },
}
