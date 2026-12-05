-- SPDX-License-Identifier: AGPL-3.0-or-later
local Logic = require("apps/shici/logic")
local Strings = require("apps/shici/strings")
local View = require("apps/shici/view")

local overlay_open = false

local function fetch_short_entry(ctx, kind, base_url, seed)
    local best, last_err = nil, "unreachable"
    for i = 1, 3 do
        local url = Logic.url_for(kind, base_url, (seed or 0) + i)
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
    version = 3,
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
        if not ctx.net then return done(false, "unreachable") end

        local info = Logic.slot_info(now, tz)
        local entry, err = fetch_short_entry(ctx, info.kind, ctx.settings:get("url"), now)
        if not entry then return done(false, err) end

        save_and_notify(ctx, entry, info.slot, info.kind, info.period, now, true)
        done(true)
    end,

    widget = function(ctx, size, box)
        local now = ctx.now()
        local tz = Logic.tz(ctx.settings:get("tz_offset"))
        local fk = ctx.settings:get("font")
        local vm = Logic.view_model(ctx.cache:get(), now, tz, fk)
        return View.widget(ctx, size, box, vm)
    end,

    screens = {
        main = function(ctx, args, box)
            local now = ctx.now()
            local tz = Logic.tz(ctx.settings:get("tz_offset"))
            local fk = ctx.settings:get("font")
            local vm = Logic.view_model(ctx.cache:get(), now, tz, fk)

            local function fetch_now(target_kind)
                if not ctx.net then
                    ctx.toast(ctx.i18n.t("net_err"))
                    return
                end
                ctx.toast(ctx.i18n.t("loading"))
                local info = Logic.slot_info(now, tz)
                local entry, err = fetch_short_entry(ctx, target_kind, ctx.settings:get("url"), now)
                if not entry then
                    ctx.toast(ctx.i18n.t("net_err") .. " (" .. tostring(err) .. ")")
                    return
                end
                local period = target_kind == "ci" and "pm" or "am"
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
    },
}
