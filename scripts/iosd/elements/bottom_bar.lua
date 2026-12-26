local UI = require('lib/ass_ui')
local U = require('lib/utils')
local Slider = require('elements/slider')

local BottomBar = {}

function BottomBar.render(ass, state, actions)
    local vis = state.vis
    if vis <= 0.01 then return end

    local sc = state.ui_scale or 1.0
    local w, h = state.width, state.height
    local bot_offset_y = math.floor((1 - vis) * (40 * sc))
    local bot_h = math.floor(275 * sc)
    local bot_ay = h - bot_h + bot_offset_y
    local bot_by = h + bot_offset_y

    -- QFrame#BottomBarFrame gradient
    UI.draw_gradient(ass, 0, bot_ay, w, bot_by, 0.0, 0.68, vis)

    local margin_x = math.floor(40 * sc)
    local time_row_y = bot_by - math.floor(38 * sc)
    local slider_cy = time_row_y - math.floor(26 * sc)
    local info_bottom_y = slider_cy - math.floor(22 * sc)

    -- 1. Left Info Stack: Inherit directly from Find manifest when available (0ms sync), else parse locally
    local header_line, ep_title
    if state.idle or ((state.file_path or '') == '' and (state.media_title or '') == '') then
        header_line, ep_title = nil, ''
    elseif state.is_standalone_video then
        header_line = nil
        local t = state.media_title or ''
        if t == '' and state.file_path and state.file_path ~= '' then
            local _, fn = U.split_path(state.file_path)
            t = (fn or state.file_path):gsub('%.[^%.]+$', '')
        end
        ep_title = t
    elseif state.current_find_ep then
        header_line = state.current_find_ep.header_line
        ep_title = state.current_find_ep.clean_title
    else
        header_line, ep_title = U.parse_media_metadata(
            state.media_title,
            state.file_path,
            state.current_ep_index,
            state.episodes and #state.episodes or 0
        )
    end

    local cur_y = info_bottom_y
    if state.chapter_title and state.chapter_title ~= "" then
        UI.draw_text(ass, margin_x, cur_y, 1, U.ass_escape(state.chapter_title), {
            size = 12.5 * sc,
            bold = true,
            color = 'ffffff',
            opacity = 0.60 * vis,
        })
        cur_y = cur_y - math.floor(20 * sc)
    end

    local max_title_bx = w - margin_x - math.floor(360 * sc)
    UI.draw_text(ass, margin_x, cur_y, 1, U.ass_escape(ep_title), {
        size = 21 * sc,
        bold = true,
        color = 'ffffff',
        opacity = vis,
        clip = string.format('\\clip(%d,%d,%d,%d)', margin_x, bot_ay, max_title_bx, cur_y + math.floor(10 * sc)),
    })
    cur_y = cur_y - math.floor(28 * sc)

    if header_line and header_line ~= "" then
        UI.draw_text(ass, margin_x, cur_y, 1, U.ass_escape(header_line), {
            size = 13.5 * sc,
            bold = true,
            color = 'ffffff',
            opacity = 0.72 * vis,
            clip = string.format('\\clip(%d,%d,%d,%d)', margin_x, bot_ay, max_title_bx, cur_y + math.floor(10 * sc)),
        })
    end

    -- 2. Right Aux Controls: Play, Mute, Vol Slider, Speed, Audio, Sub
    local ctrl_y = info_bottom_y - 19
    local cx_right = w - margin_x

    -- Sub Button
    local sub_w = math.floor(38 * sc)
    local sub_h = math.floor(34 * sc)
    local sub_rect = {ax = cx_right - sub_w, ay = ctrl_y - math.floor(sub_h/2), bx = cx_right, by = ctrl_y + math.floor(sub_h/2)}
    cx_right = sub_rect.ax - math.floor(10 * sc)
    local sub_hov = U.in_rect(state.mouse_x, state.mouse_y, sub_rect)
    UI.draw_rect(ass, sub_rect.ax, sub_rect.ay, sub_rect.bx, sub_rect.by, {
        color = 'ffffff',
        opacity = (sub_hov and 0.25 or 0.12) * vis,
        radius = math.floor(12 * sc),
        border = 1 * sc,
        border_color = 'ffffff',
        border_opacity = (sub_hov and 0.40 or 0.20) * vis,
    })
    UI.draw_icon(ass, 'caption', (sub_rect.ax + sub_rect.bx) / 2, ctrl_y, math.floor(19 * sc), 'ffffff', vis)
    actions.register_hitbox(sub_rect, function() actions.toggle_popup('sub', sub_rect) end)

    -- Audio Button
    local aud_rect = {ax = cx_right - sub_w, ay = ctrl_y - math.floor(sub_h/2), bx = cx_right, by = ctrl_y + math.floor(sub_h/2)}
    cx_right = aud_rect.ax - math.floor(10 * sc)
    local aud_hov = U.in_rect(state.mouse_x, state.mouse_y, aud_rect)
    UI.draw_rect(ass, aud_rect.ax, aud_rect.ay, aud_rect.bx, aud_rect.by, {
        color = 'ffffff',
        opacity = (aud_hov and 0.25 or 0.12) * vis,
        radius = math.floor(12 * sc),
        border = 1 * sc,
        border_color = 'ffffff',
        border_opacity = (aud_hov and 0.40 or 0.20) * vis,
    })
    UI.draw_icon(ass, 'audio_waves', (aud_rect.ax + aud_rect.bx) / 2, ctrl_y, math.floor(18 * sc), 'ffffff', vis)
    actions.register_hitbox(aud_rect, function() actions.toggle_popup('audio', aud_rect) end)

    -- Speed Pill Button
    local spd_val = state.speed or 1.0
    local spd_str = (math.floor(spd_val * 100) % 10 == 0) and string.format("%.1fx", spd_val) or string.format("%.2fx", spd_val)
    local spd_w = math.max(math.floor(50 * sc), UI.estimate_text_width(spd_str, 13 * sc, true) + math.floor(20 * sc))
    local spd_rect = {ax = cx_right - spd_w, ay = ctrl_y - math.floor(sub_h/2), bx = cx_right, by = ctrl_y + math.floor(sub_h/2)}
    cx_right = spd_rect.ax - math.floor(10 * sc)
    local spd_hov = U.in_rect(state.mouse_x, state.mouse_y, spd_rect)
    UI.draw_rect(ass, spd_rect.ax, spd_rect.ay, spd_rect.bx, spd_rect.by, {
        color = 'ffffff',
        opacity = (spd_hov and 0.25 or 0.12) * vis,
        radius = math.floor(12 * sc),
        border = 1 * sc,
        border_color = 'ffffff',
        border_opacity = (spd_hov and 0.40 or 0.20) * vis,
    })
    UI.draw_text(ass, (spd_rect.ax + spd_rect.bx) / 2, ctrl_y, 5, spd_str, {
        size = 13 * sc,
        bold = true,
        color = 'ffffff',
        opacity = vis,
    })
    actions.register_hitbox(spd_rect, function() actions.toggle_popup('speed', spd_rect) end)

    -- Volume Slider
    local vol_w = math.floor(70 * sc)
    local vol_h = math.floor(8 * sc)
    local vol_rect = {ax = cx_right - vol_w, ay = ctrl_y - math.floor(12 * sc), bx = cx_right, by = ctrl_y + math.floor(12 * sc)}
    state.vol_rect = vol_rect
    cx_right = vol_rect.ax - math.floor(8 * sc)
    UI.draw_rect(ass, vol_rect.ax, ctrl_y - math.floor(vol_h/2), vol_rect.bx, ctrl_y + math.floor(vol_h/2), {
        color = 'ffffff',
        opacity = 0.22 * vis,
        radius = math.floor(4 * sc),
    })
    local cur_vol = state.mute and 0 or (state.volume or 100)
    local max_vol = state.volume_max or 150
    local vol_pct = U.clamp(0, cur_vol / max_vol, 1)
    if vol_pct > 0 then
        UI.draw_rect(ass, vol_rect.ax, ctrl_y - math.floor(vol_h/2), vol_rect.ax + vol_w * vol_pct, ctrl_y + math.floor(vol_h/2), {
            color = 'ffffff',
            opacity = vis,
            radius = math.floor(4 * sc),
        })
    end
    actions.register_hitbox(vol_rect, function()
        state.vol_dragging = true
        actions.vol_from_mouse()
    end)

    -- Mute Button
    local mute_w = math.floor(34 * sc)
    local mute_rect = {ax = cx_right - mute_w, ay = ctrl_y - math.floor(sub_h/2), bx = cx_right, by = ctrl_y + math.floor(sub_h/2)}
    cx_right = mute_rect.ax - math.floor(10 * sc)
    local mute_hov = U.in_rect(state.mouse_x, state.mouse_y, mute_rect)
    if mute_hov then
        UI.draw_rect(ass, mute_rect.ax, mute_rect.ay, mute_rect.bx, mute_rect.by, {
            color = 'ffffff', opacity = 0.16 * vis, radius = math.floor(10 * sc)
        })
    end
    UI.draw_icon(ass, (state.mute or cur_vol == 0) and 'mute' or 'volume', (mute_rect.ax + mute_rect.bx) / 2, ctrl_y, math.floor(19 * sc), 'ffffff', vis)
    actions.register_hitbox(mute_rect, function() mp.command('no-osd cycle mute') end)

    -- Play/Pause Circular Button
    local play_size = math.floor(38 * sc)
    local play_rect = {ax = cx_right - play_size, ay = ctrl_y - math.floor(play_size/2), bx = cx_right, by = ctrl_y + math.floor(play_size/2)}
    local play_hov = U.in_rect(state.mouse_x, state.mouse_y, play_rect)
    UI.draw_rect(ass, play_rect.ax, play_rect.ay, play_rect.bx, play_rect.by, {
        color = 'ffffff',
        opacity = (play_hov and 0.35 or 0.18) * vis,
        radius = math.floor(play_size/2),
    })
    UI.draw_icon(ass, state.pause and 'play' or 'pause', (play_rect.ax + play_rect.bx) / 2, ctrl_y, math.floor(16 * sc), 'ffffff', vis)
    actions.register_hitbox(play_rect, function() mp.command('cycle pause') end)

    -- 3. CustomInfuseSlider
    Slider.render(ass, state, actions, bot_ay, bot_by)

    -- 4. Time & Media Info Row
    local pos = state.time or 0
    local dur = state.duration or 0
    local pos_str = U.format_time(pos)

    UI.draw_text(ass, margin_x, time_row_y, 4, pos_str, {
        size = 13 * sc,
        bold = true,
        color = 'ffffff',
        opacity = 0.75 * vis,
    })

    if state.media_info and state.media_info ~= "" then
        local pos_w = UI.estimate_text_width(pos_str, 13 * sc, true)
        UI.draw_text(ass, margin_x + pos_w + math.floor(18 * sc), time_row_y, 4, U.ass_escape(state.media_info), {
            size = 11 * sc,
            bold = true,
            color = 'ffffff',
            opacity = 0.45 * vis,
        })
    end

    local dur_str = "00:00"
    if dur > 0 then
        local rem = math.max(0, dur - pos)
        if state.show_remaining_time then
            local ends_at = os.date("%H:%M", os.time() + math.floor(rem / (state.speed or 1)))
            dur_str = string.format("-%s  (Ends at %s)", U.format_time(rem), ends_at)
        else
            dur_str = U.format_time(dur)
        end
    end

    local dur_w = UI.estimate_text_width(dur_str, 13 * sc, true)
    local dur_rect = {ax = w - margin_x - dur_w - math.floor(10 * sc), ay = time_row_y - math.floor(12 * sc), bx = w - margin_x, by = time_row_y + math.floor(12 * sc)}
    local dur_hov = U.in_rect(state.mouse_x, state.mouse_y, dur_rect)
    UI.draw_text(ass, w - margin_x, time_row_y, 6, dur_str, {
        size = 13 * sc,
        bold = true,
        color = 'ffffff',
        opacity = (dur_hov and 0.98 or 0.75) * vis,
    })
    actions.register_hitbox(dur_rect, function()
        state.show_remaining_time = not state.show_remaining_time
        actions.request_render()
    end)
end

return BottomBar
