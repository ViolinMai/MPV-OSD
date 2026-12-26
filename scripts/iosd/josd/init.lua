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
    local slider_active = state.has_thumbnail or state.seeking
    if not seg or state.drawer_vis > 0.05 or slider_active or not (state.show_skip_pill or state.vis > 0.05) then
        actions.clear_overlay_thumb(45)
        return
    end

    local sc = state.ui_scale or 1.0
    local w, h = state.width, state.height
    local rtl = I18N.is_rtl(state)
    local pill_vis = state.show_skip_pill and 1.0 or state.vis
    local has_next = state.episodes and #state.episodes > 1 and state.current_ep_index < #state.episodes
    -- FIXED bottom anchor safely above jOSD bottom bar so mouse hover never shifts the pill!
    local fixed_bottom = h - math.floor(146 * sc)
    local edge_x = math.floor(28 * sc)
    local stripe_w = math.max(3, math.floor(3 * sc))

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
            local pw = pad + disp_w + math.floor(12 * sc) + title_w + pad + stripe_w
            local ph = disp_h + pad * 2
            local px = rtl and edge_x or (w - pw - edge_x)
            local py = fixed_bottom - ph

            local rect = {ax = px, ay = py, bx = px + pw, by = py + ph}
            local hov = U.in_rect(state.mouse_x, state.mouse_y, rect)

            JUI.draw_rect(ass, rect.ax, rect.ay, rect.bx, rect.by, {
                color = hov and '182430' or JUI.C.dark_bg,
                opacity = (hov and 0.96 or 0.93) * pill_vis,
                radius = math.floor(12 * sc),
                border = 1.5 * sc,
                border_color = JUI.C.gold,
                border_opacity = (hov and 0.95 or 0.55) * pill_vis,
            })
            local s_ax = rtl and (rect.bx - stripe_w - math.floor(2 * sc)) or (rect.ax + math.floor(2 * sc))
            JUI.draw_rect(ass, s_ax, rect.ay + math.floor(10 * sc), s_ax + stripe_w, rect.by - math.floor(10 * sc), {
                color = JUI.C.gold, opacity = pill_vis, radius = math.floor(2 * sc),
            })

            local tx = rtl and (rect.bx - stripe_w - pad - disp_w) or (px + stripe_w + pad)
            local ty = py + pad
            actions.set_overlay_thumb(45, tx, ty, thumb_path, tw_src, th_src, disp_w, disp_h)

            if rtl then
                local text_x = tx - math.floor(12 * sc)
                JUI.draw_text(ass, text_x, ty + math.floor(16 * sc), 6, I18N.t(state, 'next_episode'), {
                    size = 11.5 * sc, bold = true, color = JUI.C.gold_light, opacity = pill_vis,
                })
                JUI.draw_text(ass, text_x, ty + math.floor(42 * sc), 6, U.ass_escape(next_title), {
                    size = 13.5 * sc, bold = true, color = JUI.C.white, opacity = pill_vis,
                    clip = string.format('\\clip(%d,%d,%d,%d)', rect.ax + pad, ty, text_x, rect.by - pad),
                })
            else
                local text_x = tx + disp_w + math.floor(12 * sc)
                JUI.draw_text(ass, text_x, ty + math.floor(16 * sc), 4, I18N.t(state, 'next_episode'), {
                    size = 11.5 * sc, bold = true, color = JUI.C.gold_light, opacity = pill_vis,
                })
                JUI.draw_text(ass, text_x, ty + math.floor(42 * sc), 4, U.ass_escape(next_title), {
                    size = 13.5 * sc, bold = true, color = JUI.C.white, opacity = pill_vis,
                    clip = string.format('\\clip(%d,%d,%d,%d)', text_x, ty, rect.bx - pad, rect.by - pad),
                })
            end

            actions.register_hitbox(rect, function()
                actions.clear_overlay_thumb(45)
                actions.skip_current_segment()
            end)
            return
        end
    end

    actions.clear_overlay_thumb(45)
    local label = seg.is_next_ep
        and I18N.t(state, 'next_episode')
        or (I18N.t(state, 'skip_prefix') .. ' ' .. I18N.skip_category(state, seg.category))
    local icon_sz = math.floor(14 * sc)
    local pad_x = math.floor(16 * sc)
    local gap = math.floor(9 * sc)
    local pw = math.floor(JUI.estimate_text_width(label, 14.5 * sc, true) + pad_x * 2 + icon_sz + gap + stripe_w)
    local ph = math.floor(40 * sc)
    local px = rtl and edge_x or (w - pw - edge_x)
    local py = fixed_bottom - ph

    local rect = {ax = px, ay = py, bx = px + pw, by = py + ph}
    local hov = U.in_rect(state.mouse_x, state.mouse_y, rect)

    JUI.draw_rect(ass, rect.ax, rect.ay, rect.bx, rect.by, {
        color = hov and '182430' or JUI.C.dark_bg,
        opacity = (hov and 0.96 or 0.92) * pill_vis,
        radius = math.floor(11 * sc),
        border = 1.4 * sc,
        border_color = JUI.C.gold,
        border_opacity = (hov and 0.95 or 0.65) * pill_vis,
    })
    local s_ax = rtl and (rect.bx - stripe_w - math.floor(2 * sc)) or (rect.ax + math.floor(2 * sc))
    JUI.draw_rect(ass, s_ax, rect.ay + math.floor(8 * sc), s_ax + stripe_w, rect.by - math.floor(8 * sc), {
        color = JUI.C.gold, opacity = pill_vis, radius = math.floor(2 * sc),
    })

    local cy = (rect.ay + rect.by) / 2
    if rtl then
        JUI.draw_icon(ass, 'next', rect.ax + pad_x + math.floor(icon_sz / 2), cy, icon_sz, hov and JUI.C.gold_bright or JUI.C.gold, pill_vis)
        JUI.draw_text(ass, rect.bx - stripe_w - pad_x, cy, 6, label, {
            size = 14.5 * sc, bold = true, color = JUI.C.gold_bright, opacity = pill_vis,
        })
    else
        JUI.draw_icon(ass, 'next', rect.bx - pad_x - math.floor(icon_sz / 2), cy, icon_sz, hov and JUI.C.gold_bright or JUI.C.gold, pill_vis)
        JUI.draw_text(ass, rect.ax + stripe_w + pad_x, cy, 4, label, {
            size = 14.5 * sc, bold = true, color = JUI.C.gold_bright, opacity = pill_vis,
        })
    end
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
