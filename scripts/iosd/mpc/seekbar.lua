-- MPC-HC Dark Theme Edge-to-Edge Seek Bar with chapter ticks, A-B markers, and thumbfast preview
local U = require('lib/utils')
local T = require('mpc/theme')
local MUI = require('mpc/ui')
local MI = require('mpc/i18n')

local Seekbar = {}

local function rects_overlap(a, b)
    if not a or not b then return false end
    return a.ax < b.bx and a.bx > b.ax and a.ay < b.by and a.by > b.ay
end

function Seekbar.get_height(state, mstate)
    local sc = T.get_scale(state)
    local pad_y = math.floor(T.M.seek_pad_y * sc)
    local groove_h = math.floor(U.clamp(12, tonumber(mstate.seekbar_height) or 16, 32) * sc)
    return groove_h + pad_y * 2
end

function Seekbar.render(ass, state, mstate, actions, ay)
    if not mstate.show_seekbar then
        state.slider_rect = nil
        if state.has_thumbnail then
            mp.commandv('script-message-to', 'thumbfast', 'clear')
            state.has_thumbnail = false
            state.last_thumb_sec = nil
        end
        return 0
    end

    local sc = T.get_scale(state)
    local w = state.width
    local bar_h = Seekbar.get_height(state, mstate)
    local by = ay + bar_h
    local pad_y = math.floor(T.M.seek_pad_y * sc)
    local pad_x = math.floor(T.M.seek_pad_x * sc) -- 0 = flush edge-to-edge!

    -- Outer frame (#282828)
    MUI.draw_rect(ass, 0, ay, w, by, {color = T.C.toolbar_bg, opacity = 1.0})

    -- Inner groove (#171717 flush against left & right window edges)
    local g_ax = pad_x
    local g_ay = ay + pad_y
    local g_bx = w - pad_x
    local g_by = by - pad_y
    local g_w = math.max(1, g_bx - g_ax)
    local groove_rect = {ax = g_ax, ay = g_ay, bx = g_bx, by = g_by}
    state.slider_rect = groove_rect

    MUI.draw_rect(ass, g_ax, g_ay, g_bx, g_by, {
        color = T.C.seek_bg,
        opacity = 1.0,
    })
    -- Top & bottom crisp 1px black hairlines
    MUI.draw_line(ass, g_ax, g_ay, g_bx, g_ay, T.C.hairline, 1.0, 1)
    MUI.draw_line(ass, g_ax, g_by - 1, g_bx, g_by - 1, T.C.hairline, 1.0, 1)

    local dur = state.duration or 0
    local pos = state.time or 0
    local prog = (dur > 0 and not state.idle) and U.clamp(0, pos / dur, 1) or 0

    -- Buffered cache range
    local cache_t = state.cache_time or 0
    if dur > 0 and not state.idle and cache_t > pos then
        local c_pct = U.clamp(0, cache_t / dur, 1)
        MUI.draw_rect(ass, g_ax, g_ay + 1, g_ax + g_w * c_pct, g_by - 1, {
            color = T.C.seek_cache,
            opacity = 1.0,
        })
    end

    -- Played fill (#3C3C3C)
    if prog > 0 then
        MUI.draw_rect(ass, g_ax, g_ay + 1, g_ax + math.max(1, g_w * prog), g_by - 1, {
            color = T.C.seek_fill,
            opacity = 1.0,
        })
    end

    -- Chapter tick marks (1px vertical #646464)
    if mstate.show_chapter_marks ~= false and dur > 0 and not state.idle and state.chapters and #state.chapters > 0 then
        for _, ch in ipairs(state.chapters) do
            if ch.time and ch.time > 0 and ch.time < dur then
                local tx = math.floor(g_ax + (ch.time / dur) * g_w)
                MUI.draw_line(ass, tx, g_ay + 1, tx, g_by - 1, T.C.seek_tick, 1.0, 1)
            end
        end
    end

    -- A-B Repeat markers (accent thin bracket ticks)
    if dur > 0 and not state.idle then
        local ab_a = mp.get_property_native('ab-loop-a')
        local ab_b = mp.get_property_native('ab-loop-b')
        if type(ab_a) == 'number' and ab_a >= 0 and ab_a <= dur then
            local ax_m = math.floor(g_ax + (ab_a / dur) * g_w)
            MUI.draw_line(ass, ax_m, g_ay + 1, ax_m, g_by - 1, T.C.accent, 1.0, math.max(2, math.floor(2 * sc)))
        end
        if type(ab_b) == 'number' and ab_b >= 0 and ab_b <= dur then
            local bx_m = math.floor(g_ax + (ab_b / dur) * g_w)
            MUI.draw_line(ass, bx_m, g_ay + 1, bx_m, g_by - 1, T.C.accent, 1.0, math.max(2, math.floor(2 * sc)))
        end
    end

    -- Playhead thumb (crisp 4px vertical accent bar)
    local thumb_x = g_ax
    if dur > 0 and not state.idle then
        local tw = math.max(3, math.floor(T.M.seek_thumb_w * sc))
        thumb_x = U.clamp(g_ax, math.floor(g_ax + g_w * prog - tw / 2), g_bx - tw)
        MUI.draw_rect(ass, thumb_x, g_ay + 1, thumb_x + tw, g_by - 1, {
            color = T.C.accent,
            opacity = 1.0,
        })
    end

    -- Optional time on seekbar ('on' or 'above')
    if dur > 0 and not state.idle and (mstate.time_on_seekbar == 'on' or mstate.time_on_seekbar == 'above') then
        local t_str = U.format_time(pos) .. ' / ' .. U.format_time(dur)
        local t_fs = 11 * sc
        if mstate.time_on_seekbar == 'on' then
            MUI.draw_text(ass, g_bx - math.floor(8 * sc), math.floor((g_ay + g_by) / 2), 6, t_str, {
                size = t_fs, color = T.C.text_bright, opacity = 0.9,
            })
        else
            local tw = MUI.estimate_text_width(t_str, t_fs, false) + math.floor(12 * sc)
            local th = math.floor(18 * sc)
            local px = math.floor(U.clamp(4, thumb_x - tw / 2, w - 4 - tw))
            MUI.draw_rect(ass, px, ay - th - 1, px + tw, ay - 1, {
                color = T.C.tooltip_bg, opacity = 0.95, border = 1, border_color = T.C.tooltip_border,
            })
            MUI.draw_text(ass, px + tw / 2, ay - th / 2 - 1, 5, t_str, {size = t_fs, color = T.C.text_bright})
        end
    end

    actions.register_hitbox(groove_rect, function()
        if dur > 0 and not state.idle then
            state.seeking = true
            actions.seek_from_mouse()
        end
    end)

    -- Thumbfast hover preview (matches 03_seekbar_thumbnail_preview.jpg)
    local hovered = U.in_rect(state.mouse_x, state.mouse_y, groove_rect) or state.seeking
    local rendered_thumb = false
    if hovered and dur > 0 and not state.idle and (mstate.show_video_preview ~= false or mstate.show_hover_time ~= false) then
        local hx = U.clamp(g_ax, state.mouse_x, g_bx)
        local h_sec = ((hx - g_ax) / g_w) * dur
        local time_str = U.format_time(h_sec)
        local ch_title = ''
        if state.chapters and #state.chapters > 0 then
            for i = #state.chapters, 1, -1 do
                if state.chapters[i].time and h_sec >= state.chapters[i].time then
                    ch_title = state.chapters[i].title or ''
                    break
                end
            end
        end
        local caption = (ch_title ~= '') and (time_str .. ' - ' .. ch_title) or time_str
        local caption_disp = MI.bidi(mstate, caption)
        local cap_fs = 12 * sc
        local cap_h = (mstate.show_hover_time ~= false) and math.floor(T.M.thumb_bar_h * sc) or 0

        local thumb = state.thumbnail
        local can_thumb = (mstate.show_video_preview ~= false) and thumb and not thumb.disabled
            and thumb.width and thumb.height and thumb.width > 0 and thumb.height > 0

        if can_thumb then
            local tw, th = thumb.width, thumb.height
            local tx = math.floor(U.clamp(4, hx - tw / 2, w - 4 - tw))
            local cap_by = ay - 1
            local cap_ay = cap_by - cap_h
            local ty = cap_ay - th
            local preview_rect = {ax = tx, ay = ty, bx = tx + tw, by = cap_by}

            local blocked = (mstate.active_dialog and rects_overlap(preview_rect, mstate.dialog_rect))
            if not blocked and mstate.menu_rects then
                for _, mr in ipairs(mstate.menu_rects) do
                    if rects_overlap(preview_rect, mr) then blocked = true; break end
                end
            end

            if not blocked then
                MUI.draw_rect(ass, tx - 1, ty - 1, tx + tw + 1, cap_by + 1, {
                    color = T.C.black, opacity = 0, border = 1, border_color = T.C.thumb_border, border_opacity = 1.0,
                })
                if cap_h > 0 then
                    MUI.draw_rect(ass, tx, cap_ay, tx + tw, cap_by, {
                        color = T.C.thumb_bar_bg, opacity = 0.96,
                    })
                    MUI.draw_text(ass, tx + tw / 2, cap_ay + cap_h / 2, 5, U.ass_escape(caption_disp), {
                        size = cap_fs, color = T.C.text_bright,
                        clip = string.format('\\clip(%d,%d,%d,%d)', tx + 4, cap_ay, tx + tw - 4, cap_by),
                    })
                end

                if not state.last_thumb_sec or math.abs(state.last_thumb_sec - h_sec) >= 0.2 or state.last_thumb_x ~= tx then
                    mp.commandv('script-message-to', 'thumbfast', 'thumb', h_sec, tx, ty)
                    state.last_thumb_sec = h_sec
                    state.last_thumb_x = tx
                end
                state.has_thumbnail = true
                rendered_thumb = true
            end
        elseif mstate.show_hover_time ~= false then
            local cap_w = MUI.estimate_text_width(caption, cap_fs, false) + math.floor(16 * sc)
            local tx = math.floor(U.clamp(4, hx - cap_w / 2, w - 4 - cap_w))
            local cap_by = ay - math.floor(2 * sc)
            local cap_ay = cap_by - cap_h
            MUI.draw_rect(ass, tx, cap_ay, tx + cap_w, cap_by, {
                color = T.C.tooltip_bg, opacity = 0.96, border = 1, border_color = T.C.tooltip_border,
            })
            MUI.draw_text(ass, tx + cap_w / 2, cap_ay + cap_h / 2, 5, U.ass_escape(caption_disp), {
                size = cap_fs, color = T.C.text_bright,
            })
        end
    end

    if not rendered_thumb and state.has_thumbnail then
        mp.commandv('script-message-to', 'thumbfast', 'clear')
        state.has_thumbnail = false
        state.last_thumb_sec = nil
    end

    return bar_h
end

return Seekbar
