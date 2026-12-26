local JUI = require('josd/ui')
local U = require('lib/utils')
local I18N = require('lib/i18n')

local TopBar = {}

local function get_active_sub_label(state)
    local cur_sid = tostring(mp.get_property_native('sid') or 'no')
    if cur_sid == 'no' or cur_sid == 'false' or cur_sid == '' then
        return nil
    end
    local sub_vis = mp.get_property_bool('sub-visibility', true)
    if not sub_vis then return nil end
    for _, t in ipairs(state.tracks or {}) do
        if t.type == 'sub' and tostring(t.id) == cur_sid then
            local prev_raw = state.show_raw_names
            state.show_raw_names = false
            local name = I18N.format_sub_track(t, state)
            state.show_raw_names = prev_raw
            return I18N.bidi(state, name)
        end
    end
    return nil
end

function TopBar.render(ass, state, actions)
    local vis = state.vis
    if vis <= 0.01 then return end

    local sc = state.ui_scale or 1.0
    local w = state.width
    local offset_y = math.floor((1 - vis) * (-28 * sc))
    local top_h = math.floor(175 * sc)

    JUI.draw_gradient(ass, 0, offset_y, w, offset_y + top_h, 0.60, 0.0, vis)

    -- Left: Subtle Close Button + HDR Badge
    local margin_x = math.floor(28 * sc)
    local btn_y = offset_y + math.floor(20 * sc)
    local btn_sz = math.floor(38 * sc)

    local close_rect = {ax = margin_x, ay = btn_y, bx = margin_x + btn_sz, by = btn_y + btn_sz}
    local close_hov = U.in_rect(state.mouse_x, state.mouse_y, close_rect)
    JUI.draw_rect(ass, close_rect.ax, close_rect.ay, close_rect.bx, close_rect.by, {
        color = close_hov and JUI.C.gold or JUI.C.white,
        opacity = (close_hov and 0.22 or 0.10) * vis,
        radius = math.floor(btn_sz / 2),
        border = 1 * sc,
        border_color = close_hov and JUI.C.gold or JUI.C.white,
        border_opacity = (close_hov and 0.55 or 0.16) * vis,
    })
    JUI.draw_icon(ass, 'close', (close_rect.ax + close_rect.bx) / 2, (close_rect.ay + close_rect.by) / 2, math.floor(16 * sc), JUI.C.white, vis)
    actions.register_hitbox(close_rect, function() mp.command('quit') end)

    if state.is_hdr then
        local hdr_ax = close_rect.bx + math.floor(12 * sc)
        local hdr_ay = btn_y + math.floor(8 * sc)
        JUI.draw_rect(ass, hdr_ax, hdr_ay, hdr_ax + math.floor(44 * sc), hdr_ay + math.floor(22 * sc), {
            color = JUI.C.gold,
            opacity = 0.22 * vis,
            radius = math.floor(6 * sc),
            border = 1 * sc,
            border_color = JUI.C.gold,
            border_opacity = 0.65 * vis,
        })
        JUI.draw_text(ass, hdr_ax + math.floor(22 * sc), hdr_ay + math.floor(11 * sc), 5, 'HDR', {
            size = 11 * sc, bold = true, color = JUI.C.gold_light, opacity = vis,
        })
    end

    -- Right: RTL Metadata Stack (Matches Screenshot 3)
    local header_line, ep_title
    if state.idle or ((state.file_path or '') == '' and (state.media_title or '') == '') then
        header_line, ep_title = nil, ''
    elseif state.is_standalone_video then
        header_line = nil
        local t = state.media_title or ''
        if t == '' and state.file_path and state.file_path ~= '' then
            local _, fn = U.split_path(state.file_path)
            t = (fn or state.file_path):gsub('%.[^%.]+$', '')
        end
        ep_title = t
    elseif state.current_find_ep then
        header_line = state.current_find_ep.header_line
        ep_title = state.current_find_ep.clean_title
    else
        header_line, ep_title = U.parse_media_metadata(
            state.media_title,
            state.file_path,
            state.current_ep_index,
            state.episodes and #state.episodes or 0
        )
    end

    local right_x = w - margin_x
    local cur_y = offset_y + math.floor(30 * sc)
    local max_left = close_rect.bx + math.floor(70 * sc)

    if header_line and header_line ~= '' then
        JUI.draw_text(ass, right_x, cur_y, 6, U.ass_escape(header_line), {
            size = 13 * sc,
            bold = false,
            color = JUI.C.muted,
            opacity = 0.85 * vis,
            clip = string.format('\\clip(%d,%d,%d,%d)', max_left, cur_y - math.floor(18 * sc), right_x + 4, cur_y + math.floor(18 * sc)),
        })
        cur_y = cur_y + math.floor(30 * sc)
    end

    if ep_title and ep_title ~= '' then
        JUI.draw_text(ass, right_x, cur_y, 6, U.ass_escape(ep_title), {
            size = 19 * sc,
            bold = true,
            color = JUI.C.white,
            opacity = vis,
            clip = string.format('\\clip(%d,%d,%d,%d)', max_left, cur_y - math.floor(24 * sc), right_x + 4, cur_y + math.floor(24 * sc)),
        })
        cur_y = cur_y + math.floor(30 * sc)
    end

    -- Active Subtitle line only (media_info is shown in bottom bar)
    local status_line = get_active_sub_label(state) or ''

    if status_line ~= '' then
        local dot_r = math.max(2.5, 3 * sc)
        local dot_cx = right_x - dot_r
        local dot_cy = cur_y
        JUI.draw_circle(ass, dot_cx, dot_cy, dot_r * 1.9, {
            color = JUI.C.gold, opacity = 0.35 * vis, blur = 3 * sc,
        })
        JUI.draw_circle(ass, dot_cx, dot_cy, dot_r, {
            color = JUI.C.gold, opacity = vis,
        })
        JUI.draw_text(ass, dot_cx - math.floor(10 * sc), dot_cy, 6, U.ass_escape(status_line), {
            size = 12.5 * sc,
            bold = false,
            color = JUI.C.gold_light,
            opacity = 0.88 * vis,
            clip = string.format('\\clip(%d,%d,%d,%d)', max_left, dot_cy - math.floor(18 * sc), dot_cx - math.floor(6 * sc), dot_cy + math.floor(18 * sc)),
        })
    end
end

return TopBar
