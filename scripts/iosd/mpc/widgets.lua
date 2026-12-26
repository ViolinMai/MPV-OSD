-- Reusable MPC-HC Dark Theme form widgets for the Options dialog
local U = require('lib/utils')
local T = require('mpc/theme')
local MUI = require('mpc/ui')
local MI = require('mpc/i18n')

local W = {}

function W.groupbox(ass, ax, ay, bx, by, title, sc, mstate)
    local fs = 11.5 * sc
    local rtl = MI.is_rtl(mstate)
    MUI.draw_rect(ass, ax, ay + math.floor(6 * sc), bx, by, {
        color = T.C.opt_pane_bg,
        opacity = 0,
        border = 1,
        border_color = T.C.opt_group_border,
        border_opacity = 1.0,
    })
    if title and title ~= '' then
        local tw = MUI.estimate_text_width(title, fs, false)
        if rtl then
            local rx = bx - math.floor(10 * sc)
            MUI.draw_rect(ass, rx - tw - 3, ay, rx + 3, ay + math.floor(13 * sc), {
                color = T.C.opt_pane_bg, opacity = 1.0,
            })
            MUI.draw_text(ass, rx, ay + math.floor(6 * sc), 6, U.ass_escape(MI.bidi(mstate, title)), {
                size = fs, color = T.C.text_muted,
            })
        else
            local lx = ax + math.floor(10 * sc)
            MUI.draw_rect(ass, lx - 3, ay, lx + tw + 3, ay + math.floor(13 * sc), {
                color = T.C.opt_pane_bg, opacity = 1.0,
            })
            MUI.draw_text(ass, lx, ay + math.floor(6 * sc), 4, U.ass_escape(MI.bidi(mstate, title)), {
                size = fs, color = T.C.text_muted,
            })
        end
    end
end

function W.button(ass, ax, ay, bx, by, label, focused, disabled, state, mstate, actions, on_click)
    local sc = T.get_scale(state)
    local r = {ax = ax, ay = ay, bx = bx, by = by}
    local hov = (not disabled) and (not mstate.opt_dropdown) and U.in_rect(state.mouse_x, state.mouse_y, r)
    MUI.draw_rect(ass, ax, ay, bx, by, {
        color = disabled and T.C.opt_pane_bg or (hov and T.C.btn_hover or T.C.btn_bg),
        opacity = 1.0,
        border = 1,
        border_color = disabled and T.C.opt_group_border or ((focused or hov) and T.C.accent or T.C.btn_border),
    })
    MUI.draw_text(ass, (ax + bx) / 2, (ay + by) / 2, 5, U.ass_escape(MI.bidi(mstate, label)), {
        size = 12 * sc,
        color = disabled and T.C.text_disabled or T.C.text_bright,
    })
    if not disabled and on_click then
        actions.register_hitbox(r, on_click)
    end
    return r
end

function W.checkbox(ass, x, y, w, label, checked, enabled, state, mstate, actions, on_toggle)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    if enabled == nil then enabled = true end
    local sz = math.floor(13 * sc)
    local h = math.floor(20 * sc)
    local cy = y + math.floor(h / 2)
    if rtl then
        MUI.draw_checkbox(ass, x + w - math.floor(sz / 2), cy, sz, checked == true, enabled, 1.0)
        MUI.draw_text(ass, x + w - sz - math.floor(7 * sc), cy, 6, U.ass_escape(MI.bidi(mstate, label)), {
            size = 11.8 * sc,
            color = enabled and T.C.text or T.C.text_disabled,
            clip = string.format('\\clip(%d,%d,%d,%d)', x, y, x + w - sz - 4, y + h),
        })
    else
        MUI.draw_checkbox(ass, x + math.floor(sz / 2), cy, sz, checked == true, enabled, 1.0)
        MUI.draw_text(ass, x + sz + math.floor(7 * sc), cy, 4, U.ass_escape(MI.bidi(mstate, label)), {
            size = 11.8 * sc,
            color = enabled and T.C.text or T.C.text_disabled,
            clip = string.format('\\clip(%d,%d,%d,%d)', x + sz + 4, y, x + w, y + h),
        })
    end
    if enabled and on_toggle then
        actions.register_hitbox({ax = x, ay = y, bx = x + w, by = y + h}, on_toggle)
    end
    return h
end

function W.radio(ass, x, y, w, label, selected, enabled, state, mstate, actions, on_select)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    if enabled == nil then enabled = true end
    local sz = math.floor(13 * sc)
    local r = sz / 2
    local h = math.floor(20 * sc)
    local cy = y + math.floor(h / 2)
    local cx = rtl and (x + w - r) or (x + r)

    MUI.draw_rect(ass, cx - r, cy - r, cx + r, cy + r, {
        color = selected and (enabled and T.C.accent or T.C.btn_bg) or T.C.input_bg,
        opacity = 1.0,
        radius = r,
        border = 1,
        border_color = selected and (enabled and T.C.accent or T.C.btn_border) or (enabled and T.C.menu_border or T.C.opt_group_border),
    })
    if selected then
        local ir = math.max(2, r * 0.42)
        MUI.draw_rect(ass, cx - ir, cy - ir, cx + ir, cy + ir, {
            color = enabled and T.C.text_bright or T.C.text_disabled,
            opacity = 1.0,
            radius = ir,
        })
    end
    if label and label ~= '' then
        if rtl then
            MUI.draw_text(ass, x + w - sz - math.floor(7 * sc), cy, 6, U.ass_escape(MI.bidi(mstate, label)), {
                size = 11.8 * sc,
                color = enabled and T.C.text or T.C.text_disabled,
                clip = string.format('\\clip(%d,%d,%d,%d)', x, y, x + w - sz - 4, y + h),
            })
        else
            MUI.draw_text(ass, x + sz + math.floor(7 * sc), cy, 4, U.ass_escape(MI.bidi(mstate, label)), {
                size = 11.8 * sc,
                color = enabled and T.C.text or T.C.text_disabled,
                clip = string.format('\\clip(%d,%d,%d,%d)', x + sz + 4, y, x + w, y + h),
            })
        end
    end
    if enabled and on_select then
        actions.register_hitbox({ax = x, ay = y, bx = x + w, by = y + h}, on_select)
    end
    return h
end

function W.spinner(ass, x, y, w, h, val_str, suffix, enabled, state, mstate, actions, on_dec, on_inc)
    local sc = T.get_scale(state)
    if enabled == nil then enabled = true end
    local btn_w = math.floor(16 * sc)
    local box_bx = x + w
    MUI.draw_rect(ass, x, y, box_bx, y + h, {
        color = T.C.input_bg, opacity = 1.0, border = 1,
        border_color = enabled and T.C.input_border or T.C.opt_group_border,
    })
    MUI.draw_text(ass, box_bx - btn_w - math.floor(6 * sc), y + math.floor(h / 2), 6, U.ass_escape(tostring(val_str)), {
        size = 11.5 * sc, color = enabled and T.C.text_bright or T.C.text_disabled,
    })
    local mid_y = y + math.floor(h / 2)
    local up_r = {ax = box_bx - btn_w, ay = y + 1, bx = box_bx - 1, by = mid_y}
    local dn_r = {ax = box_bx - btn_w, ay = mid_y, bx = box_bx - 1, by = y + h - 1}
    local up_hov = enabled and (not mstate.opt_dropdown) and U.in_rect(state.mouse_x, state.mouse_y, up_r)
    local dn_hov = enabled and (not mstate.opt_dropdown) and U.in_rect(state.mouse_x, state.mouse_y, dn_r)

    MUI.draw_rect(ass, up_r.ax, up_r.ay, up_r.bx, up_r.by, {color = up_hov and T.C.btn_hover or T.C.btn_bg, opacity = 1.0})
    MUI.draw_rect(ass, dn_r.ax, dn_r.ay, dn_r.bx, dn_r.by, {color = dn_hov and T.C.btn_hover or T.C.btn_bg, opacity = 1.0})
    MUI.draw_line(ass, up_r.ax, mid_y, up_r.bx, mid_y, T.C.hairline, 1.0, 1)
    MUI.draw_text(ass, (up_r.ax + up_r.bx) / 2, (up_r.ay + up_r.by) / 2, 5, '▲', {size = 7 * sc, raw_size = true, color = enabled and T.C.text or T.C.text_disabled})
    MUI.draw_text(ass, (dn_r.ax + dn_r.bx) / 2, (dn_r.ay + dn_r.by) / 2, 5, '▼', {size = 7 * sc, raw_size = true, color = enabled and T.C.text or T.C.text_disabled})

    if enabled then
        if on_inc then actions.register_hitbox(up_r, on_inc) end
        if on_dec then actions.register_hitbox(dn_r, on_dec) end
    end

    if suffix and suffix ~= '' then
        MUI.draw_text(ass, box_bx + math.floor(6 * sc), mid_y, 4, U.ass_escape(suffix), {
            size = 11.5 * sc, color = enabled and T.C.text_muted or T.C.text_disabled,
        })
    end
end

function W.textbox(ass, id, x, y, w, h, text, enabled, state, mstate, actions, on_focus)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    if enabled == nil then enabled = true end
    local focused = (mstate.opt_focus_input == id)
    local r = {ax = x, ay = y, bx = x + w, by = y + h}
    MUI.draw_rect(ass, r.ax, r.ay, r.bx, r.by, {
        color = T.C.input_bg, opacity = 1.0, border = 1,
        border_color = focused and T.C.accent or (enabled and T.C.input_border or T.C.opt_group_border),
    })
    local disp = tostring(text or '') .. (focused and '_' or '')
    MUI.draw_text(ass, rtl and (x + w - math.floor(6 * sc)) or (x + math.floor(6 * sc)), y + math.floor(h / 2), rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, disp)), {
        size = 11.5 * sc,
        color = enabled and T.C.text_bright or T.C.text_disabled,
        clip = string.format('\\clip(%d,%d,%d,%d)', x + 3, y + 1, x + w - 3, y + h - 1),
    })
    if enabled and on_focus then
        actions.register_hitbox(r, on_focus)
    end
    return r
end

function W.dropdown(ass, id, x, y, w, h, current_label, options, enabled, state, mstate, actions, on_select)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    if enabled == nil then enabled = true end
    local r = {ax = x, ay = y, bx = x + w, by = y + h}
    local is_open = (mstate.opt_dropdown and mstate.opt_dropdown.id == id)
    local hov = enabled and (not mstate.opt_dropdown) and U.in_rect(state.mouse_x, state.mouse_y, r)
    MUI.draw_rect(ass, r.ax, r.ay, r.bx, r.by, {
        color = hov and T.C.menu_hover or T.C.input_bg,
        opacity = 1.0,
        border = 1,
        border_color = is_open and T.C.accent or (enabled and T.C.input_border or T.C.opt_group_border),
    })
    local arrow_w = math.floor(20 * sc)
    if rtl then
        MUI.draw_text(ass, x + w - math.floor(7 * sc), y + math.floor(h / 2), 6, U.ass_escape(MI.bidi(mstate, current_label or '')), {
            size = 11.5 * sc,
            color = enabled and T.C.text_bright or T.C.text_disabled,
            clip = string.format('\\clip(%d,%d,%d,%d)', x + arrow_w, y + 1, x + w - 3, y + h - 1),
        })
        MUI.draw_icon(ass, 'caret_down', x + math.floor(arrow_w / 2), y + math.floor(h / 2),
            math.floor(9 * sc), enabled and T.C.icon or T.C.icon_disabled, 1.0)
    else
        MUI.draw_text(ass, x + math.floor(7 * sc), y + math.floor(h / 2), 4, U.ass_escape(MI.bidi(mstate, current_label or '')), {
            size = 11.5 * sc,
            color = enabled and T.C.text_bright or T.C.text_disabled,
            clip = string.format('\\clip(%d,%d,%d,%d)', x + 3, y + 1, x + w - arrow_w, y + h - 1),
        })
        MUI.draw_icon(ass, 'caret_down', x + w - math.floor(arrow_w / 2), y + math.floor(h / 2),
            math.floor(9 * sc), enabled and T.C.icon or T.C.icon_disabled, 1.0)
    end
    if enabled and on_select then
        actions.register_hitbox(r, function()
            if is_open then
                mstate.opt_dropdown = nil
            else
                mstate.opt_dropdown = {id = id, rect = r, options = options, on_select = on_select}
            end
            actions.request_render()
        end)
    end
    return r
end

function W.render_dropdown_overlay(ass, state, mstate, actions)
    local dd = mstate.opt_dropdown
    if not dd or not dd.options or #dd.options == 0 then return end
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local rh = math.floor(22 * sc)
    local ax = dd.rect.ax
    local w = math.max(dd.rect.bx - dd.rect.ax, math.floor(110 * sc))
    local max_vis = math.min(#dd.options, 10)
    local h = max_vis * rh + 2
    local ay = dd.rect.by
    if ay + h > state.height - 6 then
        ay = math.max(6, dd.rect.ay - h)
    end
    local box = {ax = ax, ay = ay, bx = ax + w, by = ay + h}
    dd.popup_rect = box

    MUI.draw_rect(ass, box.ax, box.ay, box.bx, box.by, {
        color = T.C.menu_bg, opacity = 1.0, border = 1, border_color = T.C.accent,
    })
    for i = 1, max_vis do
        local opt = dd.options[i]
        local ry = ay + 1 + (i - 1) * rh
        local rr = {ax = ax + 1, ay = ry, bx = ax + w - 1, by = ry + rh}
        local hov = U.in_rect(state.mouse_x, state.mouse_y, rr)
        if hov then
            MUI.draw_rect(ass, rr.ax, rr.ay, rr.bx, rr.by, {color = T.C.menu_hover, opacity = 1.0})
        end
        MUI.draw_text(ass, rtl and (rr.bx - math.floor(7 * sc)) or (rr.ax + math.floor(7 * sc)), ry + math.floor(rh / 2), rtl and 6 or 4,
            U.ass_escape(MI.bidi(mstate, opt.label or tostring(opt.val))), {
                size = 11.5 * sc, color = hov and T.C.text_bright or T.C.text,
                clip = string.format('\\clip(%d,%d,%d,%d)', rr.ax + 2, ry, rr.bx - 2, ry + rh),
            })
        actions.register_hitbox(rr, function()
            mstate.opt_dropdown = nil
            if dd.on_select then dd.on_select(opt.val, opt) end
            actions.request_render()
        end)
    end
end

function W.slider(ass, id, x, y, w, val, min_v, max_v, left_lbl, right_lbl, state, mstate, actions, on_change)
    local sc = T.get_scale(state)
    local h = math.floor(22 * sc)
    local cy = y + math.floor(h / 2)
    local tr_ax = x + (left_lbl and math.floor(24 * sc) or 0)
    local tr_bx = x + w - (right_lbl and math.floor(28 * sc) or 0)
    local tr_h = math.max(3, math.floor(3 * sc))
    local pct = U.clamp(0, (val - min_v) / math.max(1, max_v - min_v), 1)
    local tx = math.floor(tr_ax + pct * (tr_bx - tr_ax))

    if left_lbl then
        MUI.draw_text(ass, x, cy, 4, left_lbl, {size = 10.5 * sc, color = T.C.text_muted})
    end
    if right_lbl then
        MUI.draw_text(ass, x + w, cy, 6, right_lbl, {size = 10.5 * sc, color = T.C.text_muted})
    end

    MUI.draw_rect(ass, tr_ax, cy - math.floor(tr_h / 2), tr_bx, cy + math.ceil(tr_h / 2), {
        color = T.C.slider_track, opacity = 1.0,
    })
    if tx > tr_ax then
        MUI.draw_rect(ass, tr_ax, cy - math.floor(tr_h / 2), tx, cy + math.ceil(tr_h / 2), {
            color = T.C.accent, opacity = 1.0,
        })
    end
    local r = math.floor(5 * sc)
    MUI.draw_rect(ass, tx - r, cy - r, tx + r, cy + r, {
        color = T.C.accent, opacity = 1.0, radius = r,
    })

    local hit = {ax = tr_ax - 4, ay = y, bx = tr_bx + 4, by = y + h}
    if on_change then
        actions.register_hitbox(hit, function()
            mstate.opt_slider_drag = {
                id = id, track_ax = tr_ax, track_bx = tr_bx,
                min = min_v, max = max_v, on_change = on_change,
            }
            local p = U.clamp(0, (state.mouse_x - tr_ax) / math.max(1, tr_bx - tr_ax), 1)
            on_change(math.floor(min_v + p * (max_v - min_v) + 0.5))
            actions.request_render()
        end)
    end
    return h
end

return W
