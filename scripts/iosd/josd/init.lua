local JUI = require('josd/ui')
local U = require('lib/utils')
local I18N = require('lib/i18n')
local TopBar = require('josd/top_bar')
local BottomBar = require('josd/bottom_bar')
local Drawer = require('josd/drawer')
local Menus = require('josd/menus')

local JOSD = {}

function JOSD.set_font(font_name)
    JUI.set_font(font_name)
end


function JOSD.render_skip_pill(ass, state, actions)
    local seg = state.active_skip_segment
    local slider_active = state.has_thumbnail or state.seeking or (state.vis > 0.05 and U.in_rect(state.mouse_x, state.mouse_y, state.slider_rect))
    if not seg or state.drawer_vis > 0.05 or slider_active or not (state.show_skip_pill or state.vis > 0.05) then
        actions.clear_overlay_thumb(45)
        return
    end

    local sc = state.ui_scale or 1.0
    local w, h = state.width, state.height
    local pill_vis = state.show_skip_pill and 1.0 or state.vis
    local has_next = state.episodes and #state.episodes > 1 and state.current_ep_index < #state.episodes

    if seg.is_next_ep and has_next then
        local next_idx = state.current_ep_index + 1
        local next_ep = state.episodes[next_idx]
        local thumb_path, tw_src, th_src = actions.get_episode_thumb(next_ep, next_idx)
        if thumb_path then
            local pad = math.floor(10 * sc)
            local disp_w = math.floor(116 * sc)
            local disp_h = math.floor(65 * sc)
            local next_title = (next_ep and (next_ep.clean_title or next_ep.title)) or ('Episode ' .. next_idx)
            local title_w = math.min(math.floor(240 * sc), math.max(math.floor(135 * sc), JUI.estimate_text_width(next_title, 13.5 * sc, true) + math.floor(14 * sc)))
            local pw = pad + disp_w + math.floor(12 * sc) + title_w + pad
            local ph = disp_h + pad * 2
            local px = w - pw - math.floor(28 * sc)
            local py = h - math.floor((state.vis > 0.05 and 172 or 76) * sc) - (ph - math.floor(44 * sc))

            local rect = {ax = px, ay = py, bx = px + pw, by = py + ph}
            local hov = U.in_rect(state.mouse_x, state.mouse_y, rect)

            JUI.draw_rect(ass, rect.ax, rect.ay, rect.bx, rect.by, {
                color = JUI.C.dark_bg,
                opacity = (hov and 0.96 or 0.92) * pill_vis,
                radius = math.floor(14 * sc),
                border = 1.5 * sc,
                border_color = JUI.C.gold,
                border_opacity = (hov and 0.88 or 0.50) * pill_vis,
            })

            local tx = px + pad
            local ty = py + pad
            actions.set_overlay_thumb(45, tx, ty, thumb_path, tw_src, th_src, disp_w, disp_h)

            local text_x = tx + disp_w + math.floor(12 * sc)
            JUI.draw_text(ass, text_x, ty + math.floor(16 * sc), 4, '⏭  ' .. I18N.t(state, 'next_episode'), {
                size = 11.5 * sc, bold = true, color = JUI.C.gold_light, opacity = pill_vis,
            })
            JUI.draw_text(ass, text_x, ty + math.floor(42 * sc), 4, U.ass_escape(next_title), {
                size = 13.5 * sc, bold = true, color = JUI.C.white, opacity = pill_vis,
                clip = string.format('\\clip(%d,%d,%d,%d)', text_x, ty, rect.bx - pad, rect.by - pad),
            })

            actions.register_hitbox(rect, function()
                actions.clear_overlay_thumb(45)
                actions.skip_current_segment()
            end)
            return
        end
    end

    actions.clear_overlay_thumb(45)
    local label = seg.is_next_ep
        and ('⏭  ' .. I18N.t(state, 'next_episode'))
        or ('⏭  ' .. I18N.t(state, 'skip_prefix') .. ' ' .. I18N.skip_category(state, seg.category))
    local pw = math.floor((JUI.estimate_text_width(label, 14.5, true) + 36) * sc)
    local ph = math.floor(42 * sc)
    local px = w - pw - math.floor(28 * sc)
    local py = h - math.floor((state.vis > 0.05 and 168 or 70) * sc)

    local rect = {ax = px, ay = py, bx = px + pw, by = py + ph}
    local hov = U.in_rect(state.mouse_x, state.mouse_y, rect)

    JUI.draw_rect(ass, rect.ax, rect.ay, rect.bx, rect.by, {
        color = hov and JUI.C.gold or JUI.C.dark_bg,
        opacity = (hov and 0.96 or 0.92) * pill_vis,
        radius = math.floor(12 * sc),
        border = 1.5 * sc,
        border_color = JUI.C.gold,
        border_opacity = 0.75 * pill_vis,
    })
    JUI.draw_text(ass, (rect.ax + rect.bx) / 2, (rect.ay + rect.by) / 2, 5, label, {
        size = 14.5 * sc, bold = true,
        color = hov and JUI.C.icon_dark or JUI.C.gold_bright,
        opacity = pill_vis,
    })
    actions.register_hitbox(rect, function() actions.skip_current_segment() end)
end

function JOSD.render(ass, state, actions)
    if state.vis > 0.01 or state.drawer_vis > 0.01 then
        TopBar.render(ass, state, actions)
        BottomBar.render(ass, state, actions)
        Drawer.render(ass, state, actions)
        Menus.render(ass, state, actions)
    else
        actions.clear_overlay_range(50, 65)
        if state.has_thumbnail then
            mp.commandv('script-message-to', 'thumbfast', 'clear')
            state.has_thumbnail = false
            state.last_thumb_sec = nil
        end
    end

    if state.active_skip_segment then
        JOSD.render_skip_pill(ass, state, actions)
    else
        actions.clear_overlay_thumb(45)
    end
end

return JOSD
