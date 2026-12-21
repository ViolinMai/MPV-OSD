local JUI = require('josd/ui')
local U = require('lib/utils')
local I18N = require('lib/i18n')

local Drawer = {}

function Drawer.render(ass, state, actions)
    local dvis = state.drawer_vis
    if dvis <= 0.01 then
        actions.clear_overlay_range(50, 65)
        return
    end

    local sc = state.ui_scale or 1.0
    local w, h = state.width, state.height
    local dw = math.floor(400 * sc)
    local top_h = math.floor(110 * sc)
    local bot_h = math.floor(130 * sc)
    local dh = math.max(math.floor(140 * sc), h - top_h - bot_h)
    local dx = math.floor(w - dw * dvis + (1 - dvis) * math.floor(20 * sc))
    local dy = top_h

    local drect = {ax = dx, ay = dy, bx = dx + dw, by = dy + dh}
    state.drawer_rect = drect

    JUI.draw_rect(ass, drect.ax, drect.ay, drect.bx, drect.by, {
        color = JUI.C.dark_bg,
        opacity = 0.96 * dvis,
        radius = math.floor(16 * sc),
        border = 1 * sc,
        border_color = JUI.C.gold,
        border_opacity = 0.28 * dvis,
    })

    local rtl = I18N.is_rtl(state)
    JUI.draw_text(ass, rtl and (drect.bx - math.floor(22 * sc)) or (drect.ax + math.floor(22 * sc)), drect.ay + math.floor(30 * sc), rtl and 6 or 4, I18N.t(state, 'episodes_drawer'), {
        size = 18 * sc, bold = true, color = JUI.C.gold_light, opacity = dvis,
    })

    local chs = state.chapters or {}
    local has_chapters = #chs > 0
    local ch_section_h = has_chapters and math.floor(math.min(185, 42 + #chs * 32) * sc) or 0

    local list_ay = drect.ay + math.floor(58 * sc)
    local list_by = drect.by - math.floor(16 * sc) - ch_section_h
    local episodes = state.episodes or {}

    local card_h = math.floor(68 * sc)
    local gap = math.floor(10 * sc)
    local total_h = #episodes * (card_h + gap)
    local view_h = list_by - list_ay
    local max_scroll = math.max(0, total_h - view_h)
    state.drawer_scroll_y = U.clamp(0, state.drawer_scroll_y, max_scroll)

    local next_overlay_id = 50
    local thumb_w = math.floor(92 * sc)
    local thumb_h = math.floor(52 * sc)

    for idx, ep in ipairs(episodes) do
        local cy = list_ay + (idx - 1) * (card_h + gap) - state.drawer_scroll_y
        if cy + card_h >= list_ay and cy <= list_by then
            local crect = {ax = drect.ax + math.floor(14 * sc), ay = cy, bx = drect.bx - math.floor(14 * sc), by = cy + card_h}
            local hov = U.in_rect(state.mouse_x, state.mouse_y, crect)
            local is_act = ep.current == true

            JUI.draw_rect(ass, crect.ax, crect.ay, crect.bx, crect.by, {
                color = is_act and JUI.C.gold or (hov and JUI.C.white or JUI.C.pill_bg),
                opacity = (is_act and 0.20 or (hov and 0.12 or 0.78)) * dvis,
                radius = math.floor(10 * sc),
                border = is_act and (1 * sc) or 0,
                border_color = JUI.C.gold,
                border_opacity = 0.65 * dvis,
                clip = string.format('\\clip(%d,%d,%d,%d)', drect.ax, list_ay, drect.bx, list_by),
            })

            local text_ax = crect.ax + math.floor(14 * sc)
            local thumb_path, tw_src, th_src = actions.get_episode_thumb(ep, idx)
            if thumb_path then
                local tx = crect.ax + math.floor(8 * sc)
                local ty = crect.ay + math.floor((card_h - thumb_h) / 2)
                text_ax = tx + thumb_w + math.floor(12 * sc)
                -- Preload & cleanly clip top/bottom using BGRA byte offset (zero overlapping)
                local vis_top = math.max(ty, list_ay)
                local vis_bot = math.min(ty + thumb_h, list_by)
                local vis_dh = vis_bot - vis_top
                if dvis >= 0.95 and vis_dh >= 2 and next_overlay_id <= 65 then
                    local crop_top_disp = vis_top - ty
                    local crop_top_src = math.floor((crop_top_disp / thumb_h) * th_src + 0.5)
                    local vis_src_h = math.max(1, math.min(th_src - crop_top_src, math.floor((vis_dh / thumb_h) * th_src + 0.5)))
                    local offset_bytes = crop_top_src * tw_src * 4
                    actions.set_overlay_thumb(next_overlay_id, tx, vis_top, thumb_path, tw_src, vis_src_h, thumb_w, vis_dh, offset_bytes)
                    next_overlay_id = next_overlay_id + 1
                end
            end

            local clean_ep_title = ep.clean_title or U.clean_drawer_episode_title(ep.title, idx, state.series_name)
            local ep_label_num = (ep.ep_num and tostring(ep.ep_num) ~= '') and tostring(ep.ep_num) or tostring(idx)
            local label = string.format('%s.  %s', ep_label_num, clean_ep_title)
            JUI.draw_text(ass, text_ax, crect.ay + card_h / 2, 4, U.ass_escape(label), {
                size = 13.5 * sc,
                bold = is_act,
                color = is_act and JUI.C.gold_bright or JUI.C.white,
                opacity = dvis,
                clip = string.format('\\clip(%d,%d,%d,%d)', text_ax, math.max(list_ay, crect.ay), crect.bx - math.floor(12 * sc), math.min(list_by, crect.by)),
            })

            actions.register_hitbox(crect, function()
                actions.play_episode(ep, idx)
            end)
        end
    end

    actions.clear_overlay_range(next_overlay_id, 65)

    if max_scroll > 0 then
        local sb_id = 'josd_drawer_eps'
        local sb_bx = drect.bx - math.floor(3 * sc)
        local base_tr = {ax = sb_bx - math.floor(5 * sc), ay = list_ay, bx = sb_bx, by = list_by}
        local sb_hov, sb_drag = actions.is_scrollbar_active(sb_id, base_tr)
        local sb_w = math.floor((sb_drag and 8 or (sb_hov and 7 or 4)) * sc)
        local sb_ax = sb_bx - sb_w
        local sb_h = math.max(math.floor(30 * sc), (view_h / total_h) * view_h)
        local sb_y = list_ay + (state.drawer_scroll_y / max_scroll) * (view_h - sb_h)
        local track_r = {ax = sb_ax, ay = list_ay, bx = sb_bx, by = list_by}
        local thumb_r = {ax = sb_ax, ay = sb_y, bx = sb_bx, by = sb_y + sb_h}
        JUI.draw_rect(ass, track_r.ax, track_r.ay, track_r.bx, track_r.by, {
            color = JUI.C.white, opacity = (sb_hov or sb_drag) and (0.16 * dvis) or (0.08 * dvis), radius = math.floor(sb_w / 2),
        })
        JUI.draw_rect(ass, thumb_r.ax, thumb_r.ay, thumb_r.bx, thumb_r.by, {
            color = (sb_drag or sb_hov) and JUI.C.gold_bright or JUI.C.gold,
            opacity = (sb_drag and 1.0 or (sb_hov and 0.85 or 0.55)) * dvis,
            radius = math.floor(sb_w / 2),
        })
        actions.register_scrollbar(track_r, thumb_r, max_scroll, view_h, total_h,
            function() return state.drawer_scroll_y end,
            function(v) state.drawer_scroll_y = v end,
            sb_id
        )
    end

    -- Small Chapters list pinned at bottom of Episodes Drawer
    if has_chapters then
        local sep_y = list_by + math.floor(8 * sc)
        JUI.draw_rect(ass, drect.ax + math.floor(16 * sc), sep_y, drect.bx - math.floor(16 * sc), sep_y + math.max(1, math.floor(1 * sc)), {
            color = JUI.C.white, opacity = 0.10 * dvis,
        })
        JUI.draw_text(ass, rtl and (drect.bx - math.floor(18 * sc)) or (drect.ax + math.floor(18 * sc)), sep_y + math.floor(18 * sc), rtl and 6 or 4, I18N.t(state, 'opt_chapters'), {
            size = 12.5 * sc, bold = true, color = JUI.C.gold_light, opacity = 0.90 * dvis,
        })
        local c_ay = sep_y + math.floor(32 * sc)
        local c_by = drect.by - math.floor(12 * sc)
        local c_view_h = math.max(1, c_by - c_ay)
        local c_row_h = math.floor(28 * sc)
        local c_gap = math.floor(4 * sc)
        local c_total_h = #chs * (c_row_h + c_gap)
        local c_max_scroll = math.max(0, c_total_h - c_view_h)
        state.chapters_scroll_y = U.clamp(0, state.chapters_scroll_y or 0, c_max_scroll)
        state.chapters_rect = {ax = drect.ax, ay = sep_y, bx = drect.bx, by = drect.by}
        local c_clip = string.format('\\clip(%d,%d,%d,%d)', drect.ax, c_ay, drect.bx, c_by)
        local cur_pos = state.time or 0
        for i, ch in ipairs(chs) do
            local ry = c_ay + (i - 1) * (c_row_h + c_gap) - state.chapters_scroll_y
            if ry + c_row_h >= c_ay and ry <= c_by then
                local next_t = (chs[i + 1] and chs[i + 1].time) or (state.duration or 1e9)
                local is_cur = (ch.time and cur_pos >= ch.time and cur_pos < next_t)
                local rrect = {ax = drect.ax + math.floor(14 * sc), ay = ry, bx = drect.bx - math.floor(14 * sc), by = ry + c_row_h}
                local hit_r = {ax = rrect.ax, ay = math.max(c_ay, rrect.ay), bx = rrect.bx, by = math.min(c_by, rrect.by)}
                local hov = U.in_rect(state.mouse_x, state.mouse_y, hit_r)
                if is_cur or hov then
                    JUI.draw_rect(ass, rrect.ax, rrect.ay, rrect.bx, rrect.by, {
                        color = is_cur and JUI.C.gold or JUI.C.white,
                        opacity = (is_cur and 0.18 or 0.10) * dvis,
                        radius = math.floor(7 * sc),
                        clip = c_clip,
                    })
                end
                local c_title = (ch.title and ch.title ~= '') and ch.title or ('Chapter ' .. tostring(i))
                local c_time = U.format_time(ch.time or 0)
                local tclip = string.format('\\clip(%d,%d,%d,%d)', rrect.ax + math.floor(54 * sc), math.max(c_ay, rrect.ay), rrect.bx - math.floor(8 * sc), math.min(c_by, rrect.by))
                JUI.draw_text(ass, rrect.bx - math.floor(10 * sc), ry + c_row_h / 2, 6, U.ass_escape(c_title), {
                    size = 11.5 * sc, bold = is_cur, color = is_cur and JUI.C.gold_bright or JUI.C.white, opacity = dvis, clip = tclip,
                })
                JUI.draw_text(ass, rrect.ax + math.floor(10 * sc), ry + c_row_h / 2, 4, c_time, {
                    size = 10.5 * sc, bold = true, color = is_cur and JUI.C.gold_light or JUI.C.muted, opacity = dvis, clip = c_clip,
                })
                actions.register_hitbox(hit_r, function()
                    mp.commandv('seek', ch.time or 0, 'absolute+exact')
                    actions.request_render()
                end)
            end
        end
        if c_max_scroll > 0 then
            local sb_id = 'josd_drawer_ch'
            local sb_bx = drect.bx - math.floor(3 * sc)
            local base_tr = {ax = sb_bx - math.floor(5 * sc), ay = c_ay, bx = sb_bx, by = c_by}
            local sb_hov, sb_drag = actions.is_scrollbar_active(sb_id, base_tr)
            local sb_w = math.floor((sb_drag and 8 or (sb_hov and 7 or 4)) * sc)
            local sb_ax = sb_bx - sb_w
            local sb_h = math.max(math.floor(20 * sc), (c_view_h / c_total_h) * c_view_h)
            local sb_y = c_ay + (state.chapters_scroll_y / c_max_scroll) * (c_view_h - sb_h)
            local track_r = {ax = sb_ax, ay = c_ay, bx = sb_bx, by = c_by}
            local thumb_r = {ax = sb_ax, ay = sb_y, bx = sb_bx, by = sb_y + sb_h}
            JUI.draw_rect(ass, track_r.ax, track_r.ay, track_r.bx, track_r.by, {
                color = JUI.C.white, opacity = (sb_hov or sb_drag) and (0.16 * dvis) or (0.08 * dvis), radius = math.floor(sb_w / 2),
            })
            JUI.draw_rect(ass, thumb_r.ax, thumb_r.ay, thumb_r.bx, thumb_r.by, {
                color = (sb_drag or sb_hov) and JUI.C.gold_bright or JUI.C.gold,
                opacity = (sb_drag and 1.0 or (sb_hov and 0.85 or 0.55)) * dvis,
                radius = math.floor(sb_w / 2),
            })
            actions.register_scrollbar(track_r, thumb_r, c_max_scroll, c_view_h, c_total_h,
                function() return state.chapters_scroll_y end,
                function(v) state.chapters_scroll_y = v end,
                sb_id
            )
        end
    else
        state.chapters_rect = nil
    end
end

return Drawer
