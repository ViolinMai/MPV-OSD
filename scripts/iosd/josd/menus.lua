local JUI = require('josd/ui')
local U = require('lib/utils')
local I18N = require('lib/i18n')
local utils = require('mp.utils')
local IOSDMenus = require('elements/menus')

local Menus = {}

local function draw_panel_frame(ass, state, actions, title, subtitle, icon_kind, panel_w, panel_h, header_extra)
    local vis = state.vis
    local sc = state.ui_scale or 1.0
    local rtl = I18N.is_rtl(state)
    local margin_x = math.floor(20 * sc)
    local bottom_margin = math.floor(96 * sc)

    local mx = margin_x
    local my = math.max(math.floor(20 * sc), state.height - bottom_margin - panel_h)
    local mrect = {ax = mx, ay = my, bx = mx + panel_w, by = my + panel_h}
    state.popup_rect = mrect

    JUI.draw_rect(ass, mrect.ax, mrect.ay, mrect.bx, mrect.by, {
        color = JUI.C.dark_bg,
        opacity = 0.95 * vis,
        radius = math.floor(16 * sc),
        border = 1 * sc,
        border_color = JUI.C.white,
        border_opacity = 0.15 * vis,
    })

    local pad = math.floor(16 * sc)
    local ibox_sz = math.floor(38 * sc)
    local cls_sz = math.floor(28 * sc)

    local ibox, cls_rect, tx, t_align
    if rtl then
        ibox = {ax = mrect.bx - pad - ibox_sz, ay = mrect.ay + pad, bx = mrect.bx - pad, by = mrect.ay + pad + ibox_sz}
        cls_rect = {ax = mrect.ax + pad, ay = mrect.ay + pad + math.floor(5 * sc), bx = mrect.ax + pad + cls_sz, by = mrect.ay + pad + math.floor(5 * sc) + cls_sz}
        tx = ibox.ax - math.floor(12 * sc)
        t_align = 6
    else
        ibox = {ax = mrect.ax + pad, ay = mrect.ay + pad, bx = mrect.ax + pad + ibox_sz, by = mrect.ay + pad + ibox_sz}
        cls_rect = {ax = mrect.bx - pad - cls_sz, ay = mrect.ay + pad + math.floor(5 * sc), bx = mrect.bx - pad, by = mrect.ay + pad + math.floor(5 * sc) + cls_sz}
        tx = ibox.bx + math.floor(12 * sc)
        t_align = 4
    end

    JUI.draw_rect(ass, ibox.ax, ibox.ay, ibox.bx, ibox.by, {
        color = JUI.C.gold,
        opacity = 0.16 * vis,
        radius = math.floor(10 * sc),
        border = 1 * sc,
        border_color = JUI.C.gold,
        border_opacity = 0.35 * vis,
    })
    JUI.draw_icon(ass, icon_kind, (ibox.ax + ibox.bx) / 2, (ibox.ay + ibox.by) / 2, math.floor(18 * sc), JUI.C.gold_light, vis)

    JUI.draw_text(ass, tx, mrect.ay + pad + math.floor(11 * sc), t_align, title, {
        size = 15.5 * sc, bold = true, color = JUI.C.white, opacity = vis,
    })
    JUI.draw_text(ass, tx, mrect.ay + pad + math.floor(31 * sc), t_align, subtitle, {
        size = 11 * sc, bold = false, color = JUI.C.muted, opacity = 0.85 * vis,
    })

    -- Close button
    local cls_hov = U.in_rect(state.mouse_x, state.mouse_y, cls_rect)
    if cls_hov then
        JUI.draw_rect(ass, cls_rect.ax, cls_rect.ay, cls_rect.bx, cls_rect.by, {
            color = JUI.C.white, opacity = 0.14 * vis, radius = math.floor(cls_sz / 2),
        })
    end
    JUI.draw_icon(ass, 'close', (cls_rect.ax + cls_rect.bx) / 2, (cls_rect.ay + cls_rect.by) / 2, math.floor(13 * sc), JUI.C.muted, vis)
    actions.register_hitbox(cls_rect, function()
        state.active_popup = nil
        actions.request_render()
    end)

    -- Link Stream button beside Close button (only on settings panel)
    if not header_extra and (state.active_popup == 'settings' or state.active_popup == 'extra') then
        local l_gap = math.floor(6 * sc)
        local lrect
        if rtl then
            lrect = {ax = cls_rect.bx + l_gap, ay = cls_rect.ay, bx = cls_rect.bx + l_gap + cls_sz, by = cls_rect.by}
        else
            lrect = {ax = cls_rect.ax - l_gap - cls_sz, ay = cls_rect.ay, bx = cls_rect.ax - l_gap, by = cls_rect.by}
        end
        local l_hov = U.in_rect(state.mouse_x, state.mouse_y, lrect)
        JUI.draw_rect(ass, lrect.ax, lrect.ay, lrect.bx, lrect.by, {
            color = l_hov and JUI.C.gold or JUI.C.pill_bg,
            opacity = (l_hov and 0.22 or 0.70) * vis,
            radius = math.floor(cls_sz / 2),
            border = 1 * sc,
            border_color = l_hov and JUI.C.gold or JUI.C.white,
            border_opacity = (l_hov and 0.65 or 0.10) * vis,
        })
        JUI.draw_icon(ass, 'link', (lrect.ax + lrect.bx) / 2, (lrect.ay + lrect.by) / 2, math.floor(13 * sc), l_hov and JUI.C.gold_bright or JUI.C.muted, vis)
        actions.register_hitbox(lrect, function()
            actions.open_stream_dialog()
        end)
    end

    -- Optional small toggle pill next to close button (e.g. Raw Names toggle)
    if header_extra then
        local ew = math.max(math.floor(46 * sc), JUI.estimate_text_width(header_extra.label, 10.5 * sc, true) + math.floor(16 * sc))
        local eh = math.floor(24 * sc)
        local ey = mrect.ay + pad + math.floor(7 * sc)
        local erect
        if rtl then
            erect = {ax = cls_rect.bx + math.floor(8 * sc), ay = ey, bx = cls_rect.bx + math.floor(8 * sc) + ew, by = ey + eh}
        else
            erect = {ax = cls_rect.ax - math.floor(8 * sc) - ew, ay = ey, bx = cls_rect.ax - math.floor(8 * sc), by = ey + eh}
        end
        local ehov = U.in_rect(state.mouse_x, state.mouse_y, erect)
        JUI.draw_rect(ass, erect.ax, erect.ay, erect.bx, erect.by, {
            color = header_extra.active and JUI.C.gold or (ehov and JUI.C.white or JUI.C.pill_bg),
            opacity = (header_extra.active and 0.24 or (ehov and 0.16 or 0.75)) * vis,
            radius = math.floor(7 * sc),
            border = 1 * sc,
            border_color = header_extra.active and JUI.C.gold or JUI.C.white,
            border_opacity = (header_extra.active and 0.70 or 0.16) * vis,
        })
        JUI.draw_text(ass, (erect.ax + erect.bx) / 2, (erect.ay + erect.by) / 2, 5, header_extra.label, {
            size = 10.5 * sc, bold = true,
            color = header_extra.active and JUI.C.gold_light or JUI.C.muted,
            opacity = vis,
        })
        actions.register_hitbox(erect, header_extra.action)
    end

    local div_y = mrect.ay + pad + ibox_sz + math.floor(14 * sc)
    JUI.draw_rect(ass, mrect.ax + pad, div_y, mrect.bx - pad, div_y + math.max(1, math.floor(1 * sc)), {
        color = JUI.C.white, opacity = 0.08 * vis,
    })

    return mrect, div_y + math.floor(12 * sc)
end

local function draw_status_pill(ass, irect, rtl, text, tone, vis, sc, clip)
    local pw = math.max(math.floor(44 * sc), JUI.estimate_text_width(text, 10.5 * sc, true) + math.floor(16 * sc))
    local ph = math.floor(22 * sc)
    local py = irect.ay + math.floor(((irect.by - irect.ay) - ph) / 2)
    local px1, px2
    if rtl then
        px1 = irect.ax + math.floor(8 * sc)
        px2 = px1 + pw
    else
        px2 = irect.bx - math.floor(8 * sc)
        px1 = px2 - pw
    end

    local bg_col, bg_op, bd_col, bd_op, txt_col
    if tone == 'on' then
        bg_col, bg_op, bd_col, bd_op, txt_col = JUI.C.gold, 0.24, JUI.C.gold, 0.75, JUI.C.gold_bright
    elseif tone == 'accent' then
        bg_col, bg_op, bd_col, bd_op, txt_col = JUI.C.gold, 0.15, JUI.C.gold, 0.45, JUI.C.gold_light
    else
        bg_col, bg_op, bd_col, bd_op, txt_col = JUI.C.pill_bg, 0.85, JUI.C.white, 0.14, JUI.C.muted
    end

    JUI.draw_rect(ass, px1, py, px2, py + ph, {
        color = bg_col, opacity = bg_op * vis, radius = math.floor(6 * sc),
        border = 1 * sc, border_color = bd_col, border_opacity = bd_op * vis,
        clip = clip,
    })
    JUI.draw_text(ass, (px1 + px2) / 2, py + ph / 2, 5, U.ass_escape(text), {
        size = 10.5 * sc, bold = true, color = txt_col, opacity = vis, clip = clip,
    })
    return pw + math.floor(16 * sc)
end

local function draw_list_row(ass, state, actions, it, irect, hit_rect, list_ay, list_by, row_h, rtl, vis, sc, clip)
    local hov = U.in_rect(state.mouse_x, state.mouse_y, hit_rect)
    if it.active or (hov and it.selectable ~= false and not it.stepper) then
        JUI.draw_rect(ass, irect.ax, irect.ay, irect.bx, irect.by, {
            color = it.active and JUI.C.gold or JUI.C.white,
            opacity = (it.active and 0.14 or 0.10) * vis,
            radius = math.floor(10 * sc),
            border = it.active and (1 * sc) or 0,
            border_color = JUI.C.gold,
            border_opacity = 0.35 * vis,
            clip = clip,
        })
    end

    if it.stepper then
        local btn_w = math.floor(26 * sc)
        local val_w = math.floor(54 * sc)
        local bh = math.floor(24 * sc)
        local by1 = irect.ay + math.floor((row_h - bh) / 2)
        local bx_start = rtl and (irect.ax + math.floor(8 * sc)) or (irect.bx - math.floor(8 * sc) - (btn_w * 2 + val_w + math.floor(8 * sc)))

        local m_rect = {ax = bx_start, ay = by1, bx = bx_start + btn_w, by = by1 + bh}
        local v_rect = {ax = m_rect.bx + math.floor(4 * sc), ay = by1, bx = m_rect.bx + math.floor(4 * sc) + val_w, by = by1 + bh}
        local p_rect = {ax = v_rect.bx + math.floor(4 * sc), ay = by1, bx = v_rect.bx + math.floor(4 * sc) + btn_w, by = by1 + bh}

        local m_hov = U.in_rect(state.mouse_x, state.mouse_y, m_rect)
        local v_hov = U.in_rect(state.mouse_x, state.mouse_y, v_rect)
        local p_hov = U.in_rect(state.mouse_x, state.mouse_y, p_rect)

        JUI.draw_rect(ass, m_rect.ax, m_rect.ay, m_rect.bx, m_rect.by, {
            color = m_hov and JUI.C.gold or JUI.C.pill_bg, opacity = (m_hov and 0.30 or 0.85) * vis, radius = math.floor(6 * sc),
            border = 1 * sc, border_color = m_hov and JUI.C.gold or JUI.C.white, border_opacity = (m_hov and 0.70 or 0.16) * vis, clip = clip,
        })
        JUI.draw_text(ass, (m_rect.ax + m_rect.bx) / 2, by1 + bh / 2, 5, '−', {size = 13 * sc, bold = true, color = JUI.C.white, opacity = vis, clip = clip})
        actions.register_hitbox(m_rect, it.stepper.dec)

        JUI.draw_rect(ass, v_rect.ax, v_rect.ay, v_rect.bx, v_rect.by, {
            color = v_hov and JUI.C.gold or JUI.C.pill_bg, opacity = (v_hov and 0.22 or 0.60) * vis, radius = math.floor(6 * sc),
            border = 1 * sc, border_color = JUI.C.white, border_opacity = 0.10 * vis, clip = clip,
        })
        JUI.draw_text(ass, (v_rect.ax + v_rect.bx) / 2, by1 + bh / 2, 5, U.ass_escape(it.stepper.val), {size = 10.5 * sc, bold = true, color = JUI.C.gold_light, opacity = vis, clip = clip})
        if it.stepper.reset then actions.register_hitbox(v_rect, it.stepper.reset) end

        JUI.draw_rect(ass, p_rect.ax, p_rect.ay, p_rect.bx, p_rect.by, {
            color = p_hov and JUI.C.gold or JUI.C.pill_bg, opacity = (p_hov and 0.30 or 0.85) * vis, radius = math.floor(6 * sc),
            border = 1 * sc, border_color = p_hov and JUI.C.gold or JUI.C.white, border_opacity = (p_hov and 0.70 or 0.16) * vis, clip = clip,
        })
        JUI.draw_text(ass, (p_rect.ax + p_rect.bx) / 2, by1 + bh / 2, 5, '+', {size = 13 * sc, bold = true, color = JUI.C.white, opacity = vis, clip = clip})
        actions.register_hitbox(p_rect, it.stepper.inc)

        local opp_res = btn_w * 2 + val_w + math.floor(24 * sc)
        local label_txt = I18N.bidi(state, it.label)
        if rtl then
            local rx = irect.bx - math.floor(12 * sc)
            local tclip = string.format('\\clip(%d,%d,%d,%d)', irect.ax + opp_res, math.max(list_ay, irect.ay), rx + 2, math.min(list_by, irect.by))
            JUI.draw_text(ass, rx, irect.ay + row_h / 2, 6, U.ass_escape(label_txt), {size = 12.5 * sc, color = JUI.C.white, opacity = vis, clip = tclip})
        else
            local lx = irect.ax + math.floor(12 * sc)
            local tclip = string.format('\\clip(%d,%d,%d,%d)', lx - 2, math.max(list_ay, irect.ay), irect.bx - opp_res, math.min(list_by, irect.by))
            JUI.draw_text(ass, lx, irect.ay + row_h / 2, 4, U.ass_escape(label_txt), {size = 12.5 * sc, color = JUI.C.white, opacity = vis, clip = tclip})
        end
        return
    end

    local opp_reserve = math.floor(14 * sc)
    if it.active then
        local chk_x = rtl and (irect.ax + math.floor(15 * sc)) or (irect.bx - math.floor(15 * sc))
        JUI.draw_icon(ass, 'check', chk_x, irect.ay + row_h / 2, math.floor(13 * sc), JUI.C.gold_light, vis)
        opp_reserve = math.floor(30 * sc)
    end

    if it.badge and it.badge ~= '' then
        local bw = math.max(math.floor(34 * sc), JUI.estimate_text_width(it.badge, 9.5 * sc, true) + math.floor(12 * sc))
        local bh = math.floor(19 * sc)
        local b_ay = irect.ay + math.floor((row_h - bh) / 2)
        local b_ax, b_bx
        if rtl then
            b_ax = irect.ax + math.floor(30 * sc)
            b_bx = b_ax + bw
        else
            b_bx = irect.bx - math.floor(30 * sc)
            b_ax = b_bx - bw
        end
        JUI.draw_rect(ass, b_ax, b_ay, b_bx, b_ay + bh, {
            color = JUI.C.pill_bg, opacity = 0.92 * vis, radius = math.floor(5 * sc),
            border = 1 * sc, border_color = it.active and JUI.C.gold or JUI.C.white,
            border_opacity = (it.active and 0.45 or 0.16) * vis, clip = clip,
        })
        JUI.draw_text(ass, (b_ax + b_bx) / 2, b_ay + bh / 2, 5, U.ass_escape(it.badge), {
            size = 9.5 * sc, bold = true, color = it.active and JUI.C.gold_light or JUI.C.muted, opacity = vis, clip = clip,
        })
        opp_reserve = math.floor(38 * sc) + bw

        if it.lang_badge and it.lang_badge ~= '' then
            local lw = JUI.estimate_text_width(it.lang_badge, 10.5 * sc, true)
            local lgap = math.floor(8 * sc)
            if rtl then
                JUI.draw_text(ass, b_bx + lgap, irect.ay + row_h / 2, 4, U.ass_escape(it.lang_badge), {
                    size = 10.5 * sc, bold = true, color = it.active and JUI.C.gold_light or JUI.C.muted, opacity = 0.90 * vis, clip = clip,
                })
            else
                JUI.draw_text(ass, b_ax - lgap, irect.ay + row_h / 2, 6, U.ass_escape(it.lang_badge), {
                    size = 10.5 * sc, bold = true, color = it.active and JUI.C.gold_light or JUI.C.muted, opacity = 0.90 * vis, clip = clip,
                })
            end
            opp_reserve = opp_reserve + lgap + lw + math.floor(6 * sc)
        end
    end

    local text_col = it.active and JUI.C.gold_light or JUI.C.white
    local label_txt = I18N.bidi(state, it.label)
    if rtl then
        local rx = irect.bx - math.floor(12 * sc)
        local tclip = string.format('\\clip(%d,%d,%d,%d)', irect.ax + opp_reserve, math.max(list_ay, irect.ay), rx + 2, math.min(list_by, irect.by))
        JUI.draw_text(ass, rx, irect.ay + row_h / 2, 6, U.ass_escape(label_txt), {
            size = 13 * sc, bold = it.active or false, color = text_col,
            opacity = vis * (it.selectable == false and 0.5 or 1), clip = tclip,
        })
    else
        local lx = irect.ax + math.floor(12 * sc)
        local tclip = string.format('\\clip(%d,%d,%d,%d)', lx - 2, math.max(list_ay, irect.ay), irect.bx - opp_reserve, math.min(list_by, irect.by))
        JUI.draw_text(ass, lx, irect.ay + row_h / 2, 4, U.ass_escape(label_txt), {
            size = 13 * sc, bold = it.active or false, color = text_col,
            opacity = vis * (it.selectable == false and 0.5 or 1), clip = tclip,
        })
    end

    if it.action then
        actions.register_hitbox(hit_rect, it.action)
    end
end

local function render_list_panel(ass, state, actions, title, subtitle, icon_kind, items, header_extra, pinned_items)
    local vis = state.vis
    local sc = state.ui_scale or 1.0
    local rtl = I18N.is_rtl(state)
    pinned_items = pinned_items or {}

    local min_w = math.floor(340 * sc)
    local max_w = math.min(math.floor(490 * sc), state.width - math.floor(44 * sc))
    local badge_col_w = math.floor(46 * sc)
    local check_col_w = math.floor(28 * sc)
    local needed_w = min_w
    for _, list in ipairs({pinned_items, items}) do
        for _, it in ipairs(list) do
            local tw = JUI.estimate_text_width(it.label, 13 * sc, it.active)
            local b_extra = badge_col_w
            if it.badge and it.badge ~= '' then
                b_extra = math.max(b_extra, JUI.estimate_text_width(it.badge, 9.5 * sc, true) + math.floor(20 * sc))
            end
            if it.lang_badge and it.lang_badge ~= '' then
                b_extra = b_extra + JUI.estimate_text_width(it.lang_badge, 10.5 * sc, true) + math.floor(16 * sc)
            end
            local extra = it.stepper and math.floor(145 * sc) or (b_extra + check_col_w)
            local row_need = tw + extra + math.floor(64 * sc)
            if row_need > needed_w then needed_w = row_need end
        end
    end
    local panel_w = U.clamp(min_w, needed_w, max_w)

    local row_h = math.floor(36 * sc)
    local gap = math.floor(4 * sc)
    local header_h = math.floor(82 * sc)
    local pinned_h = #pinned_items > 0 and (#pinned_items * (row_h + gap) + math.floor(10 * sc)) or 0
    local max_scroll_rows = #pinned_items > 0 and 6 or 8
    local vis_rows = math.min(math.max(1, #items), max_scroll_rows)
    local view_h = vis_rows * (row_h + gap)
    local panel_h = header_h + pinned_h + view_h + math.floor(16 * sc)

    local mrect, cur_y = draw_panel_frame(ass, state, actions, title, subtitle, icon_kind, panel_w, panel_h, header_extra)
    local pad = math.floor(14 * sc)

    -- Fixed (non-scrolling) top section
    if #pinned_items > 0 then
        local pin_by = cur_y + #pinned_items * (row_h + gap)
        local pclip = string.format('\\clip(%d,%d,%d,%d)', mrect.ax, cur_y, mrect.bx, pin_by)
        for idx, it in ipairs(pinned_items) do
            local iy = cur_y + (idx - 1) * (row_h + gap)
            local irect = {ax = mrect.ax + pad, ay = iy, bx = mrect.bx - pad, by = iy + row_h}
            draw_list_row(ass, state, actions, it, irect, irect, cur_y, pin_by, row_h, rtl, vis, sc, pclip)
        end
        local div_y = pin_by + math.floor(3 * sc)
        JUI.draw_rect(ass, mrect.ax + pad, div_y, mrect.bx - pad, div_y + math.max(1, math.floor(1 * sc)), {
            color = JUI.C.white, opacity = 0.10 * vis,
        })
        cur_y = div_y + math.floor(8 * sc)
    end

    local list_ay = cur_y
    local list_by = mrect.by - math.floor(12 * sc)
    local total_h = #items * (row_h + gap)
    local max_scroll = math.max(0, total_h - (list_by - list_ay))
    state.popup_scroll_y = U.clamp(0, state.popup_scroll_y or 0, max_scroll)
    local clip = string.format('\\clip(%d,%d,%d,%d)', mrect.ax, list_ay, mrect.bx, list_by)

    for idx, it in ipairs(items) do
        local iy = list_ay + (idx - 1) * (row_h + gap) - state.popup_scroll_y
        if iy + row_h > list_ay and iy < list_by then
            local irect = {ax = mrect.ax + pad, ay = iy, bx = mrect.bx - pad, by = iy + row_h}
            local hit_rect = {ax = irect.ax, ay = math.max(list_ay, irect.ay), bx = irect.bx, by = math.min(list_by, irect.by)}
            draw_list_row(ass, state, actions, it, irect, hit_rect, list_ay, list_by, row_h, rtl, vis, sc, clip)
        end
    end

    if max_scroll > 0 then
        local vh = list_by - list_ay
        local sb_id = 'josd_popup_list'
        local sb_h = math.max(math.floor(24 * sc), (vh / total_h) * vh)
        local sb_y = list_ay + (state.popup_scroll_y / max_scroll) * (vh - sb_h)
        local sbx_base = rtl and (mrect.ax + math.floor(4 * sc)) or (mrect.bx - math.floor(9 * sc))
        local base_tr = {ax = sbx_base, ay = list_ay, bx = sbx_base + math.floor(5 * sc), by = list_by}
        local sb_hov, sb_drag = actions.is_scrollbar_active(sb_id, base_tr)
        local sb_w = math.floor((sb_drag and 8 or (sb_hov and 7 or 4)) * sc)
        local sbx = rtl and (mrect.ax + math.floor(4 * sc)) or (mrect.bx - math.floor(4 * sc) - sb_w)
        local track_r = {ax = sbx, ay = list_ay, bx = sbx + sb_w, by = list_by}
        local thumb_r = {ax = sbx, ay = sb_y, bx = sbx + sb_w, by = sb_y + sb_h}
        JUI.draw_rect(ass, track_r.ax, track_r.ay, track_r.bx, track_r.by, {
            color = JUI.C.white, opacity = (sb_hov or sb_drag) and (0.16 * vis) or (0.08 * vis), radius = math.floor(sb_w / 2),
        })
        JUI.draw_rect(ass, thumb_r.ax, thumb_r.ay, thumb_r.bx, thumb_r.by, {
            color = (sb_drag or sb_hov) and JUI.C.gold_bright or JUI.C.gold,
            opacity = (sb_drag and 1.0 or (sb_hov and 0.85 or 0.55)) * vis,
            radius = math.floor(sb_w / 2),
        })
        actions.register_scrollbar(track_r, thumb_r, max_scroll, vh, total_h,
            function() return state.popup_scroll_y or 0 end,
            function(v) state.popup_scroll_y = v end,
            sb_id
        )
    end
end


local function render_settings_panel(ass, state, actions)
    local vis = state.vis
    local sc = state.ui_scale or 1.0
    local rtl = I18N.is_rtl(state)
    local panel_w = math.floor(365 * sc)
    local pad = math.floor(16 * sc)

    local active_shaders = mp.get_property_native('glsl-shaders') or {}
    local shader_cnt = type(active_shaders) == 'table' and #active_shaders or 0
    local is_sharp = mp.get_property_number('sharpen', 0) > 0
    local cur_spd = state.speed or 1.0
    local spd_lbl = (math.abs(cur_spd - 1.0) < 0.04) and I18N.t(state, 'speed_normal')
        or ((math.floor(cur_spd * 100 + 0.5) % 10 == 0) and string.format('%.1fx', cur_spd) or string.format('%.2fx', cur_spd))
    local sinfo = actions.get_stream_info()
    local qualities = actions.get_stream_qualities()
    local q_enabled = (#qualities > 0)
    local q_val_lbl = '—'
    if q_enabled then
        q_val_lbl = tostring(state.stream_quality or 'MAX')
        if sinfo.method then
            q_val_lbl = q_val_lbl .. ' • ' .. sinfo.method
        end
    end

    local more_items = {}
    local extra_rows = {
        {
            label = I18N.t(state, 'opt_autoskip'),
            status = state.auto_skip and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
            tone = state.auto_skip and 'on' or 'off',
            action = function() actions.toggle_auto_skip_for_show() end,
        },
        {
            label = I18N.t(state, 'opt_deband'),
            status = state.deband and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
            tone = state.deband and 'on' or 'off',
            action = function() actions.toggle_deband() end,
        },
        {
            label = I18N.t(state, 'opt_picture'),
            status = '···',
            tone = 'accent',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'picture'
                actions.request_render()
            end,
        },
        {
            label = I18N.t(state, 'opt_shaders'),
            status = shader_cnt > 0 and (tostring(shader_cnt) .. ' ' .. I18N.t(state, 'on')) or I18N.t(state, 'disabled'),
            tone = shader_cnt > 0 and 'on' or 'off',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'shaders'
                actions.request_render()
            end,
        },
        {
            label = I18N.t(state, 'opt_sharpen'),
            status = is_sharp and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
            tone = is_sharp and 'on' or 'off',
            action = function()
                mp.set_property_number('sharpen', is_sharp and 0.0 or 0.8)
                actions.toast('🔍 ' .. I18N.t(state, 'toast_sharpen') .. ': ' .. (is_sharp and I18N.t(state, 'disabled') or I18N.t(state, 'on')), 1600)
                actions.request_render()
            end,
        },
        {
            label = I18N.t(state, 'opt_shortcuts'),
            action = function()
                state.shortcut_notice = nil
                state.active_popup = 'shortcuts'
                actions.request_render()
            end,
        },
        {
            label = I18N.t(state, 'opt_reset_filters'),
            action = function()
                mp.set_property_number('sharpen', 0.0)
                mp.set_property('scale', 'spline36')
                mp.set_property('cscale', 'bilinear')
                mp.set_property('dscale', 'mitchell')
                mp.set_property_number('brightness', 0)
                mp.set_property_number('contrast', 0)
                mp.set_property('glsl-shaders', '')
                actions.toast('🔄 ' .. I18N.t(state, 'toast_filters_rst'), 1800)
                state.active_popup = nil
                actions.request_render()
            end,
        },
        {
            label = I18N.t(state, 'opt_more_options'),
            status = '···',
            tone = 'accent',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'more_options'
                actions.request_render()
            end,
        },
        {
            label = I18N.t(state, 'opt_style'),
            status = actions.get_osd_style_label() .. ' ▾',
            tone = 'accent',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'osd_style'
                actions.request_render()
            end,
        },
        {
            label = I18N.t(state, 'opt_lang'),
            status = I18N.t(state, 'lang_name'),
            tone = 'accent',
            action = function() actions.toggle_osd_lang() end,
        },
    }
    if state.idle then
        extra_rows[#extra_rows + 1] = {
            label = '📂  ' .. I18N.t(state, 'opt_load_file'),
            status = 'FILE',
            tone = 'on',
            action = function() actions.open_local_file_picker() end,
        }
    end
    for _, r in ipairs(extra_rows) do more_items[#more_items + 1] = r end

    local row_h = math.floor(35 * sc)
    local gap = math.floor(4 * sc)
    local top_pair_h = math.floor(54 * sc)
    local vis_more = math.min(#more_items, 7)
    local more_list_h = vis_more * (row_h + gap)
    local panel_h = math.floor(82 * sc) + top_pair_h + math.floor(14 * sc) + more_list_h + math.floor(16 * sc)

    local mrect, cur_y = draw_panel_frame(
        ass, state, actions,
        I18N.t(state, 'settings'), I18N.t(state, 'settings_sub'),
        'gear', panel_w, panel_h
    )

    -- Fixed Top Row: Speed + Stream Quality side by side
    local pair_gap = math.floor(8 * sc)
    local half_w = math.floor((panel_w - pad * 2 - pair_gap) / 2)
    local btn_h = math.floor(46 * sc)
    local left_r  = {ax = mrect.ax + pad, ay = cur_y, bx = mrect.ax + pad + half_w, by = cur_y + btn_h}
    local right_r = {ax = left_r.bx + pair_gap, ay = cur_y, bx = mrect.bx - pad, by = cur_y + btn_h}
    local spd_r = rtl and right_r or left_r
    local qual_r = rtl and left_r or right_r

    -- Speed Card
    local spd_hov = U.in_rect(state.mouse_x, state.mouse_y, spd_r)
    local spd_act = math.abs(cur_spd - 1.0) >= 0.04
    JUI.draw_rect(ass, spd_r.ax, spd_r.ay, spd_r.bx, spd_r.by, {
        color = spd_act and JUI.C.gold or (spd_hov and JUI.C.white or JUI.C.pill_bg),
        opacity = (spd_act and 0.20 or (spd_hov and 0.14 or 0.78)) * vis,
        radius = math.floor(10 * sc),
        border = 1 * sc,
        border_color = spd_act and JUI.C.gold or JUI.C.white,
        border_opacity = (spd_act and 0.75 or 0.14) * vis,
    })
    JUI.draw_text(ass, (spd_r.ax + spd_r.bx) / 2, spd_r.ay + math.floor(14 * sc), 5, U.ass_escape(I18N.t(state, 'opt_speed')), {
        size = 10 * sc, bold = false, color = JUI.C.muted, opacity = 0.85 * vis,
    })
    JUI.draw_text(ass, (spd_r.ax + spd_r.bx) / 2, spd_r.ay + math.floor(32 * sc), 5, U.ass_escape(spd_lbl .. ' ▾'), {
        size = 12 * sc, bold = true, color = spd_act and JUI.C.gold_bright or JUI.C.white, opacity = vis,
    })
    actions.register_hitbox(spd_r, function()
        state.popup_scroll_y = 0
        state.active_popup = 'speed'
        actions.request_render()
    end)

    -- Stream Quality Card (Grayed out & disabled when unavailable)
    local q_hov = q_enabled and U.in_rect(state.mouse_x, state.mouse_y, qual_r) or false
    JUI.draw_rect(ass, qual_r.ax, qual_r.ay, qual_r.bx, qual_r.by, {
        color = q_enabled and (q_hov and JUI.C.white or JUI.C.pill_bg) or JUI.C.pill_bg,
        opacity = (q_enabled and (q_hov and 0.14 or 0.78) or 0.35) * vis,
        radius = math.floor(10 * sc),
        border = 1 * sc,
        border_color = q_enabled and JUI.C.gold or JUI.C.white,
        border_opacity = (q_enabled and 0.45 or 0.08) * vis,
    })
    JUI.draw_text(ass, (qual_r.ax + qual_r.bx) / 2, qual_r.ay + math.floor(14 * sc), 5, U.ass_escape(I18N.t(state, 'opt_quality')), {
        size = 10 * sc, bold = false, color = q_enabled and JUI.C.muted or JUI.C.dim, opacity = (q_enabled and 0.85 or 0.50) * vis,
    })
    JUI.draw_text(ass, (qual_r.ax + qual_r.bx) / 2, qual_r.ay + math.floor(32 * sc), 5, U.ass_escape(q_enabled and (q_val_lbl .. ' ▾') or q_val_lbl), {
        size = 11.5 * sc, bold = q_enabled, color = q_enabled and JUI.C.gold_light or JUI.C.dim, opacity = (q_enabled and 1.0 or 0.50) * vis,
        clip = string.format('\\clip(%d,%d,%d,%d)', qual_r.ax + 4, qual_r.ay, qual_r.bx - 4, qual_r.by),
    })
    if q_enabled then
        actions.register_hitbox(qual_r, function()
            state.popup_scroll_y = 0
            state.active_popup = 'quality'
            actions.request_render()
        end)
    end

    local div_y = cur_y + btn_h + math.floor(8 * sc)
    JUI.draw_rect(ass, mrect.ax + pad, div_y, mrect.bx - pad, div_y + math.max(1, math.floor(1 * sc)), {
        color = JUI.C.white, opacity = 0.08 * vis,
    })
    local list_ay = div_y + math.floor(8 * sc)
    local list_by = mrect.by - math.floor(10 * sc)
    local total_h = #more_items * (row_h + gap)
    local max_scroll = math.max(0, total_h - (list_by - list_ay))
    state.popup_scroll_y = U.clamp(0, state.popup_scroll_y or 0, max_scroll)
    local clip = string.format('\\clip(%d,%d,%d,%d)', mrect.ax, list_ay, mrect.bx, list_by)

    for idx, it in ipairs(more_items) do
        local iy = list_ay + (idx - 1) * (row_h + gap) - state.popup_scroll_y
        if iy + row_h > list_ay and iy < list_by then
            local irect = {ax = mrect.ax + pad, ay = iy, bx = mrect.bx - pad, by = iy + row_h}
            local hit_rect = {ax = irect.ax, ay = math.max(list_ay, irect.ay), bx = irect.bx, by = math.min(list_by, irect.by)}
            local hov = U.in_rect(state.mouse_x, state.mouse_y, hit_rect)

            if hov then
                JUI.draw_rect(ass, irect.ax, irect.ay, irect.bx, irect.by, {
                    color = JUI.C.white, opacity = 0.10 * vis, radius = math.floor(8 * sc), clip = clip,
                })
            end

            local pill_res = math.floor(10 * sc)
            if it.status then
                pill_res = draw_status_pill(ass, irect, rtl, it.status, it.tone, vis, sc, clip)
            end

            if rtl then
                local rx = irect.bx - math.floor(10 * sc)
                local tclip = string.format('\\clip(%d,%d,%d,%d)', irect.ax + pill_res, math.max(list_ay, irect.ay), rx + 2, math.min(list_by, irect.by))
                JUI.draw_text(ass, rx, irect.ay + row_h / 2, 6, U.ass_escape(I18N.bidi(state, it.label)), {
                    size = 12.5 * sc, bold = (it.tone == 'on'), color = JUI.C.white, opacity = vis, clip = tclip,
                })
            else
                local lx = irect.ax + math.floor(10 * sc)
                local tclip = string.format('\\clip(%d,%d,%d,%d)', lx - 2, math.max(list_ay, irect.ay), irect.bx - pill_res, math.min(list_by, irect.by))
                JUI.draw_text(ass, lx, irect.ay + row_h / 2, 4, U.ass_escape(I18N.bidi(state, it.label)), {
                    size = 12.5 * sc, bold = (it.tone == 'on'), color = JUI.C.white, opacity = vis, clip = tclip,
                })
            end
            actions.register_hitbox(hit_rect, it.action)
        end
    end

    if max_scroll > 0 then
        local vh = list_by - list_ay
        local sb_id = 'josd_popup_settings'
        local sb_h = math.max(math.floor(22 * sc), (vh / total_h) * vh)
        local sb_y = list_ay + (state.popup_scroll_y / max_scroll) * (vh - sb_h)
        local sbx_base = rtl and (mrect.ax + math.floor(4 * sc)) or (mrect.bx - math.floor(9 * sc))
        local base_tr = {ax = sbx_base, ay = list_ay, bx = sbx_base + math.floor(5 * sc), by = list_by}
        local sb_hov, sb_drag = actions.is_scrollbar_active(sb_id, base_tr)
        local sb_w = math.floor((sb_drag and 8 or (sb_hov and 7 or 4)) * sc)
        local sbx = rtl and (mrect.ax + math.floor(4 * sc)) or (mrect.bx - math.floor(4 * sc) - sb_w)
        local track_r = {ax = sbx, ay = list_ay, bx = sbx + sb_w, by = list_by}
        local thumb_r = {ax = sbx, ay = sb_y, bx = sbx + sb_w, by = sb_y + sb_h}
        JUI.draw_rect(ass, track_r.ax, track_r.ay, track_r.bx, track_r.by, {
            color = JUI.C.white, opacity = (sb_hov or sb_drag) and (0.16 * vis) or (0.08 * vis), radius = math.floor(sb_w / 2),
        })
        JUI.draw_rect(ass, thumb_r.ax, thumb_r.ay, thumb_r.bx, thumb_r.by, {
            color = (sb_drag or sb_hov) and JUI.C.gold_bright or JUI.C.gold,
            opacity = (sb_drag and 1.0 or (sb_hov and 0.85 or 0.55)) * vis,
            radius = math.floor(sb_w / 2),
        })
        actions.register_scrollbar(track_r, thumb_r, max_scroll, vh, total_h,
            function() return state.popup_scroll_y or 0 end,
            function(v) state.popup_scroll_y = v end,
            sb_id
        )
    end
end

function Menus.render(ass, state, actions)
    if state.vis <= 0.01 or not state.active_popup then return end

    if state.active_popup == 'shortcuts' then
        IOSDMenus.render(ass, state, actions)
        return
    end

    if state.active_popup == 'stream_manual_dialog' then
        local vis = state.vis
        local sc = state.ui_scale or 1.0
        local rtl = I18N.is_rtl(state)
        local hist = actions.get_visible_stream_history()
        local hist_cnt = math.min(3, #hist)
        local hist_h = hist_cnt > 0 and (math.floor(30 * sc) + hist_cnt * math.floor(36 * sc)) or 0
        local dw = math.floor(490 * sc)
        local dh = math.floor(172 * sc) + hist_h
        local drect = {
            ax = math.floor((state.width - dw) / 2),
            ay = math.floor((state.height - dh) / 2),
            bx = math.floor((state.width + dw) / 2),
            by = math.floor((state.height + dh) / 2),
        }
        state.popup_rect = drect
        JUI.draw_rect(ass, 0, 0, state.width, state.height, {
            color = '000000', opacity = 0.50 * vis,
        })
        JUI.draw_rect(ass, drect.ax, drect.ay, drect.bx, drect.by, {
            color = JUI.C.dark_bg, opacity = 0.96 * vis,
            radius = math.floor(16 * sc),
            border = 1.2 * sc, border_color = JUI.C.gold, border_opacity = 0.45 * vis,
        })
        local pad_d = math.floor(20 * sc)
        local tx = rtl and (drect.bx - pad_d) or (drect.ax + pad_d)
        local align = rtl and 9 or 7
        JUI.draw_text(ass, tx, drect.ay + math.floor(18 * sc), align, U.ass_escape(I18N.t(state, 'stream_manual_t')), {
            size = 15 * sc, bold = true, color = JUI.C.white, opacity = vis,
        })
        JUI.draw_text(ass, tx, drect.ay + math.floor(44 * sc), align, U.ass_escape(I18N.t(state, 'stream_manual_sub')), {
            size = 11.5 * sc, color = JUI.C.muted, opacity = 0.90 * vis,
        })
        local u_ay = drect.ay + math.floor(70 * sc)
        local u_by = u_ay + math.floor(34 * sc)
        JUI.draw_rect(ass, drect.ax + pad_d, u_ay, drect.bx - pad_d, u_by, {
            color = JUI.C.pill_bg, opacity = 0.95 * vis,
            radius = math.floor(8 * sc),
            border = 1.2 * sc, border_color = JUI.C.gold, border_opacity = 0.55 * vis,
        })
        local inp = state.stream_input_text or ''
        local parsed = actions.parse_stream_urls(inp)
        local has_inp = (inp ~= '')
        local disp_u
        if #parsed > 1 then
            disp_u = '✓  ' .. tostring(#parsed) .. ' ' .. I18N.t(state, 'links_ready')
        else
            disp_u = has_inp and inp:gsub('[\r\n]+', ' ') or I18N.t(state, 'stream_manual_ph')
            if #disp_u > 52 then disp_u = '...' .. disp_u:sub(-49) end
        end
        JUI.draw_text(ass, drect.ax + pad_d + math.floor(10 * sc), (u_ay + u_by) / 2, 4, U.ass_escape(disp_u .. ((has_inp and #parsed <= 1) and '|' or '')), {
            size = 11.5 * sc, color = has_inp and JUI.C.gold_light or JUI.C.muted, opacity = (has_inp and 1.0 or 0.65) * vis,
        })
        local b_gap = math.floor(10 * sc)
        local b_w = math.floor((dw - pad_d * 2 - b_gap) / 2)
        local b_ay = u_by + math.floor(14 * sc)
        local b_by = b_ay + math.floor(34 * sc)
        local left_b  = {ax = drect.ax + pad_d, ay = b_ay, bx = drect.ax + pad_d + b_w, by = b_by}
        local right_b = {ax = left_b.bx + b_gap, ay = b_ay, bx = drect.bx - pad_d, by = b_by}
        local play_b   = rtl and right_b or left_b
        local cancel_b = rtl and left_b or right_b

        local p_hov = U.in_rect(state.mouse_x, state.mouse_y, play_b)
        JUI.draw_rect(ass, play_b.ax, play_b.ay, play_b.bx, play_b.by, {
            color = JUI.C.gold, opacity = (p_hov and 0.95 or 0.80) * vis,
            radius = math.floor(9 * sc),
        })
        JUI.draw_text(ass, (play_b.ax + play_b.bx) / 2, (play_b.ay + play_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'stream_play')), {
            size = 12 * sc, bold = true, color = JUI.C.dark_bg, opacity = vis,
        })
        actions.register_hitbox(play_b, function()
            actions.play_stream_url(state.stream_input_text)
        end)

        local c_hov = U.in_rect(state.mouse_x, state.mouse_y, cancel_b)
        JUI.draw_rect(ass, cancel_b.ax, cancel_b.ay, cancel_b.bx, cancel_b.by, {
            color = c_hov and JUI.C.white or JUI.C.pill_bg,
            opacity = (c_hov and 0.18 or 0.85) * vis,
            radius = math.floor(9 * sc),
            border = 1 * sc, border_color = JUI.C.white, border_opacity = 0.14 * vis,
        })
        JUI.draw_text(ass, (cancel_b.ax + cancel_b.bx) / 2, (cancel_b.ay + cancel_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'stream_cancel')), {
            size = 12 * sc, color = JUI.C.white, opacity = vis,
        })
        actions.register_hitbox(cancel_b, function()
            actions.close_stream_dialog()
        end)

        if hist_cnt > 0 then
            local hy = b_by + math.floor(14 * sc)
            JUI.draw_rect(ass, drect.ax + pad_d, hy, drect.bx - pad_d, hy + 1, {color = JUI.C.white, opacity = 0.10 * vis})
            hy = hy + math.floor(8 * sc)
            JUI.draw_text(ass, tx, hy, align, U.ass_escape(I18N.t(state, 'recent_streams')), {
                size = 10.5 * sc, bold = true, color = JUI.C.muted, opacity = 0.85 * vis,
            })
            hy = hy + math.floor(20 * sc)
            for i = 1, hist_cnt do
                local item = hist[i]
                local hrect = {ax = drect.ax + pad_d, ay = hy, bx = drect.bx - pad_d, by = hy + math.floor(32 * sc)}
                local hov = U.in_rect(state.mouse_x, state.mouse_y, hrect)
                JUI.draw_rect(ass, hrect.ax, hrect.ay, hrect.bx, hrect.by, {
                    color = hov and JUI.C.gold or JUI.C.pill_bg,
                    opacity = (hov and 0.22 or 0.72) * vis,
                    radius = math.floor(8 * sc),
                    border = 1 * sc, border_color = hov and JUI.C.gold or JUI.C.white, border_opacity = (hov and 0.55 or 0.10) * vis,
                })
                local n_urls = item.urls and #item.urls or 1
                local d_str = item.updated_at and os.date('%d/%m', item.updated_at) or ''
                local meta = (n_urls > 1 and ('EP ' .. tostring(item.last_index or 1) .. '/' .. tostring(n_urls) .. ' • ') or '')
                    .. U.format_time(item.last_time or 0)
                    .. (d_str ~= '' and (' • ' .. d_str) or '')
                local icon = item.pinned and '★ ' or (n_urls > 1 and '📺 ' or '🔗 ')
                local lbl = icon .. (item.title or 'Stream')
                if #lbl > 30 then lbl = lbl:sub(1, 27) .. '...' end
                JUI.draw_text(ass, hrect.ax + math.floor(10 * sc), (hrect.ay + hrect.by) / 2, 4, U.ass_escape(lbl), {
                    size = 11 * sc, bold = (hov or item.pinned), color = (hov or item.pinned) and JUI.C.gold_bright or JUI.C.white, opacity = vis,
                })
                JUI.draw_text(ass, hrect.bx - math.floor(10 * sc), (hrect.ay + hrect.by) / 2, 6, U.ass_escape(meta), {
                    size = 10 * sc, bold = true, color = JUI.C.gold_light, opacity = 0.90 * vis,
                })
                actions.register_hitbox(hrect, function()
                    actions.play_stream_urls(item.urls, item)
                end, function()
                    actions.open_stream_history_ctx(item)
                end)
                hy = hy + math.floor(36 * sc)
            end
        end
        return
    end

    if state.active_popup == 'stream_ctx_dialog' and state.stream_ctx_item then
        local vis = state.vis
        local sc = state.ui_scale or 1.0
        local item = state.stream_ctx_item
        local dw = math.floor(310 * sc)
        local dh = math.floor(216 * sc)
        local drect = {
            ax = math.floor((state.width - dw) / 2),
            ay = math.floor((state.height - dh) / 2),
            bx = math.floor((state.width + dw) / 2),
            by = math.floor((state.height + dh) / 2),
        }
        state.popup_rect = drect
        JUI.draw_rect(ass, 0, 0, state.width, state.height, {
            color = '000000', opacity = 0.55 * vis,
        })
        JUI.draw_rect(ass, drect.ax, drect.ay, drect.bx, drect.by, {
            color = JUI.C.dark_bg, opacity = 0.97 * vis,
            radius = math.floor(16 * sc),
            border = 1.2 * sc, border_color = JUI.C.gold, border_opacity = 0.45 * vis,
        })
        local pad_d = math.floor(18 * sc)
        local title = item.title or 'Stream'
        if #title > 30 then title = title:sub(1, 27) .. '...' end
        JUI.draw_text(ass, (drect.ax + drect.bx) / 2, drect.ay + math.floor(22 * sc), 5, U.ass_escape(title), {
            size = 13 * sc, bold = true, color = JUI.C.gold_light, opacity = vis,
        })
        local by = drect.ay + math.floor(46 * sc)
        local bh = math.floor(34 * sc)
        local bgap = math.floor(8 * sc)

        local pin_b = {ax = drect.ax + pad_d, ay = by, bx = drect.bx - pad_d, by = by + bh}
        local pin_hov = U.in_rect(state.mouse_x, state.mouse_y, pin_b)
        JUI.draw_rect(ass, pin_b.ax, pin_b.ay, pin_b.bx, pin_b.by, {
            color = JUI.C.gold, opacity = (pin_hov and 0.95 or 0.80) * vis, radius = math.floor(9 * sc),
        })
        JUI.draw_text(ass, (pin_b.ax + pin_b.bx) / 2, (pin_b.ay + pin_b.by) / 2, 5,
            U.ass_escape(I18N.t(state, item.pinned and 'stream_ctx_unpin' or 'stream_ctx_pin')), {
            size = 12 * sc, bold = true, color = JUI.C.dark_bg, opacity = vis,
        })
        actions.register_hitbox(pin_b, function()
            actions.toggle_stream_favorite(item.id)
            actions.close_stream_history_ctx()
        end)

        by = by + bh + bgap
        local arch_b = {ax = drect.ax + pad_d, ay = by, bx = drect.bx - pad_d, by = by + bh}
        local arch_hov = U.in_rect(state.mouse_x, state.mouse_y, arch_b)
        JUI.draw_rect(ass, arch_b.ax, arch_b.ay, arch_b.bx, arch_b.by, {
            color = arch_hov and JUI.C.gold or JUI.C.pill_bg, opacity = (arch_hov and 0.25 or 0.85) * vis,
            radius = math.floor(9 * sc),
            border = 1 * sc, border_color = JUI.C.gold, border_opacity = 0.45 * vis,
        })
        JUI.draw_text(ass, (arch_b.ax + arch_b.bx) / 2, (arch_b.ay + arch_b.by) / 2, 5,
            U.ass_escape(I18N.t(state, item.archived and 'stream_ctx_unarch' or 'stream_ctx_arch')), {
            size = 11.5 * sc, bold = true, color = JUI.C.gold_light, opacity = vis,
        })
        actions.register_hitbox(arch_b, function()
            actions.toggle_stream_archive(item.id)
            actions.close_stream_history_ctx()
        end)

        by = by + bh + bgap
        local del_b = {ax = drect.ax + pad_d, ay = by, bx = drect.bx - pad_d, by = by + bh}
        local del_hov = U.in_rect(state.mouse_x, state.mouse_y, del_b)
        JUI.draw_rect(ass, del_b.ax, del_b.ay, del_b.bx, del_b.by, {
            color = del_hov and '3A3AE5' or '222266', opacity = (del_hov and 0.95 or 0.85) * vis,
            radius = math.floor(9 * sc),
            border = 1 * sc, border_color = '5555FF', border_opacity = 0.55 * vis,
        })
        JUI.draw_text(ass, (del_b.ax + del_b.bx) / 2, (del_b.ay + del_b.by) / 2, 5,
            U.ass_escape(I18N.t(state, 'stream_ctx_delete')), {
            size = 12 * sc, bold = true, color = JUI.C.white, opacity = vis,
        })
        actions.register_hitbox(del_b, function()
            actions.delete_stream_history_item(item.id)
            actions.close_stream_history_ctx()
        end)

        by = by + bh + bgap
        local can_b = {ax = drect.ax + pad_d, ay = by, bx = drect.bx - pad_d, by = by + bh}
        local can_hov = U.in_rect(state.mouse_x, state.mouse_y, can_b)
        JUI.draw_rect(ass, can_b.ax, can_b.ay, can_b.bx, can_b.by, {
            color = can_hov and JUI.C.white or JUI.C.pill_bg,
            opacity = (can_hov and 0.18 or 0.85) * vis,
            radius = math.floor(9 * sc),
            border = 1 * sc, border_color = JUI.C.white, border_opacity = 0.14 * vis,
        })
        JUI.draw_text(ass, (can_b.ax + can_b.bx) / 2, (can_b.ay + can_b.by) / 2, 5,
            U.ass_escape(I18N.t(state, 'stream_cancel')), {
            size = 11.5 * sc, color = JUI.C.white, opacity = vis,
        })
        actions.register_hitbox(can_b, function()
            actions.close_stream_history_ctx()
        end)
        return
    end

    if state.active_popup == 'hdr_swap_dialog' and state.hdr_dialog_target and not state.from_find then
        local vis = state.vis
        local sc = state.ui_scale or 1.0
        local rtl = I18N.is_rtl(state)
        local to_hdr = (state.hdr_dialog_target == 'hdr')
        local dw = math.floor(430 * sc)
        local dh = math.floor(146 * sc)
        local drect = {
            ax = math.floor((state.width - dw) / 2),
            ay = math.floor((state.height - dh) / 2),
            bx = math.floor((state.width + dw) / 2),
            by = math.floor((state.height + dh) / 2),
        }
        state.popup_rect = drect
        JUI.draw_rect(ass, 0, 0, state.width, state.height, {
            color = '000000', opacity = 0.50 * vis,
        })
        JUI.draw_rect(ass, drect.ax, drect.ay, drect.bx, drect.by, {
            color = JUI.C.dark_bg, opacity = 0.96 * vis,
            radius = math.floor(16 * sc),
            border = 1.2 * sc, border_color = JUI.C.gold, border_opacity = 0.50 * vis,
        })
        local pad_d = math.floor(20 * sc)
        local tx = rtl and (drect.bx - pad_d) or (drect.ax + pad_d)
        local align = rtl and 9 or 7
        JUI.draw_text(ass, tx, drect.ay + math.floor(18 * sc), align, U.ass_escape(I18N.t(state, to_hdr and 'hdr_to_hdr_t' or 'hdr_to_sdr_t')), {
            size = 15 * sc, bold = true, color = JUI.C.gold_bright, opacity = vis,
        })
        JUI.draw_text(ass, tx, drect.ay + math.floor(48 * sc), align, U.ass_escape(I18N.t(state, to_hdr and 'hdr_to_hdr_sub' or 'hdr_to_sdr_sub')), {
            size = 11.5 * sc, color = JUI.C.muted, opacity = 0.92 * vis,
        })
        local b_gap = math.floor(10 * sc)
        local b_w = math.floor((dw - pad_d * 2 - b_gap) / 2)
        local b_ay = drect.by - math.floor(48 * sc)
        local b_by = drect.by - math.floor(16 * sc)
        local left_b  = {ax = drect.ax + pad_d, ay = b_ay, bx = drect.ax + pad_d + b_w, by = b_by}
        local right_b = {ax = left_b.bx + b_gap, ay = b_ay, bx = drect.bx - pad_d, by = b_by}
        local ok_b     = rtl and right_b or left_b
        local cancel_b = rtl and left_b or right_b

        local p_hov = U.in_rect(state.mouse_x, state.mouse_y, ok_b)
        JUI.draw_rect(ass, ok_b.ax, ok_b.ay, ok_b.bx, ok_b.by, {
            color = JUI.C.gold, opacity = (p_hov and 0.96 or 0.82) * vis,
            radius = math.floor(9 * sc),
        })
        JUI.draw_text(ass, (ok_b.ax + ok_b.bx) / 2, (ok_b.ay + ok_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'hdr_swap_confirm')), {
            size = 12 * sc, bold = true, color = JUI.C.dark_bg, opacity = vis,
        })
        actions.register_hitbox(ok_b, function()
            actions.perform_hdr_swap(to_hdr)
        end)

        local c_hov = U.in_rect(state.mouse_x, state.mouse_y, cancel_b)
        JUI.draw_rect(ass, cancel_b.ax, cancel_b.ay, cancel_b.bx, cancel_b.by, {
            color = c_hov and JUI.C.white or JUI.C.pill_bg,
            opacity = (c_hov and 0.18 or 0.85) * vis,
            radius = math.floor(9 * sc),
            border = 1 * sc, border_color = JUI.C.white, border_opacity = 0.14 * vis,
        })
        JUI.draw_text(ass, (cancel_b.ax + cancel_b.bx) / 2, (cancel_b.ay + cancel_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'stream_cancel')), {
            size = 12 * sc, color = JUI.C.white, opacity = vis,
        })
        actions.register_hitbox(cancel_b, function()
            actions.close_hdr_dialog()
        end)
        return
    end

    if state.active_popup == 'stream_dialog' and state.stream_dialog_url then
        local vis = state.vis
        local sc = state.ui_scale or 1.0
        local rtl = I18N.is_rtl(state)
        local hist = actions.get_visible_stream_history()
        local hist_cnt = math.min(3, #hist)
        local hist_h = hist_cnt > 0 and (math.floor(30 * sc) + hist_cnt * math.floor(36 * sc)) or 0
        local dw = math.floor(490 * sc)
        local dh = math.floor(168 * sc) + hist_h
        local drect = {
            ax = math.floor((state.width - dw) / 2),
            ay = math.floor((state.height - dh) / 2),
            bx = math.floor((state.width + dw) / 2),
            by = math.floor((state.height + dh) / 2),
        }
        state.popup_rect = drect
        JUI.draw_rect(ass, 0, 0, state.width, state.height, {
            color = '000000', opacity = 0.50 * vis,
        })
        JUI.draw_rect(ass, drect.ax, drect.ay, drect.bx, drect.by, {
            color = JUI.C.dark_bg, opacity = 0.96 * vis,
            radius = math.floor(16 * sc),
            border = 1.2 * sc, border_color = JUI.C.gold, border_opacity = 0.45 * vis,
        })
        local pad_d = math.floor(20 * sc)
        local tx = rtl and (drect.bx - pad_d) or (drect.ax + pad_d)
        local align = rtl and 9 or 7
        JUI.draw_text(ass, tx, drect.ay + math.floor(18 * sc), align, U.ass_escape(I18N.t(state, 'stream_dialog_t')), {
            size = 15 * sc, bold = true, color = JUI.C.white, opacity = vis,
        })
        local n_clip = state.stream_dialog_urls and #state.stream_dialog_urls or 1
        local sub_k = (n_clip > 1) and 'stream_multi_sub' or 'stream_dialog_sub'
        JUI.draw_text(ass, tx, drect.ay + math.floor(44 * sc), align, U.ass_escape(I18N.t(state, sub_k)), {
            size = 11.5 * sc, color = JUI.C.muted, opacity = 0.90 * vis,
        })
        local u_ay = drect.ay + math.floor(70 * sc)
        local u_by = u_ay + math.floor(32 * sc)
        JUI.draw_rect(ass, drect.ax + pad_d, u_ay, drect.bx - pad_d, u_by, {
            color = JUI.C.pill_bg, opacity = 0.90 * vis,
            radius = math.floor(8 * sc),
            border = 1 * sc, border_color = JUI.C.white, border_opacity = 0.12 * vis,
        })
        local disp_u = (n_clip > 1) and ('📺  ' .. tostring(n_clip) .. ' ' .. I18N.t(state, 'links_ready')) or state.stream_dialog_url
        if #disp_u > 52 then disp_u = disp_u:sub(1, 49) .. '...' end
        JUI.draw_text(ass, (drect.ax + drect.bx) / 2, (u_ay + u_by) / 2, 5, U.ass_escape(disp_u), {
            size = 11 * sc, color = JUI.C.gold_light, opacity = vis,
        })
        local b_gap = math.floor(10 * sc)
        local b_w = math.floor((dw - pad_d * 2 - b_gap) / 2)
        local b_ay = u_by + math.floor(14 * sc)
        local b_by = b_ay + math.floor(34 * sc)
        local left_b  = {ax = drect.ax + pad_d, ay = b_ay, bx = drect.ax + pad_d + b_w, by = b_by}
        local right_b = {ax = left_b.bx + b_gap, ay = b_ay, bx = drect.bx - pad_d, by = b_by}
        local play_b   = rtl and right_b or left_b
        local cancel_b = rtl and left_b or right_b

        local p_hov = U.in_rect(state.mouse_x, state.mouse_y, play_b)
        JUI.draw_rect(ass, play_b.ax, play_b.ay, play_b.bx, play_b.by, {
            color = JUI.C.gold, opacity = (p_hov and 0.95 or 0.80) * vis,
            radius = math.floor(9 * sc),
        })
        JUI.draw_text(ass, (play_b.ax + play_b.bx) / 2, (play_b.ay + play_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'stream_play')), {
            size = 12 * sc, bold = true, color = JUI.C.dark_bg, opacity = vis,
        })
        actions.register_hitbox(play_b, function()
            actions.play_stream_urls(state.stream_dialog_urls or {state.stream_dialog_url})
        end)

        local c_hov = U.in_rect(state.mouse_x, state.mouse_y, cancel_b)
        JUI.draw_rect(ass, cancel_b.ax, cancel_b.ay, cancel_b.bx, cancel_b.by, {
            color = c_hov and JUI.C.white or JUI.C.pill_bg,
            opacity = (c_hov and 0.18 or 0.85) * vis,
            radius = math.floor(9 * sc),
            border = 1 * sc, border_color = JUI.C.white, border_opacity = 0.14 * vis,
        })
        JUI.draw_text(ass, (cancel_b.ax + cancel_b.bx) / 2, (cancel_b.ay + cancel_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'stream_cancel')), {
            size = 12 * sc, color = JUI.C.white, opacity = vis,
        })
        actions.register_hitbox(cancel_b, function()
            actions.close_stream_dialog()
        end)

        if hist_cnt > 0 then
            local hy = b_by + math.floor(14 * sc)
            JUI.draw_rect(ass, drect.ax + pad_d, hy, drect.bx - pad_d, hy + 1, {color = JUI.C.white, opacity = 0.10 * vis})
            hy = hy + math.floor(8 * sc)
            JUI.draw_text(ass, tx, hy, align, U.ass_escape(I18N.t(state, 'recent_streams')), {
                size = 10.5 * sc, bold = true, color = JUI.C.muted, opacity = 0.85 * vis,
            })
            hy = hy + math.floor(20 * sc)
            for i = 1, hist_cnt do
                local item = hist[i]
                local hrect = {ax = drect.ax + pad_d, ay = hy, bx = drect.bx - pad_d, by = hy + math.floor(32 * sc)}
                local hov = U.in_rect(state.mouse_x, state.mouse_y, hrect)
                JUI.draw_rect(ass, hrect.ax, hrect.ay, hrect.bx, hrect.by, {
                    color = hov and JUI.C.gold or JUI.C.pill_bg,
                    opacity = (hov and 0.22 or 0.72) * vis,
                    radius = math.floor(8 * sc),
                    border = 1 * sc, border_color = (hov or item.pinned) and JUI.C.gold or JUI.C.white,
                    border_opacity = ((hov or item.pinned) and 0.55 or 0.10) * vis,
                })
                local n_urls = item.urls and #item.urls or 1
                local d_str = item.updated_at and os.date('%d/%m', item.updated_at) or ''
                local meta = (n_urls > 1 and ('EP ' .. tostring(item.last_index or 1) .. '/' .. tostring(n_urls) .. ' • ') or '')
                    .. U.format_time(item.last_time or 0)
                    .. (d_str ~= '' and (' • ' .. d_str) or '')
                local icon = item.pinned and '★ ' or (n_urls > 1 and '📺 ' or '🔗 ')
                local lbl = icon .. (item.title or 'Stream')
                if #lbl > 30 then lbl = lbl:sub(1, 27) .. '...' end
                JUI.draw_text(ass, hrect.ax + math.floor(10 * sc), (hrect.ay + hrect.by) / 2, 4, U.ass_escape(lbl), {
                    size = 11 * sc, bold = (hov or item.pinned), color = (hov or item.pinned) and JUI.C.gold_bright or JUI.C.white, opacity = vis,
                })
                JUI.draw_text(ass, hrect.bx - math.floor(10 * sc), (hrect.ay + hrect.by) / 2, 6, U.ass_escape(meta), {
                    size = 10 * sc, bold = true, color = JUI.C.gold_light, opacity = 0.90 * vis,
                })
                actions.register_hitbox(hrect, function()
                    actions.play_stream_urls(item.urls, item)
                end, function()
                    actions.open_stream_history_ctx(item)
                end)
                hy = hy + math.floor(36 * sc)
            end
        end
        return
    end

    if state.active_popup == 'settings' or state.active_popup == 'extra' then
        render_settings_panel(ass, state, actions)
        return
    end

    if state.active_popup == 'osd_style' then
        local styles = {
            {id = 'iosd', label = 'iOSD'},
            {id = 'josd', label = 'jOSD'},
            {id = 'mpc',  label = 'MPC-HC'},
        }
        local items = {}
        for _, st in ipairs(styles) do
            local is_cur = (state.osd_style == st.id)
            items[#items + 1] = {
                label = (is_cur and '●  ' or '○  ') .. st.label,
                badge = is_cur and '✓' or nil,
                active = is_cur,
                action = function() actions.set_osd_style(st.id) end,
            }
        end
        render_list_panel(ass, state, actions, I18N.t(state, 'opt_style'), I18N.t(state, 'style_sub'), 'gear', items)
        return
    end

    if state.active_popup == 'speed' then
        local speeds = {
            {val = 0.5,  lbl = '0.5x'},
            {val = 0.75, lbl = '0.75x'},
            {val = 1.0,  lbl = '1.0x — ' .. I18N.t(state, 'speed_normal')},
            {val = 1.25, lbl = '1.25x'},
            {val = 1.5,  lbl = '1.5x'},
            {val = 2.0,  lbl = '2.0x'},
        }
        local items = {}
        for _, sp in ipairs(speeds) do
            items[#items + 1] = {
                label = sp.lbl,
                active = math.abs((state.speed or 1.0) - sp.val) < 0.04,
                action = function()
                    mp.set_property_native('speed', sp.val)
                    state.active_popup = 'settings'
                    actions.request_render()
                end,
            }
        end
        render_list_panel(ass, state, actions, I18N.t(state, 'opt_speed'), I18N.t(state, 'speed_sub'), 'gear', items)
        return
    end

    if state.active_popup == 'quality' then
        local sinfo = actions.get_stream_info()
        local sub_txt = sinfo.method and (I18N.t(state, 'quality_sub') .. ' • ' .. sinfo.method) or I18N.t(state, 'quality_sub')
        local qualities = actions.get_stream_qualities()
        local items = {}
        for _, q in ipairs(qualities) do
            items[#items + 1] = {
                label = q.label,
                badge = q.badge,
                active = q.active,
                action = function()
                    state.active_popup = nil
                    actions.set_stream_quality(q)
                end,
            }
        end
        if #items == 0 then
            state.active_popup = 'settings'
            render_settings_panel(ass, state, actions)
            return
        end
        render_list_panel(ass, state, actions, I18N.t(state, 'opt_quality'), sub_txt, 'gear', items)
        return
    end

    if state.active_popup == 'picture' then
        local br = mp.get_property_number('brightness', 0)
        local ct = mp.get_property_number('contrast', 0)
        local st = mp.get_property_number('saturation', 0)
        local gm = mp.get_property_number('gamma', 0)
        local zm = mp.get_property_number('video-zoom', 0)
        local ar = mp.get_property('video-aspect-override', '-1')
        local ar_lbl = (ar == '-1' or ar == '' or ar == 'no') and 'Auto' or ar

        local items = {
            {
                label = I18N.t(state, 'pic_brightness'),
                stepper = {
                    val = string.format('%+d', br),
                    dec = function() mp.command('add brightness -5'); actions.request_render() end,
                    inc = function() mp.command('add brightness 5'); actions.request_render() end,
                    reset = function() mp.set_property_number('brightness', 0); actions.request_render() end,
                },
            },
            {
                label = I18N.t(state, 'pic_contrast'),
                stepper = {
                    val = string.format('%+d', ct),
                    dec = function() mp.command('add contrast -5'); actions.request_render() end,
                    inc = function() mp.command('add contrast 5'); actions.request_render() end,
                    reset = function() mp.set_property_number('contrast', 0); actions.request_render() end,
                },
            },
            {
                label = I18N.t(state, 'pic_saturation'),
                stepper = {
                    val = string.format('%+d', st),
                    dec = function() mp.command('add saturation -5'); actions.request_render() end,
                    inc = function() mp.command('add saturation 5'); actions.request_render() end,
                    reset = function() mp.set_property_number('saturation', 0); actions.request_render() end,
                },
            },
            {
                label = I18N.t(state, 'pic_gamma'),
                stepper = {
                    val = string.format('%+d', gm),
                    dec = function() mp.command('add gamma -5'); actions.request_render() end,
                    inc = function() mp.command('add gamma 5'); actions.request_render() end,
                    reset = function() mp.set_property_number('gamma', 0); actions.request_render() end,
                },
            },
            {
                label = I18N.t(state, 'pic_aspect'),
                badge = ar_lbl,
                active = (ar_lbl ~= 'Auto'),
                action = function()
                    mp.command('cycle-values video-aspect-override "16:9" "21:9" "4:3" "-1"')
                    actions.request_render()
                end,
            },
            {
                label = I18N.t(state, 'pic_zoom'),
                stepper = {
                    val = string.format('%+.2f', zm),
                    dec = function() mp.command('add video-zoom -0.05'); actions.request_render() end,
                    inc = function() mp.command('add video-zoom 0.05'); actions.request_render() end,
                    reset = function() mp.set_property_number('video-zoom', 0); actions.request_render() end,
                },
            },
            {
                label = '🔄  ' .. I18N.t(state, 'pic_reset'),
                action = function()
                    mp.set_property_number('brightness', 0)
                    mp.set_property_number('contrast', 0)
                    mp.set_property_number('saturation', 0)
                    mp.set_property_number('gamma', 0)
                    mp.set_property_number('video-zoom', 0)
                    mp.set_property('video-aspect-override', '-1')
                    actions.toast('🔄 ' .. I18N.t(state, 'toast_pic_reset'), 1600)
                    actions.request_render()
                end,
            },
        }
        render_list_panel(ass, state, actions, I18N.t(state, 'opt_picture'), I18N.t(state, 'picture_sub'), 'gear', items)
        return
    end

    if state.active_popup == 'chapters' then
        local items = {}
        local cur_pos = state.time or 0
        local chs = state.chapters or {}
        for i, ch in ipairs(chs) do
            local next_t = (chs[i + 1] and chs[i + 1].time) or (state.duration or 1e9)
            local is_cur = (ch.time and cur_pos >= ch.time and cur_pos < next_t)
            items[#items + 1] = {
                label = (ch.title and ch.title ~= '') and ch.title or ('Chapter ' .. tostring(i)),
                badge = U.format_time(ch.time or 0),
                active = is_cur,
                action = function()
                    mp.commandv('seek', ch.time or 0, 'absolute+exact')
                    state.active_popup = nil
                    actions.request_render()
                end,
            }
        end
        if #items == 0 then
            items[#items + 1] = {label = I18N.t(state, 'no_chapters'), selectable = false}
        end
        render_list_panel(ass, state, actions, I18N.t(state, 'opt_chapters'), I18N.t(state, 'chapters_sub'), 'episodes', items)
        return
    end

    if state.active_popup == 'secondary_sub' then
        local items = {}
        local cur_sec = tostring(mp.get_property_native('secondary-sid') or 'no')
        local is_off = (cur_sec == 'no' or cur_sec == 'false' or cur_sec == '')
        items[#items + 1] = {
            label = I18N.t(state, 'off'),
            active = is_off,
            action = function()
                mp.set_property_native('secondary-sid', 'no')
                state.active_popup = 'sub'
                actions.request_render()
            end,
        }
        for _, t in ipairs(state.tracks or {}) do
            if t.type == 'sub' then
                local label, badge, lang_badge = I18N.format_sub_track(t, state)
                items[#items + 1] = {
                    label = label,
                    badge = badge,
                    lang_badge = lang_badge,
                    active = (not is_off) and (tostring(t.id) == cur_sec),
                    action = function()
                        mp.set_property_native('secondary-sid', t.id)
                        state.active_popup = 'sub'
                        actions.request_render()
                    end,
                }
            end
        end
        render_list_panel(ass, state, actions, I18N.t(state, 'opt_sec_sub'), I18N.t(state, 'sec_sub_sub'), 'caption', items)
        return
    end

    if state.active_popup == 'presets' then
        local items = {}
        for slot = 1, 3 do
            local key = tostring(slot)
            local pr = state.custom_presets and state.custom_presets[key]
            local cnt = (pr and pr.shaders) and #pr.shaders or 0
            local status = pr and (tostring(cnt) .. ' GLSL') or I18N.t(state, 'preset_empty')
            if pr then
                items[#items + 1] = {
                    label = I18N.t(state, 'preset_apply') .. ' ' .. I18N.t(state, 'preset_slot') .. ' ' .. key,
                    badge = status,
                    active = true,
                    action = function() actions.apply_custom_preset(slot) end,
                }
            end
            items[#items + 1] = {
                label = '💾  ' .. I18N.t(state, 'preset_save') .. ' → ' .. I18N.t(state, 'preset_slot') .. ' ' .. key,
                badge = pr and I18N.t(state, 'preset_clear') or I18N.t(state, 'preset_empty'),
                action = function() actions.save_custom_preset(slot) end,
            }
            if pr then
                items[#items + 1] = {
                    label = '🗑  ' .. I18N.t(state, 'preset_clear') .. ' ' .. I18N.t(state, 'preset_slot') .. ' ' .. key,
                    action = function() actions.clear_custom_preset(slot) end,
                }
            end
        end
        render_list_panel(ass, state, actions, I18N.t(state, 'opt_presets'), I18N.t(state, 'presets_sub'), 'gear', items)
        return
    end

    if state.active_popup == 'stream_archive' then
        local arch = actions.get_archived_stream_history()
        local items = {}
        for _, item in ipairs(arch) do
            local n_urls = item.urls and #item.urls or 1
            local meta = (n_urls > 1 and ('EP ' .. tostring(item.last_index or 1) .. '/' .. tostring(n_urls)) or U.format_time(item.last_time or 0))
            items[#items + 1] = {
                label = (n_urls > 1 and '📺  ' or '🔗  ') .. (item.title or 'Stream'),
                badge = meta,
                action = function()
                    state.active_popup = nil
                    actions.play_stream_urls(item.urls, item)
                end,
            }
        end
        if #items == 0 then
            items[#items + 1] = {label = I18N.t(state, 'no_archived'), selectable = false}
        end
        render_list_panel(ass, state, actions, I18N.t(state, 'opt_stream_arch'), I18N.t(state, 'stream_arch_sub'), 'link', items)
        return
    end

    if state.active_popup == 'more_options' then
        local arch_cnt = #actions.get_archived_stream_history()
        local items = {
            {
                label = '📦  ' .. I18N.t(state, 'opt_stream_arch'),
                badge = tostring(arch_cnt),
                active = (arch_cnt > 0),
                action = function()
                    state.popup_scroll_y = 0
                    state.active_popup = 'stream_archive'
                    actions.request_render()
                end,
            },
            {
                label = '🎬  ' .. I18N.t(state, 'opt_presets'),
                badge = '···',
                action = function()
                    state.popup_scroll_y = 0
                    state.active_popup = 'presets'
                    actions.request_render()
                end,
            },
            {
                label = '📁  ' .. I18N.t(state, 'opt_sub_dir'),
                badge = (state.sub_dir and state.sub_dir ~= '') and I18N.t(state, 'custom_dir') or I18N.t(state, 'default_dir'),
                active = (state.sub_dir and state.sub_dir ~= ''),
                action = function()
                    state.dir_picker_path = (state.sub_dir and state.sub_dir ~= '') and state.sub_dir or (os.getenv('HOME') or '/')
                    state.popup_scroll_y = 0
                    state.active_popup = 'pick_sub_dir'
                    actions.request_render()
                end,
            },
            {
                label = '✨  ' .. I18N.t(state, 'opt_shaders_dir'),
                badge = (state.shaders_dir and state.shaders_dir ~= '') and I18N.t(state, 'custom_dir') or I18N.t(state, 'default_dir'),
                active = (state.shaders_dir and state.shaders_dir ~= ''),
                action = function()
                    state.dir_picker_path = (state.shaders_dir and state.shaders_dir ~= '') and state.shaders_dir or U.get_shaders_dir()
                    state.popup_scroll_y = 0
                    state.active_popup = 'pick_shader_dir'
                    actions.request_render()
                end,
            },
            {
                label = '📸  ' .. I18N.t(state, 'opt_screenshots'),
                badge = tostring(state.ss_format or 'png'):upper(),
                action = function()
                    state.popup_scroll_y = 0
                    state.active_popup = 'screenshots'
                    actions.request_render()
                end,
            },
        }
        items[#items + 1] = {
            label = '📺  ' .. I18N.t(state, 'opt_standalone_eps'),
            badge = state.standalone_episodes and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
            active = state.standalone_episodes,
            action = function() actions.toggle_standalone_episodes() end,
        }
        items[#items + 1] = {
            label = '⏹  ' .. I18N.t(state, 'opt_after_playback'),
            badge = I18N.t(state, 'after_' .. tostring(state.after_playback or 'nothing')),
            active = (state.after_playback and state.after_playback ~= 'nothing'),
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'after_playback'
                actions.request_render()
            end,
        }
        if not state.from_find then
            items[#items + 1] = {
                label = '🎬  ' .. I18N.t(state, 'opt_auto_hdr_swap'),
                badge = state.auto_hdr_swap and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
                active = state.auto_hdr_swap,
                action = function() actions.toggle_auto_hdr_swap() end,
            }
        end
        render_list_panel(ass, state, actions, I18N.t(state, 'opt_more_options'), I18N.t(state, 'more_options_sub'), 'gear', items)
        return
    end

    if state.active_popup == 'after_playback' then
        local cur_ap = state.after_playback or 'nothing'
        local ap_opts = {
            {id = 'nothing', key = 'after_nothing'},
            {id = 'repeat',  key = 'after_repeat'},
            {id = 'exit_fs', key = 'after_exit_fs'},
            {id = 'exit',    key = 'after_exit'},
        }
        local items = {}
        for _, opt in ipairs(ap_opts) do
            items[#items + 1] = {
                label = I18N.t(state, opt.key),
                active = (cur_ap == opt.id),
                action = function()
                    actions.set_after_playback(opt.id)
                    state.active_popup = 'more_options'
                    actions.request_render()
                end,
            }
        end
        render_list_panel(ass, state, actions, I18N.t(state, 'opt_after_playback'), I18N.t(state, 'after_playback_sub'), 'gear', items)
        return
    end

    if state.active_popup == 'screenshots' then
        local fmt = (state.ss_format or 'png'):lower()
        local fmts = {'png', 'jpg', 'jpeg', 'webp', 'jxl', 'avif'}
        local modes = {'subtitles', 'video', 'window'}
        local items = {
            {
                label = '📁  ' .. I18N.t(state, 'ss_dir'),
                badge = (state.ss_dir and state.ss_dir ~= '') and I18N.t(state, 'custom_dir') or I18N.t(state, 'default_dir'),
                active = (state.ss_dir and state.ss_dir ~= ''),
                action = function()
                    state.dir_picker_path = (state.ss_dir and state.ss_dir ~= '') and state.ss_dir or (os.getenv('HOME') or '/')
                    state.popup_scroll_y = 0
                    state.active_popup = 'pick_ss_dir'
                    actions.request_render()
                end,
            },
            {
                label = '🖼  ' .. I18N.t(state, 'ss_format'),
                badge = fmt:upper(),
                active = true,
                action = function()
                    local next_i = 1
                    for i, f in ipairs(fmts) do
                        if f == fmt then next_i = (i % #fmts) + 1; break end
                    end
                    state.ss_format = fmts[next_i]
                    actions.save_screenshot_opts()
                end,
            },
            {
                label = '🎯  ' .. I18N.t(state, 'ss_mode'),
                badge = tostring(state.ss_mode or 'subtitles'),
                action = function()
                    local cur_m = state.ss_mode or 'subtitles'
                    local next_i = 1
                    for i, m in ipairs(modes) do
                        if m == cur_m then next_i = (i % #modes) + 1; break end
                    end
                    state.ss_mode = modes[next_i]
                    actions.save_screenshot_opts()
                end,
            },
        }
        if fmt == 'png' then
            items[#items + 1] = {
                label = '🗜  ' .. I18N.t(state, 'ss_comp'),
                stepper = {
                    val = tostring(state.ss_png_comp or 7),
                    dec = function() state.ss_png_comp = U.clamp(0, (state.ss_png_comp or 7) - 1, 9); actions.save_screenshot_opts() end,
                    inc = function() state.ss_png_comp = U.clamp(0, (state.ss_png_comp or 7) + 1, 9); actions.save_screenshot_opts() end,
                    reset = function() state.ss_png_comp = 7; actions.save_screenshot_opts() end,
                },
            }
        elseif fmt == 'jpg' or fmt == 'jpeg' then
            items[#items + 1] = {
                label = '🗜  ' .. I18N.t(state, 'ss_qual'),
                stepper = {
                    val = tostring(state.ss_jpeg_qual or 90) .. '%',
                    dec = function() state.ss_jpeg_qual = U.clamp(10, (state.ss_jpeg_qual or 90) - 5, 100); actions.save_screenshot_opts() end,
                    inc = function() state.ss_jpeg_qual = U.clamp(10, (state.ss_jpeg_qual or 90) + 5, 100); actions.save_screenshot_opts() end,
                    reset = function() state.ss_jpeg_qual = 90; actions.save_screenshot_opts() end,
                },
            }
        elseif fmt == 'webp' then
            items[#items + 1] = {
                label = '🗜  ' .. I18N.t(state, 'ss_qual'),
                stepper = {
                    val = tostring(state.ss_webp_qual or 90) .. '%',
                    dec = function() state.ss_webp_qual = U.clamp(10, (state.ss_webp_qual or 90) - 5, 100); actions.save_screenshot_opts() end,
                    inc = function() state.ss_webp_qual = U.clamp(10, (state.ss_webp_qual or 90) + 5, 100); actions.save_screenshot_opts() end,
                    reset = function() state.ss_webp_qual = 90; actions.save_screenshot_opts() end,
                },
            }
        end
        items[#items + 1] = {
            label = '📸  ' .. I18N.t(state, 'ss_take_now'),
            active = true,
            action = function()
                state.active_popup = nil
                actions.take_screenshot()
            end,
        }
        render_list_panel(ass, state, actions, I18N.t(state, 'opt_screenshots'), I18N.t(state, 'screenshots_sub'), 'gear', items)
        return
    end

    if state.active_popup == 'pick_sub_dir' or state.active_popup == 'pick_shader_dir' or state.active_popup == 'pick_ss_dir' then
        local kind = (state.active_popup == 'pick_sub_dir') and 'sub' or ((state.active_popup == 'pick_ss_dir') and 'ss' or 'shaders')
        local dir = state.dir_picker_path or (os.getenv('HOME') or '/')
        local items = {
            {
                label = I18N.t(state, 'select_this_dir'),
                active = true,
                action = function() actions.set_custom_dir(kind, dir) end,
            },
        }
        local parent_dir = utils.split_path(dir:gsub('[/\\]+$', ''))
        if parent_dir and parent_dir ~= dir then
            items[#items + 1] = {
                label = I18N.t(state, 'parent_folder'),
                action = function()
                    state.dir_picker_path = parent_dir
                    state.popup_scroll_y = 0
                    actions.request_render()
                end,
            }
        end
        for _, d in ipairs(U.list_dirs_only(dir)) do
            items[#items + 1] = {
                label = '📁  ' .. d,
                action = function()
                    state.dir_picker_path = utils.join_path(dir, d)
                    state.popup_scroll_y = 0
                    actions.request_render()
                end,
            }
        end
        local title_k = (kind == 'sub') and 'pick_sub_dir' or ((kind == 'ss') and 'pick_ss_dir' or 'pick_shaders_dir')
        render_list_panel(ass, state, actions, I18N.t(state, title_k), dir, 'gear', items)
        return
    end

    if state.active_popup == 'shaders' then
        local sdir = U.get_shaders_dir(state.shaders_dir)
        local active_list = mp.get_property_native('glsl-shaders') or {}
        local active_set = {}
        for _, p in ipairs(active_list) do
            active_set[p] = true
            local _, fn = U.split_path(p)
            if fn then active_set[fn] = true end
        end

        local items = {}
        items[#items + 1] = {
            label = '+  ' .. I18N.t(state, 'add_shader'),
            action = function()
                state.shader_browser_dir = os.getenv('HOME') or '/'
                state.popup_scroll_y = 0
                state.active_popup = 'shader_browser'
                actions.request_render()
            end,
        }

        local _, installed = U.list_shader_files(sdir)
        for _, fname in ipairs(installed) do
            local full_p = utils.join_path(sdir, fname)
            local is_on = active_set[full_p] or active_set[fname] or false
            items[#items + 1] = {
                label = fname:gsub('%.[^%.]+$', ''),
                badge = 'GLSL',
                active = is_on,
                action = function()
                    mp.commandv('change-list', 'glsl-shaders', 'toggle', full_p)
                    actions.request_render()
                end,
            }
        end

        if #installed == 0 then
            items[#items + 1] = {label = I18N.t(state, 'no_shaders_found'), selectable = false}
        end

        if #active_list > 0 then
            items[#items + 1] = {
                label = '✕  ' .. I18N.t(state, 'clear_shaders'),
                action = function()
                    mp.set_property('glsl-shaders', '')
                    actions.toast('✨ ' .. I18N.t(state, 'toast_shaders_clr'), 1800)
                    actions.request_render()
                end,
            }
        end

        render_list_panel(ass, state, actions, I18N.t(state, 'shaders_title'), I18N.t(state, 'shaders_sub'), 'gear', items)
        return
    end

    if state.active_popup == 'shader_browser' then
        local dir = state.shader_browser_dir or (os.getenv('HOME') or '/')
        local items = {}
        local parent_dir = utils.split_path(dir:gsub('[/\\]+$', ''))
        if parent_dir and parent_dir ~= dir then
            items[#items + 1] = {
                label = I18N.t(state, 'parent_folder'),
                action = function()
                    state.shader_browser_dir = parent_dir
                    state.popup_scroll_y = 0
                    actions.request_render()
                end,
            }
        end
        local dirs, shaders = U.list_shader_files(dir)
        for _, d in ipairs(dirs) do
            items[#items + 1] = {
                label = '📁  ' .. d,
                action = function()
                    state.shader_browser_dir = utils.join_path(dir, d)
                    state.popup_scroll_y = 0
                    actions.request_render()
                end,
            }
        end
        for _, s in ipairs(shaders) do
            items[#items + 1] = {
                label = '✨  ' .. s,
                badge = 'GLSL',
                action = function()
                    local full_p = utils.join_path(dir, s)
                    local installed_p, fname = U.install_shader_file(full_p, state.shaders_dir)
                    if installed_p then
                        mp.commandv('change-list', 'glsl-shaders', 'append', installed_p)
                        actions.toast('✨ ' .. I18N.t(state, 'toast_shader_add') .. ': ' .. (fname or s), 2000)
                    end
                    state.popup_scroll_y = 0
                    state.active_popup = 'shaders'
                    actions.request_render()
                end,
            }
        end
        if #items == 0 then
            items[#items + 1] = {label = I18N.t(state, 'no_shaders_found'), selectable = false}
        end
        render_list_panel(ass, state, actions, I18N.t(state, 'shader_browser'), I18N.t(state, 'shader_browser_sub'), 'gear', items)
        return
    end

    local raw_toggle = {
        label = I18N.t(state, 'raw_btn'),
        active = state.show_raw_names,
        action = function() actions.toggle_raw_names() end,
    }

    if state.active_popup == 'sub' then
        local items = {}
        local cur_sid = tostring(mp.get_property_native('sid') or 'no')
        local sub_vis = mp.get_property_bool('sub-visibility', true)
        local is_off = (not sub_vis) or (cur_sid == 'no' or cur_sid == 'false' or cur_sid == '')

        items[#items + 1] = {
            label = I18N.t(state, 'off'),
            active = is_off,
            action = function()
                mp.set_property_native('sid', 'no')
                state.active_popup = nil
                actions.request_render()
            end,
        }

        local function is_arabic_sub(t)
            local lang = (t.lang or ''):lower()
            if lang == 'ar' or lang == 'ara' or lang == 'arabic' then return true end
            local title = (t.title or ''):lower()
            local ext = (t['external-filename'] or ''):lower()
            return title:find('arab') ~= nil or title:find('عرب') ~= nil
                or ext:find('%.ar%.') ~= nil or ext:find('_ar%.') ~= nil or ext:find('%[ar%]') ~= nil
        end

        local ar_items, other_items = {}, {}
        for _, t in ipairs(state.tracks or {}) do
            if t.type == 'sub' then
                local is_cur = (not is_off) and (tostring(t.id) == cur_sid)
                local label, badge, lang_badge = I18N.format_sub_track(t, state)
                local row = {
                    label = label,
                    badge = badge,
                    lang_badge = lang_badge,
                    active = is_cur,
                    action = function()
                        mp.set_property_native('sid', t.id)
                        mp.set_property_bool('sub-visibility', true)
                        state.active_popup = nil
                        actions.request_render()
                    end,
                }
                if is_arabic_sub(t) then
                    ar_items[#ar_items + 1] = row
                else
                    other_items[#other_items + 1] = row
                end
            end
        end
        for _, row in ipairs(ar_items) do items[#items + 1] = row end
        for _, row in ipairs(other_items) do items[#items + 1] = row end

        local cur_sec = tostring(mp.get_property_native('secondary-sid') or 'no')
        local sec_on = (cur_sec ~= 'no' and cur_sec ~= 'false' and cur_sec ~= '')
        local pinned = {
            {
                label = I18N.t(state, 'opt_sec_sub'),
                badge = sec_on and ('#' .. cur_sec) or I18N.t(state, 'off'),
                active = sec_on,
                action = function()
                    state.popup_scroll_y = 0
                    state.active_popup = 'secondary_sub'
                    actions.request_render()
                end,
            },
            {
                label = I18N.t(state, 'opt_sub_delay'),
                stepper = {
                    val = string.format('%+.1fs', mp.get_property_number('sub-delay', 0)),
                    dec = function() mp.command('add sub-delay -0.1'); actions.request_render() end,
                    inc = function() mp.command('add sub-delay 0.1'); actions.request_render() end,
                    reset = function() mp.set_property_number('sub-delay', 0); actions.request_render() end,
                },
            },
            {
                label = I18N.t(state, 'opt_sub_scale'),
                stepper = {
                    val = string.format('%.2fx', mp.get_property_number('sub-scale', 1.0)),
                    dec = function() mp.command('add sub-scale -0.05'); actions.request_render() end,
                    inc = function() mp.command('add sub-scale 0.05'); actions.request_render() end,
                    reset = function() mp.set_property_number('sub-scale', 1.0); actions.request_render() end,
                },
            },
            {
                label = I18N.t(state, 'opt_sub_pos'),
                stepper = {
                    val = string.format('%d%%', mp.get_property_number('sub-pos', 100)),
                    dec = function() mp.command('add sub-pos -2'); actions.request_render() end,
                    inc = function() mp.command('add sub-pos 2'); actions.request_render() end,
                    reset = function() mp.set_property_number('sub-pos', 100); actions.request_render() end,
                },
            },
            {
                label = '+  ' .. I18N.t(state, 'load_sub_file'),
                action = function()
                    local dir = (state.sub_dir and state.sub_dir ~= '') and state.sub_dir or nil
                    if not dir then
                        local cur_path = mp.get_property('path')
                        dir = cur_path and not cur_path:find('://') and utils.split_path(cur_path) or mp.get_property('working-directory')
                    end
                    state.sub_browser_dir = dir
                    state.popup_scroll_y = 0
                    state.active_popup = 'sub_browser'
                    actions.request_render()
                end,
            },
        }

        render_list_panel(ass, state, actions, I18N.t(state, 'subtitles'), I18N.t(state, 'subtitles_sub'), 'caption', items, raw_toggle, pinned)
        return
    end

    if state.active_popup == 'sub_browser' then
        local dir = state.sub_browser_dir or '/'
        local items = {}
        local parent_dir = utils.split_path(dir:gsub('[/\\]+$', ''))
        if parent_dir and parent_dir ~= dir then
            items[#items + 1] = {
                label = I18N.t(state, 'parent_folder'),
                action = function()
                    state.sub_browser_dir = parent_dir
                    state.popup_scroll_y = 0
                    actions.request_render()
                end,
            }
        end
        local dirs, subs = U.list_sub_files(dir)
        for _, d in ipairs(dirs) do
            items[#items + 1] = {
                label = '📁  ' .. d,
                action = function()
                    state.sub_browser_dir = utils.join_path(dir, d)
                    state.popup_scroll_y = 0
                    actions.request_render()
                end,
            }
        end
        for _, s in ipairs(subs) do
            items[#items + 1] = {
                label = '💬  ' .. s,
                action = function()
                    local full_p = utils.join_path(dir, s)
                    mp.commandv('sub-add', full_p, 'select', s)
                    actions.record_stream_ext_sub(full_p)
                    actions.toast('💬 ' .. I18N.t(state, 'toast_sub_loaded') .. ': ' .. s, 1800)
                    state.active_popup = nil
                    actions.request_render()
                end,
            }
        end
        if #items == 0 then
            items[#items + 1] = {label = I18N.t(state, 'no_subs_found'), selectable = false}
        end
        render_list_panel(ass, state, actions, I18N.t(state, 'sub_browser'), I18N.t(state, 'sub_browser_sub'), 'caption', items)
        return
    end

    if state.active_popup == 'audio' then
        local items = {}
        local cur_aid = tostring(mp.get_property_native('aid') or '')
        local lang_totals, lang_seen = {}, {}
        for _, t in ipairs(state.tracks or {}) do
            if t.type == 'audio' then
                local c = (t.lang or ''):lower()
                lang_totals[c] = (lang_totals[c] or 0) + 1
            end
        end
        for _, t in ipairs(state.tracks or {}) do
            if t.type == 'audio' then
                local c = (t.lang or ''):lower()
                lang_seen[c] = (lang_seen[c] or 0) + 1
                local is_cur = tostring(t.id) == cur_aid
                local label, badge, lang_badge = I18N.format_audio_track(t, state, lang_seen[c], lang_totals[c])
                items[#items + 1] = {
                    label = label,
                    badge = badge,
                    lang_badge = lang_badge,
                    active = is_cur,
                    action = function()
                        mp.set_property_native('aid', t.id)
                        state.active_popup = nil
                        actions.request_render()
                    end,
                }
            end
        end
        if #items == 0 then
            items[#items + 1] = {label = I18N.t(state, 'no_audio_tracks'), selectable = false}
        end
        local pinned = {
            {
                label = '🌙  ' .. I18N.t(state, 'opt_night_audio'),
                badge = state.night_audio and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
                active = state.night_audio,
                action = function() actions.toggle_night_audio() end,
            },
            {
                label = I18N.t(state, 'opt_audio_delay'),
                stepper = {
                    val = string.format('%+.1fs', mp.get_property_number('audio-delay', 0)),
                    dec = function() mp.command('add audio-delay -0.1'); actions.request_render() end,
                    inc = function() mp.command('add audio-delay 0.1'); actions.request_render() end,
                    reset = function() mp.set_property_number('audio-delay', 0); actions.request_render() end,
                },
            },
        }
        render_list_panel(ass, state, actions, I18N.t(state, 'audio'), I18N.t(state, 'audio_sub'), 'audio_waves', items, raw_toggle, pinned)
        return
    end
end

return Menus
