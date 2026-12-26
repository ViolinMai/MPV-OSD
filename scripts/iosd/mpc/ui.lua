-- Sharp desktop-native ASS drawing primitives & vector icons for MPC-HC Dark Theme
local U = require('lib/utils')
local T = require('mpc/theme')

local MUI = {}

local width_cache = {}
local width_cache_count = 0

function MUI.estimate_text_width(text, size, bold, raw_size)
    if not text or text == '' then return 0 end
    local eff_size = size * (raw_size and 1.0 or T.font_scale)
    local str = tostring(text)
    local key = str .. '_' .. tostring(eff_size) .. (bold and '_b' or '')
    local cached = width_cache[key]
    if cached then return cached end

    local units = 0
    local i = 1
    while i <= #str do
        local b = str:byte(i)
        if b < 128 then
            local ch = str:sub(i, i)
            if ch:match('[ilI|!.,:\';`]') then
                units = units + 0.24
            elseif ch:match('[mwMW]') then
                units = units + 0.66
            elseif b == 32 then
                units = units + 0.24
            elseif b >= 65 and b <= 90 then
                units = units + 0.54
            else
                units = units + 0.42
            end
            i = i + 1
        elseif b < 224 then
            units = units + 0.48
            i = i + 2
        elseif b < 240 then
            units = units + 0.72
            i = i + 3
        else
            units = units + 0.85
            i = i + 4
        end
    end

    local w = math.ceil(units * eff_size * (bold and 1.05 or 1.0))
    if width_cache_count > 800 then
        width_cache = {}
        width_cache_count = 0
    end
    width_cache[key] = w
    width_cache_count = width_cache_count + 1
    return w
end

function MUI.draw_rect(ass, ax, ay, bx, by, opts)
    opts = opts or {}
    local opacity = opts.opacity
    if opacity == nil then opacity = 1.0 end
    local border = opts.border or 0
    local border_opacity = opts.border_opacity
    if border_opacity == nil then
        border_opacity = (border > 0 and opacity <= 0.005) and 1.0 or opacity
    end
    if opacity <= 0.005 and (border <= 0 or border_opacity <= 0.005) then return end

    local x  = math.floor(ax + 0.5)
    local y  = math.floor(ay + 0.5)
    local rw = math.floor(bx - ax + 0.5)
    local rh = math.floor(by - ay + 0.5)
    if rw <= 0 or rh <= 0 then return end

    local color = opts.color or T.C.toolbar_bg
    local border_color = opts.border_color or T.C.menu_border
    local radius = math.min(opts.radius or 0, rw / 2, rh / 2)

    local tags = string.format(
        '\\pos(%d,%d)\\rDefault\\an7\\blur0\\shad0\\bord%g\\1c&H%s&\\1a&H%X&',
        x, y, border, color, U.opacity_to_alpha(opacity)
    )
    if border > 0 then
        tags = tags .. string.format('\\3c&H%s&\\3a&H%X&', border_color, U.opacity_to_alpha(border_opacity))
    end
    if opts.clip then tags = tags .. opts.clip end

    ass:new_event()
    ass:append('{' .. tags .. '}')
    ass:draw_start()
    if radius > 0 then
        ass:round_rect_cw(0, 0, rw, rh, radius)
    else
        ass:rect_cw(0, 0, rw, rh)
    end
    ass:draw_stop()
end

function MUI.draw_line(ass, x1, y1, x2, y2, color, opacity, thickness)
    color = color or T.C.hairline
    opacity = (opacity == nil) and 1.0 or opacity
    if opacity <= 0.005 then return end
    local t = math.max(1, math.floor((thickness or 1) + 0.5))
    local ax = math.min(x1, x2)
    local ay = math.min(y1, y2)
    local bx = math.max(x1, x2)
    local by = math.max(y1, y2)
    if math.abs(y2 - y1) < 0.5 then
        by = ay + t
    elseif math.abs(x2 - x1) < 0.5 then
        bx = ax + t
    end
    MUI.draw_rect(ass, ax, ay, bx, by, {color = color, opacity = opacity})
end

function MUI.draw_text(ass, x, y, align, text, opts)
    opts = opts or {}
    local opacity = (opts.opacity == nil) and 1.0 or opts.opacity
    if opacity <= 0.005 or not text or text == '' then return end

    local size = (opts.size or 13) * (opts.raw_size and 1.0 or T.font_scale)
    local color = opts.color or T.C.text
    local bold = opts.bold and '\\b1' or '\\b0'
    local border = opts.border or 0
    local font = opts.font
    if not font then
        if opts.mono then
            font = T.fonts.mono
        elseif U.has_arabic(text) then
            font = T.fonts.ar
        else
            font = T.fonts.latin
        end
    end

    local tags = string.format(
        '\\pos(%g,%g)\\rDefault\\an%d\\fn%s\\fs%g%s\\blur0\\bord%g\\shad0\\q2\\1c&H%s&\\1a&H%X&',
        x, y, align, font, size, bold, border, color, U.opacity_to_alpha(opacity)
    )
    if opts.clip then tags = tags .. opts.clip end

    ass:new_event()
    ass:append('{' .. tags .. '}' .. text)
end

function MUI.draw_icon(ass, kind, cx, cy, size, color, opacity)
    color = color or T.C.icon
    opacity = (opacity == nil) and 1.0 or opacity
    if opacity <= 0.005 then return end
    local s = size / 2

    if kind == 'checkbox' then
        -- opts encoded via color/opacity; helper draw_checkbox below is preferred
        MUI.draw_checkbox(ass, cx, cy, size, false, true, opacity)
        return
    elseif kind == 'mpc_logo' then
        -- Minimalist MPC-HC audio-bars clapper logo for idle screen
        local bw = math.max(3, math.floor(size * 0.09))
        local gap = math.floor(size * 0.06)
        local heights = {0.30, 0.55, 0.85, 0.65, 1.00, 0.72, 0.42}
        local total_w = #heights * bw + (#heights - 1) * gap
        local start_x = cx - total_w / 2
        local base_y = cy + size * 0.35
        ass:new_event()
        ass:append(string.format('{\\pos(0,0)\\rDefault\\an7\\blur0\\bord0\\shad0\\1c&H%s&\\1a&H%X&}', color, U.opacity_to_alpha(opacity)))
        ass:draw_start()
        for idx, hf in ipairs(heights) do
            local bx = start_x + (idx - 1) * (bw + gap)
            local bh = size * 0.68 * hf
            ass:rect_cw(bx, base_y - bh, bx + bw, base_y)
        end
        ass:draw_stop()
        return
    end

    ass:new_event()
    ass:append(string.format('{\\pos(0,0)\\rDefault\\an7\\blur0\\bord0\\shad0\\1c&H%s&\\1a&H%X&}', color, U.opacity_to_alpha(opacity)))
    ass:draw_start()

    if kind == 'play' then
        ass:move_to(cx - s * 0.58, cy - s * 0.88)
        ass:line_to(cx + s * 0.82, cy)
        ass:line_to(cx - s * 0.58, cy + s * 0.88)
    elseif kind == 'pause' then
        local bw = math.max(2, s * 0.44)
        local gap = s * 0.24
        ass:rect_cw(cx - gap - bw, cy - s * 0.82, cx - gap, cy + s * 0.82)
        ass:rect_cw(cx + gap, cy - s * 0.82, cx + gap + bw, cy + s * 0.82)
    elseif kind == 'stop' then
        local h = s * 0.78
        ass:rect_cw(cx - h, cy - h, cx + h, cy + h)
    elseif kind == 'prev' then
        local bar_w = math.max(1.5, s * 0.22)
        ass:rect_cw(cx - s * 0.92, cy - s * 0.68, cx - s * 0.92 + bar_w, cy + s * 0.68)
        -- Left triangle 1
        ass:move_to(cx + s * 0.08, cy - s * 0.68)
        ass:line_to(cx - s * 0.66, cy)
        ass:line_to(cx + s * 0.08, cy + s * 0.68)
        -- Left triangle 2
        ass:move_to(cx + s * 0.88, cy - s * 0.68)
        ass:line_to(cx + s * 0.14, cy)
        ass:line_to(cx + s * 0.88, cy + s * 0.68)
    elseif kind == 'rw' then
        ass:move_to(cx - s * 0.04, cy - s * 0.66)
        ass:line_to(cx - s * 0.86, cy)
        ass:line_to(cx - s * 0.04, cy + s * 0.66)
        ass:move_to(cx + s * 0.82, cy - s * 0.66)
        ass:line_to(cx, cy)
        ass:line_to(cx + s * 0.82, cy + s * 0.66)
    elseif kind == 'ff' then
        ass:move_to(cx - s * 0.82, cy - s * 0.66)
        ass:line_to(cx, cy)
        ass:line_to(cx - s * 0.82, cy + s * 0.66)
        ass:move_to(cx + s * 0.04, cy - s * 0.66)
        ass:line_to(cx + s * 0.86, cy)
        ass:line_to(cx + s * 0.04, cy + s * 0.66)
    elseif kind == 'next' then
        local bar_w = math.max(1.5, s * 0.22)
        ass:move_to(cx - s * 0.88, cy - s * 0.68)
        ass:line_to(cx - s * 0.14, cy)
        ass:line_to(cx - s * 0.88, cy + s * 0.68)
        ass:move_to(cx - s * 0.08, cy - s * 0.68)
        ass:line_to(cx + s * 0.66, cy)
        ass:line_to(cx - s * 0.08, cy + s * 0.68)
        ass:rect_cw(cx + s * 0.92 - bar_w, cy - s * 0.68, cx + s * 0.92, cy + s * 0.68)
    elseif kind == 'frame_step' then
        local bar_w = math.max(1.5, s * 0.22)
        ass:rect_cw(cx - s * 0.64, cy - s * 0.72, cx - s * 0.64 + bar_w, cy + s * 0.72)
        ass:move_to(cx - s * 0.12, cy - s * 0.72)
        ass:line_to(cx + s * 0.72, cy)
        ass:line_to(cx - s * 0.12, cy + s * 0.72)
    elseif kind == 'vol_high' or kind == 'vol_low' or kind == 'vol_mute' then
        -- Speaker cone
        ass:move_to(cx - s * 0.86, cy - s * 0.30)
        ass:line_to(cx - s * 0.42, cy - s * 0.30)
        ass:line_to(cx + s * 0.02, cy - s * 0.78)
        ass:line_to(cx + s * 0.02, cy + s * 0.78)
        ass:line_to(cx - s * 0.42, cy + s * 0.30)
        ass:line_to(cx - s * 0.86, cy + s * 0.30)
        if kind == 'vol_low' or kind == 'vol_high' then
            local t = math.max(1.4, s * 0.14)
            ass:rect_cw(cx + s * 0.28, cy - s * 0.32, cx + s * 0.28 + t, cy + s * 0.32)
        end
        if kind == 'vol_high' then
            local t = math.max(1.4, s * 0.14)
            ass:rect_cw(cx + s * 0.62, cy - s * 0.58, cx + s * 0.62 + t, cy + s * 0.58)
        end
        if kind == 'vol_mute' then
            local t = math.max(1.4, s * 0.15)
            local x1, y1 = cx + s * 0.28, cy - s * 0.34
            local x2, y2 = cx + s * 0.86, cy + s * 0.34
            -- Diagonal cross (\)
            ass:move_to(x1, y1 + t)
            ass:line_to(x1 + t, y1)
            ass:line_to(x2, y2 - t)
            ass:line_to(x2 - t, y2)
            -- Diagonal cross (/)
            ass:move_to(x2 - t, y1)
            ass:line_to(x2, y1 + t)
            ass:line_to(x1 + t, y2)
            ass:line_to(x1, y2 - t)
        end
    elseif kind == 'check' then
        local t = math.max(1.4, s * 0.22)
        ass:move_to(cx - s * 0.72, cy + s * 0.04)
        ass:line_to(cx - s * 0.52, cy - s * 0.16)
        ass:line_to(cx - s * 0.16, cy + s * 0.24)
        ass:line_to(cx + s * 0.56, cy - s * 0.52)
        ass:line_to(cx + s * 0.74, cy - s * 0.34)
        ass:line_to(cx - s * 0.16, cy + s * 0.58 + t * 0.05)
    elseif kind == 'radio_dot' then
        local r = math.max(2, s * 0.48)
        ass:round_rect_cw(cx - r, cy - r, cx + r, cy + r, r)
    elseif kind == 'chevron_right' then
        local t = math.max(1.2, s * 0.18)
        ass:move_to(cx - s * 0.34, cy - s * 0.66)
        ass:line_to(cx - s * 0.34 + t, cy - s * 0.66)
        ass:line_to(cx + s * 0.44, cy)
        ass:line_to(cx - s * 0.34 + t, cy + s * 0.66)
        ass:line_to(cx - s * 0.34, cy + s * 0.66)
        ass:line_to(cx + s * 0.24, cy)
    elseif kind == 'chevron_left' then
        local t = math.max(1.2, s * 0.18)
        ass:move_to(cx + s * 0.34, cy - s * 0.66)
        ass:line_to(cx + s * 0.34 - t, cy - s * 0.66)
        ass:line_to(cx - s * 0.44, cy)
        ass:line_to(cx + s * 0.34 - t, cy + s * 0.66)
        ass:line_to(cx + s * 0.34, cy + s * 0.66)
        ass:line_to(cx - s * 0.24, cy)
    elseif kind == 'close_x' then
        local t = math.max(1.2, s * 0.16)
        local d = s * 0.72
        ass:move_to(cx - d, cy - d + t)
        ass:line_to(cx - d + t, cy - d)
        ass:line_to(cx + d, cy + d - t)
        ass:line_to(cx + d - t, cy + d)
        ass:move_to(cx + d - t, cy - d)
        ass:line_to(cx + d, cy - d + t)
        ass:line_to(cx - d + t, cy + d)
        ass:line_to(cx - d, cy + d - t)
    elseif kind == 'mpc_clapper' then
        local w = s * 1.4
        local h = s * 1.05
        ass:rect_cw(cx - w / 2, cy - h / 2 + h * 0.25, cx + w / 2, cy + h / 2)
        ass:move_to(cx - w / 2, cy - h / 2 + h * 0.16)
        ass:line_to(cx + w / 2, cy - h / 2 - h * 0.04)
        ass:line_to(cx + w / 2, cy - h / 2 + h * 0.18)
        ass:line_to(cx - w / 2, cy - h / 2 + h * 0.18)
    elseif kind == 'audio_tracks' then
        local bw = math.max(1.5, s * 0.18)
        local g = s * 0.34
        for idx, hf in ipairs({0.35, 0.72, 0.95, 0.62, 0.32}) do
            local x = cx + (idx - 3) * g
            ass:rect_cw(x - bw / 2, cy - s * hf * 0.8, x + bw / 2, cy + s * hf * 0.8)
        end
    elseif kind == 'sub_tracks' then
        local t = math.max(1.3, s * 0.15)
        ass:rect_cw(cx - s * 0.85, cy - s * 0.62, cx + s * 0.85, cy - s * 0.62 + t)
        ass:rect_cw(cx - s * 0.85, cy + s * 0.62 - t, cx + s * 0.85, cy + s * 0.62)
        ass:rect_cw(cx - s * 0.85, cy - s * 0.62, cx - s * 0.85 + t, cy + s * 0.62)
        ass:rect_cw(cx + s * 0.85 - t, cy - s * 0.62, cx + s * 0.85, cy + s * 0.62)
        ass:rect_cw(cx - s * 0.55, cy + s * 0.18, cx + s * 0.55, cy + s * 0.36)
    elseif kind == 'open_file' then
        ass:move_to(cx, cy - s * 0.72)
        ass:line_to(cx + s * 0.72, cy + s * 0.12)
        ass:line_to(cx - s * 0.72, cy + s * 0.12)
        ass:rect_cw(cx - s * 0.72, cy + s * 0.38, cx + s * 0.72, cy + s * 0.64)
    elseif kind == 'options_sliders' then
        local t = math.max(1.4, s * 0.16)
        ass:rect_cw(cx - s * 0.56 - t / 2, cy - s * 0.8, cx - s * 0.56 + t / 2, cy + s * 0.8)
        ass:rect_cw(cx - t / 2, cy - s * 0.8, cx + t / 2, cy + s * 0.8)
        ass:rect_cw(cx + s * 0.56 - t / 2, cy - s * 0.8, cx + s * 0.56 + t / 2, cy + s * 0.8)
        ass:rect_cw(cx - s * 0.78, cy - s * 0.25, cx - s * 0.34, cy + s * 0.05)
        ass:rect_cw(cx - s * 0.22, cy + s * 0.15, cx + s * 0.22, cy + s * 0.45)
        ass:rect_cw(cx + s * 0.34, cy - s * 0.45, cx + s * 0.78, cy - s * 0.15)
    elseif kind == 'fullscreen' then
        local t = math.max(1.4, s * 0.18)
        local l = s * 0.44
        ass:rect_cw(cx - s * 0.85, cy - s * 0.75, cx - s * 0.85 + l, cy - s * 0.75 + t)
        ass:rect_cw(cx - s * 0.85, cy - s * 0.75, cx - s * 0.85 + t, cy - s * 0.75 + l)
        ass:rect_cw(cx + s * 0.85 - l, cy - s * 0.75, cx + s * 0.85, cy - s * 0.75 + t)
        ass:rect_cw(cx + s * 0.85 - t, cy - s * 0.75, cx + s * 0.85, cy - s * 0.75 + l)
        ass:rect_cw(cx - s * 0.85, cy + s * 0.75 - t, cx - s * 0.85 + l, cy + s * 0.75)
        ass:rect_cw(cx - s * 0.85, cy + s * 0.75 - l, cx - s * 0.85 + t, cy + s * 0.75)
        ass:rect_cw(cx + s * 0.85 - l, cy + s * 0.75 - t, cx + s * 0.85, cy + s * 0.75)
        ass:rect_cw(cx + s * 0.85 - t, cy + s * 0.75 - l, cx + s * 0.85, cy + s * 0.75)
    elseif kind == 'playlist_icon' then
        local bh = math.max(1.5, s * 0.19)
        for _, oy in ipairs({-s * 0.48, 0, s * 0.48}) do
            ass:rect_cw(cx - s * 0.80, cy + oy - bh / 2, cx - s * 0.56, cy + oy + bh / 2)
            ass:rect_cw(cx - s * 0.34, cy + oy - bh / 2, cx + s * 0.80, cy + oy + bh / 2)
        end
    elseif kind == 'repeat_icon' then
        local t = math.max(1.4, s * 0.16)
        ass:rect_cw(cx - s * 0.68, cy - s * 0.48, cx + s * 0.48, cy - s * 0.48 + t)
        ass:rect_cw(cx - s * 0.48, cy + s * 0.48 - t, cx + s * 0.68, cy + s * 0.48)
        ass:rect_cw(cx - s * 0.68, cy - s * 0.48, cx - s * 0.68 + t, cy + s * 0.22)
        ass:rect_cw(cx + s * 0.68 - t, cy - s * 0.22, cx + s * 0.68, cy + s * 0.48)
        ass:move_to(cx + s * 0.42, cy - s * 0.72)
        ass:line_to(cx + s * 0.82, cy - s * 0.40)
        ass:line_to(cx + s * 0.42, cy - s * 0.08)
        ass:move_to(cx - s * 0.42, cy + s * 0.08)
        ass:line_to(cx - s * 0.82, cy + s * 0.40)
        ass:line_to(cx - s * 0.42, cy + s * 0.72)
    elseif kind == 'jump_back' then
        ass:move_to(cx - s * 0.82, cy)
        ass:line_to(cx - s * 0.14, cy - s * 0.56)
        ass:line_to(cx - s * 0.14, cy + s * 0.56)
        ass:rect_cw(cx - s * 0.14, cy - s * 0.16, cx + s * 0.80, cy + s * 0.16)
    elseif kind == 'jump_fwd' then
        ass:move_to(cx + s * 0.82, cy)
        ass:line_to(cx + s * 0.14, cy - s * 0.56)
        ass:line_to(cx + s * 0.14, cy + s * 0.56)
        ass:rect_cw(cx - s * 0.80, cy - s * 0.16, cx + s * 0.14, cy + s * 0.16)
    elseif kind == 'props_icon' then
        local t = math.max(1.3, s * 0.15)
        ass:rect_cw(cx - s * 0.62, cy - s * 0.78, cx + s * 0.62, cy - s * 0.78 + t)
        ass:rect_cw(cx - s * 0.62, cy + s * 0.78 - t, cx + s * 0.62, cy + s * 0.78)
        ass:rect_cw(cx - s * 0.62, cy - s * 0.78, cx - s * 0.62 + t, cy + s * 0.78)
        ass:rect_cw(cx + s * 0.62 - t, cy - s * 0.78, cx + s * 0.62, cy + s * 0.78)
        ass:rect_cw(cx - s * 0.36, cy - s * 0.30, cx + s * 0.36, cy - s * 0.30 + t)
        ass:rect_cw(cx - s * 0.36, cy + s * 0.08, cx + s * 0.36, cy + s * 0.08 + t)
    elseif kind == 'screenshot_icon' then
        local t = math.max(1.3, s * 0.15)
        ass:rect_cw(cx - s * 0.82, cy - s * 0.52, cx + s * 0.82, cy - s * 0.52 + t)
        ass:rect_cw(cx - s * 0.82, cy + s * 0.56 - t, cx + s * 0.82, cy + s * 0.56)
        ass:rect_cw(cx - s * 0.82, cy - s * 0.52, cx - s * 0.82 + t, cy + s * 0.56)
        ass:rect_cw(cx + s * 0.82 - t, cy - s * 0.52, cx + s * 0.82, cy + s * 0.56)
        local r = s * 0.30
        ass:round_rect_cw(cx - r, cy - r + s * 0.02, cx + r, cy + r + s * 0.02, r)
    elseif kind == 'exit_x' then
        local t = math.max(1.4, s * 0.18)
        local d = s * 0.64
        ass:move_to(cx - d, cy - d + t)
        ass:line_to(cx - d + t, cy - d)
        ass:line_to(cx + d, cy + d - t)
        ass:line_to(cx + d - t, cy + d)
        ass:move_to(cx + d - t, cy - d)
        ass:line_to(cx + d, cy - d + t)
        ass:line_to(cx - d + t, cy + d)
        ass:line_to(cx - d, cy + d - t)
    elseif kind == 'arrow_left' then
        ass:move_to(cx - s * 0.66, cy)
        ass:line_to(cx + s * 0.10, cy - s * 0.58)
        ass:line_to(cx + s * 0.10, cy + s * 0.58)
        ass:rect_cw(cx + s * 0.08, cy - s * 0.18, cx + s * 0.72, cy + s * 0.18)
    elseif kind == 'arrow_right' then
        ass:move_to(cx + s * 0.66, cy)
        ass:line_to(cx - s * 0.10, cy - s * 0.58)
        ass:line_to(cx - s * 0.10, cy + s * 0.58)
        ass:rect_cw(cx - s * 0.72, cy - s * 0.18, cx - s * 0.08, cy + s * 0.18)
    elseif kind == 'arrow_up' then
        ass:move_to(cx, cy - s * 0.68)
        ass:line_to(cx + s * 0.58, cy + s * 0.08)
        ass:line_to(cx - s * 0.58, cy + s * 0.08)
        ass:rect_cw(cx - s * 0.18, cy + s * 0.06, cx + s * 0.18, cy + s * 0.72)
    elseif kind == 'arrow_down' then
        ass:move_to(cx, cy + s * 0.68)
        ass:line_to(cx + s * 0.58, cy - s * 0.08)
        ass:line_to(cx - s * 0.58, cy - s * 0.08)
        ass:rect_cw(cx - s * 0.18, cy - s * 0.72, cx + s * 0.18, cy - s * 0.06)
    elseif kind == 'caret_down' then
        ass:move_to(cx - s * 0.62, cy - s * 0.28)
        ass:line_to(cx + s * 0.62, cy - s * 0.28)
        ass:line_to(cx, cy + s * 0.42)
    elseif kind == 'caret_right' then
        ass:move_to(cx - s * 0.28, cy - s * 0.62)
        ass:line_to(cx + s * 0.42, cy)
        ass:line_to(cx - s * 0.28, cy + s * 0.62)
    elseif kind == 'caret_left' then
        ass:move_to(cx + s * 0.28, cy - s * 0.62)
        ass:line_to(cx - s * 0.42, cy)
        ass:line_to(cx + s * 0.28, cy + s * 0.62)
    end

    ass:draw_stop()
end

function MUI.draw_checkbox(ass, cx, cy, size, checked, enabled, opacity)
    opacity = (opacity == nil) and 1.0 or opacity
    local hs = math.floor(size / 2 + 0.5)
    local ax, ay, bx, by = cx - hs, cy - hs, cx + hs, cy + hs
    if checked then
        MUI.draw_rect(ass, ax, ay, bx, by, {
            color = enabled and T.C.accent or T.C.btn_bg,
            opacity = opacity,
            border = 1,
            border_color = enabled and T.C.accent or T.C.dialog_border,
            border_opacity = opacity,
        })
        MUI.draw_icon(ass, 'check', cx, cy, size * 0.78, enabled and T.C.text_bright or T.C.text_disabled, opacity)
    else
        MUI.draw_rect(ass, ax, ay, bx, by, {
            color = T.C.input_bg,
            opacity = opacity,
            border = 1,
            border_color = enabled and T.C.menu_border or T.C.dialog_group,
            border_opacity = opacity,
        })
    end
end

return MUI
