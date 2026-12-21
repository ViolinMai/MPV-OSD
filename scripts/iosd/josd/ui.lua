local assdraw = require('mp.assdraw')
local U = require('lib/utils')

local JUI = {}

-- ASS uses BGR hex format!
JUI.C = {
    gold        = '23A6F5', -- #F5A623
    gold_light  = '8AD9FF', -- #FFD98A
    gold_bright = 'B0E7FF', -- #FFE7B0
    gold_deep   = '1882D9', -- #D98218
    dark_bg     = '0E1012', -- #12100E
    card_bg     = '131518', -- #181513
    pill_bg     = '1A1D20', -- #201D1A
    white       = 'FFFFFF',
    muted       = '9A9FA6', -- #A69F9A
    dim         = '6E737A',
    icon_dark   = '081014', -- #141008 (for icons on gold buttons)
    black       = '000000',
    hdr_blue    = 'C89600', -- #0096C8
}

JUI.font = 'Cairo'
JUI.font_scale = 1.85

local width_cache = {}
local width_cache_count = 0

function JUI.set_font(font_name)
    if font_name and font_name ~= '' then
        JUI.font = font_name
    end
end

function JUI.estimate_text_width(text, size, bold)
    if not text or text == '' then return 0 end
    size = size * 1.08
    local str = tostring(text)
    local key = str .. '_' .. tostring(size) .. (bold and '_b' or '')
    if width_cache[key] then return width_cache[key] end

    local count = 0
    local i = 1
    while i <= #str do
        local b = str:byte(i)
        if b < 128 then
            count = count + 0.54
            i = i + 1
        elseif b < 224 then
            count = count + 0.58
            i = i + 2
        elseif b < 240 then
            count = count + 0.85
            i = i + 3
        else
            count = count + 0.95
            i = i + 4
        end
    end
    local w = math.ceil(count * size * (bold and 1.06 or 1.0))
    if width_cache_count > 600 then
        width_cache = {}
        width_cache_count = 0
    end
    width_cache[key] = w
    width_cache_count = width_cache_count + 1
    return w
end

function JUI.draw_rect(ass, ax, ay, bx, by, opts)
    opts = opts or {}
    local opacity = opts.opacity or 1.0
    local border = opts.border or 0
    local border_opacity = opts.border_opacity or opacity
    if opacity <= 0.005 and (border <= 0 or border_opacity <= 0.005) then return end

    local x  = math.floor(ax + 0.5)
    local y  = math.floor(ay + 0.5)
    local rw = math.floor(bx - ax + 0.5)
    local rh = math.floor(by - ay + 0.5)
    if rw <= 0 or rh <= 0 then return end

    local color = opts.color or JUI.C.white
    local border_color = opts.border_color or JUI.C.white
    local radius = math.min(opts.radius or 0, rw / 2, rh / 2)
    local blur = opts.blur or 0

    local tags = string.format(
        '\\pos(%d,%d)\\rDefault\\an7\\blur%g\\shad0\\bord%g\\1c&H%s&\\1a&H%X&',
        x, y, blur, border, color, U.opacity_to_alpha(opacity)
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

function JUI.draw_circle(ass, cx, cy, r, opts)
    JUI.draw_rect(ass, cx - r, cy - r, cx + r, cy + r, {
        color = opts.color,
        opacity = opts.opacity,
        radius = r,
        border = opts.border,
        border_color = opts.border_color,
        border_opacity = opts.border_opacity,
        blur = opts.blur,
        clip = opts.clip,
    })
end

function JUI.draw_gradient(ass, ax, ay, bx, by, top_alpha, bot_alpha, vis)
    local peak = math.max(top_alpha, bot_alpha) * vis
    if peak <= 0.008 then return end
    local h = by - ay
    local sigma = math.min(72, math.max(2, math.floor(h * 0.28)))
    local pad = sigma * 3
    local solid = math.floor(h * 0.46)

    local r_ay, r_by
    if bot_alpha > top_alpha then
        r_ay, r_by = by - solid, by + pad
    else
        r_ay, r_by = ay - pad, ay + solid
    end
    JUI.draw_rect(ass, ax - pad, r_ay, bx + pad, r_by, {
        color = JUI.C.black, opacity = peak, blur = sigma,
    })
end

function JUI.draw_text(ass, x, y, align, text, opts)
    opts = opts or {}
    local opacity = opts.opacity or 1.0
    if opacity <= 0.005 then return end

    local size = (opts.size or 16) * (opts.raw_size and 1.0 or JUI.font_scale)
    local color = opts.color or JUI.C.white
    local bold = opts.bold and '\\b1' or '\\b0'
    local border = opts.border or 0
    local font = opts.font or JUI.font
    local shad = opts.shadow or 0

    local tags = string.format(
        '\\pos(%g,%g)\\rDefault\\an%d\\fn%s\\fs%g%s\\blur0\\bord%g\\shad%g\\q2\\1c&H%s&\\1a&H%X&',
        x, y, align, font, size, bold, border, shad, color, U.opacity_to_alpha(opacity)
    )
    if opts.clip then tags = tags .. opts.clip end

    ass:new_event()
    ass:append('{' .. tags .. '}' .. text)
end

function JUI.draw_icon(ass, kind, cx, cy, size, color, opacity)
    color = color or JUI.C.white
    opacity = opacity or 1.0
    if opacity <= 0.005 then return end
    local s = size / 2

    if kind == 'close' then
        JUI.draw_text(ass, cx, cy, 5, '✕', {size = size, bold = true, color = color, opacity = opacity, raw_size = true})
        return
    elseif kind == 'check' then
        JUI.draw_text(ass, cx, cy, 5, '✓', {size = size, bold = true, color = color, opacity = opacity, raw_size = true})
        return
    elseif kind == 'skip_fwd' then
        JUI.draw_text(ass, cx, cy, 5, '↻', {size = size * 1.15, bold = true, color = color, opacity = opacity, raw_size = true})
        return
    elseif kind == 'skip_back' then
        JUI.draw_text(ass, cx, cy, 5, '↺', {size = size * 1.15, bold = true, color = color, opacity = opacity, raw_size = true})
        return
    elseif kind == 'gear' then
        JUI.draw_text(ass, cx, cy, 5, '⚙', {size = size * 1.12, bold = false, color = color, opacity = opacity, raw_size = true})
        return
    elseif kind == 'caption' then
        local bw = s * 0.96
        local bh = s * 0.72
        JUI.draw_rect(ass, cx - bw, cy - bh, cx + bw, cy + bh, {
            color = color, opacity = 0.14 * opacity, radius = math.max(3, size * 0.18),
            border = math.max(1.2, size * 0.08), border_color = color, border_opacity = opacity,
        })
        JUI.draw_text(ass, cx, cy, 5, 'CC', {
            size = size * 0.48, bold = true, color = color, opacity = opacity, raw_size = true,
        })
        return
    end

    ass:new_event()
    ass:append(string.format('{\\pos(0,0)\\rDefault\\an7\\blur0\\bord0\\shad0\\1c&H%s&\\1a&H%X&}', color, U.opacity_to_alpha(opacity)))
    ass:draw_start()

    if kind == 'play' then
        ass:move_to(cx - s * 0.48, cy - s * 0.80)
        ass:line_to(cx + s * 0.82, cy)
        ass:line_to(cx - s * 0.48, cy + s * 0.80)
    elseif kind == 'pause' then
        local bw = s * 0.36
        local gap = s * 0.24
        ass:round_rect_cw(cx - gap - bw, cy - s * 0.76, cx - gap, cy + s * 0.76, bw * 0.35)
        ass:round_rect_cw(cx + gap, cy - s * 0.76, cx + gap + bw, cy + s * 0.76, bw * 0.35)
    elseif kind == 'prev' then
        ass:rect_cw(cx - s * 0.82, cy - s * 0.70, cx - s * 0.56, cy + s * 0.70)
        ass:move_to(cx + s * 0.78, cy - s * 0.70)
        ass:line_to(cx - s * 0.38, cy)
        ass:line_to(cx + s * 0.78, cy + s * 0.70)
    elseif kind == 'next' then
        ass:rect_cw(cx + s * 0.56, cy - s * 0.70, cx + s * 0.82, cy + s * 0.70)
        ass:move_to(cx - s * 0.78, cy - s * 0.70)
        ass:line_to(cx + s * 0.38, cy)
        ass:line_to(cx - s * 0.78, cy + s * 0.70)
    elseif kind == 'episodes' then
        local bh = math.max(2, s * 0.24)
        local r = bh / 2
        local dot_w = bh * 1.15
        local line_ax = cx - s * 0.35
        local line_bx = cx + s * 0.85
        local dot_ax = cx - s * 0.85
        for _, oy in ipairs({-s * 0.58, 0, s * 0.58}) do
            ass:round_rect_cw(dot_ax, cy + oy - r, dot_ax + dot_w, cy + oy + r, r)
            ass:round_rect_cw(line_ax, cy + oy - r, line_bx, cy + oy + r, r)
        end
    elseif kind == 'audio_waves' then
        local w = math.max(2, s * 0.22)
        local g = s * 0.38
        ass:round_rect_cw(cx - g * 2 - w/2, cy - s * 0.40, cx - g * 2 + w/2, cy + s * 0.40, w/2)
        ass:round_rect_cw(cx - g - w/2,     cy - s * 0.82, cx - g + w/2,     cy + s * 0.82, w/2)
        ass:round_rect_cw(cx - w/2,         cy - s * 0.58, cx + w/2,         cy + s * 0.58, w/2)
        ass:round_rect_cw(cx + g - w/2,     cy - s * 0.90, cx + g + w/2,     cy + s * 0.90, w/2)
        ass:round_rect_cw(cx + g * 2 - w/2, cy - s * 0.44, cx + g * 2 + w/2, cy + s * 0.44, w/2)
    elseif kind == 'fullscreen' then
        local t = math.max(2, s * 0.20)
        local l = s * 0.54
        ass:rect_cw(cx - s, cy - s, cx - s + l, cy - s + t)
        ass:rect_cw(cx - s, cy - s, cx - s + t, cy - s + l)
        ass:rect_cw(cx + s - l, cy - s, cx + s, cy - s + t)
        ass:rect_cw(cx + s - t, cy - s, cx + s, cy - s + l)
        ass:rect_cw(cx - s, cy + s - t, cx - s + l, cy + s)
        ass:rect_cw(cx - s, cy + s - l, cx - s + t, cy + s)
        ass:rect_cw(cx + s - l, cy + s - t, cx + s, cy + s)
        ass:rect_cw(cx + s - t, cy + s - l, cx + s, cy + s)
    elseif kind == 'link' then
        local t = math.max(1.8, s * 0.19)
        local r = s * 0.34
        -- Two interlocking rounded chain links tilted diagonally
        ass:rect_cw(cx - s * 0.85, cy - t * 0.5, cx - s * 0.05, cy + t * 0.5)
        ass:rect_cw(cx + s * 0.05, cy - t * 0.5, cx + s * 0.85, cy + t * 0.5)
        ass:rect_cw(cx - s * 0.85, cy - r, cx - s * 0.85 + t, cy + r)
        ass:rect_cw(cx + s * 0.85 - t, cy - r, cx + s * 0.85, cy + r)
        ass:rect_cw(cx - s * 0.85, cy - r, cx - s * 0.18, cy - r + t)
        ass:rect_cw(cx - s * 0.85, cy + r - t, cx - s * 0.18, cy + r)
        ass:rect_cw(cx + s * 0.18, cy - r, cx + s * 0.85, cy - r + t)
        ass:rect_cw(cx + s * 0.18, cy + r - t, cx + s * 0.85, cy + r)
        ass:rect_cw(cx - s * 0.38, cy - t * 0.5, cx + s * 0.38, cy + t * 0.5)
    elseif kind == 'fullscreen_exit' then
        local t = math.max(2, s * 0.20)
        local l = s * 0.54
        local o = s * 0.36
        -- top-left corner pointing inward
        ass:rect_cw(cx - o - l, cy - o - t, cx - o, cy - o)
        ass:rect_cw(cx - o - t, cy - o - l, cx - o, cy - o)
        -- top-right corner pointing inward
        ass:rect_cw(cx + o, cy - o - t, cx + o + l, cy - o)
        ass:rect_cw(cx + o, cy - o - l, cx + o + t, cy - o)
        -- bottom-left corner pointing inward
        ass:rect_cw(cx - o - l, cy + o, cx - o, cy + o + t)
        ass:rect_cw(cx - o - t, cy + o, cx - o, cy + o + l)
        -- bottom-right corner pointing inward
        ass:rect_cw(cx + o, cy + o, cx + o + l, cy + o + t)
        ass:rect_cw(cx + o, cy + o, cx + o + t, cy + o + l)
    elseif kind == 'volume' or kind == 'mute' then
        ass:move_to(cx - s * 0.75, cy - s * 0.32)
        ass:line_to(cx - s * 0.35, cy - s * 0.32)
        ass:line_to(cx + s * 0.08, cy - s * 0.76)
        ass:line_to(cx + s * 0.08, cy + s * 0.76)
        ass:line_to(cx - s * 0.35, cy + s * 0.32)
        ass:line_to(cx - s * 0.75, cy + s * 0.32)
        if kind == 'volume' then
            ass:rect_cw(cx + s * 0.30, cy - s * 0.32, cx + s * 0.44, cy + s * 0.32)
            ass:rect_cw(cx + s * 0.58, cy - s * 0.62, cx + s * 0.72, cy + s * 0.62)
        else
            ass:rect_cw(cx + s * 0.32, cy - s * 0.11, cx + s * 0.82, cy + s * 0.11)
        end
    end

    ass:draw_stop()
end

return JUI
