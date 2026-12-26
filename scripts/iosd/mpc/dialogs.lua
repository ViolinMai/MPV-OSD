-- MPC-HC Dark Theme Floating Dialogs:
--   Color controls, Properties, Add Favorite, Organize Favorites, Go To..., About
local utils = require('mp.utils')
local U = require('lib/utils')
local T = require('mpc/theme')
local MUI = require('mpc/ui')
local MI = require('mpc/i18n')
local MA = require('mpc/actions')
local MState = require('mpc/state')
local Options = require('mpc/options')

local Dialogs = {}

-- Keyboard text input capture for Add Favorite / Go To...
local function stop_text_input(mstate)
    for _, bn in ipairs(mstate.text_input_binds or {}) do
        mp.remove_key_binding(bn)
    end
    mstate.text_input_binds = {}
end

local function start_text_input(mstate, actions, on_confirm)
    stop_text_input(mstate)
    local function bind(key, name, fn, flags)
        mp.add_forced_key_binding(key, name, fn, flags)
        mstate.text_input_binds[#mstate.text_input_binds + 1] = name
    end

    bind('ESC', 'mpc_dlg_esc', function()
        Dialogs.close(mstate, actions)
    end)
    bind('ENTER', 'mpc_dlg_enter', function()
        on_confirm()
    end)
    bind('KP_ENTER', 'mpc_dlg_kp_enter', function()
        on_confirm()
    end)
    bind('BS', 'mpc_dlg_bs', function()
        local s = mstate.dialog_input or ''
        if s ~= '' then
            mstate.dialog_input = s:gsub('[%z\1-\127\194-\244][\128-\191]*$', '')
            actions.request_render()
        end
    end, {repeatable = true})
    bind('Ctrl+BS', 'mpc_dlg_clr1', function()
        mstate.dialog_input = ''
        actions.request_render()
    end)
    bind('Ctrl+u', 'mpc_dlg_clr2', function()
        mstate.dialog_input = ''
        actions.request_render()
    end)
    local function do_paste()
        if actions.get_clipboard_text then
            local clip = actions.get_clipboard_text()
            if clip and clip ~= '' then
                mstate.dialog_input = (mstate.dialog_input or '') .. clip:gsub('[\r\n]+', ' ')
                actions.request_render()
            end
        end
    end
    bind('Ctrl+v', 'mpc_dlg_paste1', do_paste)
    bind('Ctrl+V', 'mpc_dlg_paste2', do_paste)
    bind('SPACE', 'mpc_dlg_space', function()
        mstate.dialog_input = (mstate.dialog_input or '') .. ' '
        actions.request_render()
    end)
    bind('ANY_UNICODE', 'mpc_dlg_uni', function(ev)
        if ev and (ev.event == 'down' or ev.event == 'repeat') and ev.key_text and ev.key_text ~= '' then
            local b = ev.key_text:byte(1)
            if b and b >= 32 then
                mstate.dialog_input = (mstate.dialog_input or '') .. ev.key_text
                actions.request_render()
            end
        end
    end, {repeatable = true, complex = true})
end

function Dialogs.open(name, state, mstate, actions)
    stop_text_input(mstate)
    Options.stop_captures(mstate)
    mstate.opt_dropdown = nil
    mstate.opt_slider_drag = nil
    mstate.color_drag = nil
    if name == 'options' then
        Options.open(state, mstate, actions)
        return
    end
    mstate.active_dialog = name
    mstate.props_scroll_y = 0
    mstate.fav_scroll_y = 0

    if name == 'add_favorite' then
        local def_name = state.media_title or ''
        if def_name == '' and state.file_path and state.file_path ~= '' then
            local _, fn = U.split_path(state.file_path)
            def_name = fn or state.file_path
        end
        mstate.dialog_input = def_name
        local ab_a = mp.get_property_native('ab-loop-a')
        local ab_b = mp.get_property_native('ab-loop-b')
        mstate.dialog_opts = {
            remember_pos = true,
            remember_ab = false,
            has_ab = (type(ab_a) == 'number' or type(ab_b) == 'number'),
        }
        start_text_input(mstate, actions, function()
            Dialogs.confirm_add_favorite(state, mstate, actions)
        end)
    elseif name == 'goto' then
        mstate.dialog_input = U.format_time(state.time or 0)
        start_text_input(mstate, actions, function()
            Dialogs.confirm_goto(state, mstate, actions)
        end)
    elseif name == 'properties' then
        mstate.props_tab = mstate.props_tab or 'details'
    end

    actions.request_render()
end

function Dialogs.close(mstate, actions)
    if mstate.active_dialog == 'options' then
        Options.close(mstate, actions)
        return
    end
    stop_text_input(mstate)
    mstate.color_drag = nil
    mstate.active_dialog = nil
    mstate.dialog_rect = nil
    actions.request_render()
end

function Dialogs.confirm_add_favorite(state, mstate, actions)
    local p = state.file_path or mp.get_property('path') or ''
    if p == '' then
        Dialogs.close(mstate, actions)
        return
    end
    local nm = U.trim(mstate.dialog_input or '')
    if nm == '' then nm = state.media_title or p end
    local ab_a = mp.get_property_native('ab-loop-a')
    local ab_b = mp.get_property_native('ab-loop-b')
    MState.add_favorite({
        name         = nm,
        path         = p,
        time         = math.floor((state.time or 0) + 0.5),
        remember_pos = mstate.dialog_opts.remember_pos == true,
        ab_a         = (type(ab_a) == 'number') and ab_a or nil,
        ab_b         = (type(ab_b) == 'number') and ab_b or nil,
        remember_ab  = mstate.dialog_opts.remember_ab == true,
    })
    MA.set_status(mstate, MI.t(mstate, 'fav_saved'), 2000)
    Dialogs.close(mstate, actions)
end

function Dialogs.confirm_goto(state, mstate, actions)
    local sec = MA.parse_time_string(mstate.dialog_input)
    if sec ~= nil then
        local dur = state.duration or 0
        if dur > 0 then sec = U.clamp(0, sec, dur) end
        mp.commandv('seek', sec, 'absolute+exact')
        Dialogs.close(mstate, actions)
    else
        MA.set_status(mstate, MI.t(mstate, 'dlg_goto_invalid'), 2000)
        actions.request_render()
    end
end

function Dialogs.update_color_drag(state, mstate, actions)
    local d = mstate.color_drag
    if not d then return end
    local pct = U.clamp(0, (state.mouse_x - d.track_ax) / math.max(1, d.track_bx - d.track_ax), 1)
    local val = math.floor(d.min + pct * (d.max - d.min) + 0.5)
    mp.set_property_number(d.prop, val)
    actions.request_render()
end

-- ============================================================================
-- Shared Window Frame & Button Helpers
-- ============================================================================

local function draw_frame(ass, ax, ay, bx, by, title, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local th = math.floor(T.M.dialog_title_h * sc)
    local rect = {ax = ax, ay = ay, bx = bx, by = by}
    mstate.dialog_rect = rect

    MUI.draw_rect(ass, ax, ay, bx, by, {
        color = T.C.dialog_bg,
        opacity = 0.99,
        border = 1,
        border_color = T.C.dialog_border,
        border_opacity = 1.0,
    })
    -- Title bar
    MUI.draw_rect(ass, ax + 1, ay + 1, bx - 1, ay + th, {color = T.C.dialog_title_bg, opacity = 1.0})
    MUI.draw_text(ass, rtl and (bx - math.floor(10 * sc)) or (ax + math.floor(10 * sc)), ay + math.floor(th / 2), rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, title)), {
        size = 12.5 * sc, color = T.C.text_bright,
    })
    -- Close X button (Right in LTR, Left in RTL)
    local cls_w = math.floor(34 * sc)
    local cls_rect = rtl and {ax = ax + 1, ay = ay + 1, bx = ax + cls_w, by = ay + th}
        or {ax = bx - cls_w, ay = ay + 1, bx = bx - 1, by = ay + th}
    local cls_hov = U.in_rect(state.mouse_x, state.mouse_y, cls_rect)
    if cls_hov then
        MUI.draw_rect(ass, cls_rect.ax, cls_rect.ay, cls_rect.bx, cls_rect.by, {color = T.C.close_hover, opacity = 1.0})
    end
    MUI.draw_icon(ass, 'close_x', (cls_rect.ax + cls_rect.bx) / 2, (cls_rect.ay + cls_rect.by) / 2,
        math.floor(10 * sc), cls_hov and T.C.text_bright or T.C.icon, 1.0)
    actions.register_hitbox(cls_rect, function() Dialogs.close(mstate, actions) end)

    return ay + th
end

local function draw_button(ass, ax, ay, bx, by, label, focused, state, mstate, actions, on_click)
    local sc = T.get_scale(state)
    local r = {ax = ax, ay = ay, bx = bx, by = by}
    local hov = U.in_rect(state.mouse_x, state.mouse_y, r)
    MUI.draw_rect(ass, ax, ay, bx, by, {
        color = hov and T.C.btn_hover or T.C.btn_bg,
        opacity = 1.0,
        border = 1,
        border_color = (focused or hov) and T.C.accent or T.C.btn_border,
        border_opacity = 1.0,
    })
    MUI.draw_text(ass, (ax + bx) / 2, (ay + by) / 2, 5, U.ass_escape(MI.bidi(mstate, label)), {
        size = 12.5 * sc, color = T.C.text_bright,
    })
    actions.register_hitbox(r, on_click)
    return r
end

-- ============================================================================
-- Individual Dialog Renderers
-- ============================================================================

local function render_color_controls(ass, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local dw = math.floor(420 * sc)
    local dh = math.floor(220 * sc)
    local ax = rtl and (state.width - dw - math.floor(18 * sc)) or math.floor(18 * sc)
    local ay = math.floor(38 * sc)
    local body_y = draw_frame(ass, ax, ay, ax + dw, ay + dh, MI.t(mstate, 'dlg_color_title'), state, mstate, actions)

    local sliders = {
        {prop = 'brightness', key = 'dlg_brightness', min = -100, max = 100},
        {prop = 'contrast',   key = 'dlg_contrast',   min = -100, max = 100},
        {prop = 'hue',        key = 'dlg_hue',        min = -100, max = 100},
        {prop = 'saturation', key = 'dlg_saturation', min = -100, max = 100},
    }

    local lbl_x = rtl and (ax + dw - math.floor(14 * sc)) or (ax + math.floor(14 * sc))
    local val_x = rtl and (ax + dw - math.floor(118 * sc)) or (ax + math.floor(118 * sc))
    local tr_ax = rtl and (ax + math.floor(18 * sc)) or (ax + math.floor(148 * sc))
    local tr_bx = rtl and (ax + dw - math.floor(148 * sc)) or (ax + dw - math.floor(18 * sc))
    local row_h = math.floor(34 * sc)
    local y = body_y + math.floor(12 * sc)

    for _, sl in ipairs(sliders) do
        local cy = y + math.floor(row_h / 2)
        local val = math.floor((mp.get_property_number(sl.prop, 0) or 0) + 0.5)
        local pct = U.clamp(0, (val - sl.min) / (sl.max - sl.min), 1)

        MUI.draw_text(ass, lbl_x, cy, rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, MI.t(mstate, sl.key))), {
            size = 12.5 * sc, color = T.C.text,
        })
        MUI.draw_text(ass, val_x, cy, 5, tostring(val), {
            size = 12.5 * sc, color = T.C.text_bright,
        })

        -- Track
        local th_h = math.max(3, math.floor(3 * sc))
        MUI.draw_rect(ass, tr_ax, cy - math.floor(th_h / 2), tr_bx, cy + math.ceil(th_h / 2), {
            color = T.C.slider_track, opacity = 1.0,
        })
        -- Center tick
        local mid_x = math.floor((tr_ax + tr_bx) / 2)
        MUI.draw_line(ass, mid_x, cy - math.floor(6 * sc), mid_x, cy + math.floor(6 * sc), T.C.dialog_border, 1.0, 1)
        -- Thumb (#24A1D9)
        local tx = math.floor(tr_ax + pct * (tr_bx - tr_ax))
        local tw = math.max(6, math.floor(7 * sc))
        local t_hh = math.floor(7 * sc)
        MUI.draw_rect(ass, tx - math.floor(tw / 2), cy - t_hh, tx + math.ceil(tw / 2), cy + t_hh, {
            color = T.C.accent, opacity = 1.0,
        })

        local hit = {ax = tr_ax - 6, ay = y + 4, bx = tr_bx + 6, by = y + row_h - 4}
        actions.register_hitbox(hit, function()
            mstate.color_drag = {prop = sl.prop, track_ax = tr_ax, track_bx = tr_bx, min = sl.min, max = sl.max}
            Dialogs.update_color_drag(state, mstate, actions)
        end)

        y = y + row_h
    end

    local bw = math.floor(82 * sc)
    local bh = math.floor(T.M.dialog_btn_h * sc)
    local by_btn = ay + dh - math.floor(14 * sc)
    if rtl then
        draw_button(ass, ax + math.floor(14 * sc), by_btn - bh, ax + math.floor(14 * sc) + bw, by_btn,
            MI.t(mstate, 'dlg_close'), true, state, mstate, actions, function()
                Dialogs.close(mstate, actions)
            end)
        draw_button(ass, ax + math.floor(24 * sc) + bw, by_btn - bh, ax + math.floor(24 * sc) + bw * 2, by_btn,
            MI.t(mstate, 'dlg_reset'), false, state, mstate, actions, function()
                for _, sl in ipairs(sliders) do mp.set_property_number(sl.prop, 0) end
                actions.request_render()
            end)
    else
        draw_button(ass, ax + dw - bw - math.floor(14 * sc), by_btn - bh, ax + dw - math.floor(14 * sc), by_btn,
            MI.t(mstate, 'dlg_close'), true, state, mstate, actions, function()
                Dialogs.close(mstate, actions)
            end)
        draw_button(ass, ax + dw - bw * 2 - math.floor(24 * sc), by_btn - bh, ax + dw - bw - math.floor(24 * sc), by_btn,
            MI.t(mstate, 'dlg_reset'), false, state, mstate, actions, function()
                for _, sl in ipairs(sliders) do mp.set_property_number(sl.prop, 0) end
                actions.request_render()
            end)
    end
end

local function render_properties(ass, state, mstate, actions)
    local sc = T.get_scale(state)
    local dw = math.min(math.floor(540 * sc), state.width - 40)
    local dh = math.min(math.floor(420 * sc), state.height - 60)
    local ax = math.floor((state.width - dw) / 2)
    local ay = math.floor((state.height - dh) / 2)
    local body_y = draw_frame(ass, ax, ay, ax + dw, ay + dh, MI.t(mstate, 'dlg_props_title'), state, mstate, actions)

    -- Tabs
    local rtl = MI.is_rtl(mstate)
    local tabs = {
        {id = 'details',   key = 'tab_details'},
        {id = 'clip',      key = 'tab_clip'},
        {id = 'mediainfo', key = 'tab_mediainfo'},
    }
    local tab_h = math.floor(26 * sc)
    local tx = rtl and (ax + dw - math.floor(12 * sc)) or (ax + math.floor(12 * sc))
    local ty = body_y + math.floor(8 * sc)
    for _, tb in ipairs(tabs) do
        local lbl = MI.t(mstate, tb.key)
        local tw = MUI.estimate_text_width(lbl, 12 * sc, false) + math.floor(20 * sc)
        local is_act = (mstate.props_tab == tb.id)
        local r = rtl and {ax = tx - tw, ay = ty, bx = tx, by = ty + tab_h}
            or {ax = tx, ay = ty, bx = tx + tw, by = ty + tab_h}
        MUI.draw_rect(ass, r.ax, r.ay, r.bx, r.by, {
            color = is_act and T.C.tab_active_bg or T.C.tab_bg,
            opacity = 1.0,
            border = 1,
            border_color = is_act and T.C.accent or T.C.btn_border,
            border_opacity = 1.0,
        })
        MUI.draw_text(ass, (r.ax + r.bx) / 2, (r.ay + r.by) / 2, 5, U.ass_escape(MI.bidi(mstate, lbl)), {
            size = 12 * sc, color = is_act and T.C.text_bright or T.C.text_muted,
        })
        actions.register_hitbox(r, function()
            mstate.props_tab = tb.id
            mstate.props_scroll_y = 0
            actions.request_render()
        end)
        tx = rtl and (tx - tw - math.floor(4 * sc)) or (tx + tw + math.floor(4 * sc))
    end

    local pad = math.floor(14 * sc)
    local content_ay = ty + tab_h + math.floor(10 * sc)
    local bh = math.floor(T.M.dialog_btn_h * sc)
    local bw = math.floor(84 * sc)
    local btn_by = ay + dh - math.floor(12 * sc)
    local content_by = btn_by - bh - math.floor(12 * sc)

    if mstate.props_tab == 'details' then
        local rows = {}
        local title = state.media_title or ''
        local p = state.file_path or mp.get_property('path') or ''
        local fmt = mp.get_property('file-format') or MI.t(mstate, 'prop_unknown')
        local fsz = mp.get_property_number('file-size', 0) or 0
        local vp = mp.get_property_native('video-params')
        local vsize = (vp and vp.w and vp.h) and string.format('%dx%d', vp.w, vp.h) or MI.t(mstate, 'prop_unknown')
        local mod_str = MI.t(mstate, 'prop_unknown')
        if p ~= '' and not p:find('://') then
            local info = utils.file_info(p)
            if info and info.mtime then
                mod_str = os.date('%A, %B %d, %Y %I:%M:%S %p', info.mtime)
            end
        end

        MUI.draw_text(ass, rtl and (ax + dw - pad) or (ax + pad), content_ay + math.floor(8 * sc), rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, title)), {
            size = 12.5 * sc, bold = true, color = T.C.text_bright,
            clip = string.format('\\clip(%d,%d,%d,%d)', ax + pad, content_ay, ax + dw - pad, content_ay + math.floor(24 * sc)),
        })

        local kv = {
            {MI.t(mstate, 'prop_type'), fmt},
            {MI.t(mstate, 'prop_size'), fsz > 0 and MA.format_bytes(fsz) or MI.t(mstate, 'prop_unknown')},
            {MI.t(mstate, 'prop_length'), U.format_time(state.duration or 0)},
            {MI.t(mstate, 'prop_video_size'), vsize},
            {MI.t(mstate, 'prop_modified'), mod_str},
        }
        local ky = content_ay + math.floor(32 * sc)
        for _, pair in ipairs(kv) do
            if rtl then
                MUI.draw_text(ass, ax + dw - pad, ky, 6, U.ass_escape(MI.bidi(mstate, pair[1] .. ':')), {size = 12 * sc, color = T.C.text_muted})
                MUI.draw_text(ass, ax + dw - math.floor(110 * sc), ky, 6, U.ass_escape(MI.bidi(mstate, pair[2])), {
                    size = 12 * sc, color = T.C.text,
                    clip = string.format('\\clip(%d,%d,%d,%d)', ax + pad, ky - 10, ax + dw - math.floor(110 * sc), ky + 12),
                })
            else
                MUI.draw_text(ass, ax + pad, ky, 4, U.ass_escape(pair[1] .. ':'), {size = 12 * sc, color = T.C.text_muted})
                MUI.draw_text(ass, ax + math.floor(110 * sc), ky, 4, U.ass_escape(pair[2]), {
                    size = 12 * sc, color = T.C.text,
                    clip = string.format('\\clip(%d,%d,%d,%d)', ax + math.floor(110 * sc), ky - 10, ax + dw - pad, ky + 12),
                })
            end
            ky = ky + math.floor(20 * sc)
        end

        -- Tracks scrollable box
        for _, t in ipairs(state.tracks or {}) do
            local kind = (t.type or ''):gsub('^%l', string.upper)
            local lbl = string.format('%s #%s: %s [%s]%s%s',
                kind, tostring(t.id), tostring(t.title or t.codec or '?'), tostring(t.lang or 'und'),
                t.selected and ' *' or '', t.external and ' [ext]' or '')
            rows[#rows + 1] = lbl
        end
        local box_ay = ky + math.floor(6 * sc)
        local box_rect = {ax = ax + pad, ay = box_ay, bx = ax + dw - pad, by = content_by}
        mstate.props_rect = box_rect
        MUI.draw_rect(ass, box_rect.ax, box_rect.ay, box_rect.bx, box_rect.by, {
            color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.input_border,
        })
        local lh = math.floor(18 * sc)
        local max_s = math.max(0, #rows * lh + 8 - (box_rect.by - box_rect.ay))
        mstate.props_scroll_y = U.clamp(0, mstate.props_scroll_y or 0, max_s)
        local clip = string.format('\\clip(%d,%d,%d,%d)', box_rect.ax + 2, box_rect.ay + 2, box_rect.bx - 2, box_rect.by - 2)
        for i, line in ipairs(rows) do
            local ly = box_rect.ay + 6 + (i - 1) * lh - mstate.props_scroll_y
            if ly + lh > box_rect.ay and ly < box_rect.by then
                MUI.draw_text(ass, box_rect.ax + 8, ly + math.floor(lh / 2), 4, U.ass_escape(line), {
                    size = 11.2 * sc, mono = true, color = T.C.text, clip = clip,
                })
            end
        end
    else
        local text_lines = {}
        if mstate.props_tab == 'clip' then
            text_lines[#text_lines + 1] = 'Title: ' .. tostring(state.media_title or '')
            text_lines[#text_lines + 1] = 'Path:  ' .. tostring(state.file_path or '')
            text_lines[#text_lines + 1] = ''
            local meta = mp.get_property_native('metadata') or {}
            local keys = {}
            for k, _ in pairs(meta) do keys[#keys + 1] = k end
            table.sort(keys)
            for _, k in ipairs(keys) do
                text_lines[#text_lines + 1] = tostring(k) .. ': ' .. tostring(meta[k])
            end
        else
            local raw = MA.build_mediainfo_text(state)
            for line in (raw .. '\n'):gmatch('([^\n]*)\n') do
                text_lines[#text_lines + 1] = line
            end
        end
        local box_rect = {ax = ax + pad, ay = content_ay, bx = ax + dw - pad, by = content_by}
        mstate.props_rect = box_rect
        MUI.draw_rect(ass, box_rect.ax, box_rect.ay, box_rect.bx, box_rect.by, {
            color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.input_border,
        })
        local lh = math.floor(18 * sc)
        local max_s = math.max(0, #text_lines * lh + 10 - (box_rect.by - box_rect.ay))
        mstate.props_scroll_y = U.clamp(0, mstate.props_scroll_y or 0, max_s)
        local clip = string.format('\\clip(%d,%d,%d,%d)', box_rect.ax + 2, box_rect.ay + 2, box_rect.bx - 2, box_rect.by - 2)
        for i, line in ipairs(text_lines) do
            local ly = box_rect.ay + 6 + (i - 1) * lh - mstate.props_scroll_y
            if ly + lh > box_rect.ay and ly < box_rect.by then
                MUI.draw_text(ass, box_rect.ax + 8, ly + math.floor(lh / 2), 4, U.ass_escape(line), {
                    size = 11.2 * sc, mono = true, color = T.C.text, clip = clip,
                })
            end
        end
    end

    if rtl then
        draw_button(ass, ax + pad, btn_by - bh, ax + pad + bw, btn_by,
            MI.t(mstate, 'dlg_close'), true, state, mstate, actions, function()
                Dialogs.close(mstate, actions)
            end)
        if mstate.props_tab == 'mediainfo' then
            draw_button(ass, ax + pad + bw + 8, btn_by - bh, ax + pad + bw * 2 + 8, btn_by,
                MI.t(mstate, 'dlg_copy'), false, state, mstate, actions, function()
                    MA.copy_to_clipboard(MA.build_mediainfo_text(state), mstate, actions)
                end)
        end
    else
        draw_button(ass, ax + dw - pad - bw, btn_by - bh, ax + dw - pad, btn_by,
            MI.t(mstate, 'dlg_close'), true, state, mstate, actions, function()
                Dialogs.close(mstate, actions)
            end)
        if mstate.props_tab == 'mediainfo' then
            draw_button(ass, ax + dw - pad - bw * 2 - 8, btn_by - bh, ax + dw - pad - bw - 8, btn_by,
                MI.t(mstate, 'dlg_copy'), false, state, mstate, actions, function()
                    MA.copy_to_clipboard(MA.build_mediainfo_text(state), mstate, actions)
                end)
        end
    end
end

local function render_add_favorite(ass, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local dw = math.floor(420 * sc)
    local dh = math.floor(196 * sc)
    local ax = math.floor((state.width - dw) / 2)
    local ay = math.floor((state.height - dh) / 2)
    local body_y = draw_frame(ass, ax, ay, ax + dw, ay + dh, MI.t(mstate, 'dlg_add_fav_title'), state, mstate, actions)

    local pad = math.floor(16 * sc)
    MUI.draw_text(ass, rtl and (ax + dw - pad) or (ax + pad), body_y + math.floor(20 * sc), rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'fav_name_prompt'))), {
        size = 12.5 * sc, color = T.C.text,
    })

    local in_ay = body_y + math.floor(34 * sc)
    local in_by = in_ay + math.floor(28 * sc)
    MUI.draw_rect(ass, ax + pad, in_ay, ax + dw - pad, in_by, {
        color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.accent,
    })
    local clip = string.format('\\clip(%d,%d,%d,%d)', ax + pad + 4, in_ay, ax + dw - pad - 4, in_by)
    local txt = (mstate.dialog_input or '') .. '_'
    MUI.draw_text(ass, rtl and (ax + dw - pad - 8) or (ax + pad + 8), (in_ay + in_by) / 2, rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, txt)), {
        size = 12.5 * sc, color = T.C.text_bright, clip = clip,
    })

    -- Checkboxes
    local cb_sz = math.floor(14 * sc)
    local cb1_y = in_by + math.floor(24 * sc)
    local r1 = {ax = ax + pad, ay = cb1_y - 10, bx = ax + dw - pad, by = cb1_y + 10}
    if rtl then
        MUI.draw_checkbox(ass, ax + dw - pad - math.floor(cb_sz / 2), cb1_y, cb_sz, mstate.dialog_opts.remember_pos, true, 1.0)
        MUI.draw_text(ass, ax + dw - pad - cb_sz - 8, cb1_y, 6, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'fav_remember_pos'))), {
            size = 12.5 * sc, color = T.C.text,
        })
    else
        MUI.draw_checkbox(ass, ax + pad + math.floor(cb_sz / 2), cb1_y, cb_sz, mstate.dialog_opts.remember_pos, true, 1.0)
        MUI.draw_text(ass, ax + pad + cb_sz + 8, cb1_y, 4, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'fav_remember_pos'))), {
            size = 12.5 * sc, color = T.C.text,
        })
    end
    actions.register_hitbox(r1, function()
        mstate.dialog_opts.remember_pos = not mstate.dialog_opts.remember_pos
        actions.request_render()
    end)

    local cb2_y = cb1_y + math.floor(24 * sc)
    local has_ab = mstate.dialog_opts.has_ab == true
    local r2 = {ax = ax + pad, ay = cb2_y - 10, bx = ax + dw - pad, by = cb2_y + 10}
    if rtl then
        MUI.draw_checkbox(ass, ax + dw - pad - math.floor(cb_sz / 2), cb2_y, cb_sz, mstate.dialog_opts.remember_ab, has_ab, 1.0)
        MUI.draw_text(ass, ax + dw - pad - cb_sz - 8, cb2_y, 6, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'fav_remember_ab'))), {
            size = 12.5 * sc, color = has_ab and T.C.text or T.C.text_disabled,
        })
    else
        MUI.draw_checkbox(ass, ax + pad + math.floor(cb_sz / 2), cb2_y, cb_sz, mstate.dialog_opts.remember_ab, has_ab, 1.0)
        MUI.draw_text(ass, ax + pad + cb_sz + 8, cb2_y, 4, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'fav_remember_ab'))), {
            size = 12.5 * sc, color = has_ab and T.C.text or T.C.text_disabled,
        })
    end
    if has_ab then
        actions.register_hitbox(r2, function()
            mstate.dialog_opts.remember_ab = not mstate.dialog_opts.remember_ab
            actions.request_render()
        end)
    end

    local bw = math.floor(82 * sc)
    local bh = math.floor(T.M.dialog_btn_h * sc)
    local btn_by = ay + dh - math.floor(14 * sc)
    if rtl then
        draw_button(ass, ax + pad, btn_by - bh, ax + pad + bw, btn_by,
            MI.t(mstate, 'dlg_ok'), true, state, mstate, actions, function()
                Dialogs.confirm_add_favorite(state, mstate, actions)
            end)
        draw_button(ass, ax + pad + bw + 8, btn_by - bh, ax + pad + bw * 2 + 8, btn_by,
            MI.t(mstate, 'dlg_cancel'), false, state, mstate, actions, function()
                Dialogs.close(mstate, actions)
            end)
    else
        draw_button(ass, ax + dw - pad - bw, btn_by - bh, ax + dw - pad, btn_by,
            MI.t(mstate, 'dlg_cancel'), false, state, mstate, actions, function()
                Dialogs.close(mstate, actions)
            end)
        draw_button(ass, ax + dw - pad - bw * 2 - 8, btn_by - bh, ax + dw - pad - bw - 8, btn_by,
            MI.t(mstate, 'dlg_ok'), true, state, mstate, actions, function()
                Dialogs.confirm_add_favorite(state, mstate, actions)
            end)
    end
end

local function render_organize_favorites(ass, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local dw = math.min(math.floor(500 * sc), state.width - 40)
    local dh = math.min(math.floor(340 * sc), state.height - 60)
    local ax = math.floor((state.width - dw) / 2)
    local ay = math.floor((state.height - dh) / 2)
    local body_y = draw_frame(ass, ax, ay, ax + dw, ay + dh, MI.t(mstate, 'dlg_org_fav_title'), state, mstate, actions)

    local pad = math.floor(14 * sc)
    local bh = math.floor(T.M.dialog_btn_h * sc)
    local bw = math.floor(82 * sc)
    local btn_by = ay + dh - math.floor(12 * sc)
    local list_rect = {ax = ax + pad, ay = body_y + pad, bx = ax + dw - pad, by = btn_by - bh - pad}
    mstate.fav_list_rect = list_rect

    MUI.draw_rect(ass, list_rect.ax, list_rect.ay, list_rect.bx, list_rect.by, {
        color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.input_border,
    })

    local favs = mstate.favorites or {}
    if #favs == 0 then
        MUI.draw_text(ass, (list_rect.ax + list_rect.bx) / 2, (list_rect.ay + list_rect.by) / 2, 5,
            U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'no_favorites'))), {size = 12 * sc, color = T.C.text_disabled})
    else
        local rh = math.floor(28 * sc)
        local max_s = math.max(0, #favs * rh - (list_rect.by - list_rect.ay))
        mstate.fav_scroll_y = U.clamp(0, mstate.fav_scroll_y or 0, max_s)
        local clip = string.format('\\clip(%d,%d,%d,%d)', list_rect.ax + 1, list_rect.ay + 1, list_rect.bx - 1, list_rect.by - 1)
        for i, fav in ipairs(favs) do
            local ry = list_rect.ay + (i - 1) * rh - mstate.fav_scroll_y
            if ry + rh > list_rect.ay and ry < list_rect.by then
                local r_hov = U.in_rect(state.mouse_x, state.mouse_y, {ax = list_rect.ax, ay = ry, bx = list_rect.bx, by = ry + rh})
                if r_hov then
                    MUI.draw_rect(ass, list_rect.ax + 1, ry, list_rect.bx - 1, ry + rh, {color = T.C.panel_row_hover, opacity = 1.0, clip = clip})
                end
                local cy = ry + math.floor(rh / 2)
                local b_x = list_rect.bx - 6
                local act_w = math.floor(42 * sc)
                local del_r = {ax = b_x - act_w, ay = ry + 3, bx = b_x, by = ry + rh - 3}; b_x = del_r.ax - 4
                local dn_r  = {ax = b_x - math.floor(24 * sc), ay = ry + 3, bx = b_x, by = ry + rh - 3}; b_x = dn_r.ax - 4
                local up_r  = {ax = b_x - math.floor(24 * sc), ay = ry + 3, bx = b_x, by = ry + rh - 3}; b_x = up_r.ax - 4
                local ply_r = {ax = b_x - act_w, ay = ry + 3, bx = b_x, by = ry + rh - 3}

                local nm = (fav.name or fav.path or '') .. ((fav.remember_pos and fav.time and fav.time > 0) and (' [' .. U.format_time(fav.time) .. ']') or '')
                MUI.draw_text(ass, list_rect.ax + 8, cy, 4, U.ass_escape(MI.bidi(mstate, nm)), {
                    size = 12 * sc, color = T.C.text,
                    clip = string.format('\\clip(%d,%d,%d,%d)', list_rect.ax + 4, ry, ply_r.ax - 6, ry + rh),
                })

                draw_button(ass, ply_r.ax, ply_r.ay, ply_r.bx, ply_r.by, MI.t(mstate, 'dlg_play'), false, state, mstate, actions, function()
                    Dialogs.close(mstate, actions)
                    MA.play_favorite(fav, mstate, state, actions)
                end)
                draw_button(ass, up_r.ax, up_r.ay, up_r.bx, up_r.by, '↑', false, state, mstate, actions, function()
                    MState.move_favorite(i, -1); actions.request_render()
                end)
                draw_button(ass, dn_r.ax, dn_r.ay, dn_r.bx, dn_r.by, '↓', false, state, mstate, actions, function()
                    MState.move_favorite(i, 1); actions.request_render()
                end)
                draw_button(ass, del_r.ax, del_r.ay, del_r.bx, del_r.by, '×', false, state, mstate, actions, function()
                    MState.remove_favorite(i); actions.request_render()
                end)
            end
        end
    end

    draw_button(ass, rtl and (ax + pad) or (ax + dw - pad - bw), btn_by - bh, rtl and (ax + pad + bw) or (ax + dw - pad), btn_by,
        MI.t(mstate, 'dlg_close'), true, state, mstate, actions, function()
            Dialogs.close(mstate, actions)
        end)
end

local function render_goto(ass, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local dw = math.floor(340 * sc)
    local dh = math.floor(148 * sc)
    local ax = math.floor((state.width - dw) / 2)
    local ay = math.floor((state.height - dh) / 2)
    local body_y = draw_frame(ass, ax, ay, ax + dw, ay + dh, MI.t(mstate, 'dlg_goto_title'), state, mstate, actions)

    local pad = math.floor(16 * sc)
    MUI.draw_text(ass, rtl and (ax + dw - pad) or (ax + pad), body_y + math.floor(20 * sc), rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'dlg_goto_prompt'))), {
        size = 12 * sc, color = T.C.text,
    })

    local in_ay = body_y + math.floor(34 * sc)
    local in_by = in_ay + math.floor(28 * sc)
    MUI.draw_rect(ass, ax + pad, in_ay, ax + dw - pad, in_by, {
        color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.accent,
    })
    MUI.draw_text(ass, ax + pad + 10, (in_ay + in_by) / 2, 4, U.ass_escape((mstate.dialog_input or '') .. '_'), {
        size = 13 * sc, mono = true, color = T.C.text_bright,
    })

    local bw = math.floor(82 * sc)
    local bh = math.floor(T.M.dialog_btn_h * sc)
    local btn_by = ay + dh - math.floor(14 * sc)
    if rtl then
        draw_button(ass, ax + pad, btn_by - bh, ax + pad + bw, btn_by,
            MI.t(mstate, 'dlg_go'), true, state, mstate, actions, function()
                Dialogs.confirm_goto(state, mstate, actions)
            end)
        draw_button(ass, ax + pad + bw + 8, btn_by - bh, ax + pad + bw * 2 + 8, btn_by,
            MI.t(mstate, 'dlg_cancel'), false, state, mstate, actions, function()
                Dialogs.close(mstate, actions)
            end)
    else
        draw_button(ass, ax + dw - pad - bw, btn_by - bh, ax + dw - pad, btn_by,
            MI.t(mstate, 'dlg_cancel'), false, state, mstate, actions, function()
                Dialogs.close(mstate, actions)
            end)
        draw_button(ass, ax + dw - pad - bw * 2 - 8, btn_by - bh, ax + dw - pad - bw - 8, btn_by,
            MI.t(mstate, 'dlg_go'), true, state, mstate, actions, function()
                Dialogs.confirm_goto(state, mstate, actions)
            end)
    end
end

local function render_about(ass, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local dw = math.floor(400 * sc)
    local dh = math.floor(236 * sc)
    local ax = math.floor((state.width - dw) / 2)
    local ay = math.floor((state.height - dh) / 2)
    local body_y = draw_frame(ass, ax, ay, ax + dw, ay + dh, MI.t(mstate, 'dlg_about_title'), state, mstate, actions)

    local pad = math.floor(18 * sc)
    if rtl then
        MUI.draw_icon(ass, 'mpc_logo', ax + dw - pad - math.floor(24 * sc), body_y + math.floor(38 * sc), math.floor(40 * sc), T.C.accent, 1.0)
        MUI.draw_text(ass, ax + dw - pad - math.floor(62 * sc), body_y + math.floor(30 * sc), 6, 'MPC-HC for MPV', {
            size = 16 * sc, bold = true, color = T.C.text_bright,
        })
        MUI.draw_text(ass, ax + dw - pad - math.floor(62 * sc), body_y + math.floor(50 * sc), 6, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'about_subtitle'))), {
            size = 11.5 * sc, color = T.C.text_muted,
        })
    else
        MUI.draw_icon(ass, 'mpc_logo', ax + pad + math.floor(24 * sc), body_y + math.floor(38 * sc), math.floor(40 * sc), T.C.accent, 1.0)
        MUI.draw_text(ass, ax + pad + math.floor(62 * sc), body_y + math.floor(30 * sc), 4, 'MPC-HC for MPV', {
            size = 16 * sc, bold = true, color = T.C.text_bright,
        })
        MUI.draw_text(ass, ax + pad + math.floor(62 * sc), body_y + math.floor(50 * sc), 4, U.ass_escape(MI.t(mstate, 'about_subtitle')), {
            size = 11.5 * sc, color = T.C.text_muted,
        })
    end

    local kv = {
        {MI.t(mstate, 'about_mpv_ver'),    tostring(mp.get_property('mpv-version') or '?')},
        {MI.t(mstate, 'about_ffmpeg_ver'), tostring(mp.get_property('ffmpeg-version') or '?')},
        {MI.t(mstate, 'about_vo'),         tostring(mp.get_property('current-vo') or '?')},
        {MI.t(mstate, 'about_hwdec'),      tostring(mp.get_property('hwdec-current') or 'no')},
        {MI.t(mstate, 'about_scale'),      string.format('%.1fx', sc)},
    }
    local ky = body_y + math.floor(78 * sc)
    for _, pair in ipairs(kv) do
        if rtl then
            MUI.draw_text(ass, ax + dw - pad, ky, 6, U.ass_escape(MI.bidi(mstate, pair[1] .. ':')), {size = 12 * sc, color = T.C.text_muted})
            MUI.draw_text(ass, ax + dw - math.floor(136 * sc), ky, 6, U.ass_escape(pair[2]), {
                size = 12 * sc, color = T.C.text,
                clip = string.format('\\clip(%d,%d,%d,%d)', ax + pad, ky - 10, ax + dw - math.floor(136 * sc), ky + 12),
            })
        else
            MUI.draw_text(ass, ax + pad, ky, 4, U.ass_escape(pair[1] .. ':'), {size = 12 * sc, color = T.C.text_muted})
            MUI.draw_text(ass, ax + math.floor(136 * sc), ky, 4, U.ass_escape(pair[2]), {
                size = 12 * sc, color = T.C.text,
                clip = string.format('\\clip(%d,%d,%d,%d)', ax + math.floor(136 * sc), ky - 10, ax + dw - pad, ky + 12),
            })
        end
        ky = ky + math.floor(19 * sc)
    end

    local bw = math.floor(82 * sc)
    local bh = math.floor(T.M.dialog_btn_h * sc)
    local btn_by = ay + dh - math.floor(14 * sc)
    draw_button(ass, rtl and (ax + pad) or (ax + dw - pad - bw), btn_by - bh, rtl and (ax + pad + bw) or (ax + dw - pad), btn_by,
        MI.t(mstate, 'dlg_close'), true, state, mstate, actions, function()
            Dialogs.close(mstate, actions)
        end)
end

function Dialogs.render(ass, state, mstate, actions)
    local d = mstate.active_dialog
    if not d then
        mstate.dialog_rect = nil
        return
    end
    if d == 'color_controls' then
        render_color_controls(ass, state, mstate, actions)
    elseif d == 'properties' then
        render_properties(ass, state, mstate, actions)
    elseif d == 'add_favorite' then
        render_add_favorite(ass, state, mstate, actions)
    elseif d == 'organize_favorites' then
        render_organize_favorites(ass, state, mstate, actions)
    elseif d == 'goto' then
        render_goto(ass, state, mstate, actions)
    elseif d == 'about' then
        render_about(ass, state, mstate, actions)
    elseif d == 'options' then
        Options.render(ass, state, mstate, actions)
    end
end

return Dialogs
