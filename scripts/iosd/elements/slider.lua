local UI = require('lib/ass_ui')
local U = require('lib/utils')

local Slider = {}

function Slider.render(ass, state, actions, bot_ay, bot_by)
    local vis = state.vis
    if vis <= 0.01 then return end

    local sc = state.ui_scale or 1.0
    local w = state.width
    local margin_x = math.floor(40 * sc)
    local time_row_y = bot_by - math.floor(38 * sc)
    local slider_cy = time_row_y - math.floor(26 * sc)

    local s_ax, s_bx = margin_x, w - margin_x
    local groove_ay, groove_by = slider_cy - math.floor(4 * sc), slider_cy + math.floor(4 * sc)
    local slider_hitbox = {ax = s_ax, ay = slider_cy - math.floor(10 * sc), bx = s_bx, by = slider_cy + math.floor(10 * sc)}
    state.slider_rect = slider_hitbox

    -- Groove Background
    UI.draw_rect(ass, s_ax, groove_ay, s_bx, groove_by, {
        color = 'ffffff',
        opacity = 0.22 * vis,
        radius = math.floor(4 * sc),
    })

    local dur = state.duration or 0
    local pos = state.time or 0

    -- Cache / Buffer Indicator
    local cache_t = state.cache_time or 0
    if dur > 0 and cache_t > pos then
        local cache_pct = U.clamp(0, cache_t / dur, 1)
        UI.draw_rect(ass, s_ax, groove_ay, s_ax + (s_bx - s_ax) * cache_pct, groove_by, {
            color = 'ffffff',
            opacity = 0.34 * vis,
            radius = math.floor(4 * sc),
        })
    end

    local prog = dur > 0 and U.clamp(0, pos / dur, 1) or 0
    if prog > 0 then
        UI.draw_rect(ass, s_ax, groove_ay, s_ax + (s_bx - s_ax) * prog, groove_by, {
            color = 'ffffff',
            opacity = vis,
            radius = math.floor(4 * sc),
        })
    end

    if dur > 0 and state.chapters and #state.chapters > 0 then
        for _, ch in ipairs(state.chapters) do
            if ch.time and ch.time > 0 and ch.time < dur then
                local ch_x = s_ax + math.floor((ch.time / dur) * (s_bx - s_ax))
                UI.draw_rect(ass, ch_x - math.floor(1 * sc), groove_ay, ch_x + math.floor(1 * sc), groove_by, {
                    color = '000000',
                    opacity = vis,
                })
            end
        end
    end

    actions.register_hitbox(slider_hitbox, function()
        state.seeking = true
        actions.seek_from_mouse()
    end)

    -- Hover Preview (Thumbfast + Preview Label)
    local slider_hovered = U.in_rect(state.mouse_x, state.mouse_y, slider_hitbox) or state.seeking
    local rendered_thumb = false

    if slider_hovered and dur > 0 then
        local hx = U.clamp(s_ax, state.mouse_x, s_bx)
        local h_sec = ((hx - s_ax) / (s_bx - s_ax)) * dur
        local h_str = U.format_time(h_sec)

        if state.chapters and #state.chapters > 0 then
            for i = #state.chapters, 1, -1 do
                if state.chapters[i].time and h_sec >= state.chapters[i].time then
                    local ctitle = state.chapters[i].title
                    if ctitle and ctitle ~= "" then
                        h_str = h_str .. " • " .. ctitle
                    end
                    break
                end
            end
        end

        local lbl_w = UI.estimate_text_width(h_str, 13 * sc, true) + math.floor(24 * sc)
        local lbl_h = math.floor(28 * sc)
        local lbl_x = U.clamp(margin_x + lbl_w / 2, hx, w - margin_x - lbl_w / 2)
        local lbl_by = groove_ay - math.floor(10 * sc)
        local lbl_ay = lbl_by - lbl_h

        UI.draw_rect(ass, lbl_x - lbl_w / 2, lbl_ay, lbl_x + lbl_w / 2, lbl_by, {
            color = '161210',
            opacity = 0.94 * vis,
            radius = math.floor(8 * sc),
            border = 1 * sc,
            border_color = 'ffffff',
            border_opacity = 0.22 * vis,
        })
        UI.draw_text(ass, lbl_x, lbl_ay + lbl_h / 2, 5, U.ass_escape(h_str), {
            size = 13 * sc,
            bold = true,
            color = 'ffffff',
            opacity = vis,
        })

        local thumb = state.thumbnail
        if thumb and not thumb.disabled and thumb.width > 0 and thumb.height > 0 then
            local tw, th = thumb.width, thumb.height
            local tx = math.floor(U.clamp(margin_x, hx - tw / 2, w - margin_x - tw))
            local ty = math.floor(lbl_ay - th - math.floor(10 * sc))
            local preview_rect = {ax = tx, ay = ty, bx = tx + tw, by = lbl_by}
            local function rects_overlap(a, b)
                if not a or not b then return false end
                return a.ax < b.bx and a.bx > b.ax and a.ay < b.by and a.by > b.ay
            end
            local blocked = (state.active_popup and rects_overlap(preview_rect, state.popup_rect))
                or (state.drawer_open and rects_overlap(preview_rect, state.drawer_rect))
            if not blocked then
                UI.draw_rect(ass, tx, ty, tx + tw, ty + th, {
                    color = '000000',
                    opacity = 0,
                    radius = 0,
                    border = math.max(1.5, 2 * sc),
                    border_color = 'ffffff',
                    border_opacity = 0.40 * vis,
                })
                if not state.last_thumb_sec or math.abs(state.last_thumb_sec - h_sec) >= 0.25 or state.last_thumb_x ~= tx then
                    mp.commandv('script-message-to', 'thumbfast', 'thumb', h_sec, tx, ty)
                    state.last_thumb_sec = h_sec
                    state.last_thumb_x = tx
                end
                state.has_thumbnail = true
                rendered_thumb = true
            end
        end
    end

    if not rendered_thumb and state.has_thumbnail then
        mp.commandv('script-message-to', 'thumbfast', 'clear')
        state.has_thumbnail = false
        state.last_thumb_sec = nil
    end
end

return Slider
