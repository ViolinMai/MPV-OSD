-- MPC-HC Dark Theme Top Menu Bar (instant edge-hover in fullscreen/hidden-controls mode)
local U = require('lib/utils')
local T = require('mpc/theme')
local MUI = require('mpc/ui')
local MI = require('mpc/i18n')
local MA = require('mpc/actions')

local Menubar = {}

local ITEMS = {
    {id = 'file',      key = 'menu_file'},
    {id = 'view',      key = 'menu_view'},
    {id = 'play',      key = 'menu_play'},
    {id = 'navigate',  key = 'menu_navigate'},
    {id = 'favorites', key = 'menu_favorites'},
    {id = 'help',      key = 'menu_help'},
}

Menubar.ITEMS = ITEMS

function Menubar.is_visible(state, mstate)
    if mstate.open_top_menu ~= nil then
        return true
    end
    local edge_mode = (state.fullscreen and mstate.hide_fs_controls ~= false)
        or ((not state.fullscreen) and mstate.hide_windowed_controls == true)
    if edge_mode then
        if not mstate.show_menu then return false end
        return mstate.top_hover_vis == true
    end
    return mstate.show_menu == true
end

function Menubar.render(ass, state, mstate, actions, opts)
    opts = opts or {}
    mstate.top_menu_anchors = {}
    if not Menubar.is_visible(state, mstate) then
        mstate.menubar_rect = nil
        return 0
    end

    local sc = T.get_scale(state)
    local w = state.width
    local h = math.floor(T.M.menubar_h * sc)
    local pad_x = math.floor(T.M.menubar_pad_x * sc)
    local fs = T.M.menubar_font * sc

    mstate.menubar_rect = {ax = 0, ay = 0, bx = w, by = h}

    -- Solid #282828 bar + 1px bottom hairline (instant, no fade!)
    MUI.draw_rect(ass, 0, 0, w, h, {color = T.C.menubar_bg, opacity = 1.0})
    MUI.draw_line(ass, 0, h - 1, w, h - 1, T.C.hairline, 1.0, 1)

    local cy = math.floor((h - 1) / 2)

    -- Small Close (X) button pinned at top-right corner of the window
    local close_w = math.floor(34 * sc)
    local close_rect = {ax = w - close_w, ay = 0, bx = w, by = h - 1}
    local close_hov = U.in_rect(state.mouse_x, state.mouse_y, close_rect)
    if close_hov then
        MUI.draw_rect(ass, close_rect.ax, close_rect.ay, close_rect.bx, close_rect.by, {
            color = 'C42B1C', opacity = 1.0,
        })
        if not mstate.open_top_menu and not mstate.ctx_menu and not mstate.active_dialog then
            mstate.tooltip_candidate = {
                key = 'mb_close',
                text = MI.t(mstate, 'btn_exit'),
                x = close_rect.bx,
                y = close_rect.by + math.floor(20 * sc),
                align_right = true,
            }
        end
    end
    MUI.draw_icon(ass, 'exit_x', (close_rect.ax + close_rect.bx) / 2, cy, math.floor(10 * sc), close_hov and 'FFFFFF' or T.C.text_muted, 1.0)
    actions.register_hitbox(close_rect, function()
        mp.command('quit')
    end)

    local rtl = MI.is_rtl(mstate)
    local x = rtl and (close_rect.ax - math.floor(4 * sc)) or math.floor(2 * sc)
    for _, it in ipairs(ITEMS) do
        local label = MI.t(mstate, it.key)
        local disp = MI.bidi(mstate, label)
        local tw = MUI.estimate_text_width(label, fs, false)
        local item_w = tw + pad_x * 2
        local rect
        if rtl then
            rect = {ax = x - item_w, ay = 0, bx = x, by = h - 1}
        else
            rect = {ax = x, ay = 0, bx = x + item_w, by = h - 1}
        end
        mstate.top_menu_anchors[it.id] = rect

        local is_open = (mstate.open_top_menu == it.id)
        local hov = U.in_rect(state.mouse_x, state.mouse_y, rect)

        if is_open or hov then
            MUI.draw_rect(ass, rect.ax, rect.ay, rect.bx, rect.by, {
                color = T.C.menu_hover, opacity = 1.0,
            })
        end

        MUI.draw_text(ass, rtl and (x - pad_x) or (x + pad_x), cy, rtl and 6 or 4, U.ass_escape(disp), {
            size = fs,
            color = (is_open or hov) and T.C.text_bright or T.C.text,
            opacity = 1.0,
        })

        actions.register_hitbox(rect, function()
            mstate.ctx_menu = nil
            mstate.submenu_path = {}
            if mstate.open_top_menu == it.id then
                mstate.open_top_menu = nil
            else
                mstate.open_top_menu = it.id
            end
            actions.request_render()
        end)

        x = rtl and (x - item_w) or (x + item_w)
    end

    -- Centered episode / video title when top bar is visible without bottom status bar
    if opts.show_title then
        local title = MA.get_bar_title(state)
        if title ~= '' then
            local left_b = rtl and math.floor(12 * sc) or (x + math.floor(12 * sc))
            local right_b = rtl and (x - math.floor(12 * sc)) or (close_rect.ax - math.floor(12 * sc))
            if (right_b - left_b) > math.floor(60 * sc) then
                local tw = MUI.estimate_text_width(title, fs, false)
                local center_x = w / 2
                if (center_x - tw / 2) < left_b or (center_x + tw / 2) > right_b then
                    center_x = (left_b + right_b) / 2
                end
                MUI.draw_text(ass, center_x, cy, 5, U.ass_escape(MI.bidi(mstate, title)), {
                    size = fs,
                    color = T.C.text_bright,
                    opacity = 0.92,
                    clip = string.format('\\clip(%d,%d,%d,%d)', math.floor(left_b), 0, math.floor(right_b), h - 1),
                })
            end
        end
    end

    return h
end

return Menubar
