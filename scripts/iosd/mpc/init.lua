-- MPC-HC Dark Theme UI Coordinator (with instant edge-hover OSD & full Options support)
local U = require('lib/utils')
local T = require('mpc/theme')
local MUI = require('mpc/ui')
local MI = require('mpc/i18n')
local MState = require('mpc/state')
local MA = require('mpc/actions')
local Menubar = require('mpc/menubar')
local Seekbar = require('mpc/seekbar')
local Controls = require('mpc/controls')
local Statusbar = require('mpc/statusbar')
local Panels = require('mpc/panels')
local Menus = require('mpc/menus')
local Dialogs = require('mpc/dialogs')
local Options = require('mpc/options')
local SharedMenus = require('elements/menus')

local MPC = {}

local function open_dlg(name, state, mstate, actions)
    Dialogs.open(name, state, mstate, actions)
end
Menus.set_dialog_opener(open_dlg)
Controls.set_dialog_opener(open_dlg)

local stats_timer = nil
local top_hide_timer = nil
local bot_hide_timer = nil
local tooltip_timer = nil
local tooltip_armed_key = nil

local function kill_timer(t)
    if t then t:kill() end
    return nil
end

local function clear_tooltip(mstate)
    tooltip_timer = kill_timer(tooltip_timer)
    tooltip_armed_key = nil
    mstate.tooltip_candidate = nil
    mstate.tooltip_visible = nil
end

local function stop_stats_timer()
    stats_timer = kill_timer(stats_timer)
end

local function stop_hover_timers()
    top_hide_timer = kill_timer(top_hide_timer)
    bot_hide_timer = kill_timer(bot_hide_timer)
end

local function ensure_stats_timer(mstate, actions)
    if mstate.active and mstate.show_stats then
        if not stats_timer then
            stats_timer = mp.add_periodic_timer(0.5, function()
                if mstate.active and mstate.show_stats then
                    actions.request_render()
                else
                    stop_stats_timer()
                end
            end)
        end
    else
        stop_stats_timer()
    end
end

local function clear_margins(mstate)
    local last = mstate.last_margins
    if last.top ~= 0 then
        mp.set_property_number('video-margin-ratio-top', 0)
        last.top = 0
    end
    if last.bottom ~= 0 then
        mp.set_property_number('video-margin-ratio-bottom', 0)
        last.bottom = 0
    end
    if (last.left or 0) ~= 0 then
        mp.set_property_number('video-margin-ratio-left', 0)
        last.left = 0
    end
    if last.right ~= 0 then
        mp.set_property_number('video-margin-ratio-right', 0)
        last.right = 0
    end
end

function MPC.uses_edge_hover(state, mstate)
    mstate = mstate or MState.get()
    return (state.fullscreen and mstate.hide_fs_controls ~= false)
        or ((not state.fullscreen) and mstate.hide_windowed_controls == true)
end

function MPC.is_bottom_bar_visible(state)
    local mstate = MState.get()
    if not mstate.active then return false end
    if not (mstate.show_status or mstate.show_seekbar or mstate.show_controls or mstate.show_stats or mstate.show_info) then
        return false
    end
    if not MPC.uses_edge_hover(state, mstate) then
        return true
    end
    return (mstate.bot_hover_vis == true) or (state.seeking == true) or (state.vol_dragging == true)
end

function MPC.get_bottom_chrome_h(state)
    local mstate = MState.get()
    local sc = T.get_scale(state)
    local h = 0
    if mstate.show_status then h = h + math.floor(T.M.statusbar_h * sc) end
    if mstate.show_controls then h = h + Controls.get_height(state, mstate) end
    if mstate.show_seekbar then h = h + Seekbar.get_height(state, mstate) end
    if mstate.show_stats then h = h + math.floor(T.M.stats_panel_h * sc) end
    if mstate.show_info then h = h + math.floor(T.M.info_panel_h * sc) end
    return h
end

function MPC.update_margins(state)
    local mstate = MState.get()
    if not mstate.active or state.fullscreen or mstate.hide_windowed_controls or state.height <= 0 or state.width <= 0 then
        clear_margins(mstate)
        return
    end
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local top_px = mstate.show_menu and math.floor(T.M.menubar_h * sc) or 0
    local bot_px = MPC.get_bottom_chrome_h(state)
    local pl_px = mstate.show_playlist and math.min(math.floor(T.M.playlist_w * sc), math.floor(state.width * 0.42)) or 0

    local top_r = U.clamp(0, top_px / state.height, 0.45)
    local bot_r = U.clamp(0, bot_px / state.height, 0.45)
    local left_r = rtl and U.clamp(0, pl_px / state.width, 0.45) or 0
    local right_r = (not rtl) and U.clamp(0, pl_px / state.width, 0.45) or 0

    local last = mstate.last_margins
    if math.abs(top_r - last.top) > 0.0005 then
        last.top = top_r
        mp.set_property_number('video-margin-ratio-top', top_r)
    end
    if math.abs(bot_r - last.bottom) > 0.0005 then
        last.bottom = bot_r
        mp.set_property_number('video-margin-ratio-bottom', bot_r)
    end
    if math.abs(left_r - (last.left or 0)) > 0.0005 then
        last.left = left_r
        mp.set_property_number('video-margin-ratio-left', left_r)
    end
    if math.abs(right_r - last.right) > 0.0005 then
        last.right = right_r
        mp.set_property_number('video-margin-ratio-right', right_r)
    end
end

function MPC.has_open_overlay()
    local mstate = MState.get()
    return (mstate.open_top_menu ~= nil) or (mstate.ctx_menu ~= nil) or (mstate.active_dialog ~= nil)
end

function MPC.set_status_msg(msg, duration_ms)
    local mstate = MState.get()
    local clean = tostring(msg or '')
    clean = clean:gsub('^[\226\240][\128-\191]+%s*', '')
    clean = clean:gsub('^[\226\240][\128-\191]+%s*', '')
    clean = U.trim(clean)
    if clean ~= '' then
        MA.set_status(mstate, clean, duration_ms or 2200)
    end
end

-- Update instant edge-hover flags (ZERO fade animation!)
local function update_edge_hover(x, y, state, mstate, actions)
    if not MPC.uses_edge_hover(state, mstate) then
        stop_hover_timers()
        mstate.top_hover_vis = true
        mstate.bot_hover_vis = true
        mstate.pl_hover_vis = true
        return false
    end

    local sc = T.get_scale(state)
    local top_zone = math.floor(T.M.menubar_h * sc) + math.floor(4 * sc)
    local bot_zone = math.max(math.floor(24 * sc), MPC.get_bottom_chrome_h(state))
    local delay_s = math.max(0, (tonumber(mstate.fs_hide_delay_ms) or 0) / 1000.0)
    local move_mode = (mstate.fs_hover_mode == 'move')

    local want_top = (mstate.open_top_menu ~= nil)
        or (mstate.show_menu and mstate.mouse_inside and (move_mode or y <= top_zone))
    local want_bot = state.seeking or state.vol_dragging
        or (mstate.mouse_inside and (move_mode or y >= (state.height - bot_zone)))
    local rtl = MI.is_rtl(mstate)
    local want_pl = (not mstate.hide_fs_panels)
        or (mstate.show_playlist and mstate.mouse_inside and ((rtl and x <= math.floor(20 * sc) or (not rtl and x >= state.width - math.floor(20 * sc)))
            or (mstate.playlist_rect and U.in_rect(x, y, mstate.playlist_rect))))

    local changed = false
    if want_top then
        top_hide_timer = kill_timer(top_hide_timer)
        if not mstate.top_hover_vis then mstate.top_hover_vis = true; changed = true end
    elseif mstate.top_hover_vis then
        if delay_s <= 0 then
            top_hide_timer = kill_timer(top_hide_timer)
            mstate.top_hover_vis = false; changed = true
        elseif not top_hide_timer then
            top_hide_timer = mp.add_timeout(delay_s, function()
                top_hide_timer = nil
                mstate.top_hover_vis = false
                actions.request_render()
            end)
        end
    end

    if want_bot then
        bot_hide_timer = kill_timer(bot_hide_timer)
        if not mstate.bot_hover_vis then mstate.bot_hover_vis = true; changed = true end
    elseif mstate.bot_hover_vis then
        if delay_s <= 0 then
            bot_hide_timer = kill_timer(bot_hide_timer)
            mstate.bot_hover_vis = false; changed = true
        elseif not bot_hide_timer then
            bot_hide_timer = mp.add_timeout(delay_s, function()
                bot_hide_timer = nil
                mstate.bot_hover_vis = false
                actions.request_render()
            end)
        end
    end

    if want_pl ~= mstate.pl_hover_vis then
        mstate.pl_hover_vis = want_pl
        changed = true
    end

    return changed
end

function MPC.on_mouse_leave(state, actions)
    local mstate = MState.get()
    mstate.mouse_inside = false
    clear_tooltip(mstate)
    if MPC.uses_edge_hover(state, mstate) and not MPC.has_open_overlay() and not state.seeking and not state.vol_dragging then
        stop_hover_timers()
        mstate.top_hover_vis = false
        mstate.bot_hover_vis = false
        mstate.pl_hover_vis = (mstate.hide_fs_panels == false)
        if state.has_thumbnail then
            mp.commandv('script-message-to', 'thumbfast', 'clear')
            state.has_thumbnail = false
            state.last_thumb_sec = nil
        end
        actions.request_render()
    end
end

local function remove_keybinds(mstate)
    for _, bn in ipairs(mstate.active_keybinds or {}) do
        mp.remove_key_binding(bn)
    end
    mstate.active_keybinds = {}
end

local function register_keybinds(state, mstate, actions)
    remove_keybinds(mstate)
    local function bind(key, id, fn, flags)
        local bn = 'mpc_kb_' .. id
        mp.add_forced_key_binding(key, bn, fn, flags)
        mstate.active_keybinds[#mstate.active_keybinds + 1] = bn
    end

    bind('Ctrl+0', 'toggle_menu', function() mstate.show_menu = not mstate.show_menu; MState.save_ui(); actions.request_render() end)
    bind('Ctrl+1', 'toggle_seek', function() mstate.show_seekbar = not mstate.show_seekbar; MState.save_ui(); actions.request_render() end)
    bind('Ctrl+2', 'toggle_ctrl', function() mstate.show_controls = not mstate.show_controls; MState.save_ui(); actions.request_render() end)
    bind('Ctrl+3', 'toggle_info', function() mstate.show_info = not mstate.show_info; MState.save_ui(); actions.request_render() end)
    bind('Ctrl+4', 'toggle_stats', function() mstate.show_stats = not mstate.show_stats; MState.save_ui(); ensure_stats_timer(mstate, actions); actions.request_render() end)
    bind('Ctrl+5', 'toggle_status', function() mstate.show_status = not mstate.show_status; MState.save_ui(); actions.request_render() end)
    bind('Ctrl+7', 'toggle_pl', function()
        mstate.show_playlist = not mstate.show_playlist
        mstate.pl_pinned = mstate.show_playlist
        mstate.pl_hover_vis = mstate.show_playlist
        MState.save_ui()
        actions.request_render()
    end)
    bind('Ctrl+q', 'quick_open', function() MA.open_file_picker(mstate, state, actions) end)
    bind('Ctrl+o', 'open_url',   function() actions.open_stream_dialog() end)
    bind('Ctrl+c', 'close_file', function() MA.close_file(mstate, state, actions) end)
    bind('Ctrl+g', 'goto',       function() if not state.idle then Dialogs.open('goto', state, mstate, actions) end end)
    bind('Ctrl+l', 'load_sub',   function() MA.open_subtitle_picker(mstate, state, actions) end)
    bind('Ctrl+r', 'reset_rate', function()
        mp.set_property_number('speed', 1.0)
        MA.set_status(mstate, MI.t(mstate, 'msg_rate') .. ': 1.00x', 1500)
        actions.request_render()
    end)
    bind('Ctrl+UP',   'rate_up', function() MA.adjust_rate(math.max(0.01, (tonumber(mstate.speed_step) or 10) / 100.0), mstate, actions) end, {repeatable = true})
    bind('Ctrl+DOWN', 'rate_dn', function() MA.adjust_rate(-math.max(0.01, (tonumber(mstate.speed_step) or 10) / 100.0), mstate, actions) end, {repeatable = true})
    bind('Ctrl+Alt+RIGHT', 'fstep_f', function() mp.command('frame-step') end, {repeatable = true})
    bind('Ctrl+Alt+LEFT',  'fstep_b', function() mp.command('frame-back-step') end, {repeatable = true})
    bind('Alt+i', 'save_img',  function() MA.save_image_dialog(mstate, state, actions) end)
    bind('Alt+x', 'exit_app',  function() mp.command('quit') end)
    bind('F11',   'fs_toggle', function() mp.command('cycle fullscreen') end)
    bind('Shift+F10', 'props', function() if not state.idle then Dialogs.open('properties', state, mstate, actions) end end)
    bind('o', 'options_l', function() Dialogs.open('options', state, mstate, actions) end)
    bind('O', 'options_u', function() Dialogs.open('options', state, mstate, actions) end)
    bind('.', 'stop_pb', function() MA.stop_playback(mstate, state, actions) end)
    bind('ESC', 'esc_dismiss', function()
        if mstate.opt_dropdown then
            mstate.opt_dropdown = nil
            actions.request_render()
        elseif mstate.active_dialog then
            Dialogs.close(mstate, actions)
        elseif mstate.open_top_menu or mstate.ctx_menu then
            MState.close_menus()
            actions.request_render()
        elseif state.fullscreen then
            mp.set_property_bool('fullscreen', false)
        end
    end)
end

function MPC.on_activate(state, actions)
    local mstate = MState.get()
    mstate.active = true
    mstate.stopped = false
    mstate.top_hover_vis = not MPC.uses_edge_hover(state, mstate)
    mstate.bot_hover_vis = not MPC.uses_edge_hover(state, mstate)
    mstate.pl_hover_vis = not (state.fullscreen and mstate.hide_fs_panels ~= false)
    MState.close_menus()
    register_keybinds(state, mstate, actions)
    MA.apply_all_settings(mstate, state)
    if mstate.launch_fullscreen and not state.fullscreen then
        mp.set_property_bool('fullscreen', true)
    end
    MPC.update_margins(state)
    ensure_stats_timer(mstate, actions)
    state.target_vis = 1.0
    state.vis = 1.0
end

function MPC.on_deactivate(state, actions)
    local mstate = MState.get()
    mstate.active = false
    stop_stats_timer()
    stop_hover_timers()
    clear_tooltip(mstate)
    if Menus.cancel_submenu_close then Menus.cancel_submenu_close() end
    remove_keybinds(mstate)
    Dialogs.close(mstate, actions)
    MState.close_menus()
    clear_margins(mstate)
    if actions and actions.clear_overlay_thumb then
        actions.clear_overlay_thumb(44)
        actions.clear_overlay_thumb(45)
    end
    if state.has_thumbnail then
        mp.commandv('script-message-to', 'thumbfast', 'clear')
        state.has_thumbnail = false
        state.last_thumb_sec = nil
    end
end

function MPC.on_shutdown()
    local mstate = MState.get()
    if mstate.active and mstate.remember_panscan then
        mstate.saved_zoom = mp.get_property_number('video-zoom', 0) or 0
        mstate.saved_pan_x = mp.get_property_number('video-pan-x', 0) or 0
        mstate.saved_pan_y = mp.get_property_number('video-pan-y', 0) or 0
        MState.save_ui()
    end
    stop_stats_timer()
    stop_hover_timers()
    clear_tooltip(mstate)
    if Menus.cancel_submenu_close then Menus.cancel_submenu_close() end
    clear_margins(mstate)
end

function MPC.on_file_loaded(state, actions)
    local mstate = MState.get()
    mstate.stopped = false
    local p = state.file_path or mp.get_property('path') or ''
    if p ~= '' then
        local title = state.media_title or ''
        if title == '' and not p:find('://') then
            local _, fn = U.split_path(p)
            title = fn or p
        end
        MState.add_recent(p, title)
    end
    if mstate.remember_panscan then
        mp.set_property_number('video-zoom', tonumber(mstate.saved_zoom) or 0)
        mp.set_property_number('video-pan-x', tonumber(mstate.saved_pan_x) or 0)
        mp.set_property_number('video-pan-y', tonumber(mstate.saved_pan_y) or 0)
    end
    MA.apply_pending_favorite(mstate)
    MA.apply_all_settings(mstate, state)
end

function MPC.sync_after_playback(mode)
    local mstate = MState.get()
    if mode == 'nothing' or mode == 'repeat' or mode == 'exit_fs' or mode == 'exit' then
        if mstate.after_playback ~= mode then
            mstate.after_playback = mode
            MState.save_ui()
        end
    end
end

function MPC.on_eof_reached(state, actions)
    local mstate = MState.get()
    if mstate.exit_fs_on_eof and state.fullscreen then
        mp.set_property_bool('fullscreen', false)
    end
end

function MPC.on_eof(ev, state, actions)
    if not ev or ev.reason ~= 'eof' then return end
    local mstate = MState.get()
    if mstate.exit_fs_on_eof and state.fullscreen then
        mp.set_property_bool('fullscreen', false)
    end
    local act = mstate.after_playback or 'nothing'
    if act == 'next_file' then
        if not state.is_standalone_video and state.episodes and #state.episodes > 1 and state.current_ep_index < #state.episodes then
            actions.navigate_episode(1)
        end
    end
end

function MPC.on_pause_changed(paused, state)
    local mstate = MState.get()
    if not paused then mstate.stopped = false end
    if mstate.ontop_mode == 'while_playing' then MA.apply_ontop_mode(mstate) end
end

function MPC.on_fullscreen_changed(fs, state)
    local mstate = MState.get()
    stop_hover_timers()
    if MPC.uses_edge_hover(state, mstate) then
        mstate.top_hover_vis = false
        mstate.bot_hover_vis = false
        mstate.pl_hover_vis = (mstate.hide_fs_panels == false) or mstate.pl_pinned
    else
        mstate.top_hover_vis = true
        mstate.bot_hover_vis = true
        mstate.pl_hover_vis = true
    end
    if not mstate.show_playlist then
        mstate.pl_pinned = false
    end
    MPC.update_margins(state)
end

local function sync_tooltip_dwell(mstate, actions)
    local cand = mstate.tooltip_candidate
    local cand_key = cand and cand.key or nil
    if cand_key == nil then
        tooltip_timer = kill_timer(tooltip_timer)
        tooltip_armed_key = nil
        mstate.tooltip_visible = nil
        return
    end
    if cand_key ~= tooltip_armed_key then
        tooltip_timer = kill_timer(tooltip_timer)
        mstate.tooltip_visible = nil
        tooltip_armed_key = cand_key
        local snap = {
            key = cand.key,
            title = cand.title,
            lines = cand.lines,
            text = cand.text,
            x = cand.x,
            y = cand.y,
            align_right = cand.align_right,
        }
        tooltip_timer = mp.add_timeout(0.65, function()
            tooltip_timer = nil
            if mstate.tooltip_candidate and mstate.tooltip_candidate.key == snap.key then
                mstate.tooltip_visible = {
                    key = mstate.tooltip_candidate.key,
                    title = mstate.tooltip_candidate.title,
                    lines = mstate.tooltip_candidate.lines,
                    text = mstate.tooltip_candidate.text,
                    x = mstate.tooltip_candidate.x,
                    y = mstate.tooltip_candidate.y,
                    align_right = mstate.tooltip_candidate.align_right,
                }
                actions.request_render()
            end
        end)
    elseif mstate.tooltip_visible and mstate.tooltip_visible.key == cand_key then
        mstate.tooltip_visible.title = cand.title
        mstate.tooltip_visible.lines = cand.lines
        mstate.tooltip_visible.text = cand.text
        mstate.tooltip_visible.x = cand.x
        mstate.tooltip_visible.y = cand.y
        mstate.tooltip_visible.align_right = cand.align_right
    end
end

local function render_tooltip(ass, state, mstate)
    local tt = mstate.tooltip_visible
    if not tt then return end
    local lines = (type(tt.lines) == 'table' and #tt.lines > 0) and tt.lines or nil
    if not lines and (not tt.text or tt.text == '') then return end

    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local fs = T.M.tooltip_font * sc
    local pad_x = math.floor(T.M.tooltip_pad_x * sc)
    local pad_y = math.floor(T.M.tooltip_pad_y * sc)

    if not tt.title and (not lines or #lines <= 1) then
        local txt = lines and lines[1] or tt.text
        local tw = MUI.estimate_text_width(txt, fs, false)
        local bw = tw + pad_x * 2
        local bh = math.floor(fs * T.font_scale + pad_y * 2)
        local ax = tt.align_right and (tt.x - bw) or tt.x
        ax = math.floor(U.clamp(4, ax, state.width - bw - 4))
        local by = math.floor(tt.y)
        local ay = math.max(4, by - bh)

        MUI.draw_rect(ass, ax, ay, ax + bw, ay + bh, {
            color = T.C.tooltip_bg, opacity = 0.98, border = 1, border_color = T.C.tooltip_border,
        })
        MUI.draw_text(ass, ax + bw / 2, ay + bh / 2, 5, U.ass_escape(MI.bidi(mstate, txt)), {
            size = fs, color = T.C.text_bright,
        })
        return
    end

    -- Multi-line rich tooltip (Video / Audio stream details)
    lines = lines or {tt.text}
    local mp_x = math.floor(10 * sc)
    local mp_y = math.floor(7 * sc)
    local line_h = math.floor(fs * T.font_scale + 4 * sc)
    local title_h = tt.title and (line_h + math.floor(5 * sc)) or 0
    local max_w = 0
    if tt.title then
        max_w = math.max(max_w, MUI.estimate_text_width(tt.title, fs * 1.04, true))
    end
    for _, ln in ipairs(lines) do
        max_w = math.max(max_w, MUI.estimate_text_width(ln, fs, false))
    end
    local bw = max_w + mp_x * 2
    local bh = mp_y * 2 + title_h + #lines * line_h
    local ax = tt.align_right and (tt.x - bw) or tt.x
    ax = math.floor(U.clamp(4, ax, state.width - bw - 4))
    local by = math.floor(tt.y)
    local ay = math.max(4, by - bh)

    MUI.draw_rect(ass, ax, ay, ax + bw, ay + bh, {
        color = T.C.tooltip_bg, opacity = 0.98, border = 1, border_color = T.C.tooltip_border,
    })

    local cy = ay + mp_y
    local tx = rtl and (ax + bw - mp_x) or (ax + mp_x)
    local align = rtl and 6 or 4
    if tt.title then
        MUI.draw_text(ass, tx, cy + math.floor(line_h / 2), align, U.ass_escape(MI.bidi(mstate, tt.title)), {
            size = fs * 1.04, bold = true, color = T.C.text_bright,
        })
        local div_y = cy + line_h + math.floor(1 * sc)
        MUI.draw_line(ass, ax + mp_x, div_y, ax + bw - mp_x, div_y, '424242', 1.0, 1)
        cy = cy + title_h
    end
    for _, ln in ipairs(lines) do
        MUI.draw_text(ass, tx, cy + math.floor(line_h / 2), align, U.ass_escape(MI.bidi(mstate, ln)), {
            size = fs, color = T.C.text,
        })
        cy = cy + line_h
    end
end

local function render_skip_pill(ass, state, mstate, actions)
    local seg = state.active_skip_segment
    local slider_active = state.has_thumbnail or state.seeking
    if mstate.show_skip_button == false or not seg or slider_active
        or mstate.active_dialog or mstate.open_top_menu or mstate.ctx_menu then
        if actions.clear_overlay_thumb then actions.clear_overlay_thumb(45) end
        return
    end

    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local pl_w = (mstate.playlist_rect and (mstate.playlist_rect.bx - mstate.playlist_rect.ax) or 0)
    local side_pad = math.floor(16 * sc) + pl_w
    -- FIXED bottom anchor safely above full bottom chrome so instant OSD hover never shifts the pill!
    local fixed_bot_chrome = MPC.get_bottom_chrome_h(state)
    local bot_anchor = state.height - fixed_bot_chrome - math.floor(18 * sc)
    local stripe_w = math.max(3, math.floor(3 * sc))
    local has_next = state.episodes and #state.episodes > 1 and state.current_ep_index < #state.episodes

    if seg.is_next_ep and has_next and actions.get_episode_thumb and actions.set_overlay_thumb then
        local next_idx = state.current_ep_index + 1
        local next_ep = state.episodes[next_idx]
        local thumb_path, tw_src, th_src = actions.get_episode_thumb(next_ep, next_idx)
        if thumb_path then
            local pad = math.floor(7 * sc)
            local dw = math.floor(108 * sc)
            local dh = math.floor(60 * sc)
            local next_title = (next_ep and (next_ep.clean_title or next_ep.title)) or ('Episode ' .. next_idx)
            local tw_box = math.min(math.floor(210 * sc), math.max(math.floor(124 * sc), MUI.estimate_text_width(next_title, 11.5 * sc, true) + math.floor(14 * sc)))
            local pw = pad + dw + math.floor(10 * sc) + tw_box + pad + stripe_w
            local ph = dh + pad * 2
            local px = rtl and side_pad or (state.width - side_pad - pw)
            local py = bot_anchor - ph
            local rect = {ax = px, ay = py, bx = px + pw, by = py + ph}
            local hov = U.in_rect(state.mouse_x, state.mouse_y, rect)

            MUI.draw_rect(ass, rect.ax, rect.ay, rect.bx, rect.by, {
                color = hov and '2B2B2B' or '1F1F1F',
                opacity = 0.96, border = 1,
                border_color = hov and T.C.accent or '484848', border_opacity = 1.0,
            })
            local s_ax = rtl and (rect.bx - stripe_w) or rect.ax
            MUI.draw_rect(ass, s_ax, rect.ay, s_ax + stripe_w, rect.by, {
                color = T.C.accent, opacity = 1.0,
            })

            local thumb_x = rtl and (rect.bx - stripe_w - pad - dw) or (px + stripe_w + pad)
            actions.set_overlay_thumb(45, thumb_x, py + pad, thumb_path, tw_src, th_src, dw, dh)
            if rtl then
                local tx = thumb_x - math.floor(10 * sc)
                MUI.draw_text(ass, tx, py + pad + math.floor(16 * sc), 6, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'next_episode'))), {
                    size = 10.5 * sc, bold = true, color = T.C.accent,
                })
                MUI.draw_text(ass, tx, py + pad + math.floor(39 * sc), 6, U.ass_escape(MI.bidi(mstate, next_title)), {
                    size = 11.5 * sc, bold = true, color = T.C.text_bright,
                    clip = string.format('\\clip(%d,%d,%d,%d)', rect.ax + pad, py + pad, tx, rect.by - pad),
                })
            else
                local tx = thumb_x + dw + math.floor(10 * sc)
                MUI.draw_text(ass, tx, py + pad + math.floor(16 * sc), 4, U.ass_escape(MI.t(mstate, 'next_episode')), {
                    size = 10.5 * sc, bold = true, color = T.C.accent,
                })
                MUI.draw_text(ass, tx, py + pad + math.floor(39 * sc), 4, U.ass_escape(MI.bidi(mstate, next_title)), {
                    size = 11.5 * sc, bold = true, color = T.C.text_bright,
                    clip = string.format('\\clip(%d,%d,%d,%d)', tx, py + pad, rect.bx - pad, rect.by - pad),
                })
            end
            actions.register_hitbox(rect, function()
                if actions.clear_overlay_thumb then actions.clear_overlay_thumb(45) end
                if actions.skip_current_segment then actions.skip_current_segment() end
            end)
            return
        end
    end

    if actions.clear_overlay_thumb then actions.clear_overlay_thumb(45) end
    local label = seg.is_next_ep
        and MI.t(mstate, 'next_episode')
        or (MI.t(mstate, 'skip_prefix') .. ' ' .. tostring(seg.category or ''))
    local fs = 11.5 * sc
    local k_hint = MI.t(mstate, 'skip_enter_hint')
    local k_fs = 9.5 * sc
    local k_w = MUI.estimate_text_width(k_hint, k_fs, false) + math.floor(10 * sc)
    local k_h = math.floor(18 * sc)
    local icon_sz = math.floor(12 * sc)
    local pad_x = math.floor(12 * sc)
    local gap = math.floor(8 * sc)
    local pw = stripe_w + pad_x + MUI.estimate_text_width(label, fs, true) + gap + icon_sz + gap + k_w + pad_x
    local ph = math.floor(34 * sc)
    local px = rtl and side_pad or (state.width - side_pad - pw)
    local py = bot_anchor - ph
    local rect = {ax = px, ay = py, bx = px + pw, by = py + ph}
    local hov = U.in_rect(state.mouse_x, state.mouse_y, rect)

    MUI.draw_rect(ass, rect.ax, rect.ay, rect.bx, rect.by, {
        color = hov and '2B2B2B' or '1F1F1F',
        opacity = 0.96, border = 1,
        border_color = hov and T.C.accent or '484848', border_opacity = 1.0,
    })
    local s_ax = rtl and (rect.bx - stripe_w) or rect.ax
    MUI.draw_rect(ass, s_ax, rect.ay, s_ax + stripe_w, rect.by, {
        color = T.C.accent, opacity = 1.0,
    })

    local cy = (rect.ay + rect.by) / 2
    if rtl then
        local kx1 = rect.ax + pad_x
        local kx2 = kx1 + k_w
        MUI.draw_rect(ass, kx1, cy - k_h / 2, kx2, cy + k_h / 2, {
            color = T.C.seek_bg, opacity = 1.0, border = 1, border_color = '484848',
        })
        MUI.draw_text(ass, (kx1 + kx2) / 2, cy, 5, k_hint, {size = k_fs, color = T.C.text_muted})
        local icx = kx2 + gap + math.floor(icon_sz / 2)
        MUI.draw_icon(ass, 'next', icx, cy, icon_sz, T.C.accent, 1.0)
        MUI.draw_text(ass, rect.bx - stripe_w - pad_x, cy, 6, U.ass_escape(MI.bidi(mstate, label)), {
            size = fs, bold = true, color = T.C.text_bright,
        })
    else
        local kx2 = rect.bx - pad_x
        local kx1 = kx2 - k_w
        MUI.draw_rect(ass, kx1, cy - k_h / 2, kx2, cy + k_h / 2, {
            color = T.C.seek_bg, opacity = 1.0, border = 1, border_color = '484848',
        })
        MUI.draw_text(ass, (kx1 + kx2) / 2, cy, 5, k_hint, {size = k_fs, color = T.C.text_muted})
        local icx = kx1 - gap - math.floor(icon_sz / 2)
        MUI.draw_icon(ass, 'next', icx, cy, icon_sz, T.C.accent, 1.0)
        MUI.draw_text(ass, rect.ax + stripe_w + pad_x, cy, 4, U.ass_escape(MI.bidi(mstate, label)), {
            size = fs, bold = true, color = T.C.text_bright,
        })
    end
    actions.register_hitbox(rect, function()
        if actions.skip_current_segment then actions.skip_current_segment() end
    end)
end

function MPC.render(ass, state, actions)
    local mstate = MState.get()
    mstate.tooltip_candidate = nil
    mstate.logo_overlay_claimed_by_options = false
    ensure_stats_timer(mstate, actions)
    MPC.update_margins(state)

    local sc = T.get_scale(state)
    local w, h = state.width, state.height
    local edge_mode = MPC.uses_edge_hover(state, mstate)
    local show_bot = (not edge_mode) or (mstate.bot_hover_vis == true) or state.seeking or state.vol_dragging

    -- Top Menu Bar (instant show/hide) — show title only when bottom status bar is hidden
    local top_vis = Menubar.is_visible(state, mstate)
    local bot_status_vis = show_bot and (mstate.show_status == true)
    local top_h = Menubar.render(ass, state, mstate, actions, {show_title = top_vis and (not bot_status_vis)})

    -- Bottom Chrome Stack (instant show/hide, zero fade!)
    local cur_y = h
    if show_bot then
        if mstate.show_status then
            local sh = math.floor(T.M.statusbar_h * sc)
            Statusbar.render(ass, state, mstate, actions, cur_y - sh, {show_title = bot_status_vis})
            cur_y = cur_y - sh
        end
        if mstate.show_controls then
            local ch = Controls.get_height(state, mstate)
            Controls.render(ass, state, mstate, actions, cur_y - ch)
            cur_y = cur_y - ch
        end
        if mstate.show_seekbar then
            local skh = Seekbar.get_height(state, mstate)
            Seekbar.render(ass, state, mstate, actions, cur_y - skh)
            cur_y = cur_y - skh
        elseif state.has_thumbnail then
            mp.commandv('script-message-to', 'thumbfast', 'clear')
            state.has_thumbnail = false
            state.last_thumb_sec = nil
        end
        if mstate.show_stats then
            local sth = math.floor(T.M.stats_panel_h * sc)
            Panels.render_stats(ass, state, mstate, cur_y - sth, 1.0)
            cur_y = cur_y - sth
        end
        if mstate.show_info then
            local ih = math.floor(T.M.info_panel_h * sc)
            Panels.render_info(ass, state, mstate, cur_y - ih, 1.0)
            cur_y = cur_y - ih
        end
    else
        state.slider_rect = nil
        state.vol_rect = nil
        if state.has_thumbnail then
            mp.commandv('script-message-to', 'thumbfast', 'clear')
            state.has_thumbnail = false
            state.last_thumb_sec = nil
        end
    end

    -- Docked Playlist panel
    local show_pl = mstate.show_playlist and ((not state.fullscreen) or (mstate.hide_fs_panels == false) or mstate.pl_hover_vis or mstate.pl_pinned)
    if show_pl then
        Panels.render_playlist(ass, state, mstate, actions, top_h, cur_y, 1.0)
    else
        mstate.playlist_rect = nil
    end

    -- Floating Dialogs (including full Options dialog)
    Dialogs.render(ass, state, mstate, actions)

    -- Shared iosd popups when triggered from MPC (stream_dialog, shortcuts)
    if state.active_popup then
        SharedMenus.render(ass, state, actions)
    end

    -- Cascading Top Menus / Right-Click Context Menu
    Menus.render(ass, state, mstate, actions)

    -- Custom Idle Logo / Backdrop image (overlay ID 44, cleared whenever menus/dialogs/video active)
    if mstate.logo_overlay_claimed_by_options then
        -- Owned by Options -> Player -> Logo preview this frame
    elseif state.idle and mstate.logo_mode == 'external' and (mstate.logo_external_path or '') ~= ''
        and not mstate.active_dialog and not state.active_popup
        and not mstate.open_top_menu and not mstate.ctx_menu then
        local rtl = MI.is_rtl(mstate)
        local pl_w = (mstate.playlist_rect and (mstate.playlist_rect.bx - mstate.playlist_rect.ax) or 0)
        local vp_ax = rtl and pl_w or 0
        local vp_bx = rtl and w or (w - pl_w)
        local vp_ay = top_h
        local vp_by = cur_y
        local vp_w = vp_bx - vp_ax
        local vp_h = vp_by - vp_ay
        local cache = MA.prepare_logo_image(mstate.logo_external_path, mstate, actions)
        if cache and cache.bgra and not cache.loading and not cache.failed
            and cache.w > 0 and cache.h > 0 and vp_w >= 40 and vp_h >= 40 and actions.set_overlay_thumb then
            local dw, dh
            if mstate.logo_fit == 'fill' then
                dw, dh = vp_w, vp_h
            else
                local frac = (mstate.logo_fit == 'fit') and 0.96 or 0.60
                local sc_img = math.min((vp_w * frac) / cache.w, (vp_h * frac) / cache.h)
                dw = math.max(2, math.floor(cache.w * sc_img))
                dh = math.max(2, math.floor(cache.h * sc_img))
            end
            local dx = vp_ax + math.floor((vp_w - dw) / 2)
            local dy = vp_ay + math.floor((vp_h - dh) / 2)
            actions.set_overlay_thumb(44, dx, dy, cache.bgra, cache.w, cache.h, dw, dh)
        elseif actions.clear_overlay_thumb then
            actions.clear_overlay_thumb(44)
        end
    elseif actions.clear_overlay_thumb then
        actions.clear_overlay_thumb(44)
    end

    -- Smart Skip Intro / Outro / Next Episode Pill (fixed Y above full bottom chrome)
    render_skip_pill(ass, state, mstate, actions)

    -- Tooltip dwell promotion & topmost draw (never pops instantaneously!)
    if not mstate.open_top_menu and not mstate.ctx_menu then
        sync_tooltip_dwell(mstate, actions)
        render_tooltip(ass, state, mstate)
    else
        clear_tooltip(mstate)
    end
end

function MPC.on_mouse_move(m, state, actions)
    local mstate = MState.get()
    mstate.mouse_inside = true
    if mstate.opt_slider_drag then
        Options.update_slider_drag(state, mstate, actions)
        return true
    end
    if mstate.color_drag then
        Dialogs.update_color_drag(state, mstate, actions)
        return true
    end
    local edge_changed = update_edge_hover(m.x, m.y, state, mstate, actions)
    if mstate.open_top_menu and mstate.menubar_rect and U.in_rect(m.x, m.y, mstate.menubar_rect) then
        for id, r in pairs(mstate.top_menu_anchors) do
            if U.in_rect(m.x, m.y, r) and mstate.open_top_menu ~= id then
                mstate.open_top_menu = id
                mstate.submenu_path = {}
                actions.request_render()
                return true
            end
        end
    end
    if edge_changed or mstate.open_top_menu or mstate.ctx_menu or mstate.active_dialog
        or mstate.top_hover_vis or mstate.bot_hover_vis then
        actions.request_render()
        return true
    end
    return false
end

function MPC.execute_mouse_action(action_id, state, actions, is_wheel_up)
    local mstate = MState.get()
    if not action_id or action_id == 'none' then return false end
    local vstep = math.max(1, tonumber(mstate.vol_step) or 5)
    local sstep = math.max(0.01, (tonumber(mstate.speed_step) or 10) / 100.0)
    local js = math.max(0.5, (tonumber(mstate.jump_small_ms) or 1000) / 1000.0)
    local jm = math.max(1.0, (tonumber(mstate.jump_medium_ms) or 5000) / 1000.0)
    local jl = math.max(5.0, (tonumber(mstate.jump_large_ms) or 20000) / 1000.0)

    if action_id == 'play_pause' then
        if mstate.stopped then mstate.stopped = false; mp.set_property_bool('pause', false)
        else mp.command('cycle pause') end
    elseif action_id == 'fullscreen' then mp.command('cycle fullscreen')
    elseif action_id == 'menu' then MPC.open_context_menu(state.mouse_x, state.mouse_y, state, actions)
    elseif action_id == 'mute' then mp.command('cycle mute')
    elseif action_id == 'vol_up' then mp.commandv('no-osd', 'add', 'volume', vstep)
    elseif action_id == 'vol_down' then mp.commandv('no-osd', 'add', 'volume', -vstep)
    elseif action_id == 'seek_small_f' then mp.commandv('seek', js, 'relative')
    elseif action_id == 'seek_small_b' then mp.commandv('seek', -js, 'relative')
    elseif action_id == 'seek_med_f' then mp.commandv('seek', jm, 'relative')
    elseif action_id == 'seek_med_b' then mp.commandv('seek', -jm, 'relative')
    elseif action_id == 'seek_large_f' then mp.commandv('seek', jl, 'relative')
    elseif action_id == 'seek_large_b' then mp.commandv('seek', -jl, 'relative')
    elseif action_id == 'zoom_in' then mp.command('add video-zoom 0.05')
    elseif action_id == 'zoom_out' then mp.command('add video-zoom -0.05')
    elseif action_id == 'rate_up' then MA.adjust_rate(sstep, mstate, actions)
    elseif action_id == 'rate_dn' then MA.adjust_rate(-sstep, mstate, actions)
    elseif action_id == 'volume' then mp.commandv('no-osd', 'add', 'volume', is_wheel_up and vstep or -vstep)
    elseif action_id == 'seek_small' then mp.commandv('seek', is_wheel_up and js or -js, 'relative')
    elseif action_id == 'seek_med' then mp.commandv('seek', is_wheel_up and jm or -jm, 'relative')
    elseif action_id == 'seek_large' then mp.commandv('seek', is_wheel_up and jl or -jl, 'relative')
    elseif action_id == 'zoom' then mp.commandv('add', 'video-zoom', is_wheel_up and 0.05 or -0.05)
    else return false end
    return true
end

function MPC.handle_mouse_event(ev_kind, state, actions)
    local mstate = MState.get()
    if ev_kind == 'click' then
        return MPC.execute_mouse_action(mstate.mouse_click, state, actions)
    elseif ev_kind == 'dblclick' then
        return MPC.execute_mouse_action(mstate.mouse_dblclick, state, actions)
    elseif ev_kind == 'rightclick' then
        return MPC.execute_mouse_action(mstate.mouse_rightclick, state, actions)
    elseif ev_kind == 'middleclick' then
        return MPC.execute_mouse_action(mstate.mouse_middleclick, state, actions)
    elseif ev_kind == 'wheel_up' then
        return MPC.execute_mouse_action(mstate.mouse_wheel, state, actions, true)
    elseif ev_kind == 'wheel_down' then
        return MPC.execute_mouse_action(mstate.mouse_wheel, state, actions, false)
    elseif ev_kind == 'ctrl_wheel_up' then
        return MPC.execute_mouse_action(mstate.mouse_ctrl_wheel, state, actions, true)
    elseif ev_kind == 'ctrl_wheel_down' then
        return MPC.execute_mouse_action(mstate.mouse_ctrl_wheel, state, actions, false)
    end
    return false
end

function MPC.handle_left_down(state, actions, hitboxes)
    local mstate = MState.get()
    clear_tooltip(mstate)
    local mx, my = state.mouse_x, state.mouse_y

    if mstate.open_top_menu or mstate.ctx_menu then
        local in_menu = false
        for _, mr in ipairs(mstate.menu_rects or {}) do
            if U.in_rect(mx, my, mr) then in_menu = true; break end
        end
        local in_menubar = mstate.menubar_rect and U.in_rect(mx, my, mstate.menubar_rect)
        if in_menu or in_menubar then
            for i = #hitboxes, 1, -1 do
                if U.in_rect(mx, my, hitboxes[i].rect) then hitboxes[i].on_click(); return true end
            end
            return true
        end
        MState.close_menus()
        actions.request_render()
        return true
    end

    if mstate.active_dialog then
        -- Active dropdown overlay captures clicks first!
        if mstate.opt_dropdown and mstate.opt_dropdown.popup_rect then
            if U.in_rect(mx, my, mstate.opt_dropdown.popup_rect) then
                for i = #hitboxes, 1, -1 do
                    if U.in_rect(mx, my, hitboxes[i].rect) then hitboxes[i].on_click(); return true end
                end
                return true
            else
                mstate.opt_dropdown = nil
                actions.request_render()
                return true
            end
        end
        if mstate.dialog_rect and U.in_rect(mx, my, mstate.dialog_rect) then
            for i = #hitboxes, 1, -1 do
                if U.in_rect(mx, my, hitboxes[i].rect) then hitboxes[i].on_click(); return true end
            end
            return true
        end
        if mstate.active_dialog ~= 'color_controls' then return true end
    end

    return false
end

function MPC.handle_left_up(state, actions)
    local mstate = MState.get()
    if mstate.opt_slider_drag then mstate.opt_slider_drag = nil; return true end
    if mstate.color_drag then mstate.color_drag = nil; return true end
    return false
end

function MPC.open_context_menu(x, y, state, actions)
    local mstate = MState.get()
    clear_tooltip(mstate)
    mstate.open_top_menu = nil
    mstate.submenu_path = {}
    mstate.ctx_menu = {x = x, y = y}
    actions.request_render()
end

function MPC.handle_wheel(delta, state, actions)
    local mstate = MState.get()
    clear_tooltip(mstate)
    local sc = T.get_scale(state)
    local mx, my = state.mouse_x, state.mouse_y
    if mstate.active_dialog == 'options' and mstate.dialog_rect and U.in_rect(mx, my, mstate.dialog_rect) then
        return Options.handle_wheel(delta, state, mstate, actions)
    end
    if mstate.active_dialog == 'properties' and mstate.props_rect and U.in_rect(mx, my, mstate.props_rect) then
        mstate.props_scroll_y = math.max(0, (mstate.props_scroll_y or 0) + delta * math.floor(36 * sc))
        actions.request_render(); return true
    end
    if mstate.active_dialog == 'organize_favorites' and mstate.fav_list_rect and U.in_rect(mx, my, mstate.fav_list_rect) then
        mstate.fav_scroll_y = math.max(0, (mstate.fav_scroll_y or 0) + delta * math.floor(32 * sc))
        actions.request_render(); return true
    end
    if mstate.show_playlist and mstate.playlist_rect and U.in_rect(mx, my, mstate.playlist_rect) then
        mstate.playlist_scroll_y = math.max(0, (mstate.playlist_scroll_y or 0) + delta * math.floor(42 * sc))
        actions.request_render(); return true
    end
    return false
end

-- Expose internal modules for unit verification
MPC._modules = {
    theme     = T,
    i18n      = MI,
    state     = MState,
    ui        = MUI,
    actions   = MA,
    menubar   = Menubar,
    seekbar   = Seekbar,
    controls  = Controls,
    statusbar = Statusbar,
    panels    = Panels,
    menus     = Menus,
    dialogs   = Dialogs,
    options   = Options,
    widgets   = require('mpc/widgets'),
}

return MPC
