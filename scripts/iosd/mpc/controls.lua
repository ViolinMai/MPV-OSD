-- MPC-HC Dark Theme Customizable Transport Controls Bar & Volume Box
local U = require('lib/utils')
local T = require('mpc/theme')
local MUI = require('mpc/ui')
local MI = require('mpc/i18n')
local MA = require('mpc/actions')

local Controls = {}

local dialog_opener = nil
function Controls.set_dialog_opener(fn)
    dialog_opener = fn
end

Controls.ALL_BUTTON_IDS = {
    'play_pause', 'stop', 'prev', 'rw', 'ff', 'next', 'frame_step',
    'audio_track', 'sub_track', 'open_file', 'options', 'fullscreen',
    'playlist', 'episodes', 'repeat', 'jump_back', 'jump_fwd', 'properties', 'screenshot', 'exit',
}

local BTN_META = {
    play_pause  = {icon = 'play',            label_key = 'btn_play_pause'},
    stop        = {icon = 'stop',            label_key = 'btn_stop'},
    prev        = {icon = 'prev',            label_key = 'btn_prev'},
    rw          = {icon = 'rw',              label_key = 'btn_rw'},
    ff          = {icon = 'ff',              label_key = 'btn_ff'},
    next        = {icon = 'next',            label_key = 'btn_next'},
    frame_step  = {icon = 'frame_step',      label_key = 'btn_frame_step'},
    audio_track = {icon = 'audio_tracks',    label_key = 'btn_audio_track'},
    sub_track   = {icon = 'sub_tracks',      label_key = 'btn_sub_track'},
    open_file   = {icon = 'open_file',       label_key = 'btn_open_file'},
    options     = {icon = 'options_sliders', label_key = 'btn_options'},
    fullscreen  = {icon = 'fullscreen',      label_key = 'btn_fullscreen'},
    playlist    = {icon = 'playlist_icon',   label_key = 'btn_playlist'},
    episodes    = {icon = 'playlist_icon',   label_key = 'btn_episodes'},
    ['repeat']  = {icon = 'repeat_icon',     label_key = 'btn_repeat'},
    jump_back   = {icon = 'jump_back',       label_key = 'btn_jump_back'},
    jump_fwd    = {icon = 'jump_fwd',        label_key = 'btn_jump_fwd'},
    properties  = {icon = 'props_icon',      label_key = 'btn_properties'},
    screenshot  = {icon = 'screenshot_icon', label_key = 'btn_screenshot'},
    exit        = {icon = 'exit_x',          label_key = 'btn_exit'},
}

Controls.BTN_META = BTN_META

function Controls.get_height(state, mstate)
    local sc = T.get_scale(state)
    local tb_sc = U.clamp(20, tonumber(mstate.toolbar_scale) or 28, 48)
    return math.floor(math.max(28, tb_sc + 8) * sc)
end

local function build_button_spec(id, state, mstate, actions)
    local has_media = not state.idle
    local is_paused = state.pause or mstate.stopped or not has_media
    local has_eps = state.episodes and #state.episodes > 1
    local has_chs = state.chapters and #state.chapters > 0
    local spd_step = math.max(0.01, (tonumber(mstate.speed_step) or 10) / 100.0)
    local jmp_med = math.max(1, (tonumber(mstate.jump_medium_ms) or 5000) / 1000.0)

    if id == 'play_pause' then
        return {
            icon = is_paused and 'play' or 'pause', enabled = has_media, tooltip = MI.t(mstate, 'btn_play_pause') .. ' (Space)',
            action = function()
                if mstate.stopped then mstate.stopped = false; mp.set_property_bool('pause', false)
                else mp.command('cycle pause') end
                actions.request_render()
            end,
        }
    elseif id == 'stop' then
        return {icon = 'stop', enabled = has_media, tooltip = MI.t(mstate, 'btn_stop') .. ' (.)', action = function() MA.stop_playback(mstate, state, actions) end}
    elseif id == 'prev' then
        return {
            icon = 'prev', enabled = has_media, tooltip = MI.t(mstate, 'btn_prev'),
            action = function()
                if has_eps then actions.navigate_episode(-1)
                elseif has_chs then mp.commandv('add', 'chapter', -1)
                else mp.commandv('seek', 0, 'absolute') end
            end,
        }
    elseif id == 'rw' then
        return {icon = 'rw', enabled = has_media, tooltip = MI.t(mstate, 'btn_rw'), action = function() MA.adjust_rate(-spd_step, mstate, actions) end}
    elseif id == 'ff' then
        return {icon = 'ff', enabled = has_media, tooltip = MI.t(mstate, 'btn_ff'), action = function() MA.adjust_rate(spd_step, mstate, actions) end}
    elseif id == 'next' then
        return {
            icon = 'next', enabled = has_media and (has_eps or has_chs), tooltip = MI.t(mstate, 'btn_next'),
            action = function()
                if has_eps then actions.navigate_episode(1)
                elseif has_chs then mp.commandv('add', 'chapter', 1) end
            end,
        }
    elseif id == 'frame_step' then
        return {icon = 'frame_step', enabled = has_media, tooltip = MI.t(mstate, 'btn_frame_step'), action = function() mp.command('frame-step'); actions.request_render() end}
    elseif id == 'audio_track' then
        return {
            icon = 'audio_tracks', enabled = has_media, tooltip = MI.t(mstate, 'btn_audio_track'),
            action = function(rect)
                mstate.open_top_menu = nil
                mstate.submenu_path = {}
                local rtl = MI.is_rtl(mstate)
                mstate.ctx_menu = {
                    x = rtl and rect.bx or rect.ax,
                    y = rect.ay - 4,
                    kind = 'audio_tracks',
                    anchor_bottom = true,
                }
                actions.request_render()
            end,
            right_action = function()
                mp.command('cycle audio')
                actions.request_render()
            end,
        }
    elseif id == 'sub_track' then
        return {
            icon = 'sub_tracks', enabled = has_media, tooltip = MI.t(mstate, 'btn_sub_track'),
            action = function(rect)
                mstate.open_top_menu = nil
                mstate.submenu_path = {}
                local rtl = MI.is_rtl(mstate)
                mstate.ctx_menu = {
                    x = rtl and rect.bx or rect.ax,
                    y = rect.ay - 4,
                    kind = 'sub_tracks',
                    anchor_bottom = true,
                }
                actions.request_render()
            end,
            right_action = function()
                mp.command('no-osd cycle sub-visibility')
                actions.request_render()
            end,
        }
    elseif id == 'open_file' then
        return {
            icon = 'open_file', enabled = true, tooltip = MI.t(mstate, 'btn_open_file'),
            action = function()
                local MState = require('mpc/state')
                MState.close_menus()
                MA.open_file_picker(mstate, state, actions)
            end,
        }
    elseif id == 'options' then
        return {
            icon = 'options_sliders', enabled = true, tooltip = MI.t(mstate, 'btn_options'),
            action = function()
                local MState = require('mpc/state')
                MState.close_menus()
                if dialog_opener then dialog_opener('options', state, mstate, actions) end
            end,
        }
    elseif id == 'fullscreen' then
        return {
            icon = 'fullscreen', enabled = true, active = (state.fullscreen == true),
            tooltip = MI.t(mstate, 'btn_fullscreen') .. ' (F11)',
            action = function() mp.command('cycle fullscreen') end,
        }
    elseif id == 'playlist' then
        return {
            icon = 'playlist_icon', enabled = true, active = (mstate.show_playlist == true),
            tooltip = MI.t(mstate, 'btn_playlist'),
            action = function()
                local MState = require('mpc/state')
                mstate.show_playlist = not mstate.show_playlist
                mstate.pl_pinned = mstate.show_playlist
                mstate.pl_hover_vis = mstate.show_playlist
                MState.save_ui()
                actions.request_render()
            end,
        }
    elseif id == 'episodes' then
        return {
            icon = 'playlist_icon', enabled = true, active = (state.drawer_open == true or mstate.show_playlist == true),
            tooltip = MI.t(mstate, 'btn_episodes'),
            action = function()
                if state.episodes and #state.episodes > 1 and actions.toggle_drawer then
                    actions.toggle_drawer()
                else
                    local MState = require('mpc/state')
                    mstate.show_playlist = not mstate.show_playlist
                    mstate.pl_pinned = mstate.show_playlist
                    mstate.pl_hover_vis = mstate.show_playlist
                    MState.save_ui()
                    actions.request_render()
                end
            end,
        }
    elseif id == 'repeat' then
        local prop = (mstate.repeat_mode == 'file') and 'loop-file' or 'loop-playlist'
        local cur = mp.get_property_native(prop)
        local is_on = (cur == true or cur == 'inf' or cur == 'yes')
        return {
            icon = 'repeat_icon', enabled = has_media, active = is_on, tooltip = MI.t(mstate, 'btn_repeat'),
            action = function()
                mp.set_property(prop, is_on and 'no' or 'inf')
                MA.set_status(mstate, MI.t(mstate, is_on and 'msg_repeat_off' or 'msg_repeat_on'), 1500)
                actions.request_render()
            end,
        }
    elseif id == 'jump_back' then
        return {
            icon = 'jump_back', enabled = has_media, tooltip = MI.t(mstate, 'btn_jump_back'),
            action = function()
                mp.commandv('seek', -jmp_med, 'relative+exact')
                MA.set_status(mstate, string.format('-%ds', math.floor(jmp_med + 0.5)), 1200)
                actions.request_render()
            end,
        }
    elseif id == 'jump_fwd' then
        return {
            icon = 'jump_fwd', enabled = has_media, tooltip = MI.t(mstate, 'btn_jump_fwd'),
            action = function()
                mp.commandv('seek', jmp_med, 'relative+exact')
                MA.set_status(mstate, string.format('+%ds', math.floor(jmp_med + 0.5)), 1200)
                actions.request_render()
            end,
        }
    elseif id == 'properties' then
        return {
            icon = 'props_icon', enabled = has_media, tooltip = MI.t(mstate, 'btn_properties'),
            action = function()
                local MState = require('mpc/state')
                MState.close_menus()
                if dialog_opener then dialog_opener('properties', state, mstate, actions) end
            end,
        }
    elseif id == 'screenshot' then
        return {
            icon = 'screenshot_icon', enabled = has_media, tooltip = MI.t(mstate, 'btn_screenshot'),
            action = function() actions.take_screenshot() end,
        }
    elseif id == 'exit' then
        return {icon = 'exit_x', enabled = true, tooltip = MI.t(mstate, 'btn_exit'), action = function() mp.command('quit') end}
    end
    return nil
end

function Controls.render(ass, state, mstate, actions, ay)
    if not mstate.show_controls then
        state.vol_rect = nil
        return 0
    end

    local sc = T.get_scale(state)
    local w = state.width
    local tb_sc = U.clamp(20, tonumber(mstate.toolbar_scale) or 28, 48)
    local bar_h = Controls.get_height(state, mstate)
    local by = ay + bar_h
    local cy = math.floor(ay + bar_h / 2)

    -- Exact #282828 background
    MUI.draw_rect(ass, 0, ay, w, by, {color = T.C.toolbar_bg, opacity = 1.0})

    local btn_sz = math.floor((tb_sc - 2) * sc)
    local btn_gap = math.floor(T.M.ctrl_btn_gap * sc)
    local icon_sz = math.floor(tb_sc * 0.56 * sc)
    local pad_r = math.floor(10 * sc)
    local vbox_w = math.floor(T.M.vol_box_w * sc)
    local vbox_h = math.floor(T.M.vol_box_h * sc)
    local spk_sz = math.floor(24 * sc)
    local right_reserved = pad_r + vbox_w + math.floor(T.M.vol_gap * sc) + spk_sz + math.floor(12 * sc)

    local btn_ids = {}
    for _, id in ipairs(mstate.toolbar_buttons or {}) do btn_ids[#btn_ids + 1] = id end
    if mstate.custom_btn_1 and mstate.custom_btn_1 ~= 'none' then btn_ids[#btn_ids + 1] = mstate.custom_btn_1 end
    if mstate.custom_btn_2 and mstate.custom_btn_2 ~= 'none' then btn_ids[#btn_ids + 1] = mstate.custom_btn_2 end

    local buttons = {}
    for _, id in ipairs(btn_ids) do
        local spec = build_button_spec(id, state, mstate, actions)
        if spec then buttons[#buttons + 1] = spec end
    end

    local rtl = MI.is_rtl(mstate)
    local total_btns_w = (#buttons > 0) and (#buttons * btn_sz + (#buttons - 1) * btn_gap) or 0
    local align = mstate.toolbar_align or 'left'
    local ctrl_pad = math.floor(T.M.ctrl_pad_x * sc)
    local x
    if rtl then
        if align == 'center' then
            x = math.max(right_reserved, math.floor((w - total_btns_w) / 2))
        elseif align == 'right' then
            x = right_reserved
        else
            x = math.max(right_reserved, w - ctrl_pad - total_btns_w)
        end
    else
        x = ctrl_pad
        if align == 'center' then
            x = math.max(ctrl_pad, math.floor((w - total_btns_w) / 2))
        elseif align == 'right' then
            x = math.max(ctrl_pad, w - right_reserved - total_btns_w)
        end
    end

    local min_btn_ax = rtl and right_reserved or 0
    local max_btn_bx = rtl and w or (w - right_reserved)
    for _, b in ipairs(buttons) do
        if x + btn_sz > max_btn_bx + 4 or x < min_btn_ax - 4 then break end
        local rect = {
            ax = x,
            ay = cy - math.floor(btn_sz / 2),
            bx = x + btn_sz,
            by = cy + math.floor(btn_sz / 2),
        }
        local hov = b.enabled and U.in_rect(state.mouse_x, state.mouse_y, rect)
        if hov then
            MUI.draw_rect(ass, rect.ax, rect.ay, rect.bx, rect.by, {color = T.C.toolbar_hover, opacity = 1.0})
            if not mstate.open_top_menu and not mstate.ctx_menu and not mstate.active_dialog then
                mstate.tooltip_candidate = {
                    key = 'ctrl_' .. b.icon,
                    text = b.tooltip,
                    x = rtl and rect.bx or rect.ax,
                    y = ay - math.floor(4 * sc),
                    align_right = rtl,
                }
            end
        end
        local ic = not b.enabled and T.C.icon_disabled
            or (b.active and T.C.accent or (hov and T.C.icon_hover or T.C.icon))
        MUI.draw_icon(ass, b.icon, (rect.ax + rect.bx) / 2, cy, icon_sz, ic, 1.0)
        if b.enabled then
            local b_act = b.action
            local r_snap = {ax = rect.ax, ay = rect.ay, bx = rect.bx, by = rect.by}
            actions.register_hitbox(r_snap, function() b_act(r_snap) end, b.right_action)
        end
        x = x + btn_sz + btn_gap
    end

    -- Volume Slider Box + Speaker Mute Button (Right in LTR, Left in RTL)
    local vbox_ax, vbox_bx
    if rtl then
        vbox_ax = pad_r
        vbox_bx = vbox_ax + vbox_w
    else
        vbox_bx = w - pad_r
        vbox_ax = vbox_bx - vbox_w
    end
    local vbox_ay = cy - math.floor(vbox_h / 2)
    local vbox_by = vbox_ay + vbox_h
    local vol_rect = {ax = vbox_ax, ay = vbox_ay, bx = vbox_bx, by = vbox_by}
    state.vol_rect = vol_rect

    local vol = math.floor((state.volume or 100) + 0.5)
    local vol_max = state.volume_max or 150
    local is_muted = state.mute == true or vol <= 0
    local fill_pct = U.clamp(0, vol / math.max(100, vol_max), 1)
    local vol_hov = U.in_rect(state.mouse_x, state.mouse_y, vol_rect) or state.vol_dragging

    MUI.draw_rect(ass, vbox_ax, vbox_ay, vbox_bx, vbox_by, {
        color = T.C.seek_bg, opacity = 1.0, border = 1,
        border_color = vol_hov and T.C.menu_border or T.C.hairline,
    })

    if not is_muted and fill_pct > 0 then
        local fw = math.max(1, math.floor((vbox_w - 2) * fill_pct))
        MUI.draw_rect(ass, vbox_ax + 1, vbox_ay + 1, vbox_ax + 1 + fw, vbox_by - 1, {
            color = T.C.seek_fill, opacity = 1.0,
        })
    end

    local vol_str = tostring(vol) .. '%'
    if mstate.show_vol_pct ~= false then
        MUI.draw_text(ass, (vbox_ax + vbox_bx) / 2, cy, 5, vol_str, {
            size = 11.5 * sc,
            color = is_muted and T.C.text_disabled or T.C.text,
        })
    end

    if vol_hov and mstate.show_vol_pct == false and not mstate.open_top_menu and not mstate.ctx_menu and not mstate.active_dialog then
        mstate.tooltip_candidate = {
            key = 'vol_box',
            text = vol_str,
            x = rtl and vbox_ax or vbox_bx,
            y = ay - math.floor(4 * sc),
            align_right = not rtl,
        }
    end

    actions.register_hitbox(vol_rect, function()
        state.vol_dragging = true
        actions.vol_from_mouse()
    end)

    -- Mute / Speaker button
    local spk_rect
    if rtl then
        local spk_ax = vbox_bx + math.floor(T.M.vol_gap * sc)
        spk_rect = {
            ax = spk_ax,
            ay = cy - math.floor(spk_sz / 2),
            bx = spk_ax + spk_sz,
            by = cy + math.floor(spk_sz / 2),
        }
    else
        local spk_bx = vbox_ax - math.floor(T.M.vol_gap * sc)
        spk_rect = {
            ax = spk_bx - spk_sz,
            ay = cy - math.floor(spk_sz / 2),
            bx = spk_bx,
            by = cy + math.floor(spk_sz / 2),
        }
    end
    local spk_hov = U.in_rect(state.mouse_x, state.mouse_y, spk_rect)
    if spk_hov then
        MUI.draw_rect(ass, spk_rect.ax, spk_rect.ay, spk_rect.bx, spk_rect.by, {color = T.C.toolbar_hover, opacity = 1.0})
        if not mstate.open_top_menu and not mstate.ctx_menu and not mstate.active_dialog then
            mstate.tooltip_candidate = {
                key = 'ctrl_mute',
                text = MI.t(mstate, 'tt_mute'),
                x = rtl and spk_rect.ax or spk_rect.bx,
                y = ay - math.floor(4 * sc),
                align_right = not rtl,
            }
        end
    end
    local spk_icon = is_muted and 'vol_mute' or (vol <= 50 and 'vol_low' or 'vol_high')
    MUI.draw_icon(ass, spk_icon, (spk_rect.ax + spk_rect.bx) / 2, cy, math.floor(T.M.vol_icon_size * sc),
        spk_hov and T.C.icon_hover or T.C.icon, 1.0)

    actions.register_hitbox(spk_rect, function()
        mp.command('cycle mute')
        actions.request_render()
    end)

    return bar_h
end

return Controls
