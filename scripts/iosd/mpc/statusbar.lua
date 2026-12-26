-- MPC-HC Dark Theme Pure-Black Status Bar (configurable elements)
local U = require('lib/utils')
local T = require('mpc/theme')
local MUI = require('mpc/ui')
local MI = require('mpc/i18n')
local MA = require('mpc/actions')
local MState = require('mpc/state')

local Statusbar = {}

function Statusbar.render(ass, state, mstate, actions, ay, opts)
    opts = opts or {}
    if not mstate.show_status then return 0 end

    local sc = T.get_scale(state)
    local w = state.width
    local bar_h = math.floor(T.M.statusbar_h * sc)
    local by = ay + bar_h
    local cy = math.floor(ay + bar_h / 2)
    local fs = T.M.statusbar_font * sc
    local pad_x = math.floor(T.M.statusbar_pad_x * sc)
    local gap = math.floor(T.M.statusbar_gap * sc)

    -- Pure black background (#000000)
    MUI.draw_rect(ass, 0, ay, w, by, {color = T.C.statusbar_bg, opacity = 1.0})
    if not mstate.show_controls then
        MUI.draw_line(ass, 0, ay, w, ay, T.C.statusbar_div, 1.0, 1)
    end

    -- 1. Left Status Text
    local now = mp.get_time()
    local status_str
    if mstate.status_msg and now < (mstate.status_msg_until or 0) then
        status_str = mstate.status_msg
    elseif state.idle then
        status_str = MI.t(mstate, 'status_idle')
    elseif mstate.stopped then
        status_str = MI.t(mstate, 'status_stopped')
    elseif state.stream_buffering or state.stream_loading then
        status_str = MI.t(mstate, 'status_buffering')
    elseif state.pause then
        status_str = MI.t(mstate, 'status_paused')
    else
        status_str = MI.t(mstate, 'status_playing')
    end

    local rtl = MI.is_rtl(mstate)
    local x = rtl and (w - pad_x) or pad_x
    local align_s = rtl and 6 or 4
    local function advance(width)
        x = rtl and (x - width - gap) or (x + width + gap)
    end

    MUI.draw_text(ass, x, cy, align_s, U.ass_escape(MI.bidi(mstate, status_str)), {size = fs, color = T.C.text})
    advance(MUI.estimate_text_width(status_str, fs, false))

    if not state.idle then
        -- 2. Track Language badge (optional)
        if mstate.status_track_lang then
            local a_lang, s_lang = nil, nil
            for _, t in ipairs(state.tracks or {}) do
                if t.selected then
                    if t.type == 'audio' and t.lang and t.lang ~= '' then a_lang = t.lang:upper()
                    elseif t.type == 'sub' and t.lang and t.lang ~= '' then s_lang = t.lang:upper() end
                end
            end
            if a_lang or s_lang then
                local lp = {}
                if a_lang then lp[#lp + 1] = a_lang end
                if s_lang then lp[#lp + 1] = s_lang end
                local l_badge = '[' .. table.concat(lp, ' / ') .. ']'
                MUI.draw_text(ass, x, cy, align_s, l_badge, {size = fs, color = T.C.text_muted})
                advance(MUI.estimate_text_width(l_badge, fs, false))
            end
        end

        -- 3. Video Codec & Resolution Badge: [HEVC 1920x1080]
        if mstate.status_video_info ~= false then
            local vc_raw = mp.get_property('video-codec') or ''
            local vc = MA.normalize_vcodec(vc_raw)
            local vp = mp.get_property_native('video-params')
            local v_parts = {}
            if vc then v_parts[#v_parts + 1] = vc end
            if vp and vp.w and vp.h then
                v_parts[#v_parts + 1] = string.format('%dx%d', vp.w, vp.h)
            end
            if state.is_hdr then v_parts[#v_parts + 1] = 'HDR' end
            if #v_parts > 0 then
                local v_badge = '[' .. table.concat(v_parts, ' ') .. ']'
                local vw = MUI.estimate_text_width(v_badge, fs, false)
                local v_rect = rtl and {ax = x - vw - 2, ay = ay, bx = x + 2, by = by}
                    or {ax = x - 2, ay = ay, bx = x + vw + 2, by = by}
                local v_hov = U.in_rect(state.mouse_x, state.mouse_y, v_rect)
                MUI.draw_text(ass, x, cy, align_s, v_badge, {size = fs, color = v_hov and T.C.text_bright or T.C.text})
                if v_hov and not mstate.open_top_menu and not mstate.ctx_menu and not mstate.active_dialog then
                    local v_lines = {}
                    -- Codec & profile
                    if vc_raw ~= '' then
                        v_lines[#v_lines + 1] = MI.t(mstate, 'tt_lbl_codec') .. ': ' .. vc_raw
                    elseif vc then
                        v_lines[#v_lines + 1] = MI.t(mstate, 'tt_lbl_codec') .. ': ' .. vc
                    end
                    -- Decoder & VO
                    local hw = mp.get_property('hwdec-current') or 'no'
                    local dec_txt = (hw ~= '' and hw ~= 'no' and hw ~= 'false')
                        and ('HW (' .. hw .. ')')
                        or MI.t(mstate, 'tt_swdec')
                    local vo_txt = mp.get_property('current-vo') or ''
                    if vo_txt ~= '' then
                        dec_txt = dec_txt .. '  •  VO: ' .. vo_txt
                    end
                    v_lines[#v_lines + 1] = MI.t(mstate, 'tt_lbl_decoder') .. ': ' .. dec_txt
                    -- Resolution, aspect ratio & FPS
                    local res_parts = {}
                    if vp and vp.w and vp.h then
                        res_parts[#res_parts + 1] = string.format('%d×%d', vp.w, vp.h)
                    end
                    local asp = vp and tonumber(vp.aspect) or 0
                    if asp > 0 then
                        local asp_str
                        if math.abs(asp - 16 / 9) < 0.03 then asp_str = '16:9'
                        elseif math.abs(asp - 4 / 3) < 0.03 then asp_str = '4:3'
                        elseif math.abs(asp - 21 / 9) < 0.04 then asp_str = '21:9'
                        elseif math.abs(asp - 2.39) < 0.03 then asp_str = '2.39:1'
                        else asp_str = string.format('%.2f:1', asp) end
                        res_parts[#res_parts + 1] = asp_str
                    end
                    local fps = mp.get_property_number('container-fps', 0) or 0
                    if fps <= 0 then fps = mp.get_property_number('estimated-vf-fps', 0) or 0 end
                    if fps > 0 then
                        res_parts[#res_parts + 1] = string.format('%.3f fps', fps)
                    end
                    if #res_parts > 0 then
                        v_lines[#v_lines + 1] = MI.t(mstate, 'tt_lbl_res') .. ': ' .. table.concat(res_parts, '  •  ')
                    end
                    -- Color format / primaries / transfer / HDR peak
                    local col_parts = {}
                    if vp and vp.pixelformat and vp.pixelformat ~= '' then
                        col_parts[#col_parts + 1] = tostring(vp.pixelformat)
                    end
                    if vp and (vp.primaries or vp.gamma) then
                        local cs = tostring(vp.primaries or '?') .. ' / ' .. tostring(vp.gamma or '?')
                        col_parts[#col_parts + 1] = cs .. (state.is_hdr and ' (HDR)' or ' (SDR)')
                    end
                    local peak = vp and tonumber(vp['sig-peak']) or 0
                    if state.is_hdr and peak > 1.0 then
                        col_parts[#col_parts + 1] = string.format('Peak: %.1f', peak)
                    end
                    if #col_parts > 0 then
                        v_lines[#v_lines + 1] = MI.t(mstate, 'tt_lbl_color') .. ': ' .. table.concat(col_parts, '  •  ')
                    end
                    -- Bitrate & dropped frames
                    local vbr = mp.get_property_number('video-bitrate', 0) or 0
                    local drop_v = mp.get_property_number('frame-drop-count', 0) or 0
                    local drop_d = mp.get_property_number('decoder-frame-drop-count', 0) or 0
                    local br_parts = {}
                    if vbr > 0 then
                        if vbr >= 1000000 then
                            br_parts[#br_parts + 1] = string.format('%.2f Mbps', vbr / 1000000)
                        else
                            br_parts[#br_parts + 1] = string.format('%d kbps', math.floor(vbr / 1000))
                        end
                    end
                    local drop_str = MI.t(mstate, 'tt_lbl_dropped') .. ': ' .. tostring(math.floor(drop_v))
                    if drop_d > 0 then
                        drop_str = drop_str .. ' (Dec: ' .. tostring(math.floor(drop_d)) .. ')'
                    end
                    br_parts[#br_parts + 1] = drop_str
                    v_lines[#v_lines + 1] = table.concat(br_parts, '  •  ')

                    mstate.tooltip_candidate = {
                        key = 'sb_video_info',
                        title = MI.t(mstate, 'tt_vid_title'),
                        lines = v_lines,
                        x = x,
                        y = ay - math.floor(4 * sc),
                        align_right = rtl,
                    }
                end
                advance(vw)
            end
        end

        -- 4. Audio Codec & Channels Badge: [AAC 2.0] or [Muted]
        if mstate.status_audio_info ~= false then
            local ac_full = mp.get_property('audio-codec') or ''
            local ac = (mp.get_property('audio-codec-name') or ''):upper()
            local ap = mp.get_property_native('audio-params')
            local ch_cnt = ap and ap['channel-count'] or mp.get_property_native('audio-params/channel-count')
            local ch = MA.format_channels(ch_cnt)
            local a_badge = nil
            if state.mute then
                a_badge = '[' .. MI.t(mstate, 'status_muted') .. ']'
            elseif ac ~= '' then
                a_badge = '[' .. ac .. (ch and (' ' .. ch) or '') .. ']'
            end
            if a_badge then
                local aw = MUI.estimate_text_width(a_badge, fs, false)
                local a_rect = rtl and {ax = x - aw - 2, ay = ay, bx = x + 2, by = by}
                    or {ax = x - 2, ay = ay, bx = x + aw + 2, by = by}
                local a_hov = U.in_rect(state.mouse_x, state.mouse_y, a_rect)
                MUI.draw_text(ass, x, cy, align_s, U.ass_escape(MI.bidi(mstate, a_badge)), {
                    size = fs, color = a_hov and T.C.text_bright or T.C.text,
                })
                if a_hov and not mstate.open_top_menu and not mstate.ctx_menu and not mstate.active_dialog then
                    local a_lines = {}
                    -- Codec
                    if ac_full ~= '' then
                        a_lines[#a_lines + 1] = MI.t(mstate, 'tt_lbl_codec') .. ': ' .. ac_full
                    elseif ac ~= '' then
                        a_lines[#a_lines + 1] = MI.t(mstate, 'tt_lbl_codec') .. ': ' .. ac
                    end
                    -- Active audio track title / language
                    local cur_aid = tostring(mp.get_property_native('aid') or '')
                    for _, t in ipairs(state.tracks or {}) do
                        if t.type == 'audio' and (t.selected or tostring(t.id) == cur_aid) then
                            local tp = {}
                            if t.lang and t.lang ~= '' then tp[#tp + 1] = '[' .. t.lang:upper() .. ']' end
                            if t.title and t.title ~= '' then tp[#tp + 1] = t.title end
                            if #tp > 0 then
                                a_lines[#a_lines + 1] = MI.t(mstate, 'tt_lbl_lang') .. ': ' .. table.concat(tp, ' ')
                            end
                            break
                        end
                    end
                    -- Channels
                    local ch_layout = ap and ap.channels or ''
                    if ch or ch_layout ~= '' or ch_cnt then
                        local c_str = (ch_layout ~= '' and tostring(ch_layout)) or (ch or '')
                        if ch_cnt then
                            c_str = (c_str ~= '' and (c_str .. ' (' .. tostring(ch_cnt) .. 'ch)') or (tostring(ch_cnt) .. 'ch'))
                        end
                        a_lines[#a_lines + 1] = MI.t(mstate, 'tt_lbl_channels') .. ': ' .. c_str
                    end
                    -- Sample rate & format
                    local fmt_parts = {}
                    local sr = ap and tonumber(ap.samplerate) or 0
                    if sr > 0 then
                        fmt_parts[#fmt_parts + 1] = string.format('%.1f kHz', sr / 1000)
                    end
                    if ap and ap.format and ap.format ~= '' then
                        fmt_parts[#fmt_parts + 1] = tostring(ap.format)
                    end
                    if #fmt_parts > 0 then
                        a_lines[#a_lines + 1] = MI.t(mstate, 'tt_lbl_format') .. ': ' .. table.concat(fmt_parts, '  •  ')
                    end
                    -- Bitrate, volume/mute, delay, output
                    local out_parts = {}
                    local abr = mp.get_property_number('audio-bitrate', 0) or 0
                    if abr > 0 then
                        out_parts[#out_parts + 1] = string.format('%d kbps', math.floor(abr / 1000))
                    end
                    local vol = math.floor((state.volume or 100) + 0.5)
                    out_parts[#out_parts + 1] = state.mute and MI.t(mstate, 'status_muted') or (tostring(vol) .. '%')
                    local adelay = mp.get_property_number('audio-delay', 0) or 0
                    if math.abs(adelay) > 0.005 then
                        out_parts[#out_parts + 1] = string.format('%+.2fs', adelay)
                    end
                    local ao = mp.get_property('current-ao') or ''
                    if ao ~= '' then
                        out_parts[#out_parts + 1] = 'AO: ' .. ao
                    end
                    a_lines[#a_lines + 1] = MI.t(mstate, 'tt_lbl_output') .. ': ' .. table.concat(out_parts, '  •  ')

                    mstate.tooltip_candidate = {
                        key = 'sb_audio_info',
                        title = MI.t(mstate, 'tt_aud_title'),
                        lines = a_lines,
                        x = x,
                        y = ay - math.floor(4 * sc),
                        align_right = rtl,
                    }
                end
                advance(aw)
            end
        end

        -- 5. FPS Badge (optional)
        if mstate.status_fps then
            local fps = mp.get_property_number('estimated-vf-fps', 0) or 0
            if fps <= 0 then fps = mp.get_property_number('container-fps', 0) or 0 end
            if fps > 0 then
                local f_badge = string.format('[%.2f fps]', fps)
                MUI.draw_text(ass, x, cy, align_s, f_badge, {size = fs, color = T.C.text_muted})
                advance(MUI.estimate_text_width(f_badge, fs, false))
            end
        end

        -- 6. A-B Marks Badge (optional)
        if mstate.status_ab_marks then
            local ab_a = mp.get_property_native('ab-loop-a')
            local ab_b = mp.get_property_native('ab-loop-b')
            if type(ab_a) == 'number' or type(ab_b) == 'number' then
                local sa = (type(ab_a) == 'number') and U.format_time(ab_a) or '?'
                local sb = (type(ab_b) == 'number') and U.format_time(ab_b) or '?'
                local ab_badge = '[A-B: ' .. sa .. ' - ' .. sb .. ']'
                MUI.draw_text(ass, x, cy, align_s, ab_badge, {size = fs, color = T.C.accent})
                advance(MUI.estimate_text_width(ab_badge, fs, false))
            end
        end
    end

    -- 7. Time Display (Right in LTR, Left in RTL)
    local dur = state.duration or 0
    local pos = state.time or 0
    local left_t = (mstate.show_remaining_time and dur > 0)
        and ('-' .. U.format_time(math.max(0, dur - pos)))
        or U.format_time(pos)
    local time_str = left_t .. ' / ' .. U.format_time(dur)
    local tw = MUI.estimate_text_width(time_str, fs, false)
    local t_x = rtl and pad_x or (w - pad_x)
    local t_rect = rtl and {ax = t_x - 4, ay = ay, bx = t_x + tw + 4, by = by}
        or {ax = t_x - tw - 4, ay = ay, bx = t_x + 4, by = by}
    local t_hov = U.in_rect(state.mouse_x, state.mouse_y, t_rect)

    MUI.draw_text(ass, t_x, cy, rtl and 4 or 6, time_str, {
        size = fs, color = t_hov and T.C.text_bright or T.C.text,
    })

    if t_hov and not mstate.open_top_menu and not mstate.ctx_menu and not mstate.active_dialog then
        mstate.tooltip_candidate = {
            key = 'sb_time',
            text = MI.t(mstate, 'tt_time_short'),
            x = t_x,
            y = ay - math.floor(4 * sc),
            align_right = not rtl,
        }
    end

    actions.register_hitbox(t_rect, function()
        mstate.show_remaining_time = not mstate.show_remaining_time
        MState.save_ui()
        actions.request_render()
    end)

    -- Centered episode / video title inside the resolution/info status bar
    if opts.show_title then
        local title = MA.get_bar_title(state)
        if title ~= '' then
            local left_b = rtl and (t_rect.bx + math.floor(12 * sc)) or (x + math.floor(12 * sc))
            local right_b = rtl and (x - math.floor(12 * sc)) or (t_rect.ax - math.floor(12 * sc))
            if (right_b - left_b) > math.floor(60 * sc) then
                local tw_title = MUI.estimate_text_width(title, fs, false)
                local center_x = w / 2
                if (center_x - tw_title / 2) < left_b or (center_x + tw_title / 2) > right_b then
                    center_x = (left_b + right_b) / 2
                end
                MUI.draw_text(ass, center_x, cy, 5, U.ass_escape(MI.bidi(mstate, title)), {
                    size = fs,
                    color = T.C.text_bright,
                    opacity = 0.92,
                    clip = string.format('\\clip(%d,%d,%d,%d)', math.floor(left_b), math.floor(ay), math.floor(right_b), math.floor(by)),
                })
            end
        end
    end

    return bar_h
end

return Statusbar
