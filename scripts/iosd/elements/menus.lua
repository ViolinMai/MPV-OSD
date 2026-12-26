local UI = require('lib/ass_ui')
local U = require('lib/utils')
local I18N = require('lib/i18n')
local utils = require('mp.utils')

local Menus = {}

local function render_shortcuts_modal(ass, state, actions)
    local vis = state.vis
    local sc = state.ui_scale or 1.0
    local w, h = state.width, state.height
    local mw = math.min(math.floor(760 * sc), w - math.floor(80 * sc))
    local mh = math.min(math.floor(540 * sc), h - math.floor(100 * sc))
    local mx = math.floor((w - mw) / 2)
    local my = math.floor((h - mh) / 2)

    local mrect = {ax = mx, ay = my, bx = mx + mw, by = my + mh}
    state.popup_rect = mrect

    -- Modal Backdrop & Frame
    UI.draw_rect(ass, mrect.ax, mrect.ay, mrect.bx, mrect.by, {
        color = '161210',
        opacity = 0.97 * vis,
        radius = math.floor(16 * sc),
        border = math.max(1, math.floor(1 * sc)),
        border_color = 'ffffff',
        border_opacity = 0.20 * vis,
    })

    -- Header
    UI.draw_text(ass, mrect.ax + math.floor(24 * sc), mrect.ay + math.floor(30 * sc), 4, U.ass_escape(I18N.bidi(state, '⌨  ' .. I18N.t(state, 'opt_shortcuts'))), {
        size = 18 * sc,
        bold = true,
        color = 'ffffff',
        opacity = vis,
    })

    -- Reset Defaults Button
    local rst_rect = {
        ax = mrect.bx - math.floor(175 * sc),
        ay = mrect.ay + math.floor(14 * sc),
        bx = mrect.bx - math.floor(58 * sc),
        by = mrect.ay + math.floor(44 * sc)
    }
    local rst_hov = U.in_rect(state.mouse_x, state.mouse_y, rst_rect)
    UI.draw_rect(ass, rst_rect.ax, rst_rect.ay, rst_rect.bx, rst_rect.by, {
        color = 'ffffff',
        opacity = (rst_hov and 0.22 or 0.10) * vis,
        radius = math.floor(8 * sc),
    })
    UI.draw_text(ass, (rst_rect.ax + rst_rect.bx) / 2, (rst_rect.ay + rst_rect.by) / 2, 5, U.ass_escape(I18N.t(state, 'reset_defaults')), {
        size = 12 * sc,
        bold = true,
        color = 'ffffff',
        opacity = vis,
    })
    actions.register_hitbox(rst_rect, function()
        actions.reset_default_shortcuts()
    end)

    -- Close Button
    local cls_rect = {
        ax = mrect.bx - math.floor(46 * sc),
        ay = mrect.ay + math.floor(14 * sc),
        bx = mrect.bx - math.floor(16 * sc),
        by = mrect.ay + math.floor(44 * sc)
    }
    local cls_hov = U.in_rect(state.mouse_x, state.mouse_y, cls_rect)
    UI.draw_rect(ass, cls_rect.ax, cls_rect.ay, cls_rect.bx, cls_rect.by, {
        color = 'ffffff',
        opacity = (cls_hov and 0.25 or 0.12) * vis,
        radius = math.floor(15 * sc),
    })
    UI.draw_icon(ass, 'close', (cls_rect.ax + cls_rect.bx) / 2, (cls_rect.ay + cls_rect.by) / 2, math.floor(14 * sc), 'ffffff', vis)
    actions.register_hitbox(cls_rect, function()
        if state.capturing_shortcut then
            actions.stop_shortcut_capture()
        end
        state.active_popup = nil
        actions.request_render()
    end)

    -- Status / Duplicate Warning Banner
    local banner_y = mrect.ay + math.floor(62 * sc)
    local banner_pad_y = math.floor(14 * sc)
    local banner_pad_x = math.floor(20 * sc)
    if state.capturing_shortcut then
        UI.draw_rect(ass, mrect.ax + banner_pad_x, banner_y - banner_pad_y, mrect.bx - banner_pad_x, banner_y + banner_pad_y, {
            color = '58A6FF',
            opacity = 0.25 * vis,
            radius = math.floor(6 * sc),
            border = math.max(1, math.floor(1 * sc)),
            border_color = '58A6FF',
            border_opacity = 0.60 * vis,
        })
        UI.draw_text(ass, (mrect.ax + mrect.bx) / 2, banner_y, 5,
            "اضغط أي زر الآن لتعيينه لـ [" .. state.capturing_shortcut.title .. "]  (ESC للإلغاء | BS للحذف)", {
            size = 13 * sc,
            bold = true,
            color = 'ffffff',
            opacity = vis,
        })
    elseif state.shortcut_notice then
        local is_warn = state.shortcut_notice.is_warning
        UI.draw_rect(ass, mrect.ax + banner_pad_x, banner_y - banner_pad_y, mrect.bx - banner_pad_x, banner_y + banner_pad_y, {
            color = is_warn and '4E61FF' or '75E0A5',
            opacity = 0.22 * vis,
            radius = math.floor(6 * sc),
            border = math.max(1, math.floor(1 * sc)),
            border_color = is_warn and '4E61FF' or '75E0A5',
            border_opacity = 0.55 * vis,
        })
        UI.draw_text(ass, (mrect.ax + mrect.bx) / 2, banner_y, 5, U.ass_escape(state.shortcut_notice.text), {
            size = 13 * sc,
            bold = true,
            color = 'ffffff',
            opacity = vis,
        })
    else
        UI.draw_text(ass, mrect.ax + math.floor(24 * sc), banner_y, 4,
            U.ass_escape(I18N.bidi(state, I18N.t(state, 'shortcuts_hint'))), {
            size = 12.5 * sc,
            color = 'aaaaaa',
            opacity = 0.85 * vis,
        })
    end

    -- List of All Possible & Active Shortcuts
    local rtl = I18N.is_rtl(state)
    local is_j = (state.osd_style == 'josd')
    local list_ay = mrect.ay + math.floor(86 * sc)
    local list_by = mrect.by - math.floor(18 * sc)
    local view_h = list_by - list_ay
    local row_h = math.floor(40 * sc)
    local gap = math.floor(6 * sc)
    local catalog = state.shortcut_catalog or {}
    local total_h = #catalog * (row_h + gap)
    local max_scroll = math.max(0, total_h - view_h)
    state.shortcuts_scroll_y = U.clamp(0, state.shortcuts_scroll_y or 0, max_scroll)

    -- Compute Duplicate Map across active bindings
    local key_counts = {}
    local key_owners = {}
    for _, item in ipairs(catalog) do
        if item.key and item.key ~= "" then
            local norm = U.normalize_key(item.key)
            key_counts[norm] = (key_counts[norm] or 0) + 1
            key_owners[norm] = key_owners[norm] or {}
            key_owners[norm][#key_owners[norm] + 1] = item.title
        end
    end

    local row_clip = string.format('\\clip(%d,%d,%d,%d)', mrect.ax, list_ay, mrect.bx, list_by)
    local notify_w = math.floor(80 * sc)
    local pill_gap = math.floor(8 * sc)

    for idx, item in ipairs(catalog) do
        local ry = list_ay + (idx - 1) * (row_h + gap) - state.shortcuts_scroll_y
        if ry + row_h >= list_ay and ry <= list_by then
            local rrect = {
                ax = mrect.ax + math.floor(20 * sc),
                ay = ry,
                bx = mrect.bx - math.floor(24 * sc),
                by = ry + row_h
            }
            local hov = U.in_rect(state.mouse_x, state.mouse_y, rrect)
            local is_capturing = state.capturing_shortcut and state.capturing_shortcut.id == item.id
            local norm_k = item.key and U.normalize_key(item.key) or nil
            local is_dup = norm_k and (key_counts[norm_k] or 0) > 1
            local notify_on = (item.notify ~= false)

            UI.draw_rect(ass, rrect.ax, rrect.ay, rrect.bx, rrect.by, {
                color = is_capturing and (is_j and '23A6F5' or '58A6FF') or (is_dup and '3842AA' or (hov and 'ffffff' or '262422')),
                opacity = (is_capturing and 0.30 or (is_dup and 0.35 or (hov and 0.14 or 0.70))) * vis,
                radius = math.floor(8 * sc),
                border = (is_capturing or is_dup) and math.max(1, math.floor(1 * sc)) or 0,
                border_color = is_dup and '5566FF' or 'ffffff',
                border_opacity = 0.60 * vis,
                clip = row_clip,
            })

            -- Key Pill
            local key_label = I18N.t(state, 'unbound')
            if is_capturing then
                key_label = I18N.t(state, 'press_key')
            elseif item.key and item.key ~= "" then
                local en_k, ar_k = U.get_bilingual_pair(item.key)
                if ar_k then
                    key_label = en_k .. "  /  " .. ar_k
                else
                    key_label = item.key
                end
            end

            local pill_w = math.max(math.floor(124 * sc), UI.estimate_text_width(key_label, 12.5 * sc, true) + math.floor(24 * sc))
            local prect, nrect
            if rtl then
                prect = {
                    ax = rrect.ax + math.floor(10 * sc),
                    ay = rrect.ay + math.floor(6 * sc),
                    bx = rrect.ax + math.floor(10 * sc) + pill_w,
                    by = rrect.by - math.floor(6 * sc)
                }
                nrect = {
                    ax = prect.bx + pill_gap,
                    ay = rrect.ay + math.floor(6 * sc),
                    bx = prect.bx + pill_gap + notify_w,
                    by = rrect.by - math.floor(6 * sc)
                }
            else
                prect = {
                    ax = rrect.bx - pill_w - math.floor(10 * sc),
                    ay = rrect.ay + math.floor(6 * sc),
                    bx = rrect.bx - math.floor(10 * sc),
                    by = rrect.by - math.floor(6 * sc)
                }
                nrect = {
                    ax = prect.ax - pill_gap - notify_w,
                    ay = rrect.ay + math.floor(6 * sc),
                    bx = prect.ax - pill_gap,
                    by = rrect.by - math.floor(6 * sc)
                }
            end

            local status_dot = (item.key and item.key ~= "") and "●  " or "○  "
            local title_text = status_dot .. item.title
            if is_dup then
                title_text = title_text .. "  ⚠ " .. I18N.t(state, 'duplicate')
            end

            if rtl then
                UI.draw_text(ass, rrect.bx - math.floor(14 * sc), rrect.ay + row_h / 2, 6, U.ass_escape(I18N.bidi(state, title_text)), {
                    size = 13.5 * sc,
                    bold = (item.key and item.key ~= "") or false,
                    color = is_dup and '8899FF' or 'ffffff',
                    opacity = vis,
                    clip = string.format('\\clip(%d,%d,%d,%d)', nrect.bx + pill_gap, math.max(list_ay, rrect.ay), rrect.bx, math.min(list_by, rrect.by)),
                })
            else
                UI.draw_text(ass, rrect.ax + math.floor(14 * sc), rrect.ay + row_h / 2, 4, U.ass_escape(title_text), {
                    size = 13.5 * sc,
                    bold = (item.key and item.key ~= "") or false,
                    color = is_dup and '8899FF' or 'ffffff',
                    opacity = vis,
                    clip = string.format('\\clip(%d,%d,%d,%d)', rrect.ax, math.max(list_ay, rrect.ay), nrect.ax - pill_gap, math.min(list_by, rrect.by)),
                })
            end

            -- Key Pill draw
            UI.draw_rect(ass, prect.ax, prect.ay, prect.bx, prect.by, {
                color = 'ffffff',
                opacity = ((item.key and item.key ~= "") and 0.18 or 0.07) * vis,
                radius = math.floor(6 * sc),
                clip = row_clip,
            })
            UI.draw_text(ass, (prect.ax + prect.bx) / 2, (prect.ay + prect.by) / 2, 5, U.ass_escape(key_label), {
                size = 12.5 * sc,
                bold = true,
                color = (item.key and item.key ~= "") and 'ffffff' or '888888',
                opacity = vis,
                clip = row_clip,
            })

            -- Notification Toggle Pill draw
            local n_hov = U.in_rect(state.mouse_x, state.mouse_y, nrect)
            local n_col = notify_on and (is_j and '23A6F5' or '75E0A5') or 'ffffff'
            local n_lbl = (notify_on and '🔔 ' or '🔕 ') .. I18N.t(state, notify_on and 'shortcut_notify_on' or 'shortcut_notify_off')
            UI.draw_rect(ass, nrect.ax, nrect.ay, nrect.bx, nrect.by, {
                color = n_col,
                opacity = (notify_on and (n_hov and 0.34 or 0.22) or (n_hov and 0.18 or 0.08)) * vis,
                radius = math.floor(6 * sc),
                border = 1 * sc,
                border_color = n_col,
                border_opacity = (notify_on and 0.65 or 0.20) * vis,
                clip = row_clip,
            })
            UI.draw_text(ass, (nrect.ax + nrect.bx) / 2, (nrect.ay + nrect.by) / 2, 5, U.ass_escape(I18N.bidi(state, n_lbl)), {
                size = 11.2 * sc,
                bold = notify_on,
                color = notify_on and (is_j and 'B0E7FF' or '98F5C0') or '999999',
                opacity = vis,
                clip = row_clip,
            })

            -- Register row hitbox FIRST, then Notify Pill hitbox so clicking Notify doesn't trigger key capture
            actions.register_hitbox(rrect, function()
                actions.start_shortcut_capture(item)
            end)
            local n_hit = {ax = nrect.ax, ay = math.max(list_ay, nrect.ay), bx = nrect.bx, by = math.min(list_by, nrect.by)}
            actions.register_hitbox(n_hit, function()
                actions.toggle_shortcut_notify(item)
            end)
        end
    end

    -- Scrollbar (Draggable + Hover/Drag Expand)
    if max_scroll > 0 then
        local sb_id = 'iosd_shortcuts'
        local sb_bx = mrect.bx - math.floor(6 * sc)
        local base_tr = {ax = sb_bx - math.floor(5 * sc), ay = list_ay, bx = sb_bx, by = list_by}
        local sb_hov, sb_drag = actions.is_scrollbar_active(sb_id, base_tr)
        local sb_w = math.floor((sb_drag and 8 or (sb_hov and 7 or 4)) * sc)
        local sb_ax = sb_bx - sb_w
        local sb_h = math.max(math.floor(30 * sc), (view_h / total_h) * view_h)
        local sb_y = list_ay + (state.shortcuts_scroll_y / max_scroll) * (view_h - sb_h)
        local track_r = {ax = sb_ax, ay = list_ay, bx = sb_bx, by = list_by}
        local thumb_r = {ax = sb_ax, ay = sb_y, bx = sb_bx, by = sb_y + sb_h}
        UI.draw_rect(ass, track_r.ax, track_r.ay, track_r.bx, track_r.by, {
            color = 'ffffff', opacity = (sb_hov or sb_drag) and (0.16 * vis) or (0.08 * vis), radius = math.floor(sb_w / 2),
        })
        UI.draw_rect(ass, thumb_r.ax, thumb_r.ay, thumb_r.bx, thumb_r.by, {
            color = (sb_drag or sb_hov) and 'FFFFFF' or 'E5E5E5',
            opacity = (sb_drag and 0.95 or (sb_hov and 0.72 or 0.38)) * vis,
            radius = math.floor(sb_w / 2),
        })
        actions.register_scrollbar(track_r, thumb_r, max_scroll, view_h, total_h,
            function() return state.shortcuts_scroll_y or 0 end,
            function(v) state.shortcuts_scroll_y = v end,
            sb_id
        )
    end
end

function Menus.render(ass, state, actions)
    local vis = state.vis
    if vis <= 0.01 or not state.active_popup then return end

    if state.active_popup == 'shortcuts' then
        render_shortcuts_modal(ass, state, actions)
        return
    end

    -- Centered iOSD Glass Dialogs (Stream Manual Input, Stream Clipboard, HDR/SDR Swap)
    if state.active_popup == 'stream_manual_dialog' then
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
        UI.draw_rect(ass, 0, 0, state.width, state.height, {color = '000000', opacity = 0.50 * vis})
        UI.draw_rect(ass, drect.ax, drect.ay, drect.bx, drect.by, {
            color = '161210', opacity = 0.96 * vis, radius = math.floor(16 * sc),
            border = 1.2 * sc, border_color = 'ffffff', border_opacity = 0.24 * vis,
        })
        local pad_d = math.floor(20 * sc)
        local tx = rtl and (drect.bx - pad_d) or (drect.ax + pad_d)
        local align = rtl and 9 or 7
        UI.draw_text(ass, tx, drect.ay + math.floor(18 * sc), align, U.ass_escape(I18N.bidi(state, I18N.t(state, 'stream_manual_t'))), {
            size = 15.5 * sc, bold = true, color = 'ffffff', opacity = vis,
        })
        UI.draw_text(ass, tx, drect.ay + math.floor(44 * sc), align, U.ass_escape(I18N.bidi(state, I18N.t(state, 'stream_manual_sub'))), {
            size = 12 * sc, color = 'aaaaaa', opacity = 0.90 * vis,
        })
        local u_ay = drect.ay + math.floor(70 * sc)
        local u_by = u_ay + math.floor(34 * sc)
        UI.draw_rect(ass, drect.ax + pad_d, u_ay, drect.bx - pad_d, u_by, {
            color = '262422', opacity = 0.92 * vis, radius = math.floor(8 * sc),
            border = 1.2 * sc, border_color = '58A6FF', border_opacity = 0.55 * vis,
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
        UI.draw_text(ass, drect.ax + pad_d + math.floor(10 * sc), (u_ay + u_by) / 2, 4, U.ass_escape(disp_u .. ((has_inp and #parsed <= 1) and '|' or '')), {
            size = 12 * sc, color = has_inp and 'ffffff' or '888888', opacity = vis,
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
        UI.draw_rect(ass, play_b.ax, play_b.ay, play_b.bx, play_b.by, {
            color = 'ffffff', opacity = (p_hov and 0.96 or 0.86) * vis, radius = math.floor(9 * sc),
        })
        UI.draw_text(ass, (play_b.ax + play_b.bx) / 2, (play_b.ay + play_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'stream_play')), {
            size = 12.5 * sc, bold = true, color = '12100E', opacity = vis,
        })
        actions.register_hitbox(play_b, function() actions.play_stream_url(state.stream_input_text) end)

        local c_hov = U.in_rect(state.mouse_x, state.mouse_y, cancel_b)
        UI.draw_rect(ass, cancel_b.ax, cancel_b.ay, cancel_b.bx, cancel_b.by, {
            color = 'ffffff', opacity = (c_hov and 0.22 or 0.12) * vis, radius = math.floor(9 * sc),
            border = 1 * sc, border_color = 'ffffff', border_opacity = 0.20 * vis,
        })
        UI.draw_text(ass, (cancel_b.ax + cancel_b.bx) / 2, (cancel_b.ay + cancel_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'stream_cancel')), {
            size = 12.5 * sc, color = 'ffffff', opacity = vis,
        })
        actions.register_hitbox(cancel_b, function() actions.close_stream_dialog() end)

        if hist_cnt > 0 then
            local hy = b_by + math.floor(14 * sc)
            UI.draw_rect(ass, drect.ax + pad_d, hy, drect.bx - pad_d, hy + 1, {color = 'ffffff', opacity = 0.14 * vis})
            hy = hy + math.floor(8 * sc)
            UI.draw_text(ass, tx, hy, align, U.ass_escape(I18N.bidi(state, I18N.t(state, 'recent_streams'))), {
                size = 11 * sc, bold = true, color = 'aaaaaa', opacity = 0.88 * vis,
            })
            hy = hy + math.floor(20 * sc)
            for i = 1, hist_cnt do
                local item = hist[i]
                local hrect = {ax = drect.ax + pad_d, ay = hy, bx = drect.bx - pad_d, by = hy + math.floor(32 * sc)}
                local hov = U.in_rect(state.mouse_x, state.mouse_y, hrect)
                UI.draw_rect(ass, hrect.ax, hrect.ay, hrect.bx, hrect.by, {
                    color = hov and '58A6FF' or '262422',
                    opacity = (hov and 0.26 or 0.80) * vis,
                    radius = math.floor(8 * sc),
                    border = 1 * sc, border_color = (hov or item.pinned) and '58A6FF' or 'ffffff',
                    border_opacity = ((hov or item.pinned) and 0.60 or 0.12) * vis,
                })
                local n_urls = item.urls and #item.urls or 1
                local d_str = item.updated_at and os.date('%d/%m', item.updated_at) or ''
                local meta = (n_urls > 1 and ('EP ' .. tostring(item.last_index or 1) .. '/' .. tostring(n_urls) .. ' • ') or '')
                    .. U.format_time(item.last_time or 0)
                    .. (d_str ~= '' and (' • ' .. d_str) or '')
                local icon = item.pinned and '★ ' or (n_urls > 1 and '📺 ' or '🔗 ')
                local lbl = icon .. (item.title or 'Stream')
                if #lbl > 30 then lbl = lbl:sub(1, 27) .. '...' end
                UI.draw_text(ass, hrect.ax + math.floor(10 * sc), (hrect.ay + hrect.by) / 2, 4, U.ass_escape(lbl), {
                    size = 11.5 * sc, bold = (hov or item.pinned), color = 'ffffff', opacity = vis,
                })
                UI.draw_text(ass, hrect.bx - math.floor(10 * sc), (hrect.ay + hrect.by) / 2, 6, U.ass_escape(meta), {
                    size = 10.5 * sc, bold = true, color = '58A6FF', opacity = 0.92 * vis,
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

    if state.active_popup == 'stream_dialog' and state.stream_dialog_url then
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
        UI.draw_rect(ass, 0, 0, state.width, state.height, {color = '000000', opacity = 0.50 * vis})
        UI.draw_rect(ass, drect.ax, drect.ay, drect.bx, drect.by, {
            color = '161210', opacity = 0.96 * vis, radius = math.floor(16 * sc),
            border = 1.2 * sc, border_color = 'ffffff', border_opacity = 0.24 * vis,
        })
        local pad_d = math.floor(20 * sc)
        local tx = rtl and (drect.bx - pad_d) or (drect.ax + pad_d)
        local align = rtl and 9 or 7
        UI.draw_text(ass, tx, drect.ay + math.floor(18 * sc), align, U.ass_escape(I18N.bidi(state, I18N.t(state, 'stream_dialog_t'))), {
            size = 15.5 * sc, bold = true, color = 'ffffff', opacity = vis,
        })
        local n_clip = state.stream_dialog_urls and #state.stream_dialog_urls or 1
        local sub_k = (n_clip > 1) and 'stream_multi_sub' or 'stream_dialog_sub'
        UI.draw_text(ass, tx, drect.ay + math.floor(44 * sc), align, U.ass_escape(I18N.bidi(state, I18N.t(state, sub_k))), {
            size = 12 * sc, color = 'aaaaaa', opacity = 0.90 * vis,
        })
        local u_ay = drect.ay + math.floor(70 * sc)
        local u_by = u_ay + math.floor(32 * sc)
        UI.draw_rect(ass, drect.ax + pad_d, u_ay, drect.bx - pad_d, u_by, {
            color = '262422', opacity = 0.90 * vis, radius = math.floor(8 * sc),
            border = 1 * sc, border_color = 'ffffff', border_opacity = 0.14 * vis,
        })
        local disp_u = (n_clip > 1) and ('📺  ' .. tostring(n_clip) .. ' ' .. I18N.t(state, 'links_ready')) or state.stream_dialog_url
        if #disp_u > 52 then disp_u = disp_u:sub(1, 49) .. '...' end
        UI.draw_text(ass, (drect.ax + drect.bx) / 2, (u_ay + u_by) / 2, 5, U.ass_escape(disp_u), {
            size = 11.5 * sc, color = '58A6FF', opacity = vis,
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
        UI.draw_rect(ass, play_b.ax, play_b.ay, play_b.bx, play_b.by, {
            color = 'ffffff', opacity = (p_hov and 0.96 or 0.86) * vis, radius = math.floor(9 * sc),
        })
        UI.draw_text(ass, (play_b.ax + play_b.bx) / 2, (play_b.ay + play_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'stream_play')), {
            size = 12.5 * sc, bold = true, color = '12100E', opacity = vis,
        })
        actions.register_hitbox(play_b, function() actions.play_stream_urls(state.stream_dialog_urls or {state.stream_dialog_url}) end)

        local c_hov = U.in_rect(state.mouse_x, state.mouse_y, cancel_b)
        UI.draw_rect(ass, cancel_b.ax, cancel_b.ay, cancel_b.bx, cancel_b.by, {
            color = 'ffffff', opacity = (c_hov and 0.22 or 0.12) * vis, radius = math.floor(9 * sc),
            border = 1 * sc, border_color = 'ffffff', border_opacity = 0.20 * vis,
        })
        UI.draw_text(ass, (cancel_b.ax + cancel_b.bx) / 2, (cancel_b.ay + cancel_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'stream_cancel')), {
            size = 12.5 * sc, color = 'ffffff', opacity = vis,
        })
        actions.register_hitbox(cancel_b, function() actions.close_stream_dialog() end)

        if hist_cnt > 0 then
            local hy = b_by + math.floor(14 * sc)
            UI.draw_rect(ass, drect.ax + pad_d, hy, drect.bx - pad_d, hy + 1, {color = 'ffffff', opacity = 0.14 * vis})
            hy = hy + math.floor(8 * sc)
            UI.draw_text(ass, tx, hy, align, U.ass_escape(I18N.bidi(state, I18N.t(state, 'recent_streams'))), {
                size = 11 * sc, bold = true, color = 'aaaaaa', opacity = 0.88 * vis,
            })
            hy = hy + math.floor(20 * sc)
            for i = 1, hist_cnt do
                local item = hist[i]
                local hrect = {ax = drect.ax + pad_d, ay = hy, bx = drect.bx - pad_d, by = hy + math.floor(32 * sc)}
                local hov = U.in_rect(state.mouse_x, state.mouse_y, hrect)
                UI.draw_rect(ass, hrect.ax, hrect.ay, hrect.bx, hrect.by, {
                    color = hov and '58A6FF' or '262422',
                    opacity = (hov and 0.26 or 0.80) * vis,
                    radius = math.floor(8 * sc),
                    border = 1 * sc, border_color = (hov or item.pinned) and '58A6FF' or 'ffffff',
                    border_opacity = ((hov or item.pinned) and 0.60 or 0.12) * vis,
                })
                local n_urls = item.urls and #item.urls or 1
                local d_str = item.updated_at and os.date('%d/%m', item.updated_at) or ''
                local meta = (n_urls > 1 and ('EP ' .. tostring(item.last_index or 1) .. '/' .. tostring(n_urls) .. ' • ') or '')
                    .. U.format_time(item.last_time or 0)
                    .. (d_str ~= '' and (' • ' .. d_str) or '')
                local icon = item.pinned and '★ ' or (n_urls > 1 and '📺 ' or '🔗 ')
                local lbl = icon .. (item.title or 'Stream')
                if #lbl > 30 then lbl = lbl:sub(1, 27) .. '...' end
                UI.draw_text(ass, hrect.ax + math.floor(10 * sc), (hrect.ay + hrect.by) / 2, 4, U.ass_escape(lbl), {
                    size = 11.5 * sc, bold = (hov or item.pinned), color = 'ffffff', opacity = vis,
                })
                UI.draw_text(ass, hrect.bx - math.floor(10 * sc), (hrect.ay + hrect.by) / 2, 6, U.ass_escape(meta), {
                    size = 10.5 * sc, bold = true, color = '58A6FF', opacity = 0.92 * vis,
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
        UI.draw_rect(ass, 0, 0, state.width, state.height, {color = '000000', opacity = 0.55 * vis})
        UI.draw_rect(ass, drect.ax, drect.ay, drect.bx, drect.by, {
            color = '161210', opacity = 0.97 * vis, radius = math.floor(16 * sc),
            border = 1.2 * sc, border_color = 'ffffff', border_opacity = 0.24 * vis,
        })
        local pad_d = math.floor(18 * sc)
        local title = item.title or 'Stream'
        if #title > 30 then title = title:sub(1, 27) .. '...' end
        UI.draw_text(ass, (drect.ax + drect.bx) / 2, drect.ay + math.floor(22 * sc), 5, U.ass_escape(title), {
            size = 13.5 * sc, bold = true, color = 'ffffff', opacity = vis,
        })
        local by = drect.ay + math.floor(46 * sc)
        local bh = math.floor(34 * sc)
        local bgap = math.floor(8 * sc)

        local pin_b = {ax = drect.ax + pad_d, ay = by, bx = drect.bx - pad_d, by = by + bh}
        local pin_hov = U.in_rect(state.mouse_x, state.mouse_y, pin_b)
        UI.draw_rect(ass, pin_b.ax, pin_b.ay, pin_b.bx, pin_b.by, {
            color = 'ffffff', opacity = (pin_hov and 0.96 or 0.86) * vis, radius = math.floor(9 * sc),
        })
        UI.draw_text(ass, (pin_b.ax + pin_b.bx) / 2, (pin_b.ay + pin_b.by) / 2, 5,
            U.ass_escape(I18N.bidi(state, I18N.t(state, item.pinned and 'stream_ctx_unpin' or 'stream_ctx_pin'))), {
            size = 12 * sc, bold = true, color = '12100E', opacity = vis,
        })
        actions.register_hitbox(pin_b, function()
            actions.toggle_stream_favorite(item.id)
            actions.close_stream_history_ctx()
        end)

        by = by + bh + bgap
        local arch_b = {ax = drect.ax + pad_d, ay = by, bx = drect.bx - pad_d, by = by + bh}
        local arch_hov = U.in_rect(state.mouse_x, state.mouse_y, arch_b)
        UI.draw_rect(ass, arch_b.ax, arch_b.ay, arch_b.bx, arch_b.by, {
            color = arch_hov and '58A6FF' or '262422', opacity = (arch_hov and 0.28 or 0.85) * vis,
            radius = math.floor(9 * sc),
            border = 1 * sc, border_color = '58A6FF', border_opacity = 0.50 * vis,
        })
        UI.draw_text(ass, (arch_b.ax + arch_b.bx) / 2, (arch_b.ay + arch_b.by) / 2, 5,
            U.ass_escape(I18N.bidi(state, I18N.t(state, item.archived and 'stream_ctx_unarch' or 'stream_ctx_arch'))), {
            size = 12 * sc, bold = true, color = 'ffffff', opacity = vis,
        })
        actions.register_hitbox(arch_b, function()
            actions.toggle_stream_archive(item.id)
            actions.close_stream_history_ctx()
        end)

        by = by + bh + bgap
        local del_b = {ax = drect.ax + pad_d, ay = by, bx = drect.bx - pad_d, by = by + bh}
        local del_hov = U.in_rect(state.mouse_x, state.mouse_y, del_b)
        UI.draw_rect(ass, del_b.ax, del_b.ay, del_b.bx, del_b.by, {
            color = del_hov and '3A3AE5' or '222266', opacity = (del_hov and 0.95 or 0.85) * vis,
            radius = math.floor(9 * sc),
            border = 1 * sc, border_color = '5555FF', border_opacity = 0.55 * vis,
        })
        UI.draw_text(ass, (del_b.ax + del_b.bx) / 2, (del_b.ay + del_b.by) / 2, 5,
            U.ass_escape(I18N.bidi(state, I18N.t(state, 'stream_ctx_delete'))), {
            size = 12 * sc, bold = true, color = 'ffffff', opacity = vis,
        })
        actions.register_hitbox(del_b, function()
            actions.delete_stream_history_item(item.id)
            actions.close_stream_history_ctx()
        end)

        by = by + bh + bgap
        local can_b = {ax = drect.ax + pad_d, ay = by, bx = drect.bx - pad_d, by = by + bh}
        local can_hov = U.in_rect(state.mouse_x, state.mouse_y, can_b)
        UI.draw_rect(ass, can_b.ax, can_b.ay, can_b.bx, can_b.by, {
            color = 'ffffff', opacity = (can_hov and 0.22 or 0.12) * vis, radius = math.floor(9 * sc),
            border = 1 * sc, border_color = 'ffffff', border_opacity = 0.20 * vis,
        })
        UI.draw_text(ass, (can_b.ax + can_b.bx) / 2, (can_b.ay + can_b.by) / 2, 5,
            U.ass_escape(I18N.t(state, 'stream_cancel')), {
            size = 12 * sc, color = 'ffffff', opacity = vis,
        })
        actions.register_hitbox(can_b, function()
            actions.close_stream_history_ctx()
        end)
        return
    end

    if state.active_popup == 'hdr_swap_dialog' and state.hdr_dialog_target and not state.from_find then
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
        UI.draw_rect(ass, 0, 0, state.width, state.height, {color = '000000', opacity = 0.50 * vis})
        UI.draw_rect(ass, drect.ax, drect.ay, drect.bx, drect.by, {
            color = '161210', opacity = 0.96 * vis, radius = math.floor(16 * sc),
            border = 1.2 * sc, border_color = 'ffffff', border_opacity = 0.26 * vis,
        })
        local pad_d = math.floor(20 * sc)
        local tx = rtl and (drect.bx - pad_d) or (drect.ax + pad_d)
        local align = rtl and 9 or 7
        UI.draw_text(ass, tx, drect.ay + math.floor(18 * sc), align, U.ass_escape(I18N.bidi(state, I18N.t(state, to_hdr and 'hdr_to_hdr_t' or 'hdr_to_sdr_t'))), {
            size = 15.5 * sc, bold = true, color = 'ffffff', opacity = vis,
        })
        UI.draw_text(ass, tx, drect.ay + math.floor(48 * sc), align, U.ass_escape(I18N.bidi(state, I18N.t(state, to_hdr and 'hdr_to_hdr_sub' or 'hdr_to_sdr_sub'))), {
            size = 12 * sc, color = 'aaaaaa', opacity = 0.92 * vis,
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
        UI.draw_rect(ass, ok_b.ax, ok_b.ay, ok_b.bx, ok_b.by, {
            color = 'ffffff', opacity = (p_hov and 0.96 or 0.86) * vis, radius = math.floor(9 * sc),
        })
        UI.draw_text(ass, (ok_b.ax + ok_b.bx) / 2, (ok_b.ay + ok_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'hdr_swap_confirm')), {
            size = 12.5 * sc, bold = true, color = '12100E', opacity = vis,
        })
        actions.register_hitbox(ok_b, function() actions.perform_hdr_swap(to_hdr) end)

        local c_hov = U.in_rect(state.mouse_x, state.mouse_y, cancel_b)
        UI.draw_rect(ass, cancel_b.ax, cancel_b.ay, cancel_b.bx, cancel_b.by, {
            color = 'ffffff', opacity = (c_hov and 0.22 or 0.12) * vis, radius = math.floor(9 * sc),
            border = 1 * sc, border_color = 'ffffff', border_opacity = 0.20 * vis,
        })
        UI.draw_text(ass, (cancel_b.ax + cancel_b.bx) / 2, (cancel_b.ay + cancel_b.by) / 2, 5, U.ass_escape(I18N.t(state, 'stream_cancel')), {
            size = 12.5 * sc, color = 'ffffff', opacity = vis,
        })
        actions.register_hitbox(cancel_b, function() actions.close_hdr_dialog() end)
        return
    end

    if not state.popup_anchor then return end

    local w, h = state.width, state.height
    local items = {}
    local pinned_items = {}

    if state.active_popup == 'speed' then
        for _, spd in ipairs({0.5, 0.75, 1.0, 1.25, 1.5, 2.0}) do
            local is_cur = math.abs((state.speed or 1.0) - spd) < 0.05
            items[#items + 1] = {
                left = (is_cur and "✓  " or "     ") .. tostring(spd) .. "x",
                active = is_cur,
                action = function()
                    mp.set_property_native('speed', spd)
                    state.active_popup = nil
                    actions.request_render()
                end
            }
        end
    elseif state.active_popup == 'quality' then
        local qualities = actions.get_stream_qualities()
        for _, q in ipairs(qualities) do
            items[#items + 1] = {
                left = (q.active and "✓  " or "     ") .. q.label,
                right = q.badge,
                active = q.active,
                action = function()
                    state.active_popup = nil
                    actions.set_stream_quality(q)
                end
            }
        end
        if #items == 0 then
            state.active_popup = 'extra'
            actions.request_render()
            return
        end
    elseif state.active_popup == 'audio' then
        local tracks = state.tracks or {}
        local cur_aid = tostring(mp.get_property_native('aid') or '')
        local lang_totals, lang_seen = {}, {}
        for _, t in ipairs(tracks) do
            if t.type == 'audio' then
                local c = (t.lang or ''):lower()
                lang_totals[c] = (lang_totals[c] or 0) + 1
            end
        end
        for _, t in ipairs(tracks) do
            if t.type == 'audio' then
                local c = (t.lang or ''):lower()
                lang_seen[c] = (lang_seen[c] or 0) + 1
                local is_cur = tostring(t.id) == cur_aid
                local label, badge, lang_badge = I18N.format_audio_track(t, state, lang_seen[c], lang_totals[c])
                items[#items + 1] = {
                    left = (is_cur and "✓  " or "     ") .. label,
                    right = badge,
                    lang_badge = lang_badge,
                    active = is_cur,
                    action = function()
                        mp.set_property_native('aid', t.id)
                        state.active_popup = nil
                        actions.request_render()
                    end
                }
            end
        end
        if #items == 0 then
            items[#items + 1] = {left = "   " .. I18N.t(state, 'no_audio_tracks'), selectable = false}
        end
        pinned_items = {
            {
                left = "🏷  " .. I18N.t(state, 'raw_btn'),
                pill = state.show_raw_names and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
                tone = state.show_raw_names and 'on' or 'off',
                action = function() actions.toggle_raw_names() end
            },
            {
                left = "🌙  " .. I18N.t(state, 'opt_night_audio'),
                pill = state.night_audio and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
                tone = state.night_audio and 'on' or 'off',
                action = function() actions.toggle_night_audio() end
            },
            {
                left = "⏱  " .. I18N.t(state, 'opt_audio_delay'),
                stepper = {
                    val = string.format('%+.1fs', mp.get_property_number('audio-delay', 0)),
                    dec = function() mp.command('add audio-delay -0.1'); actions.request_render() end,
                    inc = function() mp.command('add audio-delay 0.1'); actions.request_render() end,
                    reset = function() mp.set_property_number('audio-delay', 0); actions.request_render() end,
                }
            }
        }
    elseif state.active_popup == 'sub' then
        items[#items + 1] = {
            left = "➕  " .. I18N.t(state, 'load_sub_file'),
            action = function()
                local dir = (state.sub_dir and state.sub_dir ~= '') and state.sub_dir or nil
                if not dir then
                    local cur_path = mp.get_property('path')
                    dir = cur_path and not cur_path:find("://") and utils.split_path(cur_path) or mp.get_property('working-directory')
                end
                state.sub_browser_dir = dir
                state.popup_scroll_y = 0
                state.active_popup = 'sub_browser'
                actions.request_render()
            end
        }
        local cur_sid = tostring(mp.get_property_native('sid') or 'no')
        local sub_vis = mp.get_property_bool('sub-visibility', true)
        local is_off = (not sub_vis) or (cur_sid == 'no' or cur_sid == 'false' or cur_sid == '')
        items[#items + 1] = {
            left = (is_off and "✓  " or "     ") .. I18N.t(state, 'off'),
            active = is_off,
            action = function()
                mp.set_property_native('sid', 'no')
                state.active_popup = nil
                actions.request_render()
            end
        }
        local function is_arabic_sub(t)
            local l = (t.lang or ''):lower()
            if l == 'ar' or l == 'ara' or l == 'arabic' then return true end
            local tl = (t.title or ''):lower()
            local el = (t['external-filename'] or ''):lower()
            return tl:find('arab') ~= nil or tl:find('عرب') ~= nil
                or el:find('%.ar%.') ~= nil or el:find('_ar%.') ~= nil or el:find('%[ar%]') ~= nil
        end

        local ar_items, other_items = {}, {}
        local tracks = state.tracks or {}
        for _, t in ipairs(tracks) do
            if t.type == 'sub' then
                local is_cur = (not is_off) and (tostring(t.id) == cur_sid)
                local label, badge, lang_badge = I18N.format_sub_track(t, state)
                local row = {
                    left = (is_cur and "✓  " or "     ") .. label,
                    right = badge,
                    lang_badge = lang_badge,
                    active = is_cur,
                    action = function()
                        mp.set_property_native('sid', t.id)
                        mp.set_property_bool('sub-visibility', true)
                        state.active_popup = nil
                        actions.request_render()
                    end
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
        pinned_items = {
            {
                left = "🏷  " .. I18N.t(state, 'raw_btn'),
                pill = state.show_raw_names and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
                tone = state.show_raw_names and 'on' or 'off',
                action = function() actions.toggle_raw_names() end
            },
            {
                left = "💬  " .. I18N.t(state, 'opt_sec_sub'),
                pill = sec_on and ('#' .. cur_sec) or I18N.t(state, 'off'),
                tone = sec_on and 'on' or 'off',
                action = function()
                    state.popup_scroll_y = 0
                    state.active_popup = 'secondary_sub'
                    actions.request_render()
                end
            },
            {
                left = "⏱  " .. I18N.t(state, 'opt_sub_delay'),
                stepper = {
                    val = string.format('%+.1fs', mp.get_property_number('sub-delay', 0)),
                    dec = function() mp.command('add sub-delay -0.1'); actions.request_render() end,
                    inc = function() mp.command('add sub-delay 0.1'); actions.request_render() end,
                    reset = function() mp.set_property_number('sub-delay', 0); actions.request_render() end,
                }
            },
            {
                left = "🔠  " .. I18N.t(state, 'opt_sub_scale'),
                stepper = {
                    val = string.format('%.2fx', mp.get_property_number('sub-scale', 1.0)),
                    dec = function() mp.command('add sub-scale -0.05'); actions.request_render() end,
                    inc = function() mp.command('add sub-scale 0.05'); actions.request_render() end,
                    reset = function() mp.set_property_number('sub-scale', 1.0); actions.request_render() end,
                }
            },
            {
                left = "↕  " .. I18N.t(state, 'opt_sub_pos'),
                stepper = {
                    val = string.format('%d%%', mp.get_property_number('sub-pos', 100)),
                    dec = function() mp.command('add sub-pos -2'); actions.request_render() end,
                    inc = function() mp.command('add sub-pos 2'); actions.request_render() end,
                    reset = function() mp.set_property_number('sub-pos', 100); actions.request_render() end,
                }
            }
        }
    elseif state.active_popup == 'secondary_sub' then
        local cur_sec = tostring(mp.get_property_native('secondary-sid') or 'no')
        local is_off = (cur_sec == 'no' or cur_sec == 'false' or cur_sec == '')
        items[#items + 1] = {
            left = (is_off and "✓  " or "     ") .. I18N.t(state, 'off'),
            active = is_off,
            action = function()
                mp.set_property_native('secondary-sid', 'no')
                state.active_popup = 'sub'
                actions.request_render()
            end
        }
        for _, t in ipairs(state.tracks or {}) do
            if t.type == 'sub' then
                local label, badge, lang_badge = I18N.format_sub_track(t, state)
                local is_cur = (not is_off) and (tostring(t.id) == cur_sec)
                items[#items + 1] = {
                    left = (is_cur and "✓  " or "     ") .. label,
                    right = badge,
                    lang_badge = lang_badge,
                    active = is_cur,
                    action = function()
                        mp.set_property_native('secondary-sid', t.id)
                        state.active_popup = 'sub'
                        actions.request_render()
                    end
                }
            end
        end
    elseif state.active_popup == 'picture' then
        local br = mp.get_property_number('brightness', 0)
        local ct = mp.get_property_number('contrast', 0)
        local st = mp.get_property_number('saturation', 0)
        local gm = mp.get_property_number('gamma', 0)
        local zm = mp.get_property_number('video-zoom', 0)
        local ar = mp.get_property('video-aspect-override', '-1')
        local ar_lbl = (ar == '-1' or ar == '' or ar == 'no') and 'Auto' or ar
        items[#items + 1] = {
            left = "☀  " .. I18N.t(state, 'pic_brightness'),
            stepper = {
                val = string.format('%+d', br),
                dec = function() mp.command('add brightness -5'); actions.request_render() end,
                inc = function() mp.command('add brightness 5'); actions.request_render() end,
                reset = function() mp.set_property_number('brightness', 0); actions.request_render() end,
            }
        }
        items[#items + 1] = {
            left = "◐  " .. I18N.t(state, 'pic_contrast'),
            stepper = {
                val = string.format('%+d', ct),
                dec = function() mp.command('add contrast -5'); actions.request_render() end,
                inc = function() mp.command('add contrast 5'); actions.request_render() end,
                reset = function() mp.set_property_number('contrast', 0); actions.request_render() end,
            }
        }
        items[#items + 1] = {
            left = "🎨  " .. I18N.t(state, 'pic_saturation'),
            stepper = {
                val = string.format('%+d', st),
                dec = function() mp.command('add saturation -5'); actions.request_render() end,
                inc = function() mp.command('add saturation 5'); actions.request_render() end,
                reset = function() mp.set_property_number('saturation', 0); actions.request_render() end,
            }
        }
        items[#items + 1] = {
            left = "🔆  " .. I18N.t(state, 'pic_gamma'),
            stepper = {
                val = string.format('%+d', gm),
                dec = function() mp.command('add gamma -5'); actions.request_render() end,
                inc = function() mp.command('add gamma 5'); actions.request_render() end,
                reset = function() mp.set_property_number('gamma', 0); actions.request_render() end,
            }
        }
        items[#items + 1] = {
            left = "📐  " .. I18N.t(state, 'pic_aspect'),
            pill = ar_lbl,
            tone = (ar_lbl ~= 'Auto') and 'on' or 'off',
            action = function()
                mp.command('cycle-values video-aspect-override "16:9" "21:9" "4:3" "-1"')
                actions.request_render()
            end
        }
        items[#items + 1] = {
            left = "🔎  " .. I18N.t(state, 'pic_zoom'),
            stepper = {
                val = string.format('%+.2f', zm),
                dec = function() mp.command('add video-zoom -0.05'); actions.request_render() end,
                inc = function() mp.command('add video-zoom 0.05'); actions.request_render() end,
                reset = function() mp.set_property_number('video-zoom', 0); actions.request_render() end,
            }
        }
        items[#items + 1] = {
            left = "🔄  " .. I18N.t(state, 'pic_reset'),
            action = function()
                mp.set_property_number('brightness', 0)
                mp.set_property_number('contrast', 0)
                mp.set_property_number('saturation', 0)
                mp.set_property_number('gamma', 0)
                mp.set_property_number('video-zoom', 0)
                mp.set_property('video-aspect-override', '-1')
                actions.toast('🔄 ' .. I18N.t(state, 'toast_pic_reset'), 1600)
                actions.request_render()
            end
        }
    elseif state.active_popup == 'chapters' then
        local cur_pos = state.time or 0
        local chs = state.chapters or {}
        for i, ch in ipairs(chs) do
            local next_t = (chs[i + 1] and chs[i + 1].time) or (state.duration or 1e9)
            local is_cur = (ch.time and cur_pos >= ch.time and cur_pos < next_t)
            items[#items + 1] = {
                left = (is_cur and "✓  " or "     ") .. ((ch.title and ch.title ~= '') and ch.title or ('Chapter ' .. tostring(i))),
                right = U.format_time(ch.time or 0),
                active = is_cur,
                action = function()
                    mp.commandv('seek', ch.time or 0, 'absolute+exact')
                    state.active_popup = nil
                    actions.request_render()
                end
            }
        end
        if #items == 0 then
            items[#items + 1] = {left = "   " .. I18N.t(state, 'no_chapters'), selectable = false}
        end
    elseif state.active_popup == 'presets' then
        for slot = 1, 3 do
            local key = tostring(slot)
            local pr = state.custom_presets and state.custom_presets[key]
            local cnt = (pr and pr.shaders) and #pr.shaders or 0
            if pr then
                items[#items + 1] = {
                    left = "✨  " .. I18N.t(state, 'preset_apply') .. " " .. I18N.t(state, 'preset_slot') .. " " .. key,
                    pill = tostring(cnt) .. " GLSL",
                    tone = 'on',
                    action = function() actions.apply_custom_preset(slot) end
                }
            end
            items[#items + 1] = {
                left = "💾  " .. I18N.t(state, 'preset_save') .. " → " .. I18N.t(state, 'preset_slot') .. " " .. key,
                action = function() actions.save_custom_preset(slot) end
            }
            if pr then
                items[#items + 1] = {
                    left = "🗑  " .. I18N.t(state, 'preset_clear') .. " " .. I18N.t(state, 'preset_slot') .. " " .. key,
                    action = function() actions.clear_custom_preset(slot) end
                }
            end
        end
    elseif state.active_popup == 'stream_archive' then
        local arch = actions.get_archived_stream_history()
        for _, item in ipairs(arch) do
            local n_urls = item.urls and #item.urls or 1
            local meta = (n_urls > 1 and ('EP ' .. tostring(item.last_index or 1) .. '/' .. tostring(n_urls)) or U.format_time(item.last_time or 0))
            items[#items + 1] = {
                left = (n_urls > 1 and "📺  " or "🔗  ") .. (item.title or 'Stream'),
                right = meta,
                action = function()
                    state.active_popup = nil
                    actions.play_stream_urls(item.urls, item)
                end,
            }
        end
        if #items == 0 then
            items[#items + 1] = {left = "   " .. I18N.t(state, 'no_archived'), selectable = false}
        end
    elseif state.active_popup == 'more_options' then
        local arch_cnt = #actions.get_archived_stream_history()
        items[#items + 1] = {
            left = "📦  " .. I18N.t(state, 'opt_stream_arch'),
            pill = tostring(arch_cnt),
            tone = (arch_cnt > 0) and 'on' or 'off',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'stream_archive'
                actions.request_render()
            end
        }
        items[#items + 1] = {
            left = "🎬  " .. I18N.t(state, 'opt_presets'),
            pill = "···",
            tone = 'accent',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'presets'
                actions.request_render()
            end
        }
        items[#items + 1] = {
            left = "📁  " .. I18N.t(state, 'opt_sub_dir'),
            pill = (state.sub_dir and state.sub_dir ~= '') and I18N.t(state, 'custom_dir') or I18N.t(state, 'default_dir'),
            tone = (state.sub_dir and state.sub_dir ~= '') and 'on' or 'off',
            action = function()
                state.dir_picker_path = (state.sub_dir and state.sub_dir ~= '') and state.sub_dir or (os.getenv('HOME') or '/')
                state.popup_scroll_y = 0
                state.active_popup = 'pick_sub_dir'
                actions.request_render()
            end
        }
        items[#items + 1] = {
            left = "✨  " .. I18N.t(state, 'opt_shaders_dir'),
            pill = (state.shaders_dir and state.shaders_dir ~= '') and I18N.t(state, 'custom_dir') or I18N.t(state, 'default_dir'),
            tone = (state.shaders_dir and state.shaders_dir ~= '') and 'on' or 'off',
            action = function()
                state.dir_picker_path = (state.shaders_dir and state.shaders_dir ~= '') and state.shaders_dir or U.get_shaders_dir()
                state.popup_scroll_y = 0
                state.active_popup = 'pick_shader_dir'
                actions.request_render()
            end
        }
        items[#items + 1] = {
            left = "📸  " .. I18N.t(state, 'opt_screenshots'),
            pill = tostring(state.ss_format or 'png'):upper(),
            tone = 'accent',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'screenshots'
                actions.request_render()
            end
        }
        items[#items + 1] = {
            left = "📺  " .. I18N.t(state, 'opt_standalone_eps'),
            pill = state.standalone_episodes and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
            tone = state.standalone_episodes and 'on' or 'off',
            active = state.standalone_episodes,
            action = function() actions.toggle_standalone_episodes() end
        }
        items[#items + 1] = {
            left = "⏹  " .. I18N.t(state, 'opt_after_playback'),
            pill = I18N.t(state, 'after_' .. tostring(state.after_playback or 'nothing')) .. ' ▾',
            tone = (state.after_playback and state.after_playback ~= 'nothing') and 'on' or 'accent',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'after_playback'
                actions.request_render()
            end
        }
        if not state.from_find then
            items[#items + 1] = {
                left = "🎬  " .. I18N.t(state, 'opt_auto_hdr_swap'),
                pill = state.auto_hdr_swap and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
                tone = state.auto_hdr_swap and 'on' or 'off',
                active = state.auto_hdr_swap,
                action = function() actions.toggle_auto_hdr_swap() end
            }
        end
        items[#items + 1] = {
            left = "🎨  " .. I18N.t(state, 'opt_style'),
            pill = actions.get_osd_style_label() .. ' ▾',
            tone = 'accent',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'osd_style'
                actions.request_render()
            end
        }
    elseif state.active_popup == 'osd_style' then
        local styles = {
            {id = 'iosd', label = 'iOSD'},
            {id = 'josd', label = 'jOSD'},
            {id = 'mpc',  label = 'MPC-HC'},
        }
        for _, st in ipairs(styles) do
            local is_cur = (state.osd_style == st.id)
            items[#items + 1] = {
                left = (is_cur and '●  ' or '○  ') .. st.label,
                pill = is_cur and '✓' or nil,
                tone = is_cur and 'on' or nil,
                active = is_cur,
                action = function() actions.set_osd_style(st.id) end,
            }
        end
    elseif state.active_popup == 'after_playback' then
        local cur_ap = state.after_playback or 'nothing'
        local ap_opts = {
            {id = 'nothing', key = 'after_nothing'},
            {id = 'repeat',  key = 'after_repeat'},
            {id = 'exit_fs', key = 'after_exit_fs'},
            {id = 'exit',    key = 'after_exit'},
        }
        for _, opt in ipairs(ap_opts) do
            local is_cur = (cur_ap == opt.id)
            items[#items + 1] = {
                left = (is_cur and '●  ' or '○  ') .. I18N.t(state, opt.key),
                pill = is_cur and '✓' or nil,
                tone = is_cur and 'on' or nil,
                active = is_cur,
                action = function()
                    actions.set_after_playback(opt.id)
                    state.active_popup = 'extra'
                    actions.request_render()
                end,
            }
        end
    elseif state.active_popup == 'screenshots' then
        local fmt = (state.ss_format or 'png'):lower()
        local fmts = {'png', 'jpg', 'jpeg', 'webp', 'jxl', 'avif'}
        local modes = {'subtitles', 'video', 'window'}
        items[#items + 1] = {
            left = "📁  " .. I18N.t(state, 'ss_dir'),
            pill = (state.ss_dir and state.ss_dir ~= '') and I18N.t(state, 'custom_dir') or I18N.t(state, 'default_dir'),
            tone = (state.ss_dir and state.ss_dir ~= '') and 'on' or 'off',
            action = function()
                state.dir_picker_path = (state.ss_dir and state.ss_dir ~= '') and state.ss_dir or (os.getenv('HOME') or '/')
                state.popup_scroll_y = 0
                state.active_popup = 'pick_ss_dir'
                actions.request_render()
            end
        }
        items[#items + 1] = {
            left = "🖼  " .. I18N.t(state, 'ss_format'),
            pill = fmt:upper(),
            tone = 'on',
            action = function()
                local next_i = 1
                for i, f in ipairs(fmts) do
                    if f == fmt then next_i = (i % #fmts) + 1; break end
                end
                state.ss_format = fmts[next_i]
                actions.save_screenshot_opts()
            end
        }
        items[#items + 1] = {
            left = "🎯  " .. I18N.t(state, 'ss_mode'),
            pill = tostring(state.ss_mode or 'subtitles'),
            tone = 'accent',
            action = function()
                local cur_m = state.ss_mode or 'subtitles'
                local next_i = 1
                for i, m in ipairs(modes) do
                    if m == cur_m then next_i = (i % #modes) + 1; break end
                end
                state.ss_mode = modes[next_i]
                actions.save_screenshot_opts()
            end
        }
        if fmt == 'png' then
            items[#items + 1] = {
                left = "🗜  " .. I18N.t(state, 'ss_comp'),
                stepper = {
                    val = tostring(state.ss_png_comp or 7),
                    dec = function() state.ss_png_comp = U.clamp(0, (state.ss_png_comp or 7) - 1, 9); actions.save_screenshot_opts() end,
                    inc = function() state.ss_png_comp = U.clamp(0, (state.ss_png_comp or 7) + 1, 9); actions.save_screenshot_opts() end,
                    reset = function() state.ss_png_comp = 7; actions.save_screenshot_opts() end,
                }
            }
        elseif fmt == 'jpg' or fmt == 'jpeg' then
            items[#items + 1] = {
                left = "🗜  " .. I18N.t(state, 'ss_qual'),
                stepper = {
                    val = tostring(state.ss_jpeg_qual or 90) .. '%',
                    dec = function() state.ss_jpeg_qual = U.clamp(10, (state.ss_jpeg_qual or 90) - 5, 100); actions.save_screenshot_opts() end,
                    inc = function() state.ss_jpeg_qual = U.clamp(10, (state.ss_jpeg_qual or 90) + 5, 100); actions.save_screenshot_opts() end,
                    reset = function() state.ss_jpeg_qual = 90; actions.save_screenshot_opts() end,
                }
            }
        elseif fmt == 'webp' then
            items[#items + 1] = {
                left = "🗜  " .. I18N.t(state, 'ss_qual'),
                stepper = {
                    val = tostring(state.ss_webp_qual or 90) .. '%',
                    dec = function() state.ss_webp_qual = U.clamp(10, (state.ss_webp_qual or 90) - 5, 100); actions.save_screenshot_opts() end,
                    inc = function() state.ss_webp_qual = U.clamp(10, (state.ss_webp_qual or 90) + 5, 100); actions.save_screenshot_opts() end,
                    reset = function() state.ss_webp_qual = 90; actions.save_screenshot_opts() end,
                }
            }
        end
        items[#items + 1] = {
            left = "📸  " .. I18N.t(state, 'ss_take_now'),
            active = true,
            action = function()
                state.active_popup = nil
                actions.take_screenshot()
            end
        }
    elseif state.active_popup == 'pick_sub_dir' or state.active_popup == 'pick_shader_dir' or state.active_popup == 'pick_ss_dir' then
        local kind = (state.active_popup == 'pick_sub_dir') and 'sub' or ((state.active_popup == 'pick_ss_dir') and 'ss' or 'shaders')
        local dir = state.dir_picker_path or (os.getenv('HOME') or '/')
        items[#items + 1] = {
            left = I18N.t(state, 'select_this_dir'),
            active = true,
            action = function() actions.set_custom_dir(kind, dir) end
        }
        local parent_dir = utils.split_path(dir:gsub("[/\\]+$", ""))
        if parent_dir and parent_dir ~= dir then
            items[#items + 1] = {
                left = "⬅  " .. I18N.t(state, 'parent_folder'),
                action = function()
                    state.dir_picker_path = parent_dir
                    state.popup_scroll_y = 0
                    actions.request_render()
                end
            }
        end
        for _, d in ipairs(U.list_dirs_only(dir)) do
            items[#items + 1] = {
                left = "📁  " .. d,
                action = function()
                    state.dir_picker_path = utils.join_path(dir, d)
                    state.popup_scroll_y = 0
                    actions.request_render()
                end
            }
        end
    elseif state.active_popup == 'shaders' then
        local sdir = U.get_shaders_dir(state.shaders_dir)
        local active_list = mp.get_property_native('glsl-shaders') or {}
        local active_set = {}
        for _, p in ipairs(active_list) do
            active_set[p] = true
            local _, fn = U.split_path(p)
            if fn then active_set[fn] = true end
        end
        items[#items + 1] = {
            left = "➕  " .. I18N.t(state, 'add_shader'),
            action = function()
                state.shader_browser_dir = os.getenv('HOME') or '/'
                state.popup_scroll_y = 0
                state.active_popup = 'shader_browser'
                actions.request_render()
            end
        }
        local _, installed = U.list_shader_files(sdir)
        for _, fname in ipairs(installed) do
            local full_p = utils.join_path(sdir, fname)
            local is_on = active_set[full_p] or active_set[fname] or false
            items[#items + 1] = {
                left = (is_on and "✓  " or "     ") .. fname:gsub('%.[^%.]+$', ''),
                pill = is_on and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
                tone = is_on and 'on' or 'off',
                active = is_on,
                action = function()
                    mp.commandv('change-list', 'glsl-shaders', 'toggle', full_p)
                    actions.request_render()
                end
            }
        end
        if #installed == 0 then
            items[#items + 1] = {left = "   " .. I18N.t(state, 'no_shaders_found'), selectable = false}
        end
        if #active_list > 0 then
            items[#items + 1] = {
                left = "✕  " .. I18N.t(state, 'clear_shaders'),
                action = function()
                    mp.set_property('glsl-shaders', '')
                    actions.toast('✨ ' .. I18N.t(state, 'toast_shaders_clr'), 1800)
                    actions.request_render()
                end
            }
        end
    elseif state.active_popup == 'shader_browser' then
        local dir = state.shader_browser_dir or (os.getenv('HOME') or '/')
        local parent_dir = utils.split_path(dir:gsub("[/\\]+$", ""))
        if parent_dir and parent_dir ~= dir then
            items[#items + 1] = {
                left = "⬅  " .. I18N.t(state, 'parent_folder'),
                action = function()
                    state.shader_browser_dir = parent_dir
                    state.popup_scroll_y = 0
                    actions.request_render()
                end
            }
        end
        local dirs, shaders = U.list_shader_files(dir)
        for _, d in ipairs(dirs) do
            items[#items + 1] = {
                left = "📁  " .. d,
                action = function()
                    state.shader_browser_dir = utils.join_path(dir, d)
                    state.popup_scroll_y = 0
                    actions.request_render()
                end
            }
        end
        for _, s in ipairs(shaders) do
            items[#items + 1] = {
                left = "✨  " .. s,
                right = "GLSL",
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
                end
            }
        end
        if #items == 0 then
            items[#items + 1] = {left = "   " .. I18N.t(state, 'no_shaders_found'), selectable = false}
        end
    elseif state.active_popup == 'sub_browser' then
        local dir = state.sub_browser_dir or "/"
        local parent_dir = utils.split_path(dir:gsub("[/\\]+$", ""))
        if parent_dir and parent_dir ~= dir then
            items[#items + 1] = {
                left = "⬅  " .. I18N.t(state, 'parent_folder'),
                action = function()
                    state.sub_browser_dir = parent_dir
                    actions.request_render()
                end
            }
        end
        local dirs, subs = U.list_sub_files(dir)
        for _, d in ipairs(dirs) do
            items[#items + 1] = {
                left = "📁  " .. d,
                action = function()
                    state.sub_browser_dir = utils.join_path(dir, d)
                    actions.request_render()
                end
            }
        end
        for _, s in ipairs(subs) do
            items[#items + 1] = {
                left = "💬  " .. s,
                action = function()
                    local full_p = utils.join_path(dir, s)
                    mp.commandv('sub-add', full_p, 'select', s)
                    actions.record_stream_ext_sub(full_p)
                    actions.toast('💬 ' .. I18N.t(state, 'toast_sub_loaded') .. ': ' .. s, 1800)
                    state.active_popup = nil
                    actions.request_render()
                end
            }
        end
        if #items == 0 then
            items[#items + 1] = {left = "   " .. I18N.t(state, 'no_subs_found'), selectable = false}
        end
    elseif state.active_popup == 'extra' then
        local sinfo = actions.get_stream_info()
        local qualities = actions.get_stream_qualities()
        local q_enabled = (#qualities > 0)
        local q_pill = '—'
        if q_enabled then
            q_pill = tostring(state.stream_quality or 'MAX')
            if sinfo.method then
                q_pill = q_pill .. ' • ' .. sinfo.method
            end
        end
        items[#items + 1] = {
            left = "🔗  " .. I18N.t(state, 'stream_dialog_t'),
            pill = "URL",
            tone = 'accent',
            action = function() actions.open_stream_dialog() end
        }
        items[#items + 1] = {
            left = "📺  " .. I18N.t(state, 'opt_quality'),
            pill = q_pill,
            tone = q_enabled and 'accent' or 'off',
            selectable = q_enabled,
            action = q_enabled and function()
                state.popup_scroll_y = 0
                state.active_popup = 'quality'
                actions.request_render()
            end or nil
        }
        items[#items + 1] = {
            left = "⏭  " .. I18N.t(state, 'opt_autoskip'),
            pill = state.auto_skip and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
            tone = state.auto_skip and 'on' or 'off',
            active = state.auto_skip,
            action = function() actions.toggle_auto_skip_for_show() end
        }
        if state.active_skip_segment then
            items[#items + 1] = {
                left = "⏩  " .. I18N.t(state, 'opt_skip_now') .. " (" .. I18N.skip_category(state, state.active_skip_segment.category) .. ")",
                action = function()
                    state.active_popup = nil
                    actions.skip_current_segment()
                end
            }
        end
        items[#items + 1] = {
            left = "🌈  " .. I18N.t(state, 'opt_deband'),
            pill = state.deband and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
            tone = state.deband and 'on' or 'off',
            action = function() actions.toggle_deband() end
        }
        items[#items + 1] = {
            left = "☀  " .. I18N.t(state, 'opt_picture'),
            pill = "···",
            tone = 'accent',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'picture'
                actions.request_render()
            end
        }
        local active_shaders = mp.get_property_native('glsl-shaders') or {}
        local shader_cnt = type(active_shaders) == 'table' and #active_shaders or 0
        items[#items + 1] = {
            left = "✨  " .. I18N.t(state, 'opt_shaders'),
            pill = shader_cnt > 0 and (tostring(shader_cnt) .. ' ' .. I18N.t(state, 'on')) or I18N.t(state, 'disabled'),
            tone = shader_cnt > 0 and 'on' or 'off',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'shaders'
                actions.request_render()
            end
        }
        local cur_sharp = mp.get_property_number('sharpen', 0)
        local is_sharp = cur_sharp > 0
        items[#items + 1] = {
            left = "🔍  " .. I18N.t(state, 'opt_sharpen'),
            pill = is_sharp and I18N.t(state, 'on') or I18N.t(state, 'disabled'),
            tone = is_sharp and 'on' or 'off',
            action = function()
                mp.set_property_number('sharpen', is_sharp and 0.0 or 0.8)
                actions.toast('🔍 ' .. I18N.t(state, 'toast_sharpen') .. ': ' .. (is_sharp and I18N.t(state, 'disabled') or I18N.t(state, 'on')), 1600)
                actions.request_render()
            end
        }
        items[#items + 1] = {
            left = "🔄  " .. I18N.t(state, 'opt_reset_filters'),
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
            end
        }
        items[#items + 1] = {
            left = "⚙  " .. I18N.t(state, 'opt_more_options'),
            pill = "···",
            tone = 'accent',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'more_options'
                actions.request_render()
            end
        }
        items[#items + 1] = {
            left = "🎨  " .. I18N.t(state, 'opt_style'),
            pill = actions.get_osd_style_label() .. ' ▾',
            tone = 'accent',
            action = function()
                state.popup_scroll_y = 0
                state.active_popup = 'osd_style'
                actions.request_render()
            end
        }
        items[#items + 1] = {
            left = "🌐  " .. I18N.t(state, 'opt_lang'),
            pill = I18N.t(state, 'lang_name'),
            tone = 'accent',
            action = function() actions.toggle_osd_lang() end
        }
        items[#items + 1] = {
            left = "⌨  " .. I18N.t(state, 'opt_shortcuts'),
            action = function()
                state.shortcut_notice = nil
                state.active_popup = 'shortcuts'
                actions.request_render()
            end
        }
        if state.idle then
            items[#items + 1] = {
                left = "📂  " .. I18N.t(state, 'opt_load_file'),
                pill = "FILE",
                tone = 'on',
                action = function() actions.open_local_file_picker() end
            }
        end
    end

    local sc = state.ui_scale or 1.0
    local max_vis = #pinned_items > 0 and 6 or 10
    local visible_rows = math.min(math.max(1, #items), max_vis)
    local item_h = math.floor(36 * sc)
    local pad = math.floor(8 * sc)
    local menu_w = math.floor(260 * sc)
    for _, list in ipairs({pinned_items, items}) do
        for i = 1, #list do
            local it = list[i]
            local extra_r = it.stepper and math.floor(132 * sc)
                or (it.pill and (UI.estimate_text_width(it.pill, 11 * sc, true) + math.floor(38 * sc))
                or (it.right and (UI.estimate_text_width(it.right, 12 * sc, true) + math.floor(30 * sc)) or 0))
            if it.lang_badge and it.lang_badge ~= '' then
                extra_r = extra_r + UI.estimate_text_width(it.lang_badge, 11 * sc, true) + math.floor(16 * sc)
            end
            local w_est = UI.estimate_text_width(it.left, 13.5 * sc, true) + extra_r + math.floor(42 * sc)
            if w_est > menu_w then menu_w = math.min(math.floor(480 * sc), w_est) end
        end
    end
    local pinned_h = #pinned_items > 0 and (#pinned_items * item_h + math.floor(10 * sc)) or 0
    local view_h = visible_rows * item_h
    local total_h = #items * item_h
    local max_scroll = math.max(0, total_h - view_h)
    state.popup_scroll_y = U.clamp(0, state.popup_scroll_y or 0, max_scroll)
    local menu_h = pinned_h + view_h + pad * 2

    local btn = state.popup_anchor
    local mx = math.floor(btn.ax + (btn.bx - btn.ax) / 2 - menu_w / 2)
    local my = (state.active_popup == 'extra') and (btn.by + math.floor(12 * sc)) or (btn.ay - menu_h - math.floor(12 * sc))
    mx = U.clamp(math.floor(12 * sc), mx, w - menu_w - math.floor(12 * sc))
    my = U.clamp(math.floor(12 * sc), my, h - menu_h - math.floor(12 * sc))

    local mrect = {ax = mx, ay = my, bx = mx + menu_w, by = my + menu_h}
    state.popup_rect = mrect

    UI.draw_rect(ass, mrect.ax, mrect.ay, mrect.bx, mrect.by, {
        color = '161210',
        opacity = 0.96 * vis,
        radius = math.floor(12 * sc),
        border = 1 * sc,
        border_color = 'ffffff',
        border_opacity = 0.18 * vis,
    })

    local rtl = I18N.is_rtl(state)
    local cur_top = mrect.ay + pad
    if #pinned_items > 0 then
        local pin_by = cur_top + #pinned_items * item_h
        local pin_clip = string.format('\\clip(%d,%d,%d,%d)', mrect.ax, cur_top, mrect.bx, pin_by)
        for idx = 1, #pinned_items do
            local it = pinned_items[idx]
            local iy = cur_top + (idx - 1) * item_h
            local irect = {ax = mrect.ax + pad, ay = iy, bx = mrect.bx - pad, by = iy + item_h}
            local hov = U.in_rect(state.mouse_x, state.mouse_y, irect)
            if hov and it.selectable ~= false and not it.stepper then
                UI.draw_rect(ass, irect.ax, irect.ay, irect.bx, irect.by, {
                    color = 'ffffff', opacity = 0.16 * vis, radius = math.floor(8 * sc), clip = pin_clip,
                })
            end
            if it.action then actions.register_hitbox(irect, it.action) end
            local opp_reserve = math.floor(12 * sc)
            if it.stepper then
                local bw, vw, bh = math.floor(24 * sc), math.floor(52 * sc), math.floor(22 * sc)
                local by1 = irect.ay + math.floor((item_h - bh) / 2)
                local bx_start = rtl and (irect.ax + math.floor(8 * sc)) or (irect.bx - math.floor(8 * sc) - (bw * 2 + vw + math.floor(8 * sc)))
                local m_rect = {ax = bx_start, ay = by1, bx = bx_start + bw, by = by1 + bh}
                local v_rect = {ax = m_rect.bx + math.floor(4 * sc), ay = by1, bx = m_rect.bx + math.floor(4 * sc) + vw, by = by1 + bh}
                local p_rect = {ax = v_rect.bx + math.floor(4 * sc), ay = by1, bx = v_rect.bx + math.floor(4 * sc) + bw, by = by1 + bh}
                UI.draw_rect(ass, m_rect.ax, m_rect.ay, m_rect.bx, m_rect.by, {color = 'ffffff', opacity = (U.in_rect(state.mouse_x, state.mouse_y, m_rect) and 0.28 or 0.14) * vis, radius = math.floor(6 * sc), clip = pin_clip})
                UI.draw_text(ass, (m_rect.ax + m_rect.bx) / 2, by1 + bh / 2, 5, '−', {size = 13 * sc, bold = true, color = 'ffffff', opacity = vis, clip = pin_clip})
                actions.register_hitbox(m_rect, it.stepper.dec)
                UI.draw_rect(ass, v_rect.ax, v_rect.ay, v_rect.bx, v_rect.by, {color = 'ffffff', opacity = (U.in_rect(state.mouse_x, state.mouse_y, v_rect) and 0.20 or 0.08) * vis, radius = math.floor(6 * sc), clip = pin_clip})
                UI.draw_text(ass, (v_rect.ax + v_rect.bx) / 2, by1 + bh / 2, 5, U.ass_escape(it.stepper.val), {size = 11 * sc, bold = true, color = 'FFD0A6', opacity = vis, clip = pin_clip})
                if it.stepper.reset then actions.register_hitbox(v_rect, it.stepper.reset) end
                UI.draw_rect(ass, p_rect.ax, p_rect.ay, p_rect.bx, p_rect.by, {color = 'ffffff', opacity = (U.in_rect(state.mouse_x, state.mouse_y, p_rect) and 0.28 or 0.14) * vis, radius = math.floor(6 * sc), clip = pin_clip})
                UI.draw_text(ass, (p_rect.ax + p_rect.bx) / 2, by1 + bh / 2, 5, '+', {size = 13 * sc, bold = true, color = 'ffffff', opacity = vis, clip = pin_clip})
                actions.register_hitbox(p_rect, it.stepper.inc)
                opp_reserve = bw * 2 + vw + math.floor(24 * sc)
            elseif it.pill and it.pill ~= "" then
                local pw = math.max(math.floor(44 * sc), UI.estimate_text_width(it.pill, 11 * sc, true) + math.floor(16 * sc))
                local ph = math.floor(22 * sc)
                local px1, px2
                if rtl then
                    px1 = irect.ax + math.floor(8 * sc)
                    px2 = px1 + pw
                else
                    px2 = irect.bx - math.floor(8 * sc)
                    px1 = px2 - pw
                end
                local py = irect.ay + math.floor((item_h - ph) / 2)
                local bg_col = (it.tone == 'on') and '75E0A5' or ((it.tone == 'accent') and 'FFA658' or 'ffffff')
                local bg_op  = (it.tone == 'off') and 0.10 or 0.24
                local txt_col = (it.tone == 'on') and '98F5C0' or ((it.tone == 'accent') and 'FFD0A6' or 'aaaaaa')
                UI.draw_rect(ass, px1, py, px2, py + ph, {color = bg_col, opacity = bg_op * vis, radius = math.floor(6 * sc), border = 1 * sc, border_color = bg_col, border_opacity = ((it.tone == 'off') and 0.18 or 0.60) * vis, clip = pin_clip})
                UI.draw_text(ass, (px1 + px2) / 2, py + ph / 2, 5, U.ass_escape(it.pill), {size = 11 * sc, bold = true, color = txt_col, opacity = vis, clip = pin_clip})
                opp_reserve = pw + math.floor(18 * sc)
            end
            if rtl then
                local text_clip = string.format('\\clip(%d,%d,%d,%d)', irect.ax + opp_reserve, cur_top, irect.bx, pin_by)
                UI.draw_text(ass, irect.bx - math.floor(12 * sc), irect.ay + item_h / 2, 6, U.ass_escape(I18N.bidi(state, it.left)), {size = 13.5 * sc, bold = it.active or false, color = 'ffffff', opacity = vis, clip = text_clip})
            else
                local text_clip = string.format('\\clip(%d,%d,%d,%d)', irect.ax, cur_top, irect.bx - opp_reserve, pin_by)
                UI.draw_text(ass, irect.ax + math.floor(12 * sc), irect.ay + item_h / 2, 4, U.ass_escape(I18N.bidi(state, it.left)), {size = 13.5 * sc, bold = it.active or false, color = 'ffffff', opacity = vis, clip = text_clip})
            end
        end
        local div_y = pin_by + math.floor(3 * sc)
        UI.draw_rect(ass, mrect.ax + pad, div_y, mrect.bx - pad, div_y + math.max(1, math.floor(1 * sc)), {color = 'ffffff', opacity = 0.14 * vis})
        cur_top = div_y + math.floor(6 * sc)
    end

    local list_ay = cur_top
    local list_by = mrect.by - pad
    local left_pad = (max_scroll > 0 and rtl) and math.floor(14 * sc) or pad
    local right_pad = (max_scroll > 0 and not rtl) and math.floor(14 * sc) or pad
    local list_clip = string.format('\\clip(%d,%d,%d,%d)', mrect.ax, list_ay, mrect.bx, list_by)

    for idx = 1, #items do
        local it = items[idx]
        local iy = list_ay + (idx - 1) * item_h - state.popup_scroll_y
        if iy + item_h > list_ay and iy < list_by then
            local irect = {ax = mrect.ax + left_pad, ay = iy, bx = mrect.bx - right_pad, by = iy + item_h}
            local hit_rect = {ax = irect.ax, ay = math.max(list_ay, irect.ay), bx = irect.bx, by = math.min(list_by, irect.by)}
            local hov = U.in_rect(state.mouse_x, state.mouse_y, hit_rect)
            if hov and it.selectable ~= false then
                UI.draw_rect(ass, irect.ax, irect.ay, irect.bx, irect.by, {
                    color = 'ffffff',
                    opacity = 0.16 * vis,
                    radius = math.floor(8 * sc),
                    clip = list_clip,
                })
            end
            if it.action then
                actions.register_hitbox(hit_rect, it.action)
            end
            local opp_reserve = math.floor(12 * sc)
            if it.stepper then
                local bw = math.floor(24 * sc)
                local vw = math.floor(52 * sc)
                local bh = math.floor(22 * sc)
                local by1 = irect.ay + math.floor((item_h - bh) / 2)
                local bx_start = rtl and (irect.ax + math.floor(8 * sc)) or (irect.bx - math.floor(8 * sc) - (bw * 2 + vw + math.floor(8 * sc)))
                local m_rect = {ax = bx_start, ay = by1, bx = bx_start + bw, by = by1 + bh}
                local v_rect = {ax = m_rect.bx + math.floor(4 * sc), ay = by1, bx = m_rect.bx + math.floor(4 * sc) + vw, by = by1 + bh}
                local p_rect = {ax = v_rect.bx + math.floor(4 * sc), ay = by1, bx = v_rect.bx + math.floor(4 * sc) + bw, by = by1 + bh}

                UI.draw_rect(ass, m_rect.ax, m_rect.ay, m_rect.bx, m_rect.by, {
                    color = 'ffffff', opacity = (U.in_rect(state.mouse_x, state.mouse_y, m_rect) and 0.28 or 0.14) * vis, radius = math.floor(6 * sc), clip = list_clip,
                })
                UI.draw_text(ass, (m_rect.ax + m_rect.bx) / 2, by1 + bh / 2, 5, '−', {size = 13 * sc, bold = true, color = 'ffffff', opacity = vis, clip = list_clip})
                actions.register_hitbox(m_rect, it.stepper.dec)

                UI.draw_rect(ass, v_rect.ax, v_rect.ay, v_rect.bx, v_rect.by, {
                    color = 'ffffff', opacity = (U.in_rect(state.mouse_x, state.mouse_y, v_rect) and 0.20 or 0.08) * vis, radius = math.floor(6 * sc), clip = list_clip,
                })
                UI.draw_text(ass, (v_rect.ax + v_rect.bx) / 2, by1 + bh / 2, 5, U.ass_escape(it.stepper.val), {size = 11 * sc, bold = true, color = 'FFD0A6', opacity = vis, clip = list_clip})
                if it.stepper.reset then actions.register_hitbox(v_rect, it.stepper.reset) end

                UI.draw_rect(ass, p_rect.ax, p_rect.ay, p_rect.bx, p_rect.by, {
                    color = 'ffffff', opacity = (U.in_rect(state.mouse_x, state.mouse_y, p_rect) and 0.28 or 0.14) * vis, radius = math.floor(6 * sc), clip = list_clip,
                })
                UI.draw_text(ass, (p_rect.ax + p_rect.bx) / 2, by1 + bh / 2, 5, '+', {size = 13 * sc, bold = true, color = 'ffffff', opacity = vis, clip = list_clip})
                actions.register_hitbox(p_rect, it.stepper.inc)

                opp_reserve = bw * 2 + vw + math.floor(24 * sc)
            elseif it.pill and it.pill ~= "" then
                local pw = math.max(math.floor(44 * sc), UI.estimate_text_width(it.pill, 11 * sc, true) + math.floor(16 * sc))
                local ph = math.floor(22 * sc)
                local px1, px2
                if rtl then
                    px1 = irect.ax + math.floor(8 * sc)
                    px2 = px1 + pw
                else
                    px2 = irect.bx - math.floor(8 * sc)
                    px1 = px2 - pw
                end
                local py = irect.ay + math.floor((item_h - ph) / 2)
                local bg_col = (it.tone == 'on') and '75E0A5' or ((it.tone == 'accent') and 'FFA658' or 'ffffff')
                local bg_op  = (it.tone == 'off') and 0.10 or 0.24
                local txt_col = (it.tone == 'on') and '98F5C0' or ((it.tone == 'accent') and 'FFD0A6' or 'aaaaaa')
                UI.draw_rect(ass, px1, py, px2, py + ph, {
                    color = bg_col, opacity = bg_op * vis, radius = math.floor(6 * sc),
                    border = 1 * sc, border_color = bg_col, border_opacity = ((it.tone == 'off') and 0.18 or 0.60) * vis,
                    clip = list_clip,
                })
                UI.draw_text(ass, (px1 + px2) / 2, py + ph / 2, 5, U.ass_escape(it.pill), {
                    size = 11 * sc, bold = true, color = txt_col, opacity = vis, clip = list_clip,
                })
                opp_reserve = pw + math.floor(18 * sc)
            elseif it.right and it.right ~= "" then
                local bw = math.max(math.floor(36 * sc), UI.estimate_text_width(it.right, 10.5 * sc, true) + math.floor(14 * sc))
                local bh = math.floor(20 * sc)
                local b_ax, b_bx
                if rtl then
                    b_ax = irect.ax + math.floor(10 * sc)
                    b_bx = b_ax + bw
                else
                    b_bx = irect.bx - math.floor(10 * sc)
                    b_ax = b_bx - bw
                end
                local b_ay = irect.ay + math.floor((item_h - bh) / 2)
                UI.draw_rect(ass, b_ax, b_ay, b_bx, b_ay + bh, {
                    color = 'ffffff', opacity = 0.12 * vis, radius = math.floor(5 * sc),
                    border = 1 * sc, border_color = 'ffffff', border_opacity = (it.active and 0.45 or 0.18) * vis,
                    clip = list_clip,
                })
                UI.draw_text(ass, (b_ax + b_bx) / 2, b_ay + bh / 2, 5, U.ass_escape(it.right), {
                    size = 10.5 * sc, bold = true, color = it.active and 'ffffff' or 'bbbbbb', opacity = vis, clip = list_clip,
                })
                opp_reserve = bw + math.floor(18 * sc)
                if it.lang_badge and it.lang_badge ~= '' then
                    local lw = UI.estimate_text_width(it.lang_badge, 11 * sc, true)
                    local lgap = math.floor(8 * sc)
                    if rtl then
                        UI.draw_text(ass, b_bx + lgap, irect.ay + item_h / 2, 4, U.ass_escape(it.lang_badge), {
                            size = 11 * sc, bold = true, color = it.active and 'ffffff' or 'aaaaaa', opacity = 0.88 * vis, clip = list_clip,
                        })
                    else
                        UI.draw_text(ass, b_ax - lgap, irect.ay + item_h / 2, 6, U.ass_escape(it.lang_badge), {
                            size = 11 * sc, bold = true, color = it.active and 'ffffff' or 'aaaaaa', opacity = 0.88 * vis, clip = list_clip,
                        })
                    end
                    opp_reserve = opp_reserve + lgap + lw + math.floor(6 * sc)
                end
            end
            if rtl then
                local text_clip = string.format('\\clip(%d,%d,%d,%d)', irect.ax + opp_reserve, list_ay, irect.bx, list_by)
                UI.draw_text(ass, irect.bx - math.floor(12 * sc), irect.ay + item_h / 2, 6, U.ass_escape(I18N.bidi(state, it.left)), {
                    size = 13.5 * sc,
                    bold = it.active or false,
                    color = 'ffffff',
                    opacity = vis * (it.selectable == false and 0.5 or 1),
                    clip = text_clip,
                })
            else
                local text_clip = string.format('\\clip(%d,%d,%d,%d)', irect.ax, list_ay, irect.bx - opp_reserve, list_by)
                UI.draw_text(ass, irect.ax + math.floor(12 * sc), irect.ay + item_h / 2, 4, U.ass_escape(I18N.bidi(state, it.left)), {
                    size = 13.5 * sc,
                    bold = it.active or false,
                    color = 'ffffff',
                    opacity = vis * (it.selectable == false and 0.5 or 1),
                    clip = text_clip,
                })
            end
        end
    end

    if max_scroll > 0 then
        local sb_id = 'iosd_popup'
        local sbx_base = rtl and (mrect.ax + math.floor(4 * sc)) or (mrect.bx - math.floor(9 * sc))
        local base_tr = {ax = sbx_base, ay = list_ay, bx = sbx_base + math.floor(5 * sc), by = list_by}
        local sb_hov, sb_drag = actions.is_scrollbar_active(sb_id, base_tr)
        local sb_w = math.floor((sb_drag and 8 or (sb_hov and 7 or 4)) * sc)
        local sb_ax = rtl and (mrect.ax + math.floor(4 * sc)) or (mrect.bx - math.floor(4 * sc) - sb_w)
        local sb_bx = sb_ax + sb_w
        local sb_h = math.max(math.floor(26 * sc), (view_h / total_h) * view_h)
        local sb_y = list_ay + (state.popup_scroll_y / max_scroll) * (view_h - sb_h)
        local track_r = {ax = sb_ax, ay = list_ay, bx = sb_bx, by = list_by}
        local thumb_r = {ax = sb_ax, ay = sb_y, bx = sb_bx, by = sb_y + sb_h}
        UI.draw_rect(ass, track_r.ax, track_r.ay, track_r.bx, track_r.by, {
            color = 'ffffff', opacity = (sb_hov or sb_drag) and (0.16 * vis) or (0.08 * vis), radius = math.floor(sb_w / 2),
        })
        UI.draw_rect(ass, thumb_r.ax, thumb_r.ay, thumb_r.bx, thumb_r.by, {
            color = (sb_drag or sb_hov) and 'FFFFFF' or 'E5E5E5',
            opacity = (sb_drag and 0.95 or (sb_hov and 0.72 or 0.38)) * vis,
            radius = math.floor(sb_w / 2),
        })
        actions.register_scrollbar(track_r, thumb_r, max_scroll, view_h, total_h,
            function() return state.popup_scroll_y or 0 end,
            function(v) state.popup_scroll_y = v end,
            sb_id
        )
    end
end

return Menus
