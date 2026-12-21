local utils = require('mp.utils')

local M = {}

local video_exts = {
    mkv = true, mp4 = true, avi = true, webm = true, mov = true,
    flv = true, wmv = true, m4v = true, mpg = true, mpeg = true, ts = true
}

local sub_exts = {
    srt = true, ass = true, ssa = true, vtt = true, sub = true, sup = true
}

local shader_exts = {
    glsl = true, hook = true
}

function M.round(num)
    return math.floor(num + 0.5)
end

function M.clamp(min, val, max)
    return math.max(min, math.min(val, max))
end

function M.trim(str)
    if not str then return "" end
    return str:match('^%s*(.-)%s*$')
end

function M.url_decode(str)
    if not str or str == "" then return "" end
    return (tostring(str):gsub('%%(%x%x)', function(h)
        return string.char(tonumber(h, 16))
    end))
end

function M.opacity_to_alpha(opacity)
    return 255 - math.ceil(255 * M.clamp(0, opacity, 1))
end

function M.ass_escape(str)
    if not str then return "" end
    str = tostring(str)
    str = str:gsub('\\', '\\\239\187\191')
    str = str:gsub('{', '\\{')
    str = str:gsub('}', '\\}')
    str = str:gsub('\n', '\239\187\191\\N')
    str = str:gsub('\\N ', '\\N\\h')
    str = str:gsub('^ ', '\\h')
    return str
end

function M.has_arabic(str)
    if not str then return false end
    local i = 1
    while i <= #str do
        local b = str:byte(i)
        if b == 216 or b == 217 or b == 218 or b == 219 then
            return true
        end
        i = i + 1
    end
    return false
end

function M.format_time(seconds)
    if not seconds or seconds < 0 then seconds = 0 end
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = math.floor(seconds % 60)
    if h > 0 then
        return string.format("%02d:%02d:%02d", h, m, s)
    else
        return string.format("%02d:%02d", m, s)
    end
end

function M.in_rect(x, y, rect)
    if not rect then return false end
    return x >= rect.ax and x <= rect.bx and y >= rect.ay and y <= rect.by
end

function M.split_path(path)
    if not path then return nil, nil end
    local dir, file = utils.split_path(path)
    return dir, file
end

local function is_season_dir(name)
    if not name then return false end
    local low = M.trim(name):lower()
    return low:match("^season%s*%d+$") ~= nil
        or low:match("^s%d+$") ~= nil
        or low:match("^specials?$") ~= nil
        or low:match("^ova$") ~= nil
end

function M.infer_series_from_path(path)
    if not path or path == "" or path:find("://") then return nil end
    local clean = path:gsub("[/\\]+$", "")
    local parent_dir = clean:match("^(.+)[/\\][^/\\]+$")
    if not parent_dir then return nil end
    local folder_name = parent_dir:match("([^/\\]+)$")
    if is_season_dir(folder_name) then
        local grand_parent = parent_dir:match("^(.+)[/\\][^/\\]+$")
        local grand_name = grand_parent and grand_parent:match("([^/\\]+)$")
        if grand_name and grand_name ~= "" then
            folder_name = grand_name
        end
    end
    return folder_name
end

function M.clean_release_filename(raw)
    if not raw or raw == "" then return "", nil, nil end
    local s = raw
    local ext = s:match("%.([^%.]+)$")
    if ext and video_exts[ext:lower()] then
        s = s:sub(1, -(#ext + 2))
    end

    -- 1. Extract S01E02 / 1x02 if present
    local se_s, se_e = s:match("[Ss](%d+)[%s%._%-]*[Ee](%d+%.?%d*)")
    if not se_e then
        se_s, se_e = s:match("(%d+)[xX](%d+%.?%d*)")
    end

    -- 2. Strip leading fansub group tag [Group] and any [CRC32] / [1080p] brackets
    local leading_group = s:match("^%s*%[[^%]]+%]%s*(.+)$")
    if leading_group then s = leading_group end
    s = s:gsub("%[[^%]]*%]", " "):gsub("%([^%)]*%)", " ")

    -- 3. Replace dots/underscores with spaces (preserve .5 decimal episodes)
    s = s:gsub("(%d)%.5", "%1_HALF_EP_")
    s = s:gsub("[%.%_]+", " ")
    s = s:gsub("_HALF_EP_", ".5")

    -- 4. Strip common resolution/codec tags
    for _, pat in ipairs({
        "%f[%w]%d%d%d+p%f[%W]", "%f[%w]4[kK]%f[%W]", "%f[%w][xXhH]26[45]%f[%W]",
        "%f[%w][hH][eE][vV][cC]%f[%W]", "%f[%w][aA][vV]1%f[%W]", "%f[%w][aA][vV][cC]%f[%W]",
        "%f[%w]10%s*[bB][iI][tT]%f[%W]", "%f[%w]8%s*[bB][iI][tT]%f[%W]",
        "%f[%w][wW][eE][bB]%s*[dD][lL]%f[%W]", "%f[%w][wW][eE][bB][rR][iI][pP]%f[%W]",
        "%f[%w][bB][dD][rR][iI][pP]%f[%W]", "%f[%w][bB][lL][uU][rR][aA][yY]%f[%W]",
        "%f[%w][aA][aA][cC]%d*%f[%W]", "%f[%w][fF][lL][aA][cC]%f[%W]", "%f[%w][eE]?[aA][cC]3%f[%W]",
        "%f[%w][hH][dD][rR]%d*%+?%f[%W]", "%f[%w][dD][uU][aA][lL]%s*[aA][uU][dD][iI][oO]%f[%W]",
        "%f[%w][eE][sS][uU][bB]s?%f[%W]"
    }) do
        s = s:gsub(pat, " ")
    end
    s = M.trim(s:gsub("%s+", " "))

    -- 5. Match "Show Name - 05 - Ep Title" or "Show Name - 05"
    local show_guess, ep_guess, rest_title = s:match("^(.-)%s+%-%s+(%d+%.?%d*)v?%d*%s+%-%s+(.+)$")
    if not ep_guess then
        show_guess, ep_guess = s:match("^(.-)%s+%-%s+(%d+%.?%d*)v?%d*$")
    end
    if not ep_guess and se_e then
        ep_guess = se_e
        local before_se, after_se = s:match("^(.-)%s*[Ss]%d+[%s%._%-]*[Ee]%d+%.?%d*v?%d*%s*%-?%s*(.*)$")
        if before_se and before_se ~= "" then show_guess = M.trim(before_se) end
        if after_se and after_se ~= "" then rest_title = M.trim(after_se) end
    end
    if not ep_guess then
        local b_show, b_ep, b_rest = s:match("^(.-)%s+[Ee][Pp]?%s*(%d+%.?%d*)v?%d*%s*%-?%s*(.*)$")
        if b_ep then
            show_guess = M.trim(b_show)
            ep_guess = b_ep
            rest_title = b_rest ~= "" and M.trim(b_rest) or nil
        end
    end

    if ep_guess then
        local num = tonumber(ep_guess)
        if num then
            ep_guess = (num == math.floor(num)) and tostring(math.floor(num)) or tostring(num)
        end
    end

    return rest_title or s, show_guess, ep_guess
end

local function extract_leading_ep_tag(str)
    if not str then return nil, str end
    local s = M.trim(str)

    -- S01E05 - Title or S01E05: Title or S01E05
    local _, ep, rest = s:match("^[Ss](%d+)[%s%._%-]*[Ee](%d+%.?%d*)v?%d*%s*[%-%:•%.]?%s*(.*)$")
    if ep then return ep, M.trim(rest) end

    -- 1x05 - Title
    _, ep, rest = s:match("^(%d+)[xX](%d+%.?%d*)v?%d*%s*[%-%:•%.]?%s*(.*)$")
    if ep then return ep, M.trim(rest) end

    -- EP 05 - Title / Episode 5: Title / E05 - Title
    ep, rest = s:match("^[Ee][Pp]?[iI]?[sS]?[oO]?[dD]?[eE]?%s*(%d+%.?%d*)v?%d*%s*[%-%:•%.]?%s*(.*)$")
    if ep then return ep, M.trim(rest) end

    -- 05. Title / 05 - Title / #05 Title
    ep, rest = s:match("^#?(%d+%.?%d*)v?%d*%s*[%-%:•%.]+%s*(.+)$")
    if ep then return ep, M.trim(rest) end

    return nil, s
end

local function format_ep_num_clean(ep_raw)
    if not ep_raw or ep_raw == "" then return nil end
    local n = tonumber(ep_raw)
    if n then
        if n == math.floor(n) then return tostring(math.floor(n)) end
        return tostring(n)
    end
    return tostring(ep_raw):gsub("^0+", "")
end

function M.parse_media_metadata(raw_title, file_path, current_ep_index, total_episodes)
    raw_title = M.trim(raw_title or "")
    local folder_series = M.infer_series_from_path(file_path)
    local _, filename = M.split_path(file_path or "")
    local clean_fn_title, fn_show, fn_ep = M.clean_release_filename(filename or raw_title)

    local show_name = nil
    local ep_num = nil
    local ep_title = raw_title

    -- Split by " • " or " - " if media-title was formatted by Jellyfin / M3U8 EXTINF
    local p1, p2, p3 = raw_title:match("^(.-)%s+•%s+(.-)%s+•%s+(.+)$")
    if p1 then
        show_name = M.trim(p1)
        local e_tag, rem = extract_leading_ep_tag(p2)
        if e_tag then
            ep_num = e_tag
            ep_title = M.trim(p3)
        else
            ep_title = M.trim(p2 .. " • " .. p3)
        end
    else
        local a, b = raw_title:match("^(.-)%s+•%s+(.+)$")
        if not a then
            a, b = raw_title:match("^(.-)%s+%-%s+(.+)$")
        end
        if a and b then
            local e_from_a, rem_a = extract_leading_ep_tag(a)
            local e_from_b, rem_b = extract_leading_ep_tag(b)
            if e_from_a and rem_a == "" then
                -- Pattern: "EP 05 - Episode Title" or "05 - Episode Title"
                ep_num = e_from_a
                ep_title = rem_b ~= "" and rem_b or b
            elseif e_from_b then
                -- Pattern: "Series Name - S01E05 - Episode Title" or "Series Name - EP 05"
                show_name = M.trim(a)
                ep_num = e_from_b
                ep_title = rem_b ~= "" and rem_b or ""
            else
                show_name = M.trim(a)
                ep_title = M.trim(b)
            end
        else
            local e_only, rem_only = extract_leading_ep_tag(raw_title)
            if e_only then
                ep_num = e_only
                ep_title = rem_only
            end
        end
    end

    -- Check if ep_title still has a leading "EP X - " or "S01E05 - "
    local extra_ep, cleaned_sub = extract_leading_ep_tag(ep_title)
    if extra_ep then
        if not ep_num then ep_num = extra_ep end
        ep_title = cleaned_sub
    end

    -- If raw_title was just a raw filename (e.g. "[SubsPlease] Show - 05 (1080p).mkv"), use cleaned filename parts
    if raw_title == filename or raw_title == (filename and filename:gsub("%.[^%.]+$", "")) then
        if fn_show and fn_show ~= "" then show_name = fn_show end
        if fn_ep and not ep_num then ep_num = fn_ep end
        if clean_fn_title and clean_fn_title ~= "" then
            local _, rem_fn = extract_leading_ep_tag(clean_fn_title)
            ep_title = (rem_fn and rem_fn ~= "") and rem_fn or clean_fn_title
        end
    end

    if not show_name or show_name == "" then
        show_name = fn_show or folder_series
    end
    if not ep_num then
        -- لا نضع رقم حلقة افتراضي من ترتيب المجلد إلا إذا وُجدت حلقات متعددة حقيقية ولهذا الملف رقم أو عنوان حلقة
        local has_ep_hint = (fn_ep ~= nil) or (raw_title:find("•") ~= nil) or (raw_title:match("[Ee][Pp]?%s*%d+") ~= nil)
        if has_ep_hint and total_episodes and total_episodes > 1 and current_ep_index and current_ep_index > 0 then
            ep_num = fn_ep or tostring(current_ep_index)
        end
    end
    ep_num = format_ep_num_clean(ep_num)

    -- Strip redundant show_name prefix from ep_title if still present
    if show_name and show_name ~= "" and ep_title:lower():sub(1, #show_name) == show_name:lower() then
        local tail = M.trim(ep_title:sub(#show_name + 1):gsub("^[%s%-%:•%.]+", ""))
        local tail_ep, tail_rem = extract_leading_ep_tag(tail)
        if tail_ep then
            if not ep_num then ep_num = format_ep_num_clean(tail_ep) end
            ep_title = tail_rem
        elseif tail ~= "" then
            ep_title = tail
        end
    end

    if not ep_title or ep_title == "" or ep_title:match("^%d+$") then
        ep_title = ep_num and ("Episode " .. ep_num) or (raw_title ~= "" and raw_title or "Playing")
    end

    local header_line = nil
    if show_name and show_name ~= "" and ep_num then
        header_line = show_name .. " • EP " .. ep_num
    elseif show_name and show_name ~= "" then
        header_line = show_name
    elseif ep_num then
        header_line = "EP " .. ep_num
    end

    return header_line, ep_title, ep_num, show_name
end

function M.clean_drawer_episode_title(raw_title, idx, show_name)
    if not raw_title or raw_title == "" then
        return "Episode " .. tostring(idx)
    end
    local s = M.trim(raw_title)
    -- Only strip known video extensions (never strip dots inside titles like "Dr. Stone" or "No. 1")
    local ext = s:match("%.([^%.]+)$")
    if ext and video_exts[ext:lower()] then
        s = M.trim(s:sub(1, -(#ext + 2)))
    end

    -- Fast-path: Exact canonical M3U8 EXTINF format "Series Name • EP X • Episode Title"
    local p1, p2, p3 = s:match("^(.-)%s+•%s+(.-)%s+•%s+(.+)$")
    if p3 and M.trim(p3) ~= "" then
        return M.trim(p3)
    end

    -- 2-part EXTINF format: "EP X • Episode Title" or "Series Name • Episode Title"
    local a, b = s:match("^(.-)%s+•%s+(.+)$")
    if a and b then
        local b_trim = M.trim(b)
        local e_b, rem_b = extract_leading_ep_tag(b_trim)
        if e_b then
            if rem_b and rem_b ~= "" then return rem_b end
            return "Episode " .. (format_ep_num_clean(e_b) or tostring(idx))
        end
        if b_trim ~= "" then
            return b_trim
        end
    end

    -- If it looks like a release filename or "Show Name - 05 - Title", clean it first
    if s:find("%[") or s:find("%d%d%d+p") or s:find("_") or s:find("%s+%-%s+%d+") then
        local c_title, c_show, c_ep = M.clean_release_filename(s)
        if c_title and c_title ~= "" and c_title ~= s then
            s = c_title
            if not show_name and c_show then show_name = c_show end
        elseif c_ep then
            return "Episode " .. c_ep
        end
    end

    -- Strip leading show name if present
    if show_name and show_name ~= "" then
        local low_s = s:lower()
        local low_show = show_name:lower()
        if low_s:sub(1, #low_show) == low_show then
            s = M.trim(s:sub(#low_show + 1))
            s = M.trim(s:gsub("^•%s*", ""):gsub("^[%-%:%.]+%s*", ""))
        end
    end

    -- Strip any leading episode numbers ("01 - ", "1. ", "EP 1 - ", "S01E01 - ")
    local ep_tag, rem = extract_leading_ep_tag(s)
    if ep_tag then
        s = rem
    end

    local num_only = s:match("^0*(%d+)$")
    if num_only then
        s = ""
    end

    s = M.trim(s:gsub("^•%s*", ""):gsub("^[%-%:%.]+%s*", ""))
    if s == "" then
        local ep_clean = format_ep_num_clean(ep_tag) or tostring(idx)
        return "Episode " .. ep_clean
    end
    return s
end

function M.get_ext(filename)
    if not filename then return nil end
    local ext = filename:match("%.([^%.]+)$")
    return ext and ext:lower() or nil
end

function M.is_video_file(filename)
    local ext = M.get_ext(filename)
    return ext and video_exts[ext] == true
end

function M.is_sub_file(filename)
    local ext = M.get_ext(filename)
    return ext and sub_exts[ext] == true
end

function M.is_shader_file(filename)
    local ext = M.get_ext(filename)
    return ext and shader_exts[ext] == true
end

local function padnum(n, d)
    return #d > 0 and ('%03d%s%.12f'):format(#n, n, tonumber(d) / (10 ^ #d))
        or ('%03d%s'):format(#n, n)
end

function M.natsort(strings)
    local tuples = {}
    for i, f in ipairs(strings) do
        tuples[i] = {f:lower():gsub('0*(%d+)%.?(%d*)', padnum), f}
    end
    table.sort(tuples, function(a, b)
        return a[1] == b[1] and #b[2] < #a[2] or a[1] < b[1]
    end)
    for i, tuple in ipairs(tuples) do strings[i] = tuple[2] end
    return strings
end

function M.get_adjacent_videos(current_path)
    if not current_path or current_path:find("://") then return {}, 0 end
    local dir, current_file = utils.split_path(current_path)
    if not dir then return {}, 0 end

    local items = utils.readdir(dir, "files")
    if not items then return {}, 0 end

    local videos = {}
    for _, item in ipairs(items) do
        if item:sub(1, 1) ~= "." and M.is_video_file(item) then
            videos[#videos + 1] = item
        end
    end

    M.natsort(videos)

    local full_list = {}
    local cur_idx = 0
    for i, v in ipairs(videos) do
        local full_p = utils.join_path(dir, v)
        full_list[#full_list + 1] = {
            filename = full_p,
            title = v:gsub("%.[^%.]+$", ""),
            current = (v == current_file),
            index = i
        }
        if v == current_file then
            cur_idx = i
        end
    end
    return full_list, cur_idx
end

function M.list_sub_files(dir)
    if not dir then return {}, {} end
    local items = utils.readdir(dir, "all")
    if not items then return {}, {} end

    local dirs, subs = {}, {}
    for _, item in ipairs(items) do
        if item ~= "." and item ~= ".." and item:sub(1, 1) ~= "." then
            local full = utils.join_path(dir, item)
            local info = utils.file_info(full)
            if info then
                if info.is_dir then
                    dirs[#dirs + 1] = item
                elseif info.is_file and M.is_sub_file(item) then
                    subs[#subs + 1] = item
                end
            end
        end
    end
    M.natsort(dirs)
    M.natsort(subs)
    return dirs, subs
end

function M.list_shader_files(dir)
    if not dir then return {}, {} end
    local items = utils.readdir(dir, "all")
    if not items then return {}, {} end

    local dirs, shaders = {}, {}
    for _, item in ipairs(items) do
        if item ~= "." and item ~= ".." and item:sub(1, 1) ~= "." then
            local full = utils.join_path(dir, item)
            local info = utils.file_info(full)
            if info then
                if info.is_dir then
                    dirs[#dirs + 1] = item
                elseif info.is_file and M.is_shader_file(item) then
                    shaders[#shaders + 1] = item
                end
            end
        end
    end
    M.natsort(dirs)
    M.natsort(shaders)
    return dirs, shaders
end

function M.list_dirs_only(dir)
    if not dir then return {} end
    local items = utils.readdir(dir, "dirs")
    if not items then return {} end
    local dirs = {}
    for _, item in ipairs(items) do
        if item ~= "." and item ~= ".." and item:sub(1, 1) ~= "." then
            dirs[#dirs + 1] = item
        end
    end
    M.natsort(dirs)
    return dirs
end

function M.get_shaders_dir(custom_dir)
    if custom_dir and custom_dir ~= '' then
        return custom_dir
    end
    return mp.command_native({'expand-path', '~~/shaders'})
end

function M.install_shader_file(src_path, custom_dir)
    local sdir = M.get_shaders_dir(custom_dir)
    if not sdir or not src_path then return nil end
    local _, fname = utils.split_path(src_path)
    if not fname or fname == '' then return nil end

    -- Ensure shaders directory exists safely
    if not utils.file_info(sdir) then
        mp.command_native({name = 'subprocess', args = {'mkdir', '-p', sdir}, playback_only = false})
    end

    local dst_path = utils.join_path(sdir, fname)
    if src_path ~= dst_path then
        local fin = io.open(src_path, 'rb')
        if not fin then return nil end
        local data = fin:read('*a')
        fin:close()
        local fout = io.open(dst_path, 'wb')
        if not fout then return nil end
        fout:write(data)
        fout:close()
    end
    return dst_path, fname
end

-- Bidirectional English <-> Arabic Keyboard Layout Mapping
local en_to_ar = {
    ['q'] = 'ض', ['w'] = 'ص', ['e'] = 'ث', ['r'] = 'ق', ['t'] = 'ف',
    ['y'] = 'غ', ['u'] = 'ع', ['i'] = 'ه', ['o'] = 'خ', ['p'] = 'ح',
    ['['] = 'ج', [']'] = 'د', ['a'] = 'ش', ['s'] = 'س', ['d'] = 'ي',
    ['f'] = 'ب', ['g'] = 'ل', ['h'] = 'ا', ['j'] = 'ت', ['k'] = 'ن',
    ['l'] = 'م', [';'] = 'ك', ["'"] = 'ط', ['z'] = 'ئ', ['x'] = 'ء',
    ['c'] = 'ؤ', ['v'] = 'ر', ['b'] = 'لا', ['n'] = 'ى', ['m'] = 'ة',
    [','] = 'و', ['.'] = 'ز', ['/'] = 'ظ', ['`'] = 'ذ',
    ['Q'] = 'َ', ['W'] = 'ً', ['E'] = 'ُ', ['R'] = 'ٌ',
    ['A'] = 'ِ', ['S'] = 'ٍ', ['Z'] = '~', ['X'] = 'ْ',
}

local ar_to_en = {}
for k, v in pairs(en_to_ar) do
    ar_to_en[v] = k
end

function M.get_bilingual_pair(key)
    if not key or key == "" then return nil, nil end
    local prefix, base = key:match("^(.+%+)(.+)$")
    if not prefix then
        prefix = ""
        base = key
    end
    if en_to_ar[base] then
        return prefix .. base, prefix .. en_to_ar[base]
    elseif ar_to_en[base] then
        return prefix .. ar_to_en[base], prefix .. base
    end
    return key, nil
end

function M.normalize_key(key)
    local en, _ = M.get_bilingual_pair(key)
    return en or key
end

return M
