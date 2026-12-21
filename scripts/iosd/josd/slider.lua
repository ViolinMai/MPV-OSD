local JUI = require('josd/ui')
local U = require('lib/utils')

local Slider = {}

function Slider.render(ass, state, actions, slider_cy)
    local vis = state.vis
    if vis <= 0.01 then return end

    local sc = state.ui_scale or 1.0
    local w = state.width
    local margin_x = math.floor(24 * sc)
    local s_ax, s_bx = margin_x, w - margin_x
    local track_w = s_bx - s_ax

    local slider_hitbox = {
        ax = s_ax,
        ay = slider_cy - math.floor(13 * sc),
        bx = s_bx,
        by = slider_cy + math.floor(13 * sc),
    }
    state.slider_rect = slider_hitbox

    local hovered = U.in_rect(state.mouse_x, state.mouse_y, slider_hitbox) or state.seeking
    local exp = state.josd_slider_expand or (hovered and 1.0 or 0.0)

    -- Smoothly expands from ~4px to ~8.5px on hover/seeking
    local half_h = (2.1 + 2.2 * exp) * sc
    local groove_ay = slider_cy - half_h
    local groove_by = slider_cy + half_h
    local rad = half_h

    -- Background Track
    JUI.draw_rect(ass, s_ax, groove_ay, s_bx, groove_by, {
        color = JUI.C.white,
        opacity = (0.20 + 0.08 * exp) * vis,
        radius = rad,
    })

    local dur = state.duration or 0
    local pos = state.time or 0
    local prog = dur > 0 and U.clamp(0, pos / dur, 1) or 0

    -- Cache / Buffer Indicator
    local cache_t = state.cache_time or 0
    if dur > 0 and cache_t > pos then
        local cache_pct = U.clamp(0, cache_t / dur, 1)
        JUI.draw_rect(ass, s_ax, groove_ay, s_ax + track_w * cache_pct, groove_by, {
            color = JUI.C.white,
            opacity = 0.30 * vis,
            radius = rad,
        })
    end

    -- Hover preview ghost fill
    if hovered and dur > 0 then
        local hx = U.clamp(s_ax, state.mouse_x, s_bx)
        if hx > s_ax then
            JUI.draw_rect(ass, s_ax, groove_ay, hx, groove_by, {
                color = JUI.C.white,
                opacity = 0.22 * vis,
                radius = rad,
            })
        end
    end

    -- Golden Progress Fill
    if prog > 0 then
        local fill_bx = s_ax + track_w * prog
        if exp > 0.05 then
            JUI.draw_rect(ass, s_ax, groove_ay - 1 * sc, fill_bx, groove_by + 1 * sc, {
                color = JUI.C.gold,
                opacity = 0.35 * exp * vis,
                radius = rad,
                blur = 4 * sc,
            })
        end
        JUI.draw_rect(ass, s_ax, groove_ay, fill_bx, groove_by, {
            color = JUI.C.gold,
            opacity = vis,
            radius = rad,
        })
    end

    -- Chapter Markers
    if dur > 0 and state.chapters and #state.chapters > 0 then
        for _, ch in ipairs(state.chapters) do
            if ch.time and ch.time > 0 and ch.time < dur then
                local ch_x = s_ax + math.floor((ch.time / dur) * track_w)
                JUI.draw_rect(ass, ch_x - math.floor(1 * sc), groove_ay, ch_x + math.floor(1 * sc), groove_by, {
                    color = JUI.C.dark_bg,
                    opacity = 0.85 * vis,
                })
            end
        end
    end

    -- Expanding Glowing Scrubber Knob
    if dur > 0 and exp > 0.04 then
        local knob_x = s_ax + track_w * prog
        local knob_r = (3.5 + 4.0 * exp) * sc
        JUI.draw_circle(ass, knob_x, slider_cy, knob_r * 1.45, {
            color = JUI.C.gold,
            opacity = 0.40 * exp * vis,
            blur = 3 * sc,
        })
        JUI.draw_circle(ass, knob_x, slider_cy, knob_r, {
            color = JUI.C.white,
            opacity = exp * vis,
            border = 1.5 * sc,
            border_color = JUI.C.gold,
            border_opacity = exp * vis,
        })
    end

    actions.register_hitbox(slider_hitbox, function()
        state.seeking = true
        actions.seek_from_mouse()
    end)

    -- Fast Trickplay (Thumbfast) + Time/Chapter Preview Pill
    local rendered_thumb = false
    if hovered and dur > 0 then
        local hx = U.clamp(s_ax, state.mouse_x, s_bx)
        local h_sec = ((hx - s_ax) / track_w) * dur
        local h_str = U.format_time(h_sec)

        if state.chapters and #state.chapters > 0 then
            for i = #state.chapters, 1, -1 do
                if state.chapters[i].time and h_sec >= state.chapters[i].time then
                    local ctitle = state.chapters[i].title
                    if ctitle and ctitle ~= '' then
                        h_str = h_str .. ' • ' .. ctitle
                    end
                    break
                end
            end
        end

        local lbl_w = JUI.estimate_text_width(h_str, 12.5 * sc, true) + math.floor(22 * sc)
        local lbl_h = math.floor(26 * sc)
        local lbl_x = U.clamp(margin_x + lbl_w / 2, hx, w - margin_x - lbl_w / 2)
        local lbl_by = groove_ay - math.floor(12 * sc)
        local lbl_ay = lbl_by - lbl_h

        JUI.draw_rect(ass, lbl_x - lbl_w / 2, lbl_ay, lbl_x + lbl_w / 2, lbl_by, {
            color = JUI.C.dark_bg,
            opacity = 0.94 * vis,
            radius = math.floor(8 * sc),
            border = 1 * sc,
            border_color = JUI.C.gold,
            border_opacity = 0.45 * vis,
        })
        JUI.draw_text(ass, lbl_x, lbl_ay + lbl_h / 2, 5, U.ass_escape(h_str), {
            size = 12.5 * sc,
            bold = true,
            color = JUI.C.gold_bright,
            opacity = vis,
        })

        local thumb = state.thumbnail
        if thumb and not thumb.disabled and thumb.width > 0 and thumb.height > 0 then
            local tw, th = thumb.width, thumb.height
            local tx = math.floor(U.clamp(margin_x, hx - tw / 2, w - margin_x - tw))
            local ty = math.floor(lbl_ay - th - math.floor(8 * sc))
            local preview_rect = {ax = tx, ay = ty, bx = tx + tw, by = lbl_by}
            local function rects_overlap(a, b)
                if not a or not b then return false end
                return a.ax < b.bx and a.bx > b.ax and a.ay < b.by and a.by > b.ay
            end
            local blocked = (state.active_popup and rects_overlap(preview_rect, state.popup_rect))
                or (state.drawer_open and rects_overlap(preview_rect, state.drawer_rect))
            if not blocked then
                JUI.draw_rect(ass, tx, ty, tx + tw, ty + th, {
                    color = JUI.C.dark_bg,
                    opacity = 0,
                    radius = 0,
                    border = math.max(1.5, 2 * sc),
                    border_color = JUI.C.gold,
                    border_opacity = 0.70 * vis,
                })
                if not state.last_thumb_sec or math.abs(state.last_thumb_sec - h_sec) >= 0.2 or state.last_thumb_x ~= tx then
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
