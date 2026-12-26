local JUI = require('josd/ui')
local U = require('lib/utils')
local I18N = require('lib/i18n')
local Slider = require('josd/slider')

local BottomBar = {}

local function is_sub_active()
    local sid = tostring(mp.get_property_native('sid') or 'no')
    local vis = mp.get_property_bool('sub-visibility', true)
    return vis and sid ~= 'no' and sid ~= 'false' and sid ~= ''
end

function BottomBar.render(ass, state, actions)
    local vis = state.vis
    if vis <= 0.01 then return end

    local sc = state.ui_scale or 1.0
    local w, h = state.width, state.height
    local offset_y = math.floor((1 - vis) * (34 * sc))
    local bot_h = math.floor(205 * sc)
    local bot_ay = h - bot_h + offset_y
    local bot_by = h + offset_y

    -- Sleek bottom dark gradient
    JUI.draw_gradient(ass, 0, bot_ay, w, bot_by, 0.0, 0.68, vis)

    local margin_x = math.floor(24 * sc)
    local ctrl_y = bot_by - math.floor(30 * sc)
    local time_y = ctrl_y - math.floor(34 * sc)
    local slider_cy = time_y - math.floor(18 * sc)

    -- 1. Seekbar (Expanding + Fast Trickplay)
    Slider.render(ass, state, actions, slider_cy)

    -- 2. Time Row (Left: Elapsed in warm gold/white | Right: Remaining/Duration)
    local pos = state.time or 0
    local dur = state.duration or 0
    local pos_str = U.format_time(pos)

    JUI.draw_text(ass, margin_x, time_y, 4, pos_str, {
        size = 12.5 * sc,
        bold = true,
        color = JUI.C.gold_light,
        opacity = 0.90 * vis,
    })

    if state.media_info and state.media_info ~= '' then
        local pos_w = JUI.estimate_text_width(pos_str, 12.5 * sc, true)
        JUI.draw_text(ass, margin_x + pos_w + math.floor(16 * sc), time_y, 4, U.ass_escape(state.media_info), {
            size = 11 * sc,
            bold = true,
            color = JUI.C.muted,
            opacity = 0.65 * vis,
        })
    end

    local dur_str = '00:00'
    if dur > 0 then
        local rem = math.max(0, dur - pos)
        if state.show_remaining_time then
            dur_str = '-' .. U.format_time(rem)
        else
            dur_str = U.format_time(dur)
        end
    end
    local dur_w = JUI.estimate_text_width(dur_str, 12.5 * sc, true)
    local dur_rect = {
        ax = w - margin_x - dur_w - math.floor(10 * sc),
        ay = time_y - math.floor(10 * sc),
        bx = w - margin_x,
        by = time_y + math.floor(10 * sc),
    }
    local dur_hov = U.in_rect(state.mouse_x, state.mouse_y, dur_rect)
    JUI.draw_text(ass, w - margin_x, time_y, 6, dur_str, {
        size = 12.5 * sc,
        bold = true,
        color = dur_hov and JUI.C.white or JUI.C.muted,
        opacity = (dur_hov and 0.98 or 0.82) * vis,
    })
    actions.register_hitbox(dur_rect, function()
        state.show_remaining_time = not state.show_remaining_time
        actions.request_render()
    end)

    -- 3. Bottom Controls Row
    -- RIGHT CLUSTER (Matches Screenshot 3): Golden Play/Pause -> +10s -> -10s -> Volume Slider -> Mute
    local rx = w - margin_x
    local play_sz = math.floor(38 * sc)
    local play_rect = {
        ax = rx - play_sz,
        ay = ctrl_y - math.floor(play_sz / 2),
        bx = rx,
        by = ctrl_y + math.floor(play_sz / 2),
    }
    local play_hov = U.in_rect(state.mouse_x, state.mouse_y, play_rect)
    local play_cx = (play_rect.ax + play_rect.bx) / 2
    -- Soft golden glow behind play button
    JUI.draw_circle(ass, play_cx, ctrl_y, (play_sz / 2) * (play_hov and 1.24 or 1.12), {
        color = JUI.C.gold, opacity = (play_hov and 0.42 or 0.25) * vis, blur = 6 * sc,
    })
    JUI.draw_circle(ass, play_cx, ctrl_y, play_sz / 2, {
        color = play_hov and JUI.C.gold_light or JUI.C.gold,
        opacity = vis,
    })
    JUI.draw_icon(ass, state.pause and 'play' or 'pause', play_cx, ctrl_y, math.floor(16 * sc), JUI.C.icon_dark, vis)
    actions.register_hitbox(play_rect, function() mp.command('cycle pause') end)
    rx = play_rect.ax - math.floor(14 * sc)

    -- +10s Skip Forward
    local icon_btn_sz = math.floor(32 * sc)
    local fwd_rect = {ax = rx - icon_btn_sz, ay = ctrl_y - math.floor(icon_btn_sz / 2), bx = rx, by = ctrl_y + math.floor(icon_btn_sz / 2)}
    local fwd_hov = U.in_rect(state.mouse_x, state.mouse_y, fwd_rect)
    if fwd_hov then
        JUI.draw_rect(ass, fwd_rect.ax, fwd_rect.ay, fwd_rect.bx, fwd_rect.by, {
            color = JUI.C.white, opacity = 0.14 * vis, radius = math.floor(icon_btn_sz / 2),
        })
    end
    JUI.draw_icon(ass, 'skip_fwd', (fwd_rect.ax + fwd_rect.bx) / 2, ctrl_y, math.floor(18 * sc), fwd_hov and JUI.C.gold_light or JUI.C.white, 0.90 * vis)
    actions.register_hitbox(fwd_rect, function() mp.commandv('seek', 10, 'relative+exact') end)
    rx = fwd_rect.ax - math.floor(6 * sc)

    -- -10s Skip Backward
    local back_rect = {ax = rx - icon_btn_sz, ay = ctrl_y - math.floor(icon_btn_sz / 2), bx = rx, by = ctrl_y + math.floor(icon_btn_sz / 2)}
    local back_hov = U.in_rect(state.mouse_x, state.mouse_y, back_rect)
    if back_hov then
        JUI.draw_rect(ass, back_rect.ax, back_rect.ay, back_rect.bx, back_rect.by, {
            color = JUI.C.white, opacity = 0.14 * vis, radius = math.floor(icon_btn_sz / 2),
        })
    end
    JUI.draw_icon(ass, 'skip_back', (back_rect.ax + back_rect.bx) / 2, ctrl_y, math.floor(18 * sc), back_hov and JUI.C.gold_light or JUI.C.white, 0.90 * vis)
    actions.register_hitbox(back_rect, function() mp.commandv('seek', -10, 'relative+exact') end)
    rx = back_rect.ax - math.floor(16 * sc)

    -- Volume Slider (Expanding + Glow + Percentage Pill matching main slider)
    local vol_w = math.floor(78 * sc)
    local vol_rect = {ax = rx - vol_w, ay = ctrl_y - math.floor(13 * sc), bx = rx, by = ctrl_y + math.floor(13 * sc)}
    state.vol_rect = vol_rect
    local cur_vol = state.mute and 0 or (state.volume or 100)
    local max_vol = state.volume_max or 150
    local vol_pct = U.clamp(0, cur_vol / max_vol, 1)
    local vol_hov = U.in_rect(state.mouse_x, state.mouse_y, vol_rect) or state.vol_dragging
    local vexp = state.josd_vol_expand or (vol_hov and 1.0 or 0.0)

    local v_half_h = (2.0 + 2.0 * vexp) * sc
    local v_ay = ctrl_y - v_half_h
    local v_by = ctrl_y + v_half_h

    JUI.draw_rect(ass, vol_rect.ax, v_ay, vol_rect.bx, v_by, {
        color = JUI.C.white, opacity = (0.20 + 0.08 * vexp) * vis, radius = v_half_h,
    })
    if vol_pct > 0 then
        local vfill_bx = vol_rect.ax + vol_w * vol_pct
        if vexp > 0.05 then
            JUI.draw_rect(ass, vol_rect.ax, v_ay - 1 * sc, vfill_bx, v_by + 1 * sc, {
                color = JUI.C.gold, opacity = 0.35 * vexp * vis, radius = v_half_h, blur = 4 * sc,
            })
        end
        JUI.draw_rect(ass, vol_rect.ax, v_ay, vfill_bx, v_by, {
            color = JUI.C.gold, opacity = vis, radius = v_half_h,
        })
    end
    local vthumb_x = vol_rect.ax + vol_w * vol_pct
    local vknob_r = (4.5 + 3.0 * vexp) * sc
    if vexp > 0.04 then
        JUI.draw_circle(ass, vthumb_x, ctrl_y, vknob_r * 1.45, {
            color = JUI.C.gold, opacity = 0.40 * vexp * vis, blur = 3 * sc,
        })
    end
    JUI.draw_circle(ass, vthumb_x, ctrl_y, vknob_r, {
        color = JUI.C.white, opacity = vis,
        border = 1.5 * sc, border_color = (vexp > 0.04) and JUI.C.gold or JUI.C.dark_bg,
        border_opacity = (vexp > 0.04 and vexp or 0.65) * vis,
    })

    -- Percentage Pill above thumb on hover/drag
    if vexp > 0.05 then
        local pct_str = tostring(math.floor(cur_vol + 0.5)) .. '%'
        local pw = math.max(math.floor(40 * sc), JUI.estimate_text_width(pct_str, 11.5 * sc, true) + math.floor(14 * sc))
        local ph = math.floor(22 * sc)
        local px = U.clamp(vol_rect.ax + pw / 2 - math.floor(10 * sc), vthumb_x, vol_rect.bx - pw / 2 + math.floor(10 * sc))
        local py_by = v_ay - math.floor(10 * sc)
        local py_ay = py_by - ph
        JUI.draw_rect(ass, px - pw / 2, py_ay, px + pw / 2, py_by, {
            color = JUI.C.dark_bg, opacity = 0.94 * vexp * vis, radius = math.floor(7 * sc),
            border = 1 * sc, border_color = JUI.C.gold, border_opacity = 0.45 * vexp * vis,
        })
        JUI.draw_text(ass, px, py_ay + ph / 2, 5, pct_str, {
            size = 11.5 * sc, bold = true, color = JUI.C.gold_bright, opacity = vexp * vis,
        })
    end

    actions.register_hitbox(vol_rect, function()
        state.vol_dragging = true
        actions.vol_from_mouse()
    end)
    rx = vol_rect.ax - math.floor(10 * sc)

    -- Mute / Volume Button
    local mute_rect = {ax = rx - icon_btn_sz, ay = ctrl_y - math.floor(icon_btn_sz / 2), bx = rx, by = ctrl_y + math.floor(icon_btn_sz / 2)}
    local mute_hov = U.in_rect(state.mouse_x, state.mouse_y, mute_rect)
    if mute_hov then
        JUI.draw_rect(ass, mute_rect.ax, mute_rect.ay, mute_rect.bx, mute_rect.by, {
            color = JUI.C.white, opacity = 0.14 * vis, radius = math.floor(10 * sc),
        })
    end
    JUI.draw_icon(ass, (state.mute or cur_vol == 0) and 'mute' or 'volume', (mute_rect.ax + mute_rect.bx) / 2, ctrl_y, math.floor(17 * sc), mute_hov and JUI.C.gold_light or JUI.C.white, 0.92 * vis)
    actions.register_hitbox(mute_rect, function() mp.command('no-osd cycle mute') end)

    local has_eps = (not state.is_standalone_video) and (state.episodes ~= nil) and (#state.episodes > 1)
    local cur_i = state.current_ep_index or 0
    local has_prev = has_eps and cur_i > 1
    local has_next = has_eps and cur_i > 0 and cur_i < #state.episodes

    -- LEFT CLUSTER (Cleaned per request: Fullscreen, Settings, Subtitles, Audio, + Episodes/Prev/Next)
    local lx = margin_x
    local sub_on = is_sub_active()

    local left_btns = {
        {
            id = 'fs', icon = state.fullscreen and 'fullscreen_exit' or 'fullscreen', size = math.floor(17 * sc),
            active = state.fullscreen,
            on_click = function() mp.command('cycle fullscreen') end,
        },
        {
            id = 'settings', icon = 'gear', size = math.floor(19 * sc),
            active = (state.active_popup == 'settings' or state.active_popup == 'shortcuts'),
            on_click = function(r) actions.toggle_popup('settings', r) end,
        },
        {
            id = 'sub', icon = 'caption', size = math.floor(18 * sc),
            active = (state.active_popup == 'sub' or state.active_popup == 'sub_browser' or sub_on),
            gold_tint = sub_on or state.active_popup == 'sub',
            on_click = function(r) actions.toggle_popup('sub', r) end,
        },
        {
            id = 'audio', icon = 'audio_waves', size = math.floor(17 * sc),
            active = (state.active_popup == 'audio'),
            on_click = function(r) actions.toggle_popup('audio', r) end,
        },
    }

    if has_eps then
        left_btns[#left_btns + 1] = {
            id = 'episodes', icon = 'episodes', size = math.floor(17 * sc),
            active = state.drawer_open,
            on_click = function() actions.toggle_drawer() end,
        }
    end
    if has_prev then
        left_btns[#left_btns + 1] = {
            id = 'prev', icon = 'prev', size = math.floor(16 * sc),
            on_click = function() actions.navigate_episode(-1) end,
        }
    end
    if has_next then
        left_btns[#left_btns + 1] = {
            id = 'next', icon = 'next', size = math.floor(16 * sc),
            on_click = function() actions.navigate_episode(1) end,
        }
    end

    for _, b in ipairs(left_btns) do
        local r = {
            ax = lx,
            ay = ctrl_y - math.floor(icon_btn_sz / 2),
            bx = lx + icon_btn_sz,
            by = ctrl_y + math.floor(icon_btn_sz / 2),
        }
        lx = r.bx + math.floor(8 * sc)
        local hov = U.in_rect(state.mouse_x, state.mouse_y, r)
        if hov or b.active then
            JUI.draw_rect(ass, r.ax, r.ay, r.bx, r.by, {
                color = (b.active or b.gold_tint) and JUI.C.gold or JUI.C.white,
                opacity = (b.active and 0.20 or 0.14) * vis,
                radius = math.floor(9 * sc),
                border = (b.active or b.gold_tint) and (1 * sc) or 0,
                border_color = JUI.C.gold,
                border_opacity = 0.55 * vis,
            })
        end
        local icon_col = (b.active or b.gold_tint or hov) and JUI.C.gold_light or JUI.C.white
        JUI.draw_icon(ass, b.icon, (r.ax + r.bx) / 2, ctrl_y, b.size, icon_col, 0.94 * vis)
        actions.register_hitbox(r, function() b.on_click(r) end)
    end
end

return BottomBar
