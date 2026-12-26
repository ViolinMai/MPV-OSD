local UI = require('lib/ass_ui')
local U = require('lib/utils')

local TopBar = {}

function TopBar.render(ass, state, actions)
    local vis = state.vis
    if vis <= 0.01 then return end

    local sc = state.ui_scale or 1.0
    local w = state.width
    local top_offset_y = math.floor((1 - vis) * (-35 * sc))
    local top_h = math.floor(165 * sc)

    UI.draw_gradient(ass, 0, top_offset_y, w, top_offset_y + top_h, 0.62, 0.0, vis)

    local btn_y = top_offset_y + math.floor(18 * sc)
    local btn_size = math.floor(48 * sc)

    local back_rect = {ax = math.floor(35 * sc), ay = btn_y, bx = math.floor(35 * sc) + btn_size, by = btn_y + btn_size}
    local back_hov = U.in_rect(state.mouse_x, state.mouse_y, back_rect)
    UI.draw_rect(ass, back_rect.ax, back_rect.ay, back_rect.bx, back_rect.by, {
        color = 'ffffff',
        opacity = (back_hov and 0.25 or 0.12) * vis,
        radius = math.floor(24 * sc),
        border = 1 * sc,
        border_color = 'ffffff',
        border_opacity = (back_hov and 0.35 or 0.18) * vis,
    })
    UI.draw_icon(ass, 'close', back_rect.ax + math.floor(24 * sc), back_rect.ay + math.floor(24 * sc), math.floor(20 * sc), 'ffffff', vis)
    actions.register_hitbox(back_rect, function()
        mp.command('quit')
    end)

    if state.is_hdr then
        local hdr_ax = back_rect.bx + math.floor(18 * sc)
        local hdr_ay = btn_y + math.floor(12 * sc)
        UI.draw_rect(ass, hdr_ax, hdr_ay, hdr_ax + math.floor(48 * sc), hdr_ay + math.floor(24 * sc), {
            color = '0096C8',
            opacity = 0.85 * vis,
            radius = math.floor(6 * sc),
        })
        UI.draw_text(ass, hdr_ax + math.floor(24 * sc), hdr_ay + math.floor(12 * sc), 5, "HDR", {
            size = 11.5 * sc,
            bold = true,
            color = 'ffffff',
            opacity = vis,
        })
    end

    local has_eps = (not state.is_standalone_video) and (state.episodes ~= nil) and (#state.episodes > 1)
    local cur_i = state.current_ep_index or 0
    local has_next = has_eps and cur_i > 0 and cur_i < #state.episodes
    local has_prev = has_eps and cur_i > 1

    local right_x = w - math.floor(35 * sc)
    local btns = {
        {
            id = 'extra',
            icon = 'dots',
            size = math.floor(22 * sc),
            active = (state.active_popup == 'extra' or state.active_popup == 'shortcuts'),
            on_click = function(r) actions.toggle_popup('extra', r) end
        },
        {
            id = 'fs',
            icon = state.fullscreen and 'fullscreen_exit' or 'fullscreen',
            size = math.floor(20 * sc),
            active = state.fullscreen,
            on_click = function() mp.command('cycle fullscreen') end
        },
    }
    if has_eps then
        btns[#btns + 1] = {
            id = 'episodes',
            icon = 'episodes',
            size = math.floor(20 * sc),
            active = state.drawer_open,
            on_click = function() actions.toggle_drawer() end
        }
    end
    if has_next then
        btns[#btns + 1] = {
            id = 'next',
            icon = 'next',
            size = math.floor(20 * sc),
            on_click = function() actions.navigate_episode(1) end
        }
    end
    if has_prev then
        btns[#btns + 1] = {
            id = 'prev',
            icon = 'prev',
            size = math.floor(20 * sc),
            on_click = function() actions.navigate_episode(-1) end
        }
    end

    for _, b in ipairs(btns) do
        local r = {ax = right_x - btn_size, ay = btn_y, bx = right_x, by = btn_y + btn_size}
        right_x = r.ax - math.floor(14 * sc)
        local hov = U.in_rect(state.mouse_x, state.mouse_y, r)
        if hov or b.active then
            UI.draw_rect(ass, r.ax, r.ay, r.bx, r.by, {
                color = 'ffffff',
                opacity = (b.active and 0.26 or 0.16) * vis,
                radius = math.floor(12 * sc),
                border = b.active and (1 * sc) or 0,
                border_color = 'ffffff',
                border_opacity = 0.40 * vis,
            })
        end
        UI.draw_icon(ass, b.icon, (r.ax + r.bx) / 2, (r.ay + r.by) / 2, b.size, 'ffffff', vis)
        actions.register_hitbox(r, function() b.on_click(r) end)
    end
end

return TopBar
