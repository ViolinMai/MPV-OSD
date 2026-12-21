local assdraw = require('mp.assdraw')
local U = require('lib/utils')

local UI = {}
UI.font = 'SF Pro Display'
UI.font_ar = 'SF Arabic'

local width_cache = {}
local width_cache_count = 0

function UI.new_ass()
    return assdraw.ass_new()
end

function UI.estimate_text_width(text, size, bold)
    if not text or text == "" then return 0 end
    local str = tostring(text)
    local cache_key = str .. "_" .. tostring(size) .. (bold and "_b" or "")
    local cached = width_cache[cache_key]
    if cached then return cached end

    local char_count = 0
    local i = 1
    while i <= #str do
        local b = str:byte(i)
        if b < 128 then
            char_count = char_count + 0.52
            i = i + 1
        elseif b < 224 then
            char_count = char_count + 0.58
            i = i + 2
        elseif b < 240 then
            char_count = char_count + 0.85
            i = i + 3
        else
            char_count = char_count + 0.95
            i = i + 4
        end
    end
    local w = math.ceil(char_count * size * (bold and 1.06 or 1.0))
    if width_cache_count > 600 then
        width_cache = {}
        width_cache_count = 0
    end
    width_cache[cache_key] = w
    width_cache_count = width_cache_count + 1
    return w
end

function UI.draw_rect(ass, ax, ay, bx, by, opts)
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

    local color = opts.color or 'ffffff'
    local border_color = opts.border_color or 'ffffff'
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

function UI.draw_circle(ass, cx, cy, r, opts)
    opts = opts or {}
    UI.draw_rect(ass, cx - r, cy - r, cx + r, cy + r, {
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

-- تحكم بالتدرج (Dimming) بنعومة عالية وبدون ضغط على الأداء
UI.gradient = {
    reach = 0.46, -- نسبة الجزء الداكن الأساسي من البار
    soft  = 0.28, -- نعومة التلاشي التدريجي (موزونة مع سقّف أداء آمن للـ 2K/4K)
}

function UI.draw_gradient(ass, ax, ay, bx, by, top_alpha, bot_alpha, vis)
    local peak = math.max(top_alpha, bot_alpha) * vis
    if peak <= 0.008 then return end
    local h = by - ay
    -- سقف آمن للـ sigma يمنع تضخم الـ Gaussian Blur Kernel على دقات 2K/4K مع الحفاظ على نعومة التدرج
    local sigma = math.min(72, math.max(2, math.floor(h * UI.gradient.soft)))
    local pad = sigma * 3
    local solid = math.floor(h * UI.gradient.reach)

    local r_ay, r_by
    if bot_alpha > top_alpha then      -- البار السفلي
        r_ay, r_by = by - solid, by + pad
    else                               -- البار العلوي
        r_ay, r_by = ay - pad, ay + solid
    end
    UI.draw_rect(ass, ax - pad, r_ay, bx + pad, r_by, {
        color = '000000', opacity = peak, blur = sigma,
    })
end

function UI.draw_text(ass, x, y, align, text, opts)
    opts = opts or {}
    local opacity = opts.opacity or 1.0
    if opacity <= 0.005 then return end

    local size = opts.size or 16
    local color = opts.color or 'ffffff'
    local bold = opts.bold and '\\b1' or '\\b0'
    local border = opts.border or 0
    local font = opts.font or (U.has_arabic(text) and UI.font_ar or UI.font)

    local tags = string.format(
        '\\pos(%g,%g)\\rDefault\\an%d\\fn%s\\fs%g%s\\blur0\\bord%g\\shad0\\q2\\1c&H%s&\\1a&H%X&',
        x, y, align, font, size, bold, border, color, U.opacity_to_alpha(opacity)
    )
    if opts.clip then
        tags = tags .. opts.clip
    end

    ass:new_event()
    ass:append('{' .. tags .. '}' .. text)
end

function UI.draw_icon(ass, kind, cx, cy, size, color, opacity)
    color = color or 'ffffff'
    opacity = opacity or 1.0
    if opacity <= 0.005 then return end
    local s = size / 2

    if kind == 'close' then
        UI.draw_text(ass, cx, cy, 5, "✕", {size = size, bold = true, color = color, opacity = opacity})
        return
    elseif kind == 'caption' then
        UI.draw_rect(ass, cx - s * 0.95, cy - s * 0.72, cx + s * 0.95, cy + s * 0.72, {
            color = color, opacity = opacity, radius = 3.5
        })
        UI.draw_text(ass, cx, cy, 5, "CC", {
            size = size * 0.56, bold = true, color = '12100E', opacity = opacity
        })
        return
    end

    ass:new_event()
    ass:append(string.format('{\\pos(0,0)\\rDefault\\an7\\blur0\\bord0\\shad0\\1c&H%s&\\1a&H%X&}', color, U.opacity_to_alpha(opacity)))
    ass:draw_start()

    if kind == 'play' then
        ass:move_to(cx - s * 0.60, cy - s * 0.85)
        ass:line_to(cx + s * 0.85, cy)
        ass:line_to(cx - s * 0.60, cy + s * 0.85)
    elseif kind == 'pause' then
        local bw = s * 0.42
        local gap = s * 0.28
        ass:rect_cw(cx - gap - bw, cy - s * 0.82, cx - gap, cy + s * 0.82)
        ass:rect_cw(cx + gap, cy - s * 0.82, cx + gap + bw, cy + s * 0.82)
    elseif kind == 'prev' then
        ass:rect_cw(cx - s * 0.85, cy - s * 0.75, cx - s * 0.55, cy + s * 0.75)
        ass:move_to(cx + s * 0.80, cy - s * 0.75)
        ass:line_to(cx - s * 0.40, cy)
        ass:line_to(cx + s * 0.80, cy + s * 0.75)
    elseif kind == 'next' then
        ass:rect_cw(cx + s * 0.55, cy - s * 0.75, cx + s * 0.85, cy + s * 0.75)
        ass:move_to(cx - s * 0.80, cy - s * 0.75)
        ass:line_to(cx + s * 0.40, cy)
        ass:line_to(cx - s * 0.80, cy + s * 0.75)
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
        ass:round_rect_cw(cx - g - w/2,     cy - s * 0.85, cx - g + w/2,     cy + s * 0.85, w/2)
        ass:round_rect_cw(cx - w/2,         cy - s * 0.60, cx + w/2,         cy + s * 0.60, w/2)
        ass:round_rect_cw(cx + g - w/2,     cy - s * 0.95, cx + g + w/2,     cy + s * 0.95, w/2)
        ass:round_rect_cw(cx + g * 2 - w/2, cy - s * 0.45, cx + g * 2 + w/2, cy + s * 0.45, w/2)
    elseif kind == 'dots' then
        local r = s * 0.22
        local g = s * 0.65
        ass:round_rect_cw(cx - g - r, cy - r, cx - g + r, cy + r, r)
        ass:round_rect_cw(cx - r,     cy - r, cx + r,     cy + r, r)
        ass:round_rect_cw(cx + g - r, cy - r, cx + g + r, cy + r, r)
    elseif kind == 'fullscreen' then
        local t = math.max(2, s * 0.22)
        local l = s * 0.55
        ass:rect_cw(cx - s, cy - s, cx - s + l, cy - s + t)
        ass:rect_cw(cx - s, cy - s, cx - s + t, cy - s + l)
        ass:rect_cw(cx + s - l, cy - s, cx + s, cy - s + t)
        ass:rect_cw(cx + s - t, cy - s, cx + s, cy - s + l)
        ass:rect_cw(cx - s, cy + s - t, cx - s + l, cy + s)
        ass:rect_cw(cx - s, cy + s - l, cx - s + t, cy + s)
        ass:rect_cw(cx + s - l, cy + s - t, cx + s, cy + s)
        ass:rect_cw(cx + s - t, cy + s - l, cx + s, cy + s)
    elseif kind == 'fullscreen_exit' then
        local t = math.max(2, s * 0.22)
        local l = s * 0.55
        local o = s * 0.36
        ass:rect_cw(cx - o - l, cy - o - t, cx - o, cy - o)
        ass:rect_cw(cx - o - t, cy - o - l, cx - o, cy - o)
        ass:rect_cw(cx + o, cy - o - t, cx + o + l, cy - o)
        ass:rect_cw(cx + o, cy - o - l, cx + o + t, cy - o)
        ass:rect_cw(cx - o - l, cy + o, cx - o, cy + o + t)
        ass:rect_cw(cx - o - t, cy + o, cx - o, cy + o + l)
        ass:rect_cw(cx + o, cy + o, cx + o + l, cy + o + t)
        ass:rect_cw(cx + o, cy + o, cx + o + t, cy + o + l)
    elseif kind == 'volume' or kind == 'mute' then
        ass:move_to(cx - s * 0.75, cy - s * 0.35)
        ass:line_to(cx - s * 0.35, cy - s * 0.35)
        ass:line_to(cx + s * 0.10, cy - s * 0.80)
        ass:line_to(cx + s * 0.10, cy + s * 0.80)
        ass:line_to(cx - s * 0.35, cy + s * 0.35)
        ass:line_to(cx - s * 0.75, cy + s * 0.35)
        if kind == 'volume' then
            ass:rect_cw(cx + s * 0.32, cy - s * 0.35, cx + s * 0.46, cy + s * 0.35)
            ass:rect_cw(cx + s * 0.62, cy - s * 0.65, cx + s * 0.76, cy + s * 0.65)
        else
            ass:rect_cw(cx + s * 0.35, cy - s * 0.12, cx + s * 0.85, cy + s * 0.12)
        end
    end

    ass:draw_stop()
end

return UI
