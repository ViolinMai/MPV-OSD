-- MPC-HC Docked Panels: Information (Ctrl+3), Statistics (Ctrl+4), Playlist (Ctrl+7)
local U = require('lib/utils')
local T = require('mpc/theme')
local MUI = require('mpc/ui')
local MI = require('mpc/i18n')
local MA = require('mpc/actions')
local MState = require('mpc/state')

local Panels = {}

function Panels.render_info(ass, state, mstate, ay, op)
    if not mstate.show_info or op <= 0.01 then return 0 end
    local sc = T.get_scale(state)
    local w = state.width
    local h = math.floor(T.M.info_panel_h * sc)
    local by = ay + h
    local pad_x = math.floor(10 * sc)
    local fs = 12 * sc

    MUI.draw_rect(ass, 0, ay, w, by, {color = T.C.panel_bg, opacity = op})
    MUI.draw_line(ass, 0, ay, w, ay, T.C.panel_border, op, 1)
    MUI.draw_line(ass, 0, by - 1, w, by - 1, T.C.hairline, op, 1)

    local hdr, ep_t = nil, nil
    if state.is_standalone_video then
        hdr = nil
        local t = state.media_title or ''
        if t == '' and state.file_path and state.file_path ~= '' and not state.file_path:find('://') then
            local _, fn = U.split_path(state.file_path)
            t = (fn or state.file_path):gsub('%.[^%.]+$', '')
        end
        ep_t = t
    elseif state.current_find_ep then
        hdr = state.current_find_ep.header_line
        ep_t = state.current_find_ep.clean_title
    else
        hdr, ep_t = U.parse_media_metadata(state.media_title, state.file_path, state.current_ep_index, #state.episodes)
    end
    local line1 = state.idle and MI.t(mstate, 'status_idle') or ''
    if not state.idle then
        local title_disp = (hdr and ep_t) and (hdr .. ' — ' .. ep_t) or (ep_t or state.media_title or '')
        local fn = ''
        if state.file_path and state.file_path ~= '' and not state.file_path:find('://') then
            local _, b = U.split_path(state.file_path)
            fn = b or ''
        end
        line1 = MI.t(mstate, 'lbl_title') .. ': ' .. title_disp
        if fn ~= '' and fn ~= title_disp then
            line1 = line1 .. '   |   ' .. MI.t(mstate, 'lbl_file') .. ': ' .. fn
        end
    end

    local line2_parts = {}
    if not state.idle then
        local vc = MA.normalize_vcodec(mp.get_property('video-codec')) or '?'
        local vp = mp.get_property_native('video-params')
        local fps = mp.get_property_number('container-fps', 0) or 0
        if vp and vp.w and vp.h then
            line2_parts[#line2_parts + 1] = string.format('%s: %s %dx%d %.3ffps %s (%s)',
                MI.t(mstate, 'lbl_video'), vc, vp.w, vp.h, fps,
                tostring(vp.pixelformat or '?'), state.is_hdr and 'HDR' or 'SDR')
        end
        local ac = (mp.get_property('audio-codec-name') or ''):upper()
        local ap = mp.get_property_native('audio-params')
        if ac ~= '' then
            local ch = ap and MA.format_channels(ap['channel-count']) or ''
            local sr = ap and ap.samplerate and (tostring(ap.samplerate) .. 'Hz') or ''
            line2_parts[#line2_parts + 1] = string.format('%s: %s %s %s', MI.t(mstate, 'lbl_audio'), ac, ch, sr)
        end
        local cur_sid = tostring(mp.get_property_native('sid') or 'no')
        local sub_lbl = MI.t(mstate, 'lbl_none')
        if cur_sid ~= 'no' and cur_sid ~= 'false' and cur_sid ~= '' then
            for _, t in ipairs(state.tracks or {}) do
                if t.type == 'sub' and tostring(t.id) == cur_sid then
                    sub_lbl = t.title or t.lang or ('#' .. cur_sid)
                    break
                end
            end
        end
        line2_parts[#line2_parts + 1] = MI.t(mstate, 'lbl_subtitle') .. ': ' .. sub_lbl
    end
    local line2 = table.concat(line2_parts, '   |   ')

    local rtl = MI.is_rtl(mstate)
    local clip = string.format('\\clip(%d,%d,%d,%d)', pad_x, ay, w - pad_x, by)
    MUI.draw_text(ass, rtl and (w - pad_x) or pad_x, ay + math.floor(14 * sc), rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, line1)), {
        size = fs, bold = true, color = T.C.text_bright, opacity = op, clip = clip,
    })
    if line2 ~= '' then
        MUI.draw_text(ass, rtl and (w - pad_x) or pad_x, ay + math.floor(33 * sc), rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, line2)), {
            size = fs, color = T.C.text_muted, opacity = op, clip = clip,
        })
    end
    return h
end

function Panels.render_stats(ass, state, mstate, ay, op)
    if not mstate.show_stats or op <= 0.01 then return 0 end
    local sc = T.get_scale(state)
    local w = state.width
    local h = math.floor(T.M.stats_panel_h * sc)
    local by = ay + h
    local pad_x = math.floor(10 * sc)
    local fs = 11.5 * sc

    MUI.draw_rect(ass, 0, ay, w, by, {color = T.C.panel_bg, opacity = op})
    MUI.draw_line(ass, 0, ay, w, ay, T.C.panel_border, op, 1)
    MUI.draw_line(ass, 0, by - 1, w, by - 1, T.C.hairline, op, 1)

    local est_fps = mp.get_property_number('estimated-vf-fps', 0) or 0
    local dropped = mp.get_property_number('frame-drop-count', 0) or 0
    local dec_dropped = mp.get_property_number('decoder-frame-drop-count', 0) or 0
    local hw = mp.get_property('hwdec-current') or 'no'
    local dec_str = (hw ~= '' and hw ~= 'no' and hw ~= 'false') and ('HW (' .. hw .. ')') or 'SW'
    local vbr = math.floor((mp.get_property_number('video-bitrate', 0) or 0) / 1000)
    local abr = math.floor((mp.get_property_number('audio-bitrate', 0) or 0) / 1000)
    local cache_d = mp.get_property_number('demuxer-cache-duration', 0) or 0
    local avsync = (mp.get_property_number('avsync', 0) or 0) * 1000
    local disp_fps = mp.get_property_number('display-fps', 0) or 0

    local line1 = string.format(
        'Frame Rate: %.2f fps  (Display: %.2f Hz)   |   Dropped: %d (Dec: %d)   |   Decoder: %s',
        est_fps, disp_fps, dropped, dec_dropped, dec_str
    )
    local line2 = string.format(
        'Video: %d kbps   |   Audio: %d kbps   |   Cache: %.1fs   |   A-V Sync: %+.1f ms   |   VO: %s',
        vbr, abr, cache_d, avsync, tostring(mp.get_property('current-vo') or '?')
    )

    local clip = string.format('\\clip(%d,%d,%d,%d)', pad_x, ay, w - pad_x, by)
    MUI.draw_text(ass, pad_x, ay + math.floor(14 * sc), 4, U.ass_escape(line1), {
        size = fs, mono = true, color = T.C.text, opacity = op, clip = clip,
    })
    MUI.draw_text(ass, pad_x, ay + math.floor(33 * sc), 4, U.ass_escape(line2), {
        size = fs, mono = true, color = T.C.text_muted, opacity = op, clip = clip,
    })
    return h
end

function Panels.render_playlist(ass, state, mstate, actions, top_y, bot_y, op)
    if not mstate.show_playlist or op <= 0.01 then
        mstate.playlist_rect = nil
        return 0
    end
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local w = state.width
    local pw = math.min(math.floor(T.M.playlist_w * sc), math.floor(w * 0.42))
    local ax = rtl and 0 or (w - pw)
    local bx = rtl and pw or w
    local ay = top_y
    local by = math.max(ay + math.floor(60 * sc), bot_y)
    local rect = {ax = ax, ay = ay, bx = bx, by = by}
    mstate.playlist_rect = rect

    MUI.draw_rect(ass, ax, ay, bx, by, {
        color = T.C.panel_bg,
        opacity = op,
        border = 1,
        border_color = T.C.panel_border,
        border_opacity = op,
    })

    -- Header bar
    local hdr_h = math.floor(T.M.panel_hdr_h * sc)
    local eps = state.episodes or {}
    MUI.draw_rect(ass, ax + 1, ay + 1, bx - 1, ay + hdr_h, {
        color = T.C.panel_header,
        opacity = op,
    })
    MUI.draw_line(ass, ax, ay + hdr_h, bx, ay + hdr_h, T.C.hairline, op, 1)

    local hdr_txt = MI.t(mstate, 'panel_playlist') .. ' (' .. tostring(#eps) .. ')'
    MUI.draw_text(ass, rtl and (bx - math.floor(10 * sc)) or (ax + math.floor(10 * sc)), ay + math.floor(hdr_h / 2), rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, hdr_txt)), {
        size = 12.5 * sc, bold = true, color = T.C.text_bright, opacity = op,
    })

    -- Close × button
    local cls_sz = hdr_h - 2
    local cls_rect = rtl and {ax = ax + 2, ay = ay + 1, bx = ax + 2 + cls_sz, by = ay + hdr_h - 1}
        or {ax = bx - cls_sz - 2, ay = ay + 1, bx = bx - 2, by = ay + hdr_h - 1}
    local cls_hov = U.in_rect(state.mouse_x, state.mouse_y, cls_rect)
    if cls_hov then
        MUI.draw_rect(ass, cls_rect.ax, cls_rect.ay, cls_rect.bx, cls_rect.by, {
            color = T.C.close_hover, opacity = op,
        })
    end
    MUI.draw_icon(ass, 'close_x', (cls_rect.ax + cls_rect.bx) / 2, (cls_rect.ay + cls_rect.by) / 2,
        math.floor(10 * sc), cls_hov and T.C.text_bright or T.C.icon, op)
    actions.register_hitbox(cls_rect, function()
        mstate.show_playlist = false
        mstate.pl_pinned = false
        mstate.pl_hover_vis = false
        MState.save_ui()
        actions.request_render()
    end)

    local list_ay = ay + hdr_h + 1
    local list_by = by - 1
    local view_h = math.max(1, list_by - list_ay)
    local row_h = math.floor(T.M.pl_row_h * sc)
    local total_h = #eps * row_h
    local max_scroll = math.max(0, total_h - view_h)
    mstate.playlist_scroll_y = U.clamp(0, mstate.playlist_scroll_y or 0, max_scroll)

    if #eps == 0 then
        MUI.draw_text(ass, ax + pw / 2, list_ay + view_h / 2, 5, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'pl_empty'))), {
            size = 12 * sc, color = T.C.text_disabled, opacity = op,
        })
        return pw
    end

    local sb_w = (max_scroll > 0) and math.floor(8 * sc) or 0
    local content_ax = rtl and (ax + sb_w + 2) or (ax + 1)
    local content_bx = rtl and (bx - 1) or (bx - sb_w - 2)
    local clip = string.format('\\clip(%d,%d,%d,%d)', content_ax, list_ay, content_bx, list_by)
    local stripe_w = math.max(2, math.floor(3 * sc))

    for i, ep in ipairs(eps) do
        local ry = list_ay + (i - 1) * row_h - mstate.playlist_scroll_y
        if ry + row_h > list_ay and ry < list_by then
            local row_rect = {ax = content_ax, ay = math.max(list_ay, ry), bx = content_bx, by = math.min(list_by, ry + row_h)}
            local is_cur = (i == state.current_ep_index) or (ep.current == true)
            local hov = U.in_rect(state.mouse_x, state.mouse_y, row_rect)

            if is_cur then
                MUI.draw_rect(ass, content_ax, ry, content_bx, ry + row_h, {
                    color = T.C.panel_row_active, opacity = op, clip = clip,
                })
                local s_ax = rtl and (content_bx - stripe_w) or content_ax
                MUI.draw_rect(ass, s_ax, ry, s_ax + stripe_w, ry + row_h, {
                    color = T.C.accent, opacity = op, clip = clip,
                })
            elseif hov then
                MUI.draw_rect(ass, content_ax, ry, content_bx, ry + row_h, {
                    color = T.C.panel_row_hover, opacity = op, clip = clip,
                })
            end

            local raw_name = ep.clean_title or ep.title or ('Episode ' .. i)
            raw_name = tostring(i) .. '. ' .. raw_name
            MUI.draw_text(ass, rtl and (content_bx - math.floor(10 * sc)) or (content_ax + math.floor(10 * sc)), ry + math.floor(row_h / 2), rtl and 6 or 4,
                U.ass_escape(MI.bidi(mstate, raw_name)), {
                    size = 12 * sc,
                    bold = is_cur,
                    color = is_cur and T.C.text_bright or (hov and T.C.text_bright or T.C.text),
                    opacity = op,
                    clip = clip,
                })

            actions.register_hitbox(row_rect, function()
                actions.play_episode(ep, i)
            end)
        end
    end

    -- Draggable scrollbar (reuses main.lua scrollbar drag engine!)
    if max_scroll > 0 then
        local tr_ax = rtl and (ax + 2) or (bx - sb_w)
        local tr_bx = rtl and (ax + sb_w) or (bx - 2)
        local tr_ay = list_ay + 2
        local tr_by = list_by - 2
        local tr_h = math.max(10, tr_by - tr_ay)
        local track_rect = {ax = tr_ax, ay = tr_ay, bx = tr_bx, by = tr_by}
        local th_h = math.max(math.floor(20 * sc), math.floor(tr_h * (view_h / total_h)))
        local pct = mstate.playlist_scroll_y / max_scroll
        local th_ay = tr_ay + math.floor(pct * (tr_h - th_h))
        local thumb_rect = {ax = tr_ax + 1, ay = th_ay, bx = tr_bx - 1, by = th_ay + th_h}

        local sb_hov, sb_drag = actions.is_scrollbar_active('mpc_playlist_sb', track_rect)
        MUI.draw_rect(ass, track_rect.ax, track_rect.ay, track_rect.bx, track_rect.by, {
            color = T.C.scroll_track, opacity = op,
        })
        MUI.draw_rect(ass, thumb_rect.ax, thumb_rect.ay, thumb_rect.bx, thumb_rect.by, {
            color = (sb_hov or sb_drag) and T.C.scroll_thumb_hov or T.C.scroll_thumb,
            opacity = op,
        })
        actions.register_scrollbar(track_rect, thumb_rect, max_scroll, view_h, total_h,
            function() return mstate.playlist_scroll_y end,
            function(v) mstate.playlist_scroll_y = U.clamp(0, v, max_scroll) end,
            'mpc_playlist_sb'
        )
    end

    return pw
end

return Panels
