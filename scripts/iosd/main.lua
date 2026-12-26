-- Custom Modular iOS/Infuse-Style OSD for mpv (High-Performance Edition)
mp.set_property('osc', 'no')
mp.set_property('osd-bar', 'no')
mp.set_property_number('osd-level', 0)

local utils = require('mp.utils')
local mp_options = require('mp.options')
local U = require('lib/utils')
local UI = require('lib/ass_ui')
local I18N = require('lib/i18n')
local TopBar = require('elements/top_bar')
local BottomBar = require('elements/bottom_bar')
local Menus = require('elements/menus')
local Drawer = require('elements/drawer')
local JOSD = require('josd/init')
local MPC = require('mpc/init')

local iosd_opts = {
    osd_style = 'iosd',
    osd_lang = 'ar',
    josd_font = 'Cairo',
    josd_sub_lift = true,
    from_find = false,
    standalone_episodes = false,
    force_standalone = false,
    after_playback = 'nothing',
    auto_hdr_swap = false,
    live_hdr_swap = false,
    standalone_hdr = false,
    hdr_swapped = false,
    sub_dir = '',
    shaders_dir = '',
    ss_dir = '',
    ss_format = 'png',
    ss_mode = 'subtitles',
    ss_png_comp = 7,
    ss_jpeg_qual = 90,
    ss_webp_qual = 90,
}
mp_options.read_options(iosd_opts, 'iosd')
JOSD.set_font(iosd_opts.josd_font)

local base_sub_margin_y = mp.get_property_number('sub-margin-y', 40)
local last_applied_sub_margin = base_sub_margin_y

local osd = mp.create_osd_overlay('ass-events')

local state = {
    width = 1280,
    height = 720,
    mouse_x = -1,
    mouse_y = -1,
    vis = 0.0,
    target_vis = 0.0,
    ui_scale = 1.0,
    pause = false,
    time = 0,
    duration = 0,
    speed = 1.0,
    volume = 100,
    volume_max = 150,
    mute = false,
    fullscreen = false,
    media_title = '',
    chapter_title = '',
    media_info = '',
    is_hdr = false,
    file_path = '',
    series_name = nil,
    use_playlist = false,
    episodes = {},
    current_ep_index = 0,
    chapters = {},
    tracks = {},
    skip_segments = {},
    active_skip_segment = nil,
    show_skip_pill = false,
    last_skipped_seg = nil,
    auto_skip = false,
    active_overlays = {},
    ep_thumbs = nil,
    find_series_name = nil,
    find_episodes = nil,
    current_find_ep = nil,
    thumbnail = nil,
    has_thumbnail = false,
    last_thumb_sec = nil,
    last_thumb_x = nil,
    hover_key = nil,
    slider_rect = nil,
    vol_rect = nil,
    drawer_open = false,
    drawer_vis = 0.0,
    drawer_scroll_y = 0,
    drawer_rect = nil,
    chapters_scroll_y = 0,
    chapters_rect = nil,
    sb_drag = nil,
    active_popup = nil,
    popup_anchor = nil,
    popup_rect = nil,
    popup_scroll_y = 0,
    sub_browser_dir = nil,
    shader_browser_dir = nil,
    shortcut_catalog = {},
    shortcuts_scroll_y = 0,
    capturing_shortcut = nil,
    shortcut_notice = nil,
    show_remaining_time = true,
    seeking = false,
    last_seek_pct = nil,
    vol_dragging = false,
    osd_style = (iosd_opts.osd_style == 'josd' or iosd_opts.osd_style == 'mpc') and iosd_opts.osd_style or 'iosd',
    osd_lang = (iosd_opts.osd_lang == 'en') and 'en' or 'ar',
    show_raw_names = false,
    sub_dir = iosd_opts.sub_dir or '',
    shaders_dir = iosd_opts.shaders_dir or '',
    ss_dir = iosd_opts.ss_dir or '',
    ss_format = iosd_opts.ss_format or 'png',
    ss_mode = iosd_opts.ss_mode or 'subtitles',
    ss_png_comp = tonumber(iosd_opts.ss_png_comp) or 7,
    ss_jpeg_qual = tonumber(iosd_opts.ss_jpeg_qual) or 90,
    ss_webp_qual = tonumber(iosd_opts.ss_webp_qual) or 90,
    dir_picker_path = nil,
    josd_sub_lift = iosd_opts.josd_sub_lift ~= false,
    josd_slider_expand = 0.0,
    josd_vol_expand = 0.0,
    sub_lift_vis = 0.0,
    -- Cache, Filters & Custom Toast State
    cache_time = 0,
    deband = mp.get_property_bool('deband', false),
    night_audio = false,
    custom_presets = {},
    toast_text = nil,
    toast_vis = 0.0,
    toast_target = 0.0,
    stream_quality = 'MAX',
    original_stream_url = nil,
    reloading_quality = false,
    idle = mp.get_property_bool('idle-active', false),
    stream_dialog_url = nil,
    stream_dialog_urls = nil,
    stream_dialog_vis = 0.0,
    stream_input_text = nil,
    stream_opening = false,
    stream_buffering = false,
    stream_loading = false,
    stream_spin_angle = 0,
    stream_history = {},
    active_stream_session = nil,
    pending_stream_resume = nil,
    stream_url_names = {},
    stream_ctx_item = nil,
    stream_ctx_prev_popup = nil,
    hold_speed_active = false,
    hold_speed_prev = nil,
    from_find = (iosd_opts.from_find == true),
    standalone_episodes = (iosd_opts.standalone_episodes == true),
    is_standalone_video = false,
    after_playback = (iosd_opts.after_playback == 'repeat' or iosd_opts.after_playback == 'exit_fs' or iosd_opts.after_playback == 'exit') and iosd_opts.after_playback or 'nothing',
    auto_hdr_swap = (iosd_opts.auto_hdr_swap == true),
    standalone_hdr = (iosd_opts.standalone_hdr == true),
    hdr_swapped = (iosd_opts.hdr_swapped == true),
    hdr_swapped_path = nil,
    hdr_dialog_target = nil,
    hdr_prompt_dismissed_path = nil,
    restarting_for_hdr = false,
}

local start_anim

local hitboxes = {}
local sb_hitboxes = {}
local actions = {}

local function sync_log(tag, msg)
    pcall(function()
        local home = os.getenv("HOME") or ""
        local xdg = os.getenv("XDG_CACHE_HOME")
        local log_p = (xdg and xdg ~= "" and (xdg .. "/find/find_mpv_sync.log")) or (home .. "/.cache/find/find_mpv_sync.log")
        local f = io.open(log_p, "a")
        if f then
            f:write(string.format("[%s] [MPV] [%s] %s\n", os.date("%H:%M:%S"), tostring(tag), tostring(msg)))
            f:close()
        end
    end)
end

local function load_find_thumbs_manifest()
    local ok, err = pcall(function()
        local opts = mp.get_property_native('script-opts') or {}
        local mpath = opts['iosd-thumbs_manifest']
        if not mpath or mpath == '' then return end
        local f = io.open(mpath, 'r')
        if not f then return end
        local raw = f:read('*a')
        f:close()
        if not raw or raw == '' then return end
        local data = utils.parse_json(raw)
        if type(data) == 'table' then
            state.ep_thumbs = {
                w = tonumber(data.w) or 120,
                h = tonumber(data.h) or 68,
                by_path = type(data.by_path) == 'table' and data.by_path or {},
                by_index = type(data.by_index) == 'table' and data.by_index or {},
            }
            if type(data.series_name) == 'string' and data.series_name ~= '' then
                state.find_series_name = data.series_name
            end
            if type(data.episodes) == 'table' and #data.episodes > 0 then
                state.find_episodes = data.episodes
            end
            sync_log("MANIFEST", string.format(
                "loaded=%s series=%s episodes=%d",
                tostring(mpath), tostring(state.find_series_name), state.find_episodes and #state.find_episodes or 0
            ))
        end
    end)
    if not ok and err then
        mp.msg.warn('load_find_thumbs_manifest failed: ' .. tostring(err))
    end
end

function actions.get_episode_thumb(ep, idx)
    local t = state.ep_thumbs
    if not t then return nil end
    if ep and ep.filename and t.by_path[ep.filename] then
        return t.by_path[ep.filename], t.w, t.h
    end
    if idx and t.by_index[tostring(idx)] then
        return t.by_index[tostring(idx)], t.w, t.h
    end
    return nil
end

function actions.set_overlay_thumb(oid, x, y, bgra_path, w, h, dw, dh, offset_bytes)
    if not bgra_path or bgra_path == '' or w <= 0 or h <= 0 or dw <= 0 or dh <= 0 then return end
    if not mp.get_property_native('vo-configured') then return end
    local finfo = utils.file_info(bgra_path)
    local off = math.floor(offset_bytes or 0)
    local need = off + (math.floor(w) * math.floor(h) * 4)
    if not finfo or finfo.size < need then return end

    local key = string.format('%d:%d:%s:%d:%d:%d:%d:%d', math.floor(x), math.floor(y), bgra_path, off, math.floor(w), math.floor(h), math.floor(dw), math.floor(dh))
    if state.active_overlays[oid] == key then return end
    state.active_overlays[oid] = key
    mp.command_native_async({
        'overlay-add', oid, math.floor(x), math.floor(y), bgra_path, off, 'bgra', math.floor(w), math.floor(h), math.floor(w) * 4, math.floor(dw), math.floor(dh)
    }, function() end)
end

function actions.clear_overlay_thumb(oid)
    if state.active_overlays[oid] ~= nil then
        state.active_overlays[oid] = nil
        mp.command_native_async({'overlay-remove', oid}, function() end)
    end
end

function actions.clear_overlay_range(start_id, end_id)
    for oid = start_id, end_id do
        actions.clear_overlay_thumb(oid)
    end
end

load_find_thumbs_manifest()

local function hover_key(x, y)
    for i = #hitboxes, 1, -1 do
        local r = hitboxes[i].rect
        if U.in_rect(x, y, r) then return r.ax .. ':' .. r.ay end
    end
end

function actions.register_hitbox(rect, on_click, on_right_click)
    hitboxes[#hitboxes + 1] = {rect = rect, on_click = on_click, on_right_click = on_right_click}
end

function actions.is_scrollbar_active(id, track_rect)
    if state.sb_drag and state.sb_drag.id == id then
        return true, true -- hovered, dragging
    end
    if not track_rect then return false, false end
    local pad = 10
    local hov = state.mouse_x >= (track_rect.ax - pad) and state.mouse_x <= (track_rect.bx + pad)
        and state.mouse_y >= track_rect.ay and state.mouse_y <= track_rect.by
    return hov, false
end

function actions.register_scrollbar(track_rect, thumb_rect, max_scroll, view_h, total_h, get_scroll, set_scroll, id)
    if not max_scroll or max_scroll <= 0 then return end
    local hit_track = {
        ax = track_rect.ax - 12,
        ay = track_rect.ay - 4,
        bx = track_rect.bx + 12,
        by = track_rect.by + 4,
    }
    sb_hitboxes[#sb_hitboxes + 1] = {
        id = id or tostring(track_rect.ax .. ':' .. track_rect.ay),
        rect = hit_track,
        track_ay = track_rect.ay,
        track_by = track_rect.by,
        thumb_ay = thumb_rect.ay,
        thumb_by = thumb_rect.by,
        max_scroll = max_scroll,
        set_scroll = set_scroll,
    }
end

local saved_win_drag = nil
local function set_drag_lock(locked)
    if locked then
        if saved_win_drag == nil then
            saved_win_drag = mp.get_property_bool('window-dragging', true)
        end
        mp.set_property_bool('window-dragging', false)
        mp.command_native({'enable-section', 'iosd_nodrag'})
    else
        mp.command_native({'disable-section', 'iosd_nodrag'})
        if saved_win_drag ~= nil then
            mp.set_property_bool('window-dragging', saved_win_drag)
            saved_win_drag = nil
        end
    end
end

local function update_scrollbar_drag()
    local d = state.sb_drag
    if not d then return end
    local new_pct = U.clamp(0, (state.mouse_y - d.track_ay - d.offset) / d.usable, 1)
    d.set_scroll(math.floor(new_pct * d.max_scroll + 0.5))
    actions.request_render()
end

-- ============================================================================
-- Episode Skipper Logic (Intro / Opening / Ending / Outro / Recap Detection)
-- ============================================================================
local skip_patterns = {
    {category = "Opening", patterns = {"^op$", "^op%s*%d*$", "opening", "intro", "أغنية البداية", "مقدمة", "オープニング"}},
    {category = "Ending",  patterns = {"^ed$", "^ed%s*%d*$", "ending", "outro", "credits", "أغنية النهاية", "خاتمة", "エンディング"}},
    {category = "Recap",   patterns = {"recap", "previously", "ملخص", "سابقا"}},
    {category = "Preview", patterns = {"preview", "next episode", "الحلقة القادمة", "次回予告"}},
}

local function match_skip_category(title)
    if not title or title == "" then return nil end
    local low = U.trim(title):lower()
    for _, grp in ipairs(skip_patterns) do
        for _, pat in ipairs(grp.patterns) do
            if low:find(pat) then
                return grp.category
            end
        end
    end
    return nil
end

local function is_short_video()
    local dur = state.duration or 0
    return dur > 0 and dur < 120
end

local function get_show_auto_skip_key(cur_path)
    if not cur_path or cur_path == "" or cur_path:find("://") then
        return (state.series_name and state.series_name ~= "") and ("show:" .. state.series_name:lower()) or nil
    end
    local clean = cur_path:gsub("[/\\]+$", "")
    local parent_dir = clean:match("^(.+)[/\\][^/\\]+$")
    if not parent_dir then return nil end
    local folder_name = (parent_dir:match("([^/\\]+)$") or ""):lower()
    if folder_name:match("^season%s*%d+$") or folder_name:match("^s%d+$") or folder_name:match("^specials?$") or folder_name:match("^ova$") then
        local grand = parent_dir:match("^(.+)[/\\][^/\\]+$")
        if grand and grand ~= "" then
            parent_dir = grand
        end
    end
    return parent_dir
end

local function load_auto_skip_store()
    local p = mp.command_native({"expand-path", "~~/iosd_auto_skip.json"})
    if not p then return {} end
    local f = io.open(p, "r")
    if not f then return {} end
    local raw = f:read("*a")
    f:close()
    local data = utils.parse_json(raw or "")
    return type(data) == "table" and data or {}
end

local function load_auto_skip_for_current_show()
    if state.is_standalone_video then
        state.auto_skip = false
        return
    end
    local key = get_show_auto_skip_key(state.file_path)
    if not key then
        state.auto_skip = false
        return
    end
    local store = load_auto_skip_store()
    state.auto_skip = store[key] == true
end

function actions.toggle_auto_skip_for_show()
    state.auto_skip = not state.auto_skip
    local key = get_show_auto_skip_key(state.file_path)
    if key then
        local store = load_auto_skip_store()
        store[key] = state.auto_skip
        local p = mp.command_native({"expand-path", "~~/iosd_auto_skip.json"})
        if p then
            local f = io.open(p, "w")
            if f then
                f:write(utils.format_json(store) or "{}")
                f:close()
            end
        end
    end
    actions.toast('⏭ ' .. I18N.t(state, 'toast_autoskip') .. ': ' .. (state.auto_skip and I18N.t(state, 'on') or I18N.t(state, 'disabled')), 2000)
    actions.request_render()
end

local function has_episodes_list()
    return (not state.is_standalone_video) and (state.episodes ~= nil) and (#state.episodes > 1)
end

local function has_prev_episode()
    return has_episodes_list() and (state.current_ep_index or 0) > 1
end

local function has_next_episode_item()
    return has_episodes_list() and (state.current_ep_index or 0) > 0 and state.current_ep_index < #state.episodes
end

local function has_next_episode()
    if is_short_video() then return false end
    return has_next_episode_item()
end

actions.has_episodes_list = has_episodes_list
actions.has_prev_episode = has_prev_episode
actions.has_next_episode = has_next_episode_item

local function rebuild_skip_segments()
    if state.is_standalone_video then
        state.skip_segments = {}
        state.active_skip_segment = nil
        state.show_skip_pill = false
        return
    end
    local segs = {}
    local chs = state.chapters or {}
    local dur = state.duration or 0
    for i, ch in ipairs(chs) do
        local cat = match_skip_category(ch.title)
        if cat and ch.time then
            local end_t = (chs[i + 1] and chs[i + 1].time) or dur
            if end_t > ch.time + 3 then
                segs[#segs + 1] = {
                    id = i,
                    category = cat,
                    title = ch.title,
                    start_time = ch.time,
                    end_time = end_t,
                    is_last_chapter = (i == #chs),
                }
            end
        end
    end
    state.skip_segments = segs
end

local skip_pill_timer = nil

local function check_skip_segment(pos)
    if state.is_standalone_video then
        local had = (state.active_skip_segment ~= nil) or state.show_skip_pill
        state.active_skip_segment = nil
        state.show_skip_pill = false
        return had
    end
    local found = nil
    local dur = state.duration or 0
    local can_next = has_next_episode()

    for _, seg in ipairs(state.skip_segments or {}) do
        if pos >= seg.start_time and pos < (seg.end_time - 1.0) then
            if seg.is_last_chapter and (seg.category == "Ending" or seg.category == "Preview") then
                if can_next then
                    found = {
                        id = seg.id,
                        category = seg.category,
                        title = seg.title,
                        start_time = seg.start_time,
                        end_time = seg.end_time,
                        is_last_chapter = true,
                        is_next_ep = true,
                    }
                elseif dur > 0 and seg.end_time < (dur - 5.0) then
                    found = seg
                else
                    break
                end
            else
                found = seg
            end
            break
        end
    end

    -- في آخر 30 ثانية من الفيديو: إظهار زر الحلقة التالية إذا لم يكن هناك segment نشط والمدة >= دقيقتين
    if not found and not is_short_video() and dur >= 120 and pos >= (dur - 30) and pos < dur and can_next then
        found = {
            id = "last_30s_next",
            category = "Next Episode",
            start_time = dur - 30,
            end_time = dur,
            is_next_ep = true,
        }
    end

    local prev = state.active_skip_segment
    local changed = (prev == nil and found ~= nil)
        or (prev ~= nil and found == nil)
        or (prev ~= nil and found ~= nil and (prev.id ~= found.id or prev.is_next_ep ~= found.is_next_ep))

    state.active_skip_segment = found

    if found and changed then
        state.show_skip_pill = true
        if skip_pill_timer then skip_pill_timer:kill() end
        skip_pill_timer = mp.add_timeout(10.0, function()
            state.show_skip_pill = false
            actions.request_render()
        end)
    elseif not found then
        state.show_skip_pill = false
        if skip_pill_timer then skip_pill_timer:kill() end
    end

    if found and state.auto_skip and state.last_skipped_seg ~= found.id then
        if found.is_next_ep then
            if found.id ~= "last_30s_next" then
                state.last_skipped_seg = found.id
                actions.navigate_episode(1)
                return true
            end
        else
            state.last_skipped_seg = found.id
            mp.commandv('seek', found.end_time, 'absolute+exact')
            actions.toast('⏭ ' .. I18N.t(state, 'toast_auto_skip_d') .. ' ' .. I18N.skip_category(state, found.category), 2000)
            return true
        end
    end
    return changed
end

function actions.skip_current_segment()
    local seg = state.active_skip_segment
    if seg then
        state.last_skipped_seg = seg.id
        if seg.is_next_ep then
            if has_next_episode_item() then
                actions.navigate_episode(1)
            end
        else
            mp.commandv('seek', seg.end_time, 'absolute+exact')
            actions.toast('⏭ ' .. I18N.t(state, 'toast_skipped') .. ' ' .. I18N.skip_category(state, seg.category), 1800)
            actions.request_render()
        end
    elseif state.chapters and #state.chapters > 0 then
        -- Jump to the next chapter boundary instead of a blind +85s jump
        local cur_pos = state.time or 0
        local next_ch = nil
        for _, ch in ipairs(state.chapters) do
            if ch.time and ch.time > (cur_pos + 1.0) then
                next_ch = ch
                break
            end
        end
        if next_ch then
            mp.commandv('seek', next_ch.time, 'absolute+exact')
            local lbl = (next_ch.title and next_ch.title ~= '') and next_ch.title or I18N.t(state, 'opt_chapters')
            actions.toast('⏭ ' .. lbl, 1600)
            actions.request_render()
        elseif state.duration > 0 then
            mp.commandv('seek', 85, 'relative+exact')
            actions.toast('⏭ ' .. I18N.t(state, 'toast_fwd_85'), 1500)
        end
    elseif state.duration > 0 then
        -- Fallback: standard 85s anime OP skip if no chapters exist
        mp.commandv('seek', 85, 'relative+exact')
        actions.toast('⏭ ' .. I18N.t(state, 'toast_fwd_85'), 1500)
    end
end

local function render_skip_pill(ass)
    local seg = state.active_skip_segment
    local slider_active = state.has_thumbnail or state.seeking
    -- Hide skip / Next Episode pill when Drawer is open or actively seeking/previewing
    if not seg or state.drawer_vis > 0.05 or slider_active or not (state.show_skip_pill or state.vis > 0.05) then
        actions.clear_overlay_thumb(45)
        return
    end

    local sc = state.ui_scale or 1.0
    local w, h = state.width, state.height
    local rtl = I18N.is_rtl(state)
    local pill_vis = state.show_skip_pill and 1.0 or state.vis
    -- FIXED bottom anchor safely above full iOSD bottom bar so mouse hover never shifts the pill!
    local fixed_bottom = h - math.floor(172 * sc)
    local edge_x = math.floor(40 * sc)
    local stripe_w = math.max(3, math.floor(3 * sc))

    -- Rich Next Episode Card with Find's Pre-Generated Rounded Thumbnail
    if seg.is_next_ep and has_next_episode() then
        local next_idx = state.current_ep_index + 1
        local next_ep = state.episodes[next_idx]
        local thumb_path, tw_src, th_src = actions.get_episode_thumb(next_ep, next_idx)
        if thumb_path then
            local pad = math.floor(10 * sc)
            local disp_w = math.floor(116 * sc)
            local disp_h = math.floor(65 * sc)
            local next_title = (next_ep and (next_ep.clean_title or next_ep.title)) or ("Episode " .. next_idx)
            local title_w = math.min(math.floor(240 * sc), math.max(math.floor(135 * sc), UI.estimate_text_width(next_title, 13.5 * sc, true) + math.floor(14 * sc)))
            local pw = pad + disp_w + math.floor(12 * sc) + title_w + pad + stripe_w
            local ph = disp_h + pad * 2
            local px = rtl and edge_x or (w - pw - edge_x)
            local py = fixed_bottom - ph

            local rect = {ax = px, ay = py, bx = px + pw, by = py + ph}
            local hov = U.in_rect(state.mouse_x, state.mouse_y, rect)

            UI.draw_rect(ass, rect.ax, rect.ay, rect.bx, rect.by, {
                color = hov and '2C221A' or '121314',
                opacity = (hov and 0.96 or 0.93) * pill_vis,
                radius = math.floor(12 * sc),
                border = 1.5 * sc,
                border_color = hov and 'FFA658' or 'ffffff',
                border_opacity = (hov and 0.90 or 0.28) * pill_vis,
            })
            local s_ax = rtl and (rect.bx - stripe_w - math.floor(2 * sc)) or (rect.ax + math.floor(2 * sc))
            UI.draw_rect(ass, s_ax, rect.ay + math.floor(10 * sc), s_ax + stripe_w, rect.by - math.floor(10 * sc), {
                color = 'FFA658',
                opacity = pill_vis,
                radius = math.floor(2 * sc),
            })

            local tx = rtl and (rect.bx - stripe_w - pad - disp_w) or (px + stripe_w + pad)
            local ty = py + pad
            actions.set_overlay_thumb(45, tx, ty, thumb_path, tw_src, th_src, disp_w, disp_h)

            if rtl then
                local text_x = tx - math.floor(12 * sc)
                UI.draw_text(ass, text_x, ty + math.floor(16 * sc), 6, U.ass_escape(I18N.bidi(state, I18N.t(state, 'next_episode'))), {
                    size = 11.5 * sc,
                    bold = true,
                    color = 'FFA658',
                    opacity = pill_vis,
                })
                UI.draw_text(ass, text_x, ty + math.floor(42 * sc), 6, U.ass_escape(next_title), {
                    size = 13.5 * sc,
                    bold = true,
                    color = 'ffffff',
                    opacity = pill_vis,
                    clip = string.format('\\clip(%d,%d,%d,%d)', rect.ax + pad, ty, text_x, rect.by - pad),
                })
            else
                local text_x = tx + disp_w + math.floor(12 * sc)
                UI.draw_text(ass, text_x, ty + math.floor(16 * sc), 4, U.ass_escape(I18N.bidi(state, I18N.t(state, 'next_episode'))), {
                    size = 11.5 * sc,
                    bold = true,
                    color = 'FFA658',
                    opacity = pill_vis,
                })
                UI.draw_text(ass, text_x, ty + math.floor(42 * sc), 4, U.ass_escape(next_title), {
                    size = 13.5 * sc,
                    bold = true,
                    color = 'ffffff',
                    opacity = pill_vis,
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
    local pw = math.floor(UI.estimate_text_width(label, 14.5 * sc, true) + pad_x * 2 + icon_sz + gap + stripe_w)
    local ph = math.floor(42 * sc)
    local px = rtl and edge_x or (w - pw - edge_x)
    local py = fixed_bottom - ph

    local rect = {ax = px, ay = py, bx = px + pw, by = py + ph}
    local hov = U.in_rect(state.mouse_x, state.mouse_y, rect)

    UI.draw_rect(ass, rect.ax, rect.ay, rect.bx, rect.by, {
        color = hov and '30251E' or '121314',
        opacity = (hov and 0.96 or 0.92) * pill_vis,
        radius = math.floor(12 * sc),
        border = 1.4 * sc,
        border_color = hov and 'FFA658' or 'ffffff',
        border_opacity = (hov and 0.90 or 0.30) * pill_vis,
    })
    local s_ax = rtl and (rect.bx - stripe_w - math.floor(2 * sc)) or (rect.ax + math.floor(2 * sc))
    UI.draw_rect(ass, s_ax, rect.ay + math.floor(9 * sc), s_ax + stripe_w, rect.by - math.floor(9 * sc), {
        color = 'FFA658',
        opacity = pill_vis,
        radius = math.floor(2 * sc),
    })

    local cy = (rect.ay + rect.by) / 2
    if rtl then
        local icon_cx = rect.ax + pad_x + math.floor(icon_sz / 2)
        UI.draw_icon(ass, 'next', icon_cx, cy, icon_sz, hov and 'FFD0A6' or 'FFA658', pill_vis)
        UI.draw_text(ass, rect.bx - stripe_w - pad_x, cy, 6, U.ass_escape(I18N.bidi(state, label)), {
            size = 14.5 * sc,
            bold = true,
            color = 'ffffff',
            opacity = pill_vis,
        })
    else
        local icon_cx = rect.bx - pad_x - math.floor(icon_sz / 2)
        UI.draw_icon(ass, 'next', icon_cx, cy, icon_sz, hov and 'FFD0A6' or 'FFA658', pill_vis)
        UI.draw_text(ass, rect.ax + stripe_w + pad_x, cy, 4, U.ass_escape(I18N.bidi(state, label)), {
            size = 14.5 * sc,
            bold = true,
            color = 'ffffff',
            opacity = pill_vis,
        })
    end
    actions.register_hitbox(rect, function()
        actions.skip_current_segment()
    end)
end

-- ============================================================================
-- Bilingual Shortcuts Manager & Duplicate Detector
-- ============================================================================
local default_shortcut_catalog = {
    -- الأساسيات والواجهة (Core & OSD)
    {id = 'pause',         title = 'Play / Pause (تشغيل / إيقاف)',                 cmd = 'cycle pause',                               default_key = 'SPACE'},
    {id = 'fullscreen',    title = 'Toggle Fullscreen (ملء الشاشة)',              cmd = 'cycle fullscreen',                          default_key = 'f'},
    {id = 'skip_seg',      title = 'Skip Intro / Outro (تخطي المقدمة/النهاية)',    cmd = 'script-binding iosd/skip-segment',          default_key = 'ENTER'},
    {id = 'drawer',        title = 'Episodes Drawer (درج الحلقات)',                cmd = 'script-binding iosd/toggle-drawer',         default_key = 'e'},
    {id = 'next_ep',       title = 'Next Episode (الحلقة التالية)',                cmd = 'script-binding iosd/next',                  default_key = 'n'},
    {id = 'prev_ep',       title = 'Previous Episode (الحلقة السابقة)',            cmd = 'script-binding iosd/prev',                  default_key = 'p'},
    {id = 'toggle_ui',     title = 'Toggle OSD UI (إظهار/إخفاء الواجهة)',          cmd = 'script-binding iosd/toggle-ui',             default_key = 'i'},
    {id = 'stats',         title = 'Display Stats (إحصائيات التشغيل)',             cmd = 'script-binding stats/display-stats-toggle', default_key = '÷'},
    {id = 'quit',          title = 'Quit Player (إغلاق المشغل)',                   cmd = 'quit',                                      default_key = ''},
    {id = 'quit_watch',    title = 'Quit & Save Position (إغلاق مع حفظ الموضع)',    cmd = 'quit-watch-later',                          default_key = ''},

    -- التقديم والترجيع والفصول (Seeking & Chapters)
    {id = 'seek_fwd_1',    title = 'Seek Forward +1s (تقديم ثانية واحدة)',         cmd = 'seek 1 exact',                              default_key = '',      repeatable = true},
    {id = 'seek_back_1',   title = 'Seek Backward -1s (ترجيع ثانية واحدة)',        cmd = 'seek -1 exact',                             default_key = '',      repeatable = true},
    {id = 'seek_fwd',      title = 'Seek Forward +5s (تقديم 5 ثواني)',             cmd = 'seek 5',                                    default_key = 'RIGHT', repeatable = true},
    {id = 'seek_back',     title = 'Seek Backward -5s (ترجيع 5 ثواني)',            cmd = 'seek -5',                                   default_key = 'LEFT',  repeatable = true},
    {id = 'seek_fwd_10',   title = 'Seek Forward +10s (تقديم 10 ثواني)',           cmd = 'seek 10',                                   default_key = '',      repeatable = true},
    {id = 'seek_back_10',  title = 'Seek Backward -10s (ترجيع 10 ثواني)',          cmd = 'seek -10',                                  default_key = '',      repeatable = true},
    {id = 'seek_fwd_30',   title = 'Seek Forward +30s (تقديم 30 ثانية)',           cmd = 'seek 30',                                   default_key = '',      repeatable = true},
    {id = 'seek_back_30',  title = 'Seek Backward -30s (ترجيع 30 ثانية)',          cmd = 'seek -30',                                  default_key = '',      repeatable = true},
    {id = 'seek_fwd_60',   title = 'Seek Forward +60s (تقديم دقيقة)',              cmd = 'seek 60',                                   default_key = '',      repeatable = true},
    {id = 'seek_back_60',  title = 'Seek Backward -60s (ترجيع دقيقة)',             cmd = 'seek -60',                                  default_key = '',      repeatable = true},
    {id = 'seek_op_85',    title = 'Skip +85s Anime OP (تخطي 85 ثانية)',           cmd = 'seek 85 exact',                             default_key = ''},
    {id = 'ch_next',       title = 'Next Chapter (الفصل التالي)',                  cmd = 'add chapter 1',                             default_key = ''},
    {id = 'ch_prev',       title = 'Previous Chapter (الفصل السابق)',              cmd = 'add chapter -1',                            default_key = ''},
    {id = 'frame_step',    title = 'Next Frame (تقديم فريم واحد)',                 cmd = 'frame-step',                                default_key = '',      repeatable = true},
    {id = 'frame_back',    title = 'Previous Frame (ترجيع فريم واحد)',             cmd = 'frame-back-step',                           default_key = '',      repeatable = true},

    -- الصوت (Audio & Volume)
    {id = 'mute',          title = 'Toggle Mute (كتم الصوت)',                     cmd = 'cycle mute',                                default_key = 'm'},
    {id = 'vol_up',        title = 'Volume Up +5% (رفع الصوت)',                   cmd = 'add volume 5',                              default_key = 'UP',    repeatable = true},
    {id = 'vol_down',      title = 'Volume Down -5% (خفض الصوت)',                 cmd = 'add volume -5',                             default_key = 'DOWN',  repeatable = true},
    {id = 'audio_next',    title = 'Next Audio Track (المسار الصوتي التالي)',       cmd = 'cycle audio',                               default_key = 'a'},
    {id = 'audio_prev',    title = 'Previous Audio Track (المسار الصوتي السابق)',   cmd = 'cycle audio down',                          default_key = ''},
    {id = 'aud_delay_up',  title = 'Audio Delay +0.1s (تأخير الصوت +)',            cmd = 'add audio-delay 0.1',                       default_key = '',      repeatable = true},
    {id = 'aud_delay_dn',  title = 'Audio Delay -0.1s (تقديم الصوت -)',            cmd = 'add audio-delay -0.1',                      default_key = '',      repeatable = true},
    {id = 'aud_delay_rst', title = 'Reset Audio Delay (تصفير تأخير الصوت)',         cmd = 'set audio-delay 0',                         default_key = ''},

    -- الترجمة (Subtitles)
    {id = 'sub_next',      title = 'Next Subtitle (الترجمة التالية)',              cmd = 'no-osd cycle sub',                          default_key = 's'},
    {id = 'sub_prev',      title = 'Previous Subtitle (الترجمة السابقة)',          cmd = 'no-osd cycle sub down',                     default_key = 'S'},
    {id = 'sub_vis',       title = 'Toggle Subtitle (إخفاء/إظهار الترجمة)',        cmd = 'no-osd cycle sub-visibility',               default_key = 'w'},
    {id = 'sub_delay_up',  title = 'Subtitle Delay +0.1s (تأخير الترجمة +)',       cmd = 'add sub-delay 0.1',                         default_key = '',      repeatable = true},
    {id = 'sub_delay_dn',  title = 'Subtitle Delay -0.1s (تقديم الترجمة -)',       cmd = 'add sub-delay -0.1',                        default_key = '',      repeatable = true},
    {id = 'sub_delay_rst', title = 'Reset Subtitle Delay (تصفير تأخير الترجمة)',    cmd = 'set sub-delay 0',                           default_key = ''},
    {id = 'sub_scale_up',  title = 'Increase Subtitle Size (تكبير خط الترجمة)',    cmd = 'add sub-scale 0.05',                        default_key = '',      repeatable = true},
    {id = 'sub_scale_dn',  title = 'Decrease Subtitle Size (تصغير خط الترجمة)',    cmd = 'add sub-scale -0.05',                       default_key = '',      repeatable = true},
    {id = 'sub_pos_up',    title = 'Move Subtitle Up (رفع موضع الترجمة)',          cmd = 'add sub-pos -1',                            default_key = '',      repeatable = true},
    {id = 'sub_pos_dn',    title = 'Move Subtitle Down (خفض موضع الترجمة)',        cmd = 'add sub-pos 1',                             default_key = '',      repeatable = true},

    -- سرعة التشغيل والتكرار (Speed & Loop)
    {id = 'speed_up',      title = 'Speed Up +10% (زيادة السرعة)',                 cmd = 'add speed 0.1',                             default_key = '',      repeatable = true},
    {id = 'speed_dn',      title = 'Speed Down -10% (تقليل السرعة)',               cmd = 'add speed -0.1',                            default_key = '',      repeatable = true},
    {id = 'speed_reset',   title = 'Reset Speed 1.0x (السرعة الافتراضية)',          cmd = 'set speed 1.0',                             default_key = ''},
    {id = 'ab_loop',       title = 'A-B Loop (تكرار مقطع A-B)',                    cmd = 'ab-loop',                                   default_key = ''},
    {id = 'loop_file',     title = 'Loop Current Video (تكرار الفيديو الحالي)',     cmd = 'cycle-values loop-file "inf" "no"',         default_key = ''},

    -- الفيديو ولقطات الشاشة والنافذة (Video, Screenshots & Window)
    {id = 'screenshot',    title = 'Screenshot with Subs (لقطة شاشة مع الترجمة)',   cmd = 'screenshot',                                default_key = ''},
    {id = 'screenshot_v',  title = 'Screenshot Video Only (لقطة شاشة بدون ترجمة)',  cmd = 'screenshot video',                          default_key = ''},
    {id = 'zoom_in',       title = 'Video Zoom In (تقريب الفيديو)',                cmd = 'add video-zoom 0.05',                       default_key = '',      repeatable = true},
    {id = 'zoom_out',      title = 'Video Zoom Out (تبعيد الفيديو)',               cmd = 'add video-zoom -0.05',                      default_key = '',      repeatable = true},
    {id = 'zoom_reset',    title = 'Reset Video Zoom (إعادة ضبط الزوم)',           cmd = 'set video-zoom 0',                          default_key = ''},
    {id = 'rotate_cw',     title = 'Rotate Video 90° (تدوير الفيديو 90 درجة)',     cmd = 'cycle-values video-rotate "90" "180" "270" "0"', default_key = ''},
    {id = 'aspect_cycle',  title = 'Cycle Aspect Ratio (تغيير أبعاد الشاشة)',      cmd = 'cycle-values video-aspect-override "16:9" "4:3" "2.35:1" "-1"', default_key = ''},
    {id = 'deband',        title = 'Toggle Deband Filter (تنعيم التدرج اللوني)',   cmd = 'cycle deband',                              default_key = ''},
    {id = 'ontop',         title = 'Toggle Always on Top (تثبيت النافذة بالأعلى)', cmd = 'cycle ontop',                               default_key = ''},
}

local active_dynamic_binds = {}
local suppress_toast_until = 0

local function shortcut_notify_path()
    return mp.command_native({'expand-path', '~~/iosd_shortcut_notify.json'})
end

local function load_shortcut_notify_map()
    local p = shortcut_notify_path()
    if not p then return {} end
    local f = io.open(p, 'r')
    if not f then return {} end
    local raw = f:read('*a')
    f:close()
    local data = utils.parse_json(raw or '')
    return type(data) == 'table' and data or {}
end

local function save_shortcut_notify_map()
    local p = shortcut_notify_path()
    if not p then return end
    local out = {}
    for _, item in ipairs(state.shortcut_catalog or {}) do
        if item.notify == false then
            out[item.id] = false
        end
    end
    local f = io.open(p, 'w')
    if not f then return end
    f:write(utils.format_json(out) or '{}')
    f:close()
end

function actions.toggle_shortcut_notify(item)
    if not item then return end
    item.notify = (item.notify == false) and true or false
    save_shortcut_notify_map()
    actions.request_render()
end

local function clear_dynamic_binds()
    for _, bname in ipairs(active_dynamic_binds) do
        mp.remove_key_binding(bname)
    end
    active_dynamic_binds = {}
end

local function execute_catalog_command(item_or_cmd)
    local cmd = item_or_cmd
    if type(item_or_cmd) == 'table' then
        if item_or_cmd.notify == false then
            suppress_toast_until = mp.get_time() + 0.40
        else
            suppress_toast_until = 0
        end
        cmd = item_or_cmd.cmd
    end
    if cmd == 'script-binding iosd/toggle-drawer' then
        actions.toggle_drawer()
    elseif cmd == 'script-binding iosd/next' then
        actions.navigate_episode(1)
    elseif cmd == 'script-binding iosd/prev' then
        actions.navigate_episode(-1)
    elseif cmd == 'script-binding iosd/skip-segment' then
        actions.skip_current_segment()
    elseif cmd == 'script-binding iosd/toggle-ui' then
        actions.toggle_ui()
    else
        mp.command(cmd)
    end
end

local function apply_bilingual_bindings()
    clear_dynamic_binds()
    for _, item in ipairs(state.shortcut_catalog) do
        if item.key and item.key ~= "" then
            local en_key, ar_key = U.get_bilingual_pair(item.key)
            local keys_to_bind = {en_key}
            if ar_key and ar_key ~= en_key then
                keys_to_bind[#keys_to_bind + 1] = ar_key
            end
            for k_idx, k in ipairs(keys_to_bind) do
                local bind_name = "iosd_dyn_" .. item.id .. "_" .. k_idx
                local repeatable = item.repeatable == true
                mp.add_forced_key_binding(k, bind_name, function()
                    execute_catalog_command(item)
                end, {repeatable = repeatable})
                active_dynamic_binds[#active_dynamic_binds + 1] = bind_name
            end
        end
    end
end

local function save_shortcuts_to_input_conf()
    local conf_path = mp.command_native({"expand-path", "~~/input.conf"})
    if not conf_path then return end
    local f = io.open(conf_path, "w")
    if not f then return end

    f:write("# Auto-generated by iOSD Shortcuts Manager (Bilingual EN/AR Supported)\n")
    f:write("MBTN_LEFT cycle pause\n")
    f:write("MBTN_LEFT_DBL cycle fullscreen\n")
    f:write("Ctrl+RIGHT script-binding iosd/next\n")
    f:write("Ctrl+LEFT script-binding iosd/prev\n\n")

    for _, item in ipairs(state.shortcut_catalog) do
        if item.key and item.key ~= "" then
            local en_key, ar_key = U.get_bilingual_pair(item.key)
            f:write(string.format("# %s\n", item.title))
            f:write(string.format("%s %s\n", en_key, item.cmd))
            if ar_key and ar_key ~= en_key then
                f:write(string.format("%s %s\n", ar_key, item.cmd))
            end
            f:write("\n")
        end
    end
    f:close()
end

local function sync_catalog_to_input_conf()
    save_shortcuts_to_input_conf()
end

local function load_shortcuts_catalog()
    local notify_map = load_shortcut_notify_map()
    local catalog = {}
    for _, def in ipairs(default_shortcut_catalog) do
        catalog[#catalog + 1] = {
            id = def.id,
            title = def.title,
            cmd = def.cmd,
            key = def.default_key,
            default_key = def.default_key,
            repeatable = def.repeatable or false,
            notify = (notify_map[def.id] ~= false),
        }
    end

    local function normalize_catalog_cmd(c)
        c = U.trim(c or "")
        c = c:gsub("uosc/toggle%-drawer", "iosd/toggle-drawer")
        c = c:gsub("script%-message%-to uosc next", "script-binding iosd/next")
        c = c:gsub("script%-message%-to uosc prev", "script-binding iosd/prev")
        if c == "cycle sub" then c = "no-osd cycle sub"
        elseif c == "cycle sub down" then c = "no-osd cycle sub down"
        elseif c == "cycle sub-visibility" then c = "no-osd cycle sub-visibility"
        end
        return c
    end

    local valid_cmds = {}
    for _, item in ipairs(catalog) do
        valid_cmds[item.cmd] = true
    end

    local conf_path = mp.command_native({"expand-path", "~~/input.conf"})
    local f = conf_path and io.open(conf_path, "r") or nil
    if f then
        local cmd_to_key = {}
        for line in f:lines() do
            local clean = U.trim(line)
            if clean ~= "" and clean:sub(1, 1) ~= "#" then
                local k, c = clean:match("^(%S+)%s+(.+)$")
                if k and c and k ~= "MBTN_LEFT" and k ~= "MBTN_LEFT_DBL" and k ~= "Ctrl+RIGHT" and k ~= "Ctrl+LEFT" then
                    c = normalize_catalog_cmd(c)
                    if valid_cmds[c] and not cmd_to_key[c] then
                        cmd_to_key[c] = U.normalize_key(k)
                    end
                end
            end
        end
        f:close()

        for _, item in ipairs(catalog) do
            if cmd_to_key[item.cmd] then
                item.key = cmd_to_key[item.cmd]
            end
        end
    end

    state.shortcut_catalog = catalog
    apply_bilingual_bindings()
    sync_catalog_to_input_conf()
end

local capture_keys = {
    "a","b","c","d","e","f","g","h","i","j","k","l","m","n","o","p","q","r","s","t","u","v","w","x","y","z",
    "A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z",
    "SPACE", "TAB", "ENTER", "BS", "DEL", "INS", "HOME", "END", "PGUP", "PGDWN",
    "LEFT", "RIGHT", "UP", "DOWN", "÷", "[", "]", ";", "'", ",", ".", "/", "`", "-", "=",
    "ض", "ص", "ث", "ق", "ف", "غ", "ع", "ه", "خ", "ح", "ج", "د",
    "ش", "س", "ي", "ب", "ل", "ا", "ت", "ن", "م", "ك", "ط",
    "ئ", "ء", "ؤ", "ر", "ى", "ة", "و", "ز", "ظ", "ذ",
    "َ", "ً", "ُ", "ٌ", "ِ", "ٍ", "ْ"
}
for b = 97, 122 do
    local ch = string.char(b)
    local up = string.char(b - 32)
    capture_keys[#capture_keys + 1] = ch
    capture_keys[#capture_keys + 1] = up
    capture_keys[#capture_keys + 1] = "Ctrl+" .. ch
    capture_keys[#capture_keys + 1] = "Alt+" .. ch
end
for b = 48, 57 do
    capture_keys[#capture_keys + 1] = string.char(b)
end
for i = 1, 12 do
    capture_keys[#capture_keys + 1] = "F" .. i
end

local active_capture_binds = {}

function actions.stop_shortcut_capture()
    for _, bname in ipairs(active_capture_binds) do
        mp.remove_key_binding(bname)
    end
    active_capture_binds = {}
    state.capturing_shortcut = nil
end

function actions.start_shortcut_capture(target_item)
    actions.stop_shortcut_capture()
    state.capturing_shortcut = target_item
    state.shortcut_notice = nil

    -- زر ESC للإلغاء
    mp.add_forced_key_binding("ESC", "iosd_cap_esc", function()
        actions.stop_shortcut_capture()
        actions.request_render()
    end)
    active_capture_binds[#active_capture_binds + 1] = "iosd_cap_esc"

    for idx, k in ipairs(capture_keys) do
        local bname = "iosd_cap_k_" .. idx
        mp.add_forced_key_binding(k, bname, function()
            if k == "BS" or k == "DEL" then
                target_item.key = ""
                state.shortcut_notice = {
                    is_warning = false,
                    text = "تم إلغاء تفعيل اختصار [" .. target_item.title .. "]"
                }
            else
                local norm_k = U.normalize_key(k)
                local dup_titles = {}
                for _, other in ipairs(state.shortcut_catalog) do
                    if other.id ~= target_item.id and other.key and other.key ~= "" then
                        if U.normalize_key(other.key) == norm_k then
                            dup_titles[#dup_titles + 1] = other.title
                        end
                    end
                end

                target_item.key = norm_k
                local en_k, ar_k = U.get_bilingual_pair(norm_k)
                local pair_str = ar_k and (en_k .. " / " .. ar_k) or norm_k

                if #dup_titles > 0 then
                    state.shortcut_notice = {
                        is_warning = true,
                        text = "⚠ تنبيه: الزر [" .. pair_str .. "] مكرر أيضاً مع: " .. table.concat(dup_titles, " ، ")
                    }
                    actions.toast('⚠ ' .. I18N.t(state, 'toast_dup_key') .. ': ' .. pair_str, 2500)
                else
                    state.shortcut_notice = {
                        is_warning = false,
                        text = "✓ تم تعيين [" .. pair_str .. "] بنجاح (يعمل بالعربي والإنجليزي)"
                    }
                end
            end

            actions.stop_shortcut_capture()
            apply_bilingual_bindings()
            save_shortcuts_to_input_conf()
            actions.request_render()
        end)
        active_capture_binds[#active_capture_binds + 1] = bname
    end
    actions.request_render()
end

function actions.reset_default_shortcuts()
    actions.stop_shortcut_capture()
    for _, item in ipairs(state.shortcut_catalog) do
        item.key = item.default_key
        item.notify = true
    end
    state.shortcut_notice = {
        is_warning = false,
        text = "✓ تمت استعادة جميع الاختصارات الافتراضية وحفظها"
    }
    save_shortcut_notify_map()
    apply_bilingual_bindings()
    save_shortcuts_to_input_conf()
    actions.request_render()
end

-- ============================================================================
-- High-Performance Render & Animation Loop (Dirty-Check + Throttled Timer)
-- ============================================================================
local anim_timer
local render_pending = false
local last_ass_text = ""

local function get_target_sub_lift_px()
    if not state.josd_sub_lift then return 0 end
    local sc = state.ui_scale or 1.0
    local target_clearance

    if state.osd_style == 'mpc' then
        if not state.fullscreen then
            return 0
        end
        return math.max(0, MPC.get_bottom_chrome_h(state) + 12 * sc - base_sub_margin_y)
    elseif state.osd_style == 'josd' then
        -- Tighter clearance right above the jOSD seekbar
        target_clearance = 72 * sc
    else
        -- Tighter clearance right above the iOSD bottom info line
        target_clearance = 96 * sc
        if state.chapter_title and state.chapter_title ~= '' then
            target_clearance = target_clearance + 16 * sc
        end
    end

    -- Raise only the exact delta above the user's configured base sub-margin-y
    return math.max(0, target_clearance - base_sub_margin_y)
end

local function update_sub_lift(dt)
    local active = state.josd_sub_lift and (state.target_vis > 0.01 or state.vis > 0.01)
    local target_vis = active and state.target_vis or 0.0
    local cur = state.sub_lift_vis or 0.0

    if not state.josd_sub_lift then
        state.sub_lift_vis = 0.0
        if last_applied_sub_margin ~= base_sub_margin_y then
            last_applied_sub_margin = base_sub_margin_y
            mp.set_property_number('sub-margin-y', base_sub_margin_y)
        end
        return false
    end

    local step_dt = dt or 0.033
    local k = 1 - math.exp(-step_dt * 20.0)
    local next_v = cur + (target_vis - cur) * k
    if math.abs(target_vis - next_v) < 0.02 then
        next_v = target_vis
    end
    state.sub_lift_vis = next_v

    local lift_px = get_target_sub_lift_px()
    local target_margin = math.floor(base_sub_margin_y + lift_px * next_v + 0.5)
    local settling = math.abs(target_vis - next_v) >= 0.02
    if (not settling and target_margin ~= last_applied_sub_margin)
        or (settling and math.abs(target_margin - last_applied_sub_margin) >= 2) then
        last_applied_sub_margin = target_margin
        mp.set_property_number('sub-margin-y', target_margin)
    end
    return settling
end

local function save_osd_conf()
    local p = mp.command_native({'expand-path', '~~/script-opts/iosd.conf'})
    if not p then return end
    local f = io.open(p, 'w')
    if not f then return end
    f:write('# OSD Style: iosd (Infuse/iOS), josd (Golden Cinematic), or mpc (MPC-HC Dark)\n')
    f:write('osd_style=' .. tostring(state.osd_style) .. '\n')
    f:write('# OSD Language: ar (Arabic) or en (English)\n')
    f:write('osd_lang=' .. tostring(state.osd_lang) .. '\n')
    f:write('josd_font=' .. tostring(iosd_opts.josd_font or 'Cairo') .. '\n')
    f:write('josd_sub_lift=' .. (state.josd_sub_lift and 'yes' or 'no') .. '\n')
    f:write('auto_hdr_swap=' .. (state.auto_hdr_swap and 'yes' or 'no') .. '\n')
    f:write('standalone_episodes=' .. (state.standalone_episodes and 'yes' or 'no') .. '\n')
    f:write('after_playback=' .. tostring(state.after_playback or 'nothing') .. '\n')
    f:write('sub_dir=' .. tostring(state.sub_dir or '') .. '\n')
    f:write('shaders_dir=' .. tostring(state.shaders_dir or '') .. '\n')
    f:write('ss_dir=' .. tostring(state.ss_dir or '') .. '\n')
    f:write('ss_format=' .. tostring(state.ss_format or 'png') .. '\n')
    f:write('ss_mode=' .. tostring(state.ss_mode or 'subtitles') .. '\n')
    f:write('ss_png_comp=' .. tostring(state.ss_png_comp or 7) .. '\n')
    f:write('ss_jpeg_qual=' .. tostring(state.ss_jpeg_qual or 90) .. '\n')
    f:write('ss_webp_qual=' .. tostring(state.ss_webp_qual or 90) .. '\n')
    f:close()
end

function actions.apply_screenshot_opts()
    if state.ss_dir and state.ss_dir ~= '' then
        mp.set_property('screenshot-directory', state.ss_dir)
    end
    mp.set_property('screenshot-format', state.ss_format or 'png')
    mp.set_property_number('screenshot-png-compression', U.clamp(0, tonumber(state.ss_png_comp) or 7, 9))
    mp.set_property_number('screenshot-jpeg-quality', U.clamp(0, tonumber(state.ss_jpeg_qual) or 90, 100))
    mp.set_property_number('screenshot-webp-quality', U.clamp(0, tonumber(state.ss_webp_qual) or 90, 100))
end

function actions.take_screenshot()
    actions.apply_screenshot_opts()
    local mode = state.ss_mode or 'subtitles'
    mp.commandv('screenshot', mode)
    actions.toast('📸 ' .. I18N.t(state, 'toast_ss_saved') .. ' (' .. tostring(state.ss_format or 'png'):upper() .. ')', 1800)
end

function actions.get_stream_info()
    local p = state.file_path or ''
    if not p:find('://') then
        return {is_stream = false, is_jellyfin = false, method = nil}
    end
    local low = p:lower()
    local is_jf = low:find('/videos/') ~= nil or low:find('api_key=') ~= nil
        or low:find('mediasourceid=') ~= nil or low:find('playsessionid=') ~= nil
        or low:find('jellyfin') ~= nil
    local method = nil
    if is_jf then
        local is_trans = low:find('master%.m3u8') ~= nil or low:find('main%.m3u8') ~= nil
            or low:find('transcoding') ~= nil or low:find('videobitrate=') ~= nil
            or low:find('maxheight=') ~= nil or low:find('maxwidth=') ~= nil
        method = is_trans and I18N.t(state, 'stream_transcode') or I18N.t(state, 'stream_direct')
    end
    return {is_stream = true, is_jellyfin = is_jf, method = method}
end

function actions.get_stream_qualities()
    local info = actions.get_stream_info()
    if not info.is_stream then return {} end

    -- 1. Native multi-variant stream tracks (HLS / DASH / Jellyfin master.m3u8)
    local vtracks = {}
    local cur_vid = tostring(mp.get_property_native('vid') or '')
    for _, t in ipairs(state.tracks or {}) do
        if t.type == 'video' and not t.albumart and not t.image then
            local h = tonumber(t['demux-h']) or 0
            local br = tonumber(t['demux-bitrate']) or 0
            vtracks[#vtracks + 1] = {
                id = t.id,
                h = h,
                br = br,
                selected = (tostring(t.id) == cur_vid) or (t.selected == true),
            }
        end
    end

    if #vtracks > 1 then
        table.sort(vtracks, function(a, b)
            if a.h ~= b.h then return a.h > b.h end
            return a.br > b.br
        end)
        local out = {}
        for i, vt in ipairs(vtracks) do
            local res_lbl = vt.h > 0 and (tostring(vt.h) .. 'p') or ('Track ' .. tostring(vt.id))
            local br_lbl = vt.br > 0 and string.format('%.1fM', vt.br / 1000000) or ''
            local is_max = (i == 1)
            out[#out + 1] = {
                kind = 'vid',
                vid = vt.id,
                id = is_max and 'MAX' or res_lbl,
                label = is_max and (I18N.t(state, 'quality_max') .. (vt.h > 0 and (' • ' .. res_lbl) or '')) or res_lbl,
                badge = br_lbl ~= '' and br_lbl or (is_max and 'MAX' or 'HLS'),
                active = vt.selected,
            }
        end
        return out
    end

    -- 2. Jellyfin DirectPlay / single-track stream: derive options from actual source height
    if info.is_jellyfin then
        local vp = mp.get_property_native('video-params')
        local src_h = vp and tonumber(vp.h) or 0
        if src_h <= 0 then return {} end

        local cur_q = state.stream_quality or 'MAX'
        local out = {
            {
                kind = 'jf',
                id = 'MAX',
                h = src_h,
                label = I18N.t(state, 'quality_max') .. ' • ' .. tostring(src_h) .. 'p',
                badge = I18N.t(state, 'stream_direct'),
                active = (cur_q == 'MAX'),
            }
        }
        for _, tier in ipairs({1080, 720, 480}) do
            if src_h > tier then
                local tid = tostring(tier) .. 'p'
                out[#out + 1] = {
                    kind = 'jf',
                    id = tid,
                    h = tier,
                    label = tid,
                    badge = I18N.t(state, 'stream_transcode'),
                    active = (cur_q == tid),
                }
            end
        end
        return (#out > 1) and out or {}
    end

    return {}
end

function actions.set_stream_quality(opt)
    if not opt then return end
    if opt.kind == 'vid' and opt.vid then
        state.stream_quality = opt.id or 'MAX'
        mp.set_property_native('vid', opt.vid)
        actions.toast('📺 ' .. I18N.t(state, 'toast_quality') .. ': ' .. tostring(opt.id), 1800)
        actions.request_render()
        return
    end

    if opt.kind == 'jf' then
        local base_url = state.original_stream_url or state.file_path
        if not base_url or base_url == '' then return end
        state.stream_quality = opt.id or 'MAX'
        local new_url = base_url
        if opt.id ~= 'MAX' and opt.h then
            new_url = base_url
                :gsub('([&?])static=true', '%1static=false')
                :gsub('[&?]maxHeight=%d+', '')
                :gsub('[&?]videoBitrate=%d+', '')
            local sep = new_url:find('?') and '&' or '?'
            new_url = new_url .. sep .. 'maxHeight=' .. tostring(opt.h)
        end
        local cur_t = state.time or 0
        state.reloading_quality = true
        mp.commandv('loadfile', new_url, 'replace', 'start=' .. tostring(math.floor(cur_t)))
        actions.toast('📺 ' .. I18N.t(state, 'toast_quality') .. ': ' .. tostring(opt.id), 1800)
        actions.request_render()
    end
end

function actions.save_screenshot_opts()
    actions.apply_screenshot_opts()
    save_osd_conf()
    actions.request_render()
end

function actions.set_custom_dir(kind, path)
    if kind == 'sub' then
        state.sub_dir = path or ''
        actions.toast('📁 ' .. I18N.t(state, 'toast_sub_dir') .. ': ' .. (state.sub_dir ~= '' and I18N.t(state, 'custom_dir') or I18N.t(state, 'default_dir')), 2000)
    elseif kind == 'shaders' then
        state.shaders_dir = path or ''
        actions.toast('📁 ' .. I18N.t(state, 'toast_shaders_dir') .. ': ' .. (state.shaders_dir ~= '' and I18N.t(state, 'custom_dir') or I18N.t(state, 'default_dir')), 2000)
    elseif kind == 'ss' then
        state.ss_dir = path or ''
        actions.apply_screenshot_opts()
        actions.toast('📸 ' .. I18N.t(state, 'toast_ss_dir'), 2000)
    end
    save_osd_conf()
    state.popup_scroll_y = 0
    state.active_popup = (kind == 'ss') and 'screenshots' or 'more_options'
    actions.request_render()
end

actions.apply_screenshot_opts()

local function is_stream_url(s)
    if not s or type(s) ~= 'string' then return false end
    local t = s:match('^%s*(.-)%s*$')
    if t == '' or t:find('[%c%s]') then return false end
    local low = t:lower()
    return low:match('^https?://') ~= nil
        or low:match('^rtsp://') ~= nil
        or low:match('^rtmp://') ~= nil
        or low:match('^mms://') ~= nil
end

function actions.parse_stream_urls(raw)
    if not raw or type(raw) ~= 'string' then return {} end
    local urls, seen = {}, {}
    for token in raw:gmatch('%S+') do
        local clean = token:gsub('^["\'<%(]+', ''):gsub('["\'>%),;]+$', '')
        if is_stream_url(clean) and not seen[clean] then
            seen[clean] = true
            urls[#urls + 1] = clean
        end
    end
    return urls
end

local GENERIC_ENDPOINT_NAMES = {
    dl = true, download = true, file = true, get = true,
    stream = true, video = true, play = true, watch = true,
    index = true, media = true, raw = true,
}

local function is_generic_endpoint_name(name)
    if not name or name == '' then return true end
    local stem = U.trim(name):gsub('%.[^%.]+$', ''):lower()
    return stem == '' or GENERIC_ENDPOINT_NAMES[stem] == true
end

local function url_display_name(u)
    if u and state.stream_url_names and state.stream_url_names[u] then
        return state.stream_url_names[u]
    end
    local no_q = (u or ''):gsub('[%?#].*$', ''):gsub('/+$', '')
    local base = no_q:match('([^/]+)$') or ''
    base = U.url_decode(base)
    local clean = base:gsub('%.[^%.]+$', '')
    if is_generic_endpoint_name(clean) then
        return ''
    end
    return clean
end

local probed_stream_urls = {}

local function extract_filename_from_probe(stdout)
    if not stdout or stdout == '' then return nil end
    local cd_val = nil
    local final_url = nil
    for line in stdout:gmatch('[^\r\n]+') do
        local low = line:lower()
        if low:sub(1, 20) == 'content-disposition:' then
            cd_val = line:sub(21)
        elseif line:sub(1, 14) == '__FINAL_URL__:' then
            final_url = U.trim(line:sub(15))
        end
    end

    if cd_val then
        -- RFC 5987 UTF-8 filename*
        local fn_star = cd_val:match("[Ff][Ii][Ll][Ee][Nn][Aa][Mm][Ee]%*%s*=%s*[^']*'[^']*'([^;%s]+)")
            or cd_val:match("[Ff][Ii][Ll][Ee][Nn][Aa][Mm][Ee]%*%s*=%s*\"?([^;\"]+)\"?")
        if fn_star and fn_star ~= '' then
            fn_star = U.url_decode(U.trim(fn_star):gsub('^"', ''):gsub('"$', ''))
            local _, bn = U.split_path(fn_star)
            fn_star = (bn and bn ~= '') and bn or fn_star
            if not is_generic_endpoint_name(fn_star) then
                return fn_star:gsub('%.[^%.]+$', '')
            end
        end
        -- Standard filename="..." or filename=...
        local fn = cd_val:match('[Ff][Ii][Ll][Ee][Nn][Aa][Mm][Ee]%s*=%s*"([^"]+)"')
            or cd_val:match('[Ff][Ii][Ll][Ee][Nn][Aa][Mm][Ee]%s*=%s*([^;]+)')
        if fn and fn ~= '' then
            fn = U.url_decode(U.trim(fn):gsub('^"', ''):gsub('"$', ''))
            local _, bn = U.split_path(fn)
            fn = (bn and bn ~= '') and bn or fn
            if not is_generic_endpoint_name(fn) then
                return fn:gsub('%.[^%.]+$', '')
            end
        end
    end

    if final_url and final_url ~= '' then
        local no_q = final_url:gsub('[%?#].*$', ''):gsub('/+$', '')
        local base = U.url_decode(no_q:match('([^/]+)$') or '')
        local clean = base:gsub('%.[^%.]+$', '')
        if not is_generic_endpoint_name(clean) then
            return clean
        end
    end
    return nil
end

local refresh_episodes
local save_stream_history

local function sort_stream_playlist()
    local pl = mp.get_property_native('playlist', {})
    if not pl or #pl < 2 then return end

    -- Ensure all items are stream URLs and have resolved names
    local cur_order = {}
    local name_to_urls = {}
    local keys = {}
    for i, item in ipairs(pl) do
        local fn = item.filename or ''
        if not fn:find('^https?://') then return end
        local resolved = state.stream_url_names[fn]
        if not resolved or resolved == '' then return end
        cur_order[i] = fn
        local sort_k = resolved .. '\0' .. tostring(i)
        keys[#keys + 1] = sort_k
        name_to_urls[sort_k] = fn
    end

    U.natsort(keys)
    local desired = {}
    local already_sorted = true
    for i, k in ipairs(keys) do
        desired[i] = name_to_urls[k]
        if desired[i] ~= cur_order[i] then
            already_sorted = false
        end
    end
    if already_sorted then return end

    -- Reorder mpv playlist in-place without interrupting playback
    for target = 1, #desired do
        local want_url = desired[target]
        local found = nil
        for j = target, #cur_order do
            if cur_order[j] == want_url then
                found = j
                break
            end
        end
        if found and found ~= target then
            mp.commandv('playlist-move', found - 1, target - 1)
            local moved = table.remove(cur_order, found)
            table.insert(cur_order, target, moved)
        end
    end

    local sess = state.active_stream_session
    if sess then
        sess.urls = desired
        local pl_pos = mp.get_property_number('playlist-pos', -1)
        if pl_pos and pl_pos >= 0 then
            sess.last_index = pl_pos + 1
        end
        if save_stream_history then save_stream_history() end
    end
end

local function probe_stream_url_name(url)
    if not url or not url:find('^https?://') then return end
    if state.stream_url_names[url] or probed_stream_urls[url] then return end
    probed_stream_urls[url] = true

    local probe_sh = [[
        hdr=$(curl -sSLI --max-time 6 -w '\n__FINAL_URL__:%{url_effective}\n' "$1" 2>/dev/null)
        if ! printf '%s\n' "$hdr" | grep -qi '^content-disposition:'; then
            hdr=$(curl -sSL -D - -o /dev/null -r 0-0 --max-time 6 -w '\n__FINAL_URL__:%{url_effective}\n' "$1" 2>/dev/null)
        fi
        printf '%s\n' "$hdr"
    ]]
    mp.command_native_async({
        name = 'subprocess',
        args = {'sh', '-c', probe_sh, '_', url},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    }, function(success, res)
        if not success or not res or not res.stdout then return end
        local resolved = extract_filename_from_probe(res.stdout)
        if resolved and resolved ~= '' then
            state.stream_url_names[url] = resolved
            local sess = state.active_stream_session
            if sess then
                sess.url_names = sess.url_names or {}
                sess.url_names[url] = resolved
                if is_generic_endpoint_name(sess.title) or sess.title == 'Stream' or sess.title == 'Stream Playlist' then
                    local _, show_guess = U.clean_release_filename(resolved)
                    local n_urls = sess.urls and #sess.urls or 1
                    sess.title = (n_urls > 1 and show_guess and show_guess ~= '') and show_guess or resolved
                end
                if save_stream_history then save_stream_history() end
            end
            sort_stream_playlist()
            if refresh_episodes then refresh_episodes() end
            actions.request_render()
        end
    end)
end

local function stream_history_path()
    return mp.command_native({'expand-path', '~~/iosd_stream_history.json'})
end

local function load_stream_history()
    local p = stream_history_path()
    if not p then return end
    local f = io.open(p, 'r')
    if not f then return end
    local raw = f:read('*a')
    f:close()
    local data = utils.parse_json(raw or '')
    if type(data) == 'table' then
        state.stream_history = data
    end
end

save_stream_history = function()
    local p = stream_history_path()
    if not p then return end
    local f = io.open(p, 'w')
    if not f then return end
    f:write(utils.format_json(state.stream_history or {}) or '[]')
    f:close()
end

local function make_stream_id(urls)
    if not urls or #urls == 0 then return '' end
    return tostring(#urls) .. '|' .. tostring(urls[1]) .. '|' .. tostring(urls[#urls])
end

local function normalize_stream_history()
    local pinned, archived, recent = {}, {}, {}
    for _, item in ipairs(state.stream_history or {}) do
        if item.archived then
            archived[#archived + 1] = item
        elseif item.pinned then
            pinned[#pinned + 1] = item
        else
            recent[#recent + 1] = item
        end
    end
    table.sort(pinned, function(a, b) return (a.updated_at or 0) > (b.updated_at or 0) end)
    table.sort(archived, function(a, b) return (a.updated_at or 0) > (b.updated_at or 0) end)
    table.sort(recent, function(a, b) return (a.updated_at or 0) > (b.updated_at or 0) end)
    local out = {}
    for _, it in ipairs(pinned) do out[#out + 1] = it end
    for i = 1, math.min(10, #recent) do out[#out + 1] = recent[i] end
    for _, it in ipairs(archived) do out[#out + 1] = it end
    state.stream_history = out
end

function actions.get_visible_stream_history()
    local out = {}
    for _, item in ipairs(state.stream_history or {}) do
        if not item.archived then out[#out + 1] = item end
    end
    return out
end

function actions.get_archived_stream_history()
    local out = {}
    for _, item in ipairs(state.stream_history or {}) do
        if item.archived then out[#out + 1] = item end
    end
    return out
end

function actions.toggle_stream_archive(hist_id)
    for _, item in ipairs(state.stream_history or {}) do
        if item.id == hist_id then
            item.archived = not item.archived
            if item.archived then item.pinned = false end
            normalize_stream_history()
            save_stream_history()
            actions.toast(item.archived and ('📦 ' .. I18N.t(state, 'toast_archived')) or ('📤 ' .. I18N.t(state, 'toast_unarchived')), 1800)
            actions.request_render()
            return
        end
    end
end

function actions.toggle_stream_favorite(hist_id)
    for _, item in ipairs(state.stream_history or {}) do
        if item.id == hist_id then
            item.pinned = not item.pinned
            normalize_stream_history()
            save_stream_history()
            actions.toast(item.pinned and ('★ ' .. I18N.t(state, 'toast_pinned')) or ('☆ ' .. I18N.t(state, 'toast_unpinned')), 1800)
            actions.request_render()
            return
        end
    end
end

function actions.delete_stream_history_item(hist_id)
    for i, item in ipairs(state.stream_history or {}) do
        if item.id == hist_id then
            table.remove(state.stream_history, i)
            if state.active_stream_session and state.active_stream_session.id == hist_id then
                state.active_stream_session = nil
            end
            save_stream_history()
            actions.toast('🗑 ' .. I18N.t(state, 'toast_stream_del'), 1800)
            actions.request_render()
            return
        end
    end
end

function actions.open_stream_history_ctx(item)
    if not item then return end
    state.stream_ctx_item = item
    state.stream_ctx_prev_popup = state.active_popup
    state.active_popup = 'stream_ctx_dialog'
    actions.request_render()
end

function actions.close_stream_history_ctx()
    state.stream_ctx_item = nil
    local prev = state.stream_ctx_prev_popup
    state.stream_ctx_prev_popup = nil
    if prev == 'stream_dialog' or prev == 'stream_manual_dialog' or prev == 'stream_archive' then
        state.active_popup = prev
    else
        state.active_popup = nil
    end
    actions.request_render()
end

function actions.record_stream_ext_sub(sub_path)
    local sess = state.active_stream_session
    if not sess or not sub_path or sub_path == '' then return end
    local idx_k = tostring(math.max(1, state.current_ep_index or 1))
    sess.ext_subs = sess.ext_subs or {}
    sess.ext_subs[idx_k] = sess.ext_subs[idx_k] or {}
    for _, existing in ipairs(sess.ext_subs[idx_k]) do
        if existing == sub_path then return end
    end
    sess.ext_subs[idx_k][#sess.ext_subs[idx_k] + 1] = sub_path
    save_stream_history()
end

local last_stream_save_t = 0
local function update_stream_session_progress(force)
    local sess = state.active_stream_session
    if not sess or state.idle then return end
    local now = mp.get_time()
    if not force and (now - last_stream_save_t) < 5.0 then return end
    last_stream_save_t = now
    local cur_pos = mp.get_property_number('time-pos', state.time or 0) or 0
    local pl_pos = mp.get_property_number('playlist-pos', -1)
    if pl_pos and pl_pos >= 0 then
        sess.last_index = pl_pos + 1
    else
        sess.last_index = math.max(1, state.current_ep_index or 1)
    end
    if cur_pos > 1 then
        sess.last_time = math.floor(cur_pos)
    end
    local aid = mp.get_property('aid')
    if aid and aid ~= '' and aid ~= 'auto' then sess.aid = tostring(aid) end
    sess.updated_at = os.time()
    save_stream_history()
end

load_stream_history()

function actions.get_clipboard_text()
    local cmds = {
        {'wl-paste', '--no-newline'},
        {'xclip', '-o', '-selection', 'clipboard'},
        {'xsel', '-ob'},
    }
    for _, args in ipairs(cmds) do
        local res = mp.command_native({
            name = 'subprocess',
            args = args,
            capture_stdout = true,
            capture_stderr = true,
            playback_only = false,
        })
        if res and res.status == 0 and res.stdout then
            local txt = res.stdout:match('^%s*(.-)%s*$')
            if txt and txt ~= '' then
                return txt
            end
        end
    end
    return nil
end

function actions.get_clipboard_urls()
    local txt = actions.get_clipboard_text()
    if not txt then return {} end
    return actions.parse_stream_urls(txt)
end

function actions.get_clipboard_url()
    local urls = actions.get_clipboard_urls()
    return urls[1]
end

function actions.open_local_file_picker()
    state.active_popup = nil
    actions.stop_stream_input()
    actions.request_render()
    local cmd = [[
        if command -v zenity >/dev/null 2>&1; then
            zenity --file-selection --multiple --separator=$'\n' --title="Open Video" \
                --file-filter="Videos | *.mkv *.mp4 *.avi *.webm *.mov *.m4v *.ts *.flv *.wmv" \
                --file-filter="All Files | *"
        elif command -v kdialog >/dev/null 2>&1; then
            kdialog --getopenfilename "$HOME" "Videos (*.mkv *.mp4 *.avi *.webm *.mov *.m4v *.ts)" --multiple --separate-output
        elif command -v yad >/dev/null 2>&1; then
            yad --file --multiple --separator=$'\n' --title="Open Video"
        else
            exit 127
        fi
    ]]
    mp.command_native_async({
        name = 'subprocess',
        args = {'sh', '-c', cmd},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    }, function(success, res)
        if not success or not res then return end
        if res.status == 127 then
            actions.toast('⚠ ' .. I18N.t(state, 'toast_no_picker'), 2600)
            return
        end
        if res.status == 0 and res.stdout and res.stdout ~= '' then
            local files = {}
            for line in res.stdout:gmatch('[^\r\n]+') do
                local f = U.trim(line)
                if f ~= '' then files[#files + 1] = f end
            end
            if #files > 0 then
                state.active_stream_session = nil
                mp.commandv('loadfile', files[1], 'replace')
                for i = 2, #files do
                    mp.commandv('loadfile', files[i], 'append')
                end
                mp.set_property_bool('pause', false)
            end
        end
    end)
end

local active_stream_input_binds = {}

function actions.stop_stream_input()
    for _, bname in ipairs(active_stream_input_binds) do
        mp.remove_key_binding(bname)
    end
    active_stream_input_binds = {}
end

function actions.open_manual_stream_dialog()
    actions.stop_stream_input()
    state.stream_dialog_url = nil
    state.stream_dialog_urls = nil
    state.stream_input_text = ''
    state.stream_dialog_vis = 1.0
    state.active_popup = 'stream_manual_dialog'
    state.target_vis = 1.0
    if state.vis < 0.05 then state.vis = 1.0 end

    local function bind(key, name, fn, flags)
        mp.add_forced_key_binding(key, name, fn, flags)
        active_stream_input_binds[#active_stream_input_binds + 1] = name
    end

    bind('ESC', 'iosd_sinp_esc', function()
        actions.close_stream_dialog()
    end)
    bind('ENTER', 'iosd_sinp_enter', function()
        actions.play_stream_url(state.stream_input_text)
    end)
    bind('KP_ENTER', 'iosd_sinp_kp_enter', function()
        actions.play_stream_url(state.stream_input_text)
    end)
    bind('BS', 'iosd_sinp_bs', function()
        local s = state.stream_input_text or ''
        if s ~= '' then
            state.stream_input_text = s:gsub('[%z\1-\127\194-\244][\128-\191]*$', '')
            actions.request_render()
        end
    end, {repeatable = true})
    bind('Ctrl+BS', 'iosd_sinp_clr1', function()
        state.stream_input_text = ''
        actions.request_render()
    end)
    bind('Ctrl+u', 'iosd_sinp_clr2', function()
        state.stream_input_text = ''
        actions.request_render()
    end)
    local function do_paste()
        local clip = actions.get_clipboard_text()
        if clip and clip ~= '' then
            local cur = state.stream_input_text or ''
            local sep = (cur ~= '' and cur:sub(-1) ~= '\n') and '\n' or ''
            state.stream_input_text = cur .. sep .. clip
            actions.request_render()
        end
    end
    bind('Ctrl+v', 'iosd_sinp_paste1', do_paste)
    bind('Ctrl+V', 'iosd_sinp_paste2', do_paste)
    bind('Ctrl+ر', 'iosd_sinp_paste3', do_paste)
    bind('SPACE', 'iosd_sinp_space', function()
        state.stream_input_text = (state.stream_input_text or '') .. ' '
        actions.request_render()
    end)
    bind('ANY_UNICODE', 'iosd_sinp_uni', function(ev)
        if ev and (ev.event == 'down' or ev.event == 'repeat') and ev.key_text and ev.key_text ~= '' then
            local b = ev.key_text:byte(1)
            if b and b >= 32 then
                state.stream_input_text = (state.stream_input_text or '') .. ev.key_text
                actions.request_render()
            end
        end
    end, {repeatable = true, complex = true})

    start_anim()
    actions.request_render()
end

function actions.open_stream_dialog(url_or_list)
    local urls
    if type(url_or_list) == 'table' then
        urls = url_or_list
    elseif type(url_or_list) == 'string' then
        urls = actions.parse_stream_urls(url_or_list)
    else
        urls = actions.get_clipboard_urls()
    end
    if not urls or #urls == 0 then
        actions.open_manual_stream_dialog()
        return
    end
    actions.stop_stream_input()
    state.stream_dialog_urls = urls
    state.stream_dialog_url = urls[1]
    state.stream_dialog_vis = 1.0
    state.active_popup = 'stream_dialog'
    state.target_vis = 1.0
    if state.vis < 0.05 then state.vis = 1.0 end
    start_anim()
    actions.request_render()
end

function actions.play_stream_urls(urls, hist_entry)
    if not urls or #urls == 0 then
        actions.toast('⚠ ' .. I18N.t(state, 'toast_bad_url'), 2200)
        return
    end
    actions.stop_stream_input()
    state.stream_dialog_url = nil
    state.stream_dialog_urls = nil
    state.stream_input_text = nil
    state.stream_dialog_vis = 0.0
    state.active_popup = nil
    state.from_find = false
    state.find_episodes = nil
    state.current_find_ep = nil

    -- Match or create history entry (keep max 3 recent)
    local sid = (hist_entry and hist_entry.id) or make_stream_id(urls)
    local entry = nil
    for i, item in ipairs(state.stream_history or {}) do
        if item.id == sid then
            entry = table.remove(state.stream_history, i)
            break
        end
    end
    if not entry then
        local base_t = url_display_name(urls[1])
        local _, show_guess = U.clean_release_filename(base_t)
        local disp_title = (#urls > 1 and show_guess and show_guess ~= '') and show_guess or base_t
        if not disp_title or disp_title == '' then
            disp_title = (#urls > 1) and 'Stream Playlist' or 'Stream'
        end
        entry = {
            id = sid,
            title = disp_title,
            urls = urls,
            url_names = {},
            last_index = 1,
            last_time = 0,
            ext_subs = {},
            updated_at = os.time(),
        }
    else
        entry.urls = urls
        entry.updated_at = os.time()
        if type(entry.url_names) == 'table' then
            for u, n in pairs(entry.url_names) do
                if n and n ~= '' then state.stream_url_names[u] = n end
            end
        end
    end
    local resume_idx = U.clamp(1, tonumber(entry.last_index) or 1, #urls)
    local resume_url = urls[resume_idx]

    -- Sort immediately if all URL names are already known/cached
    local all_named = (#urls > 1)
    if all_named then
        for _, u in ipairs(urls) do
            if url_display_name(u) == '' then
                all_named = false
                break
            end
        end
    end
    if all_named then
        local keys, k2u = {}, {}
        for i, u in ipairs(urls) do
            local k = url_display_name(u) .. '\0' .. tostring(i)
            keys[#keys + 1] = k
            k2u[k] = u
        end
        U.natsort(keys)
        local sorted_urls = {}
        for i, k in ipairs(keys) do
            sorted_urls[i] = k2u[k]
            if sorted_urls[i] == resume_url then
                resume_idx = i
            end
        end
        urls = sorted_urls
        entry.urls = urls
        entry.last_index = resume_idx
    end

    for _, u in ipairs(urls) do
        if url_display_name(u) == '' then
            probe_stream_url_name(u)
        end
    end
    table.insert(state.stream_history, 1, entry)
    normalize_stream_history()
    save_stream_history()

    state.active_stream_session = entry
    local resume_t = tonumber(entry.last_time) or 0
    state.pending_stream_resume = {
        index = resume_idx,
        time = resume_t,
        aid = entry.aid,
    }

    state.stream_opening = true
    state.stream_loading = true
    start_anim()
    if resume_t > 5 or resume_idx > 1 then
        actions.toast('🔗 ' .. I18N.t(state, 'toast_resumed'), 2200)
    else
        actions.toast('🔗 ' .. I18N.t(state, 'toast_stream_open'), 2000)
    end

    mp.commandv('loadfile', urls[1], 'replace')
    for i = 2, #urls do
        mp.commandv('loadfile', urls[i], 'append')
    end
    if #urls > 1 and resume_idx > 1 then
        mp.commandv('playlist-play-index', resume_idx - 1)
    end
    mp.set_property_bool('pause', false)
    actions.request_render()
end

function actions.play_stream_url(raw)
    local urls = actions.parse_stream_urls(raw)
    actions.play_stream_urls(urls)
end

function actions.close_stream_dialog()
    actions.stop_stream_input()
    state.stream_dialog_url = nil
    state.stream_dialog_urls = nil
    state.stream_input_text = nil
    state.stream_dialog_vis = 0.0
    if state.active_popup == 'stream_dialog' or state.active_popup == 'stream_manual_dialog' then
        state.active_popup = nil
    end
    actions.request_render()
end

-- ============================================================================
-- Standalone Smart HDR / SDR Profile Switcher (Reads Find Profiles + Seamless Restart)
-- ============================================================================
local DEFAULT_MPV_BOTH = [[
vo=gpu-next
gpu-api=vulkan
hwdec=nvdec-copy
vd-lavc-threads=4
swapchain-depth=2
gpu-shader-cache-dir={shader_cache}
volume-max=150
profile=high-quality
scale=ewa_lanczossharp
cscale=ewa_lanczossharp
sharpen=0.0
cache=yes
demuxer-max-bytes=150MiB
demuxer-max-back-bytes=50MiB
demuxer-readahead-secs=20
network-timeout=15
stream-lavf-o-append=reconnect=1
stream-lavf-o-append=reconnect_streamed=1
stream-lavf-o-append=reconnect_delay_max=5
osc=no
osd-bar=no
input-default-bindings=no
input-vo-keyboard=yes
keep-open=yes
save-position-on-quit=yes
osd-on-seek=no
slang=ar,ara,arabic
alang=ja,jpn,jp,en,eng
sub-auto=fuzzy
sub-fonts-dir={fonts_dir}
sub-font=Calibri
sub-bold=yes
sub-font-size=48
sub-color="#FFFFFF"
sub-border-size=1.0
sub-border-color="#000000"
sub-shadow-offset=1
sub-shadow-color="#000000"
sub-margin-y=40
msg-level=all=error
]]

local DEFAULT_MPV_SDR = [[
target-colorspace-hint=no
]]

local DEFAULT_MPV_HDR = [[
gpu-api=vulkan
hwdec=nvdec-copy
hr-seek=no
dither-depth=10
dither=fruit
temporal-dither=no
target-colorspace-hint=yes
target-colorspace-hint-mode=target
target-peak=1000
target-contrast=inf
tone-mapping=clip
hdr-compute-peak=no
gamut-mapping-mode=clip
inverse-tone-mapping=no
allow-delayed-peak-detect=no
sub-color=0.68/0.68/0.68/1.0
]]

local function run_toggle_hdr_script(arg)
    local home = os.getenv('HOME') or ''
    local local_bin = home .. '/.local/bin/toggle-hdr.sh'
    local script = utils.file_info(local_bin) and local_bin or 'toggle-hdr.sh'
    mp.command_native({
        name = 'subprocess',
        args = {script, arg},
        playback_only = false,
        capture_stdout = true,
        capture_stderr = true,
    })
end

local function run_toggle_hdr_script_async(arg, on_done)
    local home = os.getenv('HOME') or ''
    local local_bin = home .. '/.local/bin/toggle-hdr.sh'
    local script = utils.file_info(local_bin) and local_bin or 'toggle-hdr.sh'
    mp.command_native_async({
        name = 'subprocess',
        args = {script, arg},
        playback_only = false,
        capture_stdout = true,
        capture_stderr = true,
    }, function()
        if on_done then on_done() end
    end)
end

local function is_externally_controlled()
    if iosd_opts.live_hdr_swap == true then return true end
    local ipc = mp.get_property('input-ipc-server')
    if ipc and ipc ~= '' then return true end
    local infile = mp.get_property('input-file')
    if infile and infile ~= '' then return true end
    local scripts = tostring(mp.get_property('scripts') or ''):lower()
    if scripts:find('syncplay') ~= nil then return true end
    local sp_env = os.getenv('SYNCPLAY')
    if sp_env and sp_env ~= '' then return true end
    local idle_opt = mp.get_property('idle')
    if (idle_opt == 'yes' or idle_opt == 'once')
        and mp.get_property('force-window') ~= 'no'
        and mp.get_property('input-terminal') == 'no' then
        return true
    end
    return false
end
actions.is_externally_controlled = is_externally_controlled

local function load_find_profile_configs()
    local home = os.getenv('HOME') or ''
    local xdg_cfg = os.getenv('XDG_CONFIG_HOME')
    local xdg_cache = os.getenv('XDG_CACHE_HOME')
    local cfg_dir = (xdg_cfg and xdg_cfg ~= '') and (xdg_cfg .. '/find') or (home .. '/.config/find')
    local cache_dir = (xdg_cache and xdg_cache ~= '') and (xdg_cache .. '/find') or (home .. '/.cache/find')
    local shader_cache = cache_dir .. '/mpv_shaders'
    local fonts_dir = home .. '/.local/share/fonts'

    local both_raw, sdr_raw, hdr_raw = DEFAULT_MPV_BOTH, DEFAULT_MPV_SDR, DEFAULT_MPV_HDR
    local cf = io.open(cfg_dir .. '/config.json', 'r')
    if cf then
        local raw = cf:read('*a')
        cf:close()
        local data = utils.parse_json(raw or '')
        if type(data) == 'table' then
            if type(data.mpv_both_config) == 'string' and data.mpv_both_config ~= '' then
                both_raw = data.mpv_both_config
            end
            if type(data.mpv_sdr_config) == 'string' and data.mpv_sdr_config ~= '' then
                sdr_raw = data.mpv_sdr_config
            end
            if type(data.mpv_hdr_config) == 'string' and data.mpv_hdr_config ~= '' then
                hdr_raw = data.mpv_hdr_config
            end
        end
    end

    return both_raw, sdr_raw, hdr_raw, cache_dir, shader_cache, fonts_dir
end

local function parse_profile_kv(raw_str, shader_cache, fonts_dir)
    local ordered, map = {}, {}
    local expanded = (raw_str or ''):gsub('{shader_cache}', shader_cache or ''):gsub('{fonts_dir}', fonts_dir or '')
    for line in expanded:gmatch('[^\r\n]+') do
        local ln = U.trim(line)
        if ln ~= '' and ln:sub(1, 1) ~= '#' and ln:sub(1, 1) ~= '[' then
            local k, v = ln:match('^([^=]+)=(.*)$')
            if k then
                local nk = U.trim(k):gsub('_', '-')
                if nk ~= 'profile-cond' then
                    local nv = U.trim(v or '')
                    if (#nv >= 2) and ((nv:sub(1, 1) == '"' and nv:sub(-1) == '"') or (nv:sub(1, 1) == "'" and nv:sub(-1) == "'")) then
                        nv = nv:sub(2, -2)
                    end
                    ordered[#ordered + 1] = {k = nk, v = nv}
                    map[nk] = nv
                end
            end
        end
    end
    return ordered, map
end

local live_hdr_baseline = {}
local LIVE_SKIP_KEYS = {
    vo = true,
    ['gpu-api'] = true,
    ['gpu-shader-cache-dir'] = true,
    profile = true,
    ['profile-cond'] = true,
    osc = true,
    ['osd-bar'] = true,
    ['input-default-bindings'] = true,
    ['input-vo-keyboard'] = true,
    ['keep-open'] = true,
    ['save-position-on-quit'] = true,
    ['osd-on-seek'] = true,
    ['msg-level'] = true,
    ['sub-fonts-dir'] = true,
    hwdec = true,
}

local function build_standalone_profile_conf(target_hdr)
    local both_raw, sdr_raw, hdr_raw, cache_dir, shader_cache, fonts_dir = load_find_profile_configs()
    mp.command_native({name = 'subprocess', args = {'mkdir', '-p', shader_cache}, playback_only = false})

    local function fmt_vars(s)
        return s:gsub('{shader_cache}', shader_cache):gsub('{fonts_dir}', fonts_dir)
    end
    local function norm_key(k)
        return U.trim(k):gsub('_', '-')
    end

    local mode_lines, overridden = {}, {}
    for line in fmt_vars(target_hdr and hdr_raw or sdr_raw):gmatch('[^\r\n]+') do
        local ln = U.trim(line)
        if ln ~= '' and ln:sub(1, 1) ~= '#' and ln:sub(1, 1) ~= '[' then
            local k = ln:match('^([^=]+)=')
            if k then
                local nk = norm_key(k)
                if nk ~= 'profile-cond' then
                    overridden[nk] = true
                    mode_lines[#mode_lines + 1] = ln
                end
            else
                mode_lines[#mode_lines + 1] = ln
            end
        end
    end

    local final_lines = {}
    for line in fmt_vars(both_raw):gmatch('[^\r\n]+') do
        local ln = U.trim(line)
        if ln ~= '' and ln:sub(1, 1) ~= '#' and ln:sub(1, 1) ~= '[' then
            local k = ln:match('^([^=]+)=')
            if k then
                local nk = norm_key(k)
                if nk == 'osc' then
                    ln = 'osc=no'
                elseif nk == 'osd-bar' then
                    ln = 'osd-bar=no'
                end
                if not overridden[nk] then
                    final_lines[#final_lines + 1] = ln
                end
            else
                final_lines[#final_lines + 1] = ln
            end
        end
    end

    for _, ml in ipairs(mode_lines) do
        final_lines[#final_lines + 1] = ml
    end

    local out_path = cache_dir .. (target_hdr and '/mpv_standalone_hdr.conf' or '/mpv_standalone_sdr.conf')
    local f = io.open(out_path, 'w')
    if f then
        f:write(table.concat(final_lines, '\n') .. '\n')
        f:close()
        return out_path
    end
    return nil
end

function actions.toggle_auto_hdr_swap()
    if state.from_find then return end
    state.auto_hdr_swap = not state.auto_hdr_swap
    save_osd_conf()
    actions.toast('🎬 ' .. I18N.t(state, 'opt_auto_hdr_swap') .. ': ' .. (state.auto_hdr_swap and I18N.t(state, 'on') or I18N.t(state, 'disabled')), 1800)
    actions.request_render()
end

function actions.toggle_standalone_episodes()
    state.standalone_episodes = not state.standalone_episodes
    save_osd_conf()
    refresh_episodes()
    load_auto_skip_for_current_show()
    rebuild_skip_segments()
    actions.toast('📺 ' .. I18N.t(state, 'opt_standalone_eps') .. ': ' .. (state.standalone_episodes and I18N.t(state, 'on') or I18N.t(state, 'disabled')), 1800)
    actions.request_render()
end

function actions.set_after_playback(mode, silent)
    local valid = (mode == 'repeat' or mode == 'exit_fs' or mode == 'exit' or mode == 'nothing')
    local m = valid and mode or 'nothing'
    state.after_playback = m
    save_osd_conf()
    if MPC and MPC.sync_after_playback then
        MPC.sync_after_playback(m)
    end
    if not silent then
        local lbl_key = 'after_' .. m
        actions.toast('⏹ ' .. I18N.t(state, 'opt_after_playback') .. ': ' .. I18N.t(state, lbl_key), 1800)
    end
    actions.request_render()
end

local last_eof_handled = false
local last_nav_ev_ts = 0

local function record_find_nav_event(dir_str)
    local cur_p = state.file_path or mp.get_property('path') or ''
    local cur_pos = mp.get_property_number('time-pos', state.time or 0) or (state.time or 0)
    local cur_dur = mp.get_property_number('duration', state.duration or 0) or (state.duration or 0)
    local now_t = os.time()
    last_nav_ev_ts = mp.get_time()
    mp.set_property_native('user-data/find-nav-event', {
        dir = dir_str,
        from_path = cur_p,
        pos = cur_pos,
        dur = cur_dur,
        ts = now_t,
    })
end

local function handle_playback_end_action(reason_path)
    if state.idle or state.reloading_quality or state.restarting_for_hdr then return end
    local lf = mp.get_property_native('loop-file')
    if lf == true or lf == 'inf' or lf == 'yes' then return end
    -- Never trigger end-of-playback action mid-series while more episodes remain
    if has_next_episode_item() then return end

    local act = state.after_playback or 'nothing'
    if act == 'repeat' then
        if mp.get_property('path') and mp.get_property('path') ~= '' then
            mp.commandv('seek', 0, 'absolute+exact')
            mp.set_property_bool('pause', false)
        elseif reason_path and reason_path ~= '' then
            mp.commandv('loadfile', reason_path)
        end
    elseif act == 'exit_fs' then
        if state.fullscreen then
            mp.set_property_bool('fullscreen', false)
        end
    elseif act == 'exit' then
        mp.command('quit')
    end
end

function actions.close_hdr_dialog()
    state.hdr_dialog_target = nil
    state.hdr_prompt_dismissed_path = state.file_path
    if state.active_popup == 'hdr_swap_dialog' then
        state.active_popup = nil
    end
    actions.request_render()
end

function actions.apply_hdr_profile_live(target_hdr)
    if state.from_find then return end
    local cur_path = mp.get_property('path') or state.file_path or ''
    state.hdr_dialog_target = nil
    if state.active_popup == 'hdr_swap_dialog' then
        state.active_popup = nil
    end

    local both_raw, sdr_raw, hdr_raw, _, shader_cache, fonts_dir = load_find_profile_configs()
    local _, both_map = parse_profile_kv(both_raw, shader_cache, fonts_dir)
    local sdr_kv = parse_profile_kv(sdr_raw, shader_cache, fonts_dir)
    local hdr_kv = parse_profile_kv(hdr_raw, shader_cache, fonts_dir)

    for _, kv in ipairs(hdr_kv) do
        if not LIVE_SKIP_KEYS[kv.k] and live_hdr_baseline[kv.k] == nil then
            live_hdr_baseline[kv.k] = mp.get_property(kv.k)
        end
    end
    for _, kv in ipairs(sdr_kv) do
        if not LIVE_SKIP_KEYS[kv.k] and live_hdr_baseline[kv.k] == nil then
            live_hdr_baseline[kv.k] = mp.get_property(kv.k)
        end
    end

    local ext_ctrl = is_externally_controlled()
    run_toggle_hdr_script_async(target_hdr and '--on' or '--off', function()
        if target_hdr then
            for _, kv in ipairs(hdr_kv) do
                if not LIVE_SKIP_KEYS[kv.k] and not (ext_ctrl and kv.k == 'hr-seek') then
                    mp.set_property(kv.k, kv.v)
                end
            end
            if mp.get_property('target-colorspace-hint') ~= 'yes' then
                mp.set_property('target-colorspace-hint', 'yes')
            end
        else
            for _, kv in ipairs(hdr_kv) do
                if not LIVE_SKIP_KEYS[kv.k] and not (ext_ctrl and kv.k == 'hr-seek') then
                    local restore_v = live_hdr_baseline[kv.k]
                    if restore_v == nil then restore_v = both_map[kv.k] end
                    if restore_v ~= nil then
                        mp.set_property(kv.k, restore_v)
                    end
                end
            end
            for _, kv in ipairs(sdr_kv) do
                if not LIVE_SKIP_KEYS[kv.k] and not (ext_ctrl and kv.k == 'hr-seek') then
                    mp.set_property(kv.k, kv.v)
                end
            end
        end
        state.standalone_hdr = (target_hdr == true)
        state.hdr_swapped = true
        state.hdr_swapped_path = cur_path
        actions.toast('🎬 ' .. I18N.t(state, target_hdr and 'toast_hdr_live_on' or 'toast_hdr_live_off'), 2000, {force = true})
        actions.request_render()
    end)
end

local function perform_hdr_swap_restart(target_hdr)
    local cur_path = mp.get_property('path') or state.file_path
    if not cur_path or cur_path == '' then return end

    local conf_path = build_standalone_profile_conf(target_hdr)
    if not conf_path then return end

    state.hdr_dialog_target = nil
    if state.active_popup == 'hdr_swap_dialog' then
        state.active_popup = nil
    end
    state.restarting_for_hdr = true

    run_toggle_hdr_script(target_hdr and '--on' or '--off')

    local args = {
        'mpv',
        '--include=' .. conf_path,
        '--no-resume-playback',
        '--script-opts-append=iosd-hdr_swapped=yes',
        '--script-opts-append=iosd-standalone_hdr=' .. (target_hdr and 'yes' or 'no'),
    }

    local pos = mp.get_property_number('time-pos', 0) or 0
    if pos > 1.0 then
        args[#args + 1] = string.format('--start=%.2f', pos)
    end
    if mp.get_property_bool('pause', false) then
        args[#args + 1] = '--pause'
    end
    if mp.get_property_bool('fullscreen', false) then
        args[#args + 1] = '--fs'
    end

    local vol = mp.get_property_number('volume', 100)
    if vol then args[#args + 1] = '--volume=' .. tostring(math.floor(vol + 0.5)) end
    if mp.get_property_bool('mute', false) then args[#args + 1] = '--mute=yes' end

    local spd = mp.get_property_number('speed', 1.0)
    if spd and math.abs(spd - 1.0) > 0.01 then args[#args + 1] = string.format('--speed=%.2f', spd) end

    local aid = mp.get_property('aid')
    if aid and aid ~= '' and aid ~= 'auto' then args[#args + 1] = '--aid=' .. tostring(aid) end
    local adelay = mp.get_property_number('audio-delay', 0)
    if adelay and math.abs(adelay) > 0.005 then args[#args + 1] = string.format('--audio-delay=%.2f', adelay) end

    -- Preserve active subtitle (internal or external)
    local cur_sid = tostring(mp.get_property_native('sid') or 'no')
    local ext_sub_added = false
    if cur_sid == 'no' or cur_sid == 'false' or cur_sid == '' then
        args[#args + 1] = '--sid=no'
    else
        for _, t in ipairs(state.tracks or {}) do
            if t.type == 'sub' and tostring(t.id) == cur_sid then
                if t.external and t['external-filename'] and t['external-filename'] ~= '' then
                    args[#args + 1] = '--sub-file=' .. tostring(t['external-filename'])
                    ext_sub_added = true
                end
                break
            end
        end
        if not ext_sub_added then
            args[#args + 1] = '--sid=' .. cur_sid
        end
    end

    local sec_sid = tostring(mp.get_property_native('secondary-sid') or 'no')
    if sec_sid ~= 'no' and sec_sid ~= 'false' and sec_sid ~= '' then
        args[#args + 1] = '--secondary-sid=' .. sec_sid
    end
    if not mp.get_property_bool('sub-visibility', true) then
        args[#args + 1] = '--sub-visibility=no'
    end
    local sdelay = mp.get_property_number('sub-delay', 0)
    if sdelay and math.abs(sdelay) > 0.005 then args[#args + 1] = string.format('--sub-delay=%.2f', sdelay) end
    local sscale = mp.get_property_number('sub-scale', 1.0)
    if sscale and math.abs(sscale - 1.0) > 0.01 then args[#args + 1] = string.format('--sub-scale=%.2f', sscale) end
    local spos = mp.get_property_number('sub-pos', 100)
    if spos and math.floor(spos + 0.5) ~= 100 then args[#args + 1] = '--sub-pos=' .. tostring(math.floor(spos + 0.5)) end

    if mp.get_property_bool('deband', false) then args[#args + 1] = '--deband=yes' end
    local sharp = mp.get_property_number('sharpen', 0)
    if sharp and sharp > 0 then args[#args + 1] = string.format('--sharpen=%.2f', sharp) end
    for _, prop in ipairs({'brightness', 'contrast', 'saturation', 'gamma'}) do
        local pv = mp.get_property_number(prop, 0)
        if pv and pv ~= 0 then args[#args + 1] = '--' .. prop .. '=' .. tostring(math.floor(pv + 0.5)) end
    end
    local vzoom = mp.get_property_number('video-zoom', 0)
    if vzoom and math.abs(vzoom) > 0.005 then args[#args + 1] = string.format('--video-zoom=%.2f', vzoom) end
    local vrot = mp.get_property_number('video-rotate', 0)
    if vrot and vrot ~= 0 then args[#args + 1] = '--video-rotate=' .. tostring(vrot) end
    local vaspect = mp.get_property('video-aspect-override', '-1')
    if vaspect and vaspect ~= '-1' and vaspect ~= '' and vaspect ~= 'no' then
        args[#args + 1] = '--video-aspect-override=' .. vaspect
    end

    local shaders = mp.get_property_native('glsl-shaders') or {}
    if type(shaders) == 'table' and #shaders > 0 then
        args[#args + 1] = '--glsl-shaders=' .. table.concat(shaders, ':')
    end

    args[#args + 1] = '--'
    args[#args + 1] = cur_path

    mp.command_native_async({
        name = 'subprocess',
        args = args,
        detach = true,
        playback_only = false,
    }, function() end)

    mp.add_timeout(0.15, function()
        mp.command('quit')
    end)
end

function actions.perform_hdr_swap(target_hdr)
    if state.from_find then return end
    if is_externally_controlled() then
        actions.apply_hdr_profile_live(target_hdr)
        return
    end

    local both_raw, sdr_raw, hdr_raw, _, shader_cache, fonts_dir = load_find_profile_configs()
    local _, both_map = parse_profile_kv(both_raw, shader_cache, fonts_dir)
    local _, mode_map = parse_profile_kv(target_hdr and hdr_raw or sdr_raw, shader_cache, fonts_dir)

    local need_vo = mode_map['vo'] or both_map['vo']
    local cur_vo = mp.get_property('current-vo') or mp.get_property('vo') or ''
    local need_api = mode_map['gpu-api'] or both_map['gpu-api']
    local cur_api = mp.get_property('gpu-api') or ''

    local vo_mismatch = need_vo and need_vo ~= '' and need_vo ~= 'auto' and cur_vo ~= '' and cur_vo ~= need_vo
    local api_mismatch = need_api and need_api ~= '' and need_api ~= 'auto' and cur_api ~= '' and cur_api ~= 'auto' and cur_api ~= need_api

    if vo_mismatch or api_mismatch then
        perform_hdr_swap_restart(target_hdr)
    else
        actions.apply_hdr_profile_live(target_hdr)
    end
end

local function check_standalone_hdr_mismatch()
    if state.from_find or state.restarting_for_hdr then return end
    local cur_path = state.file_path or mp.get_property('path') or ''
    if cur_path == '' then return end

    if state.hdr_swapped then
        if not state.hdr_swapped_path then
            state.hdr_swapped_path = cur_path
        end
        if state.hdr_swapped_path == cur_path then
            return
        else
            state.hdr_swapped = false
            state.hdr_swapped_path = nil
        end
    end

    local vp = mp.get_property_native('video-params')
    if not vp or not vp.gamma then return end

    local content_is_hdr = (vp.gamma == 'pq' or vp.gamma == 'hlg')
    local profile_is_hdr = (mp.get_property('target-colorspace-hint') == 'yes')

    if content_is_hdr ~= profile_is_hdr then
        if state.auto_hdr_swap then
            actions.toast('🎬 ' .. I18N.t(state, 'toast_hdr_swap') .. ' ' .. (content_is_hdr and 'HDR' or 'SDR') .. '...', 1500)
            actions.perform_hdr_swap(content_is_hdr)
        elseif state.hdr_prompt_dismissed_path ~= cur_path and state.active_popup ~= 'hdr_swap_dialog' then
            state.hdr_dialog_target = content_is_hdr and 'hdr' or 'sdr'
            state.active_popup = 'hdr_swap_dialog'
            state.target_vis = 1.0
            if state.vis < 0.05 then state.vis = 1.0 end
            start_anim()
            actions.request_render()
        end
    end
end

local idle_clip_checked = false
mp.observe_property('idle-active', 'bool', function(_, idle)
    state.idle = (idle == true)
    if idle and not idle_clip_checked then
        idle_clip_checked = true
        if state.osd_style == 'mpc' then
            state.target_vis = 1.0
            state.vis = 1.0
        else
            mp.add_timeout(0.25, function()
                if mp.get_property_bool('idle-active', false) and not state.active_popup and state.osd_style ~= 'mpc' then
                    local urls = actions.get_clipboard_urls()
                    if #urls > 0 then
                        actions.open_stream_dialog(urls)
                    else
                        actions.open_manual_stream_dialog()
                    end
                end
            end)
        end
    elseif not idle then
        idle_clip_checked = false
        if state.active_popup == 'stream_dialog' or state.active_popup == 'stream_manual_dialog' then
            actions.close_stream_dialog()
        end
    end
    actions.request_render()
end)

function actions.get_osd_style_label()
    if state.osd_style == 'josd' then return 'jOSD'
    elseif state.osd_style == 'mpc' then return 'MPC-HC'
    else return 'iOSD' end
end

function actions.set_osd_style(new_style)
    if new_style ~= 'iosd' and new_style ~= 'josd' and new_style ~= 'mpc' then return end
    local prev = state.osd_style
    if prev == new_style then return end
    if prev == 'mpc' then
        MPC.on_deactivate(state, actions)
    end
    state.osd_style = new_style
    state.active_popup = nil
    last_ass_text = ''
    if new_style == 'mpc' then
        MPC.on_activate(state, actions)
    end
    update_sub_lift()
    save_osd_conf()
    actions.toast('🎨 ' .. I18N.t(state, 'toast_style') .. ': ' .. actions.get_osd_style_label(), 1800)
    actions.request_render()
end

function actions.toggle_osd_style()
    local next_style
    if state.osd_style == 'iosd' then
        next_style = 'josd'
    elseif state.osd_style == 'josd' then
        next_style = 'mpc'
    else
        next_style = 'iosd'
    end
    actions.set_osd_style(next_style)
end

function actions.toggle_osd_lang()
    state.osd_lang = (state.osd_lang == 'ar') and 'en' or 'ar'
    last_ass_text = ''
    save_osd_conf()
    actions.toast('🌐 ' .. I18N.t(state, 'opt_lang') .. ': ' .. I18N.t(state, 'lang_name'), 1800)
    actions.request_render()
end

function actions.toggle_raw_names()
    state.show_raw_names = not state.show_raw_names
    actions.request_render()
end

local toast_timer = nil
function actions.toast(msg, duration_ms, opts)
    if not msg or msg == '' then return end
    if not (opts and opts.force) and mp.get_time() < suppress_toast_until then return end
    if state.osd_style == 'mpc' then
        MPC.set_status_msg(msg, duration_ms)
        actions.request_render()
        return
    end
    state.toast_text = tostring(msg)
    state.toast_target = 1.0
    if toast_timer then toast_timer:kill() end
    toast_timer = mp.add_timeout((duration_ms or 1600) / 1000.0, function()
        state.toast_target = 0.0
        start_anim()
    end)
    if state.toast_vis < 0.99 then
        start_anim()
    end
    actions.request_render()
end

function actions.toggle_deband()
    local next_v = not mp.get_property_bool('deband', false)
    mp.set_property_bool('deband', next_v)
    state.deband = next_v
    actions.request_render()
end

function actions.toggle_night_audio()
    state.night_audio = not state.night_audio
    if state.night_audio then
        mp.commandv('af', 'add', '@night:lavfi=[dynaudnorm=f=75:g=25:p=0.55]')
        actions.toast('🌙 ' .. I18N.t(state, 'toast_night_audio') .. ': ' .. I18N.t(state, 'on'), 1800)
    else
        mp.commandv('af', 'remove', '@night')
        actions.toast('🌙 ' .. I18N.t(state, 'toast_night_audio') .. ': ' .. I18N.t(state, 'disabled'), 1800)
    end
    actions.request_render()
end

local function presets_store_path()
    return mp.command_native({'expand-path', '~~/iosd_presets.json'})
end

local function load_custom_presets()
    local p = presets_store_path()
    if not p then return end
    local f = io.open(p, 'r')
    if not f then return end
    local raw = f:read('*a')
    f:close()
    local data = utils.parse_json(raw or '')
    if type(data) == 'table' then
        state.custom_presets = data
    end
end

local function persist_custom_presets()
    local p = presets_store_path()
    if not p then return end
    local f = io.open(p, 'w')
    if not f then return end
    f:write(utils.format_json(state.custom_presets) or '{}')
    f:close()
end

function actions.save_custom_preset(slot)
    local key = tostring(slot)
    local shaders = mp.get_property_native('glsl-shaders') or {}
    state.custom_presets[key] = {
        shaders = type(shaders) == 'table' and shaders or {},
        deband = mp.get_property_bool('deband', false),
        sharpen = mp.get_property_number('sharpen', 0),
    }
    persist_custom_presets()
    actions.toast('💾 ' .. I18N.t(state, 'toast_preset_save') .. ' ' .. key, 1800)
    actions.request_render()
end

function actions.apply_custom_preset(slot)
    local key = tostring(slot)
    local pr = state.custom_presets[key]
    if not pr then return end
    mp.set_property_native('glsl-shaders', type(pr.shaders) == 'table' and pr.shaders or {})
    mp.set_property_bool('deband', pr.deband == true)
    mp.set_property_number('sharpen', tonumber(pr.sharpen) or 0)
    state.deband = (pr.deband == true)
    actions.toast('✨ ' .. I18N.t(state, 'toast_preset_app') .. ' ' .. key, 1800)
    actions.request_render()
end

function actions.clear_custom_preset(slot)
    local key = tostring(slot)
    state.custom_presets[key] = nil
    persist_custom_presets()
    actions.toast('🗑 ' .. I18N.t(state, 'toast_preset_clr') .. ' ' .. key, 1600)
    actions.request_render()
end

load_custom_presets()

local function render_hold_speed_pill(ass)
    if not state.hold_speed_active then return end
    local sc = state.ui_scale or 1.0
    local is_j = (state.osd_style == 'josd')
    local is_m = (state.osd_style == 'mpc')
    local txt = is_m and '2.0x  >>' or '⚡ 2.0x'
    local font_sz = (is_m and 16 or 18) * sc
    local tw = UI.estimate_text_width(txt, font_sz, true)
    local pw = tw + math.floor((is_m and 28 or 40) * sc)
    local ph = math.floor((is_m and 32 or 42) * sc)
    local cx = math.floor(state.width / 2)
    local cy = math.floor(44 * sc)
    local ax, ay, bx, by = cx - math.floor(pw / 2), cy - math.floor(ph / 2), cx + math.floor(pw / 2), cy + math.floor(ph / 2)

    UI.draw_rect(ass, ax, ay, bx, by, {
        color = is_m and '282828' or (is_j and '0E1012' or '161210'),
        opacity = is_m and 0.96 or 0.94,
        radius = is_m and 0 or math.floor(21 * sc),
        border = is_m and 1 or (1.4 * sc),
        border_color = is_m and 'D9A124' or (is_j and '23A6F5' or 'ffffff'),
        border_opacity = is_m and 1.0 or (is_j and 0.80 or 0.35),
    })
    UI.draw_text(ass, cx, cy, 5, txt, {
        size = font_sz,
        bold = true,
        font = is_m and 'Segoe UI' or nil,
        color = is_m and 'FFFFFF' or (is_j and 'B0E7FF' or 'ffffff'),
        opacity = 1.0,
    })
end

local function render_toast(ass)
    if state.toast_vis <= 0.01 or not state.toast_text then return end
    local sc = state.ui_scale or 1.0
    local v = state.toast_vis
    local is_j = (state.osd_style == 'josd')
    local bidi_txt = I18N.bidi(state, state.toast_text)
    local txt = U.ass_escape(bidi_txt)
    local font_sz = 20 * sc
    local tw = UI.estimate_text_width(state.toast_text, font_sz, true)
    local pw = tw + math.floor(46 * sc)
    local ph = math.floor(48 * sc)
    local cx = math.floor(state.width / 2)
    local cy = math.floor(54 * sc + (1 - v) * (-14 * sc))
    local ax, ay, bx, by = cx - math.floor(pw / 2), cy - math.floor(ph / 2), cx + math.floor(pw / 2), cy + math.floor(ph / 2)

    UI.draw_rect(ass, ax, ay, bx, by, {
        color = is_j and '0E1012' or '161210',
        opacity = 0.94 * v,
        radius = math.floor(24 * sc),
        border = 1.4 * sc,
        border_color = is_j and '23A6F5' or 'ffffff',
        border_opacity = (is_j and 0.70 or 0.28) * v,
    })
    UI.draw_text(ass, cx, cy, 5, txt, {
        size = font_sz,
        bold = true,
        color = is_j and 'B0E7FF' or 'ffffff',
        opacity = v,
    })
end

local function render()
    render_pending = false
    if state.width <= 0 or state.height <= 0 then return end

    hitboxes = {}
    sb_hitboxes = {}
    local ass = UI.new_ass()

    if state.osd_style == 'mpc' then
        MPC.render(ass, state, actions)
    elseif state.osd_style == 'josd' then
        JOSD.render(ass, state, actions)
    else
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

        -- زر تخطي المقدمة/النهاية يظهر حتى لو كانت الواجهة مخفية
        if state.active_skip_segment then
            render_skip_pill(ass)
        else
            actions.clear_overlay_thumb(45)
        end
    end

    if state.stream_loading then
        local sc = state.ui_scale or 1.0
        local cx, cy = math.floor(state.width / 2), math.floor(state.height / 2)
        local r = math.floor(26 * sc)
        local dot_r = math.max(2.5, 4.0 * sc)
        local ang = state.stream_spin_angle or 0
        UI.draw_rect(ass, cx - math.floor(68 * sc), cy - math.floor(54 * sc), cx + math.floor(68 * sc), cy + math.floor(62 * sc), {
            color = '0E1012', opacity = 0.88, radius = math.floor(16 * sc),
            border = 1.2 * sc, border_color = '23A6F5', border_opacity = 0.45,
        })
        for i = 0, 7 do
            local a = ang - i * (math.pi / 4)
            local px = cx + math.cos(a) * r
            local py = cy - math.floor(10 * sc) + math.sin(a) * r
            local op = math.max(0.12, 1.0 - (i / 8))
            UI.draw_circle(ass, px, py, dot_r, {
                color = '23A6F5', opacity = op,
            })
        end
        UI.draw_text(ass, cx, cy + math.floor(38 * sc), 5, U.ass_escape(I18N.bidi(state, I18N.t(state, 'stream_loading'))), {
            size = 13 * sc, bold = true, color = 'ffffff', opacity = 0.92,
        })
    end
    render_hold_speed_pill(ass)
    render_toast(ass)

    -- تجنب إرسال التحديث لـ libass إذا لم تتغير بيانات الـ ASS إطلاقاً (يوفر استهلاك المعالج)
    if ass.text ~= last_ass_text or osd.res_x ~= state.width or osd.res_y ~= state.height then
        last_ass_text = ass.text
        osd.res_x = state.width
        osd.res_y = state.height
        osd.data = ass.text
        osd.z = 1000
        osd:update()
    end
end

local render_timer = mp.add_timeout(0.016, render)
render_timer:kill()

function actions.request_render()
    if not render_pending then
        render_pending = true
        render_timer:kill()
        render_timer:resume()
    end
end

local last_anim_t = mp.get_time()
anim_timer = mp.add_periodic_timer(0.016, function()
    local now = mp.get_time()
    local dt = math.min(0.05, math.max(0.004, now - last_anim_t))
    last_anim_t = now
    local changed = false
    local step = dt / 0.160

    if math.abs(state.vis - state.target_vis) > 0.01 then
        if state.vis < state.target_vis then
            state.vis = math.min(state.target_vis, state.vis + step)
        else
            state.vis = math.max(state.target_vis, state.vis - step)
        end
        changed = true
    elseif state.vis ~= state.target_vis then
        state.vis = state.target_vis
        changed = true
    end

    local target_d = state.drawer_open and 1.0 or 0.0
    if math.abs(state.drawer_vis - target_d) > 0.01 then
        if state.drawer_vis < target_d then
            state.drawer_vis = math.min(target_d, state.drawer_vis + step)
        else
            state.drawer_vis = math.max(target_d, state.drawer_vis - step)
        end
        changed = true
    elseif state.drawer_vis ~= target_d then
        state.drawer_vis = target_d
        changed = true
    end

    if state.osd_style == 'josd' then
        local exp_step = dt / 0.110
        local target_exp = (state.seeking or (state.vis > 0.1 and U.in_rect(state.mouse_x, state.mouse_y, state.slider_rect))) and 1.0 or 0.0
        if math.abs(state.josd_slider_expand - target_exp) > 0.01 then
            if state.josd_slider_expand < target_exp then
                state.josd_slider_expand = math.min(target_exp, state.josd_slider_expand + exp_step)
            else
                state.josd_slider_expand = math.max(target_exp, state.josd_slider_expand - exp_step)
            end
            changed = true
        elseif state.josd_slider_expand ~= target_exp then
            state.josd_slider_expand = target_exp
            changed = true
        end

        local target_vexp = (state.vol_dragging or (state.vis > 0.1 and U.in_rect(state.mouse_x, state.mouse_y, state.vol_rect))) and 1.0 or 0.0
        if math.abs((state.josd_vol_expand or 0.0) - target_vexp) > 0.01 then
            if (state.josd_vol_expand or 0.0) < target_vexp then
                state.josd_vol_expand = math.min(target_vexp, (state.josd_vol_expand or 0.0) + exp_step)
            else
                state.josd_vol_expand = math.max(target_vexp, (state.josd_vol_expand or 0.0) - exp_step)
            end
            changed = true
        elseif (state.josd_vol_expand or 0.0) ~= target_vexp then
            state.josd_vol_expand = target_vexp
            changed = true
        end
    end

    if math.abs(state.toast_vis - state.toast_target) > 0.01 then
        if state.toast_vis < state.toast_target then
            state.toast_vis = math.min(state.toast_target, state.toast_vis + step)
        else
            state.toast_vis = math.max(state.toast_target, state.toast_vis - step)
        end
        changed = true
    elseif state.toast_vis ~= state.toast_target then
        state.toast_vis = state.toast_target
        changed = true
    end

    if state.stream_loading then
        state.stream_spin_angle = ((state.stream_spin_angle or 0) + dt * 6.0) % (math.pi * 2)
        changed = true
    end
    local lift_animating = update_sub_lift(dt)

    if changed then
        render()
    elseif not lift_animating then
        anim_timer:kill()
    end
end)
anim_timer:kill()

start_anim = function()
    if not anim_timer:is_enabled() then
        last_anim_t = mp.get_time()
        anim_timer:resume()
    end
end

local function is_interactive_area(x, y)
    if state.vis <= 0.05 and not state.active_skip_segment then return false end
    if state.active_popup and U.in_rect(x, y, state.popup_rect) then return true end
    if state.drawer_open and U.in_rect(x, y, state.drawer_rect) then return true end
    for _, sb in ipairs(sb_hitboxes) do
        if U.in_rect(x, y, sb.rect) then return true end
    end
    for _, h in ipairs(hitboxes) do
        if U.in_rect(x, y, h.rect) then return true end
    end
    return false
end

local hide_timer = mp.add_timeout(1.3, function()
    if state.osd_style == 'mpc' and (not state.fullscreen or MPC.has_open_overlay() or MPC.is_bottom_bar_visible(state)) then
        return
    end
    if state.seeking or state.vol_dragging or state.active_popup or state.drawer_open or is_interactive_area(state.mouse_x, state.mouse_y) then
        return
    end
    state.target_vis = 0.0
    start_anim()
end)
hide_timer:kill()

local function wake_osd()
    state.target_vis = 1.0
    start_anim()
    hide_timer:kill()
    hide_timer:resume()
end

function actions.toggle_ui()
    if state.target_vis > 0 then
        state.target_vis = 0.0
        start_anim()
    else
        wake_osd()
    end
end

function actions.toggle_popup(name, anchor_rect)
    if state.capturing_shortcut then
        actions.stop_shortcut_capture()
    end
    if state.active_popup == 'stream_manual_dialog' then
        actions.stop_stream_input()
    end
    if state.active_popup == name then
        state.active_popup = nil
    else
        state.active_popup = name
        state.popup_anchor = anchor_rect
        state.popup_scroll_y = 0
    end
    wake_osd()
    actions.request_render()
end

function actions.toggle_drawer()
    if #state.episodes <= 1 then
        actions.toast('📺 ' .. I18N.t(state, 'toast_no_eps'), 1500)
        return
    end
    state.drawer_open = not state.drawer_open
    if state.drawer_open then
        state.target_vis = 1.0
        local sc = state.ui_scale or 1.0
        local card_h = math.floor(68 * sc)
        local gap = math.floor(10 * sc)
        local is_j = (state.osd_style == 'josd')
        local top_h = math.floor((is_j and 110 or 130) * sc)
        local bot_h = math.floor((is_j and 130 or 230) * sc)
        local dh = math.max(math.floor((is_j and 140 or 120) * sc), state.height - top_h - bot_h)
        local chs = state.chapters or {}
        local ch_section_h = (#chs > 0) and math.floor(math.min(185, 42 + #chs * 32) * sc) or 0
        local header_h = math.floor((is_j and 58 or 62) * sc)
        local pad_b = math.floor((is_j and 16 or 18) * sc)
        local view_h = math.max(1, dh - header_h - pad_b - ch_section_h)
        local cur_idx = math.max(1, state.current_ep_index or 1)
        local item_y = (cur_idx - 1) * (card_h + gap)
        local total_h = #state.episodes * (card_h + gap)
        local max_scroll = math.max(0, total_h - view_h)
        local centered_y = item_y - math.floor((view_h - card_h) / 2)
        state.drawer_scroll_y = U.clamp(0, centered_y, max_scroll)
    end
    start_anim()
end

local last_seek_t = 0
function actions.seek_from_mouse(force)
    if not state.slider_rect or state.duration <= 0 then return end
    local r = state.slider_rect
    local pct = U.clamp(0, (state.mouse_x - r.ax) / (r.bx - r.ax), 1)
    -- Skip duplicate seek on mouse-up if the pointer did not move since mouse-down
    if state.last_seek_pct ~= nil and math.abs(pct - state.last_seek_pct) < 0.0005 then
        return
    end
    local now = mp.get_time()
    if force or now - last_seek_t >= 0.05 then
        last_seek_t = now
        state.last_seek_pct = pct
        mp.commandv('seek', pct * state.duration, 'absolute+exact')
    end
    actions.request_render()
end

function actions.vol_from_mouse()
    if not state.vol_rect then return end
    local r = state.vol_rect
    local pct = U.clamp(0, (state.mouse_x - r.ax) / (r.bx - r.ax), 1)
    mp.set_property_number('volume', math.floor(pct * state.volume_max + 0.5))
    actions.request_render()
end

function actions.navigate_episode(delta)
    if not has_episodes_list() then
        actions.toast('📺 ' .. I18N.t(state, 'toast_no_eps'), 1500)
        return
    end
    if delta > 0 and not has_next_episode_item() then
        actions.toast('📺 ' .. I18N.t(state, 'toast_no_next_ep'), 1500)
        return
    end
    if delta < 0 and not has_prev_episode() then
        actions.toast('📺 ' .. I18N.t(state, 'toast_no_prev_ep'), 1500)
        return
    end
    local next_idx = state.current_ep_index + delta
    if next_idx >= 1 and next_idx <= #state.episodes then
        record_find_nav_event(delta > 0 and 'next' or 'prev')
        actions.play_episode(state.episodes[next_idx], next_idx)
    end
end

function actions.play_episode(ep, idx)
    if idx and state.current_ep_index and idx ~= state.current_ep_index and (mp.get_time() - last_nav_ev_ts) > 0.8 then
        record_find_nav_event(idx > state.current_ep_index and 'next' or 'prev')
    end
    sync_log("PLAY_EP", string.format(
        "req_idx=%s ep_num=%s title=%s use_playlist=%s file=%s",
        tostring(idx), tostring(ep and ep.ep_num), tostring(ep and ep.clean_title),
        tostring(state.use_playlist), tostring(ep and ep.filename)
    ))
    state.drawer_open = false
    state.current_ep_index = idx
    for i, item in ipairs(state.episodes or {}) do
        item.current = (i == idx)
    end
    if state.find_episodes and state.episodes and state.episodes[idx] then
        state.current_find_ep = state.episodes[idx]
    end
    last_ass_text = ""
    start_anim()
    actions.request_render()
    mp.set_property('force-media-title', '')
    if state.use_playlist then
        mp.commandv('playlist-play-index', idx - 1)
    elseif ep.filename then
        mp.commandv('loadfile', ep.filename)
    end
    mp.set_property_bool('pause', false)
end

local function is_movie_context(cur_path, raw_title)
    local low_p = (cur_path or ""):lower()
    local low_t = (raw_title or ""):lower()
    if low_p:find("/movies/") or low_p:find("/movie/") or low_p:find("/films/") or low_p:find("/أفلام/") or low_p:find("/افلام/") then
        return true
    end
    -- إذا لم يكن هناك نمط حلقة واضح (مثل S01E01 أو - 01 أو EP 1) والمدة طويلة (فلم)
    local has_ep_marker = (raw_title or ""):match("[Ss]%d+[%s%._%-]*[Ee]%d+") ~= nil
        or (raw_title or ""):match("%f[%a][Ee][Pp]?%s*%d+") ~= nil
        or (raw_title or ""):match("%s%-%s*%d+%s") ~= nil
    if not has_ep_marker and (state.duration or 0) >= 3600 then
        return true
    end
    return false
end

local function get_playback_context(cur_path)
    local pl = mp.get_property_native('playlist') or {}
    local is_stream = (cur_path ~= '' and cur_path:find('://') ~= nil) or (state.active_stream_session ~= nil)
    local is_playlist = (#pl > 1)
    local is_find = (state.from_find == true and iosd_opts.force_standalone ~= true) or (state.find_episodes ~= nil and #state.find_episodes > 0)
    local allow_series = is_find or is_stream or is_playlist or (state.standalone_episodes == true)
    local allow_folder_scan = (state.standalone_episodes == true)
    return allow_series, allow_folder_scan, is_stream, is_playlist, is_find
end

refresh_episodes = function()
    local cur_path = mp.get_property('path') or ""
    local live_title = mp.get_property('media-title') or ""
    state.file_path = cur_path
    if live_title ~= "" then
        state.media_title = live_title
    end

    local allow_series, allow_folder_scan = get_playback_context(cur_path)
    state.is_standalone_video = not allow_series

    if state.is_standalone_video or is_movie_context(cur_path, state.media_title) then
        state.use_playlist = false
        state.episodes = {}
        state.current_ep_index = 0
        state.series_name = nil
        state.current_find_ep = nil
        state.drawer_open = false
        return
    end

    local _, _, _, inferred_show = U.parse_media_metadata(state.media_title, cur_path, state.current_ep_index, 0)
    state.series_name = inferred_show or U.infer_series_from_path(cur_path)

    -- Fast-path: Inherit exact order, clean titles, headers, and thumbnails directly from Find!
    local pl = mp.get_property_native('playlist', {})
    local pl_pos = mp.get_property_number('playlist-pos', -1)
    if state.find_episodes and #state.find_episodes > 1 then
        state.use_playlist = (pl and #pl > 1) or false
        state.series_name = state.find_series_name or U.infer_series_from_path(cur_path)
        local eps = {}
        -- Match strictly by file path first; only fall back to playlist-pos when a real multi-item playlist is active
        local cur_i = 0
        for i, fep in ipairs(state.find_episodes) do
            if cur_path ~= "" and fep.path == cur_path then
                cur_i = i
                break
            end
        end
        if cur_i == 0 and state.use_playlist and pl_pos >= 0 and pl_pos < #state.find_episodes then
            cur_i = pl_pos + 1
        end
        if cur_i == 0 then cur_i = 1 end

        for i, fep in ipairs(state.find_episodes) do
            local is_cur = (i == cur_i)
            local c_title = fep.title or ("Episode " .. tostring(i))
            if is_cur and live_title ~= "" and c_title:match("^Episode%s+%d+") then
                local _, parsed_ep_t = U.parse_media_metadata(live_title, cur_path, i, #state.find_episodes)
                if parsed_ep_t and parsed_ep_t ~= "" and not parsed_ep_t:match("^Episode%s+%d+") then
                    c_title = parsed_ep_t
                end
            end
            eps[#eps + 1] = {
                filename = fep.path,
                ep_num = fep.ep_num,
                title = fep.header and (fep.header .. " • " .. c_title) or c_title,
                clean_title = c_title,
                header_line = fep.header or state.series_name,
                current = is_cur,
                index = i,
            }
        end
        if cur_i == 0 then cur_i = 1; eps[1].current = true end
        state.episodes = eps
        state.current_ep_index = cur_i
        state.current_find_ep = eps[cur_i]
        sync_log("REFRESH_FIND", string.format(
            "pl_pos=%s cur_i=%d cur_ep_num=%s header=%s title=%s path=%s",
            tostring(pl_pos), cur_i, tostring(eps[cur_i].ep_num),
            tostring(eps[cur_i].header_line), tostring(eps[cur_i].clean_title), tostring(cur_path)
        ))
        return
    end

    state.current_find_ep = nil
    if pl and #pl > 1 then
        state.use_playlist = true
        local eps = {}
        local cur_i = (pl_pos >= 0 and pl_pos < #pl) and (pl_pos + 1) or 1
        for i, item in ipairs(pl) do
            local full_fn = item.filename or ''
            local resolved_name = state.stream_url_names[full_fn]
            local raw_t = nil
            if resolved_name and resolved_name ~= '' then
                raw_t = resolved_name
            elseif item.title and item.title ~= '' and not is_generic_endpoint_name(item.title) then
                raw_t = item.title
            else
                local fname_src = full_fn
                if fname_src:find('://') then
                    fname_src = fname_src:gsub('[%?#].*$', ''):gsub('/+$', '')
                end
                local _, fname = U.split_path(fname_src)
                if fname then fname = U.url_decode(fname) end
                local stem = (fname and fname ~= '') and fname:gsub("%.[^%.]+$", "") or ""
                if not is_generic_endpoint_name(stem) then
                    raw_t = stem
                else
                    raw_t = "Episode " .. i
                    if full_fn:find('^https?://') then
                        probe_stream_url_name(full_fn)
                    end
                end
            end
            local is_cur = (pl_pos >= 0) and (i == cur_i) or (item.current == true)
            local c_title = U.clean_drawer_episode_title(raw_t, i, state.series_name)
            -- If current episode has a richer internal MKV title (e.g. "Lamentis") than generic "Episode X", use it!
            if is_cur and state.media_title and state.media_title ~= "" and c_title:match("^Episode%s+%d+") then
                local _, parsed_ep_t = U.parse_media_metadata(state.media_title, cur_path, i, #pl)
                if parsed_ep_t and parsed_ep_t ~= "" and not parsed_ep_t:match("^Episode%s+%d+") then
                    c_title = parsed_ep_t
                end
            end
            eps[#eps + 1] = {
                filename = item.filename,
                title = raw_t,
                clean_title = c_title,
                current = is_cur,
                index = i
            }
            if is_cur then cur_i = i end
        end
        state.episodes = eps
        state.current_ep_index = cur_i
        -- Ensure bottom_bar always gets the active playlist item's title if media-title hasn't updated yet
        if eps[cur_i] and eps[cur_i].title and eps[cur_i].title ~= "" then
            if not live_title or live_title == "" or live_title == fname then
                state.media_title = eps[cur_i].title
            end
        end
    else
        state.use_playlist = false
        if not allow_folder_scan then
            state.episodes = {}
            state.current_ep_index = 0
        else
            local eps, cur_i = U.get_adjacent_videos(cur_path)
            if #eps <= 1 then
                state.episodes = {}
                state.current_ep_index = 0
            else
                for i, ep in ipairs(eps) do
                    ep.clean_title = U.clean_drawer_episode_title(ep.title, i, state.series_name)
                end
                state.episodes = eps
                state.current_ep_index = cur_i
            end
        end
    end
end

local function update_media_info()
    local parts = {}
    local vp = mp.get_property_native('video-params')
    if vp and vp.h then
        parts[#parts + 1] = (vp.w and vp.w >= 3800) and "4K" or (vp.h .. "p")
    end
    local vc = (mp.get_property('video-codec') or ""):lower()
    if vc:find('hevc') or vc:find('h265') then parts[#parts + 1] = "HEVC"
    elseif vc:find('av1') then parts[#parts + 1] = "AV1"
    elseif vc:find('h264') or vc:find('avc') then parts[#parts + 1] = "H.264"
    end
    local ac = mp.get_property('audio-codec-name')
    if ac then parts[#parts + 1] = ac:upper() end
    local ch = mp.get_property_native('audio-params/channel-count')
    if ch == 6 then parts[#parts + 1] = "5.1"
    elseif ch == 8 then parts[#parts + 1] = "7.1"
    elseif ch == 2 then parts[#parts + 1] = "2.0"
    end
    state.media_info = table.concat(parts, " • ")

    local primaries = mp.get_property('video-params/primaries')
    local gamma = mp.get_property('video-params/gamma')
    state.is_hdr = (primaries == 'bt.2020' or gamma == 'pq' or gamma == 'hlg')
    check_standalone_hdr_mismatch()
end

-- Mouse & Click handling
mp.observe_property('mouse-pos', 'native', function(_, m)
    if not m then return end
    if not m.hover then
        if not state.sb_drag then
            state.seeking = false
            state.vol_dragging = false
            if state.osd_style == 'mpc' then
                MPC.on_mouse_leave(state, actions)
                return
            end
            if not state.active_popup and not state.drawer_open then
                state.target_vis = 0.0
                start_anim()
            end
        end
        return
    end

    local moved = (m.x ~= state.mouse_x or m.y ~= state.mouse_y)
    state.mouse_x, state.mouse_y = m.x, m.y

    if moved then
        if state.osd_style ~= 'mpc' then
            wake_osd()
        end
        if state.sb_drag then
            update_scrollbar_drag()
        elseif state.seeking then
            actions.seek_from_mouse()
        elseif state.vol_dragging then
            actions.vol_from_mouse()
        elseif state.osd_style == 'mpc' then
            MPC.on_mouse_move(m, state, actions)
        else
            local key = hover_key(m.x, m.y)
            local on_slider = U.in_rect(m.x, m.y, state.slider_rect)
            local on_vol = U.in_rect(m.x, m.y, state.vol_rect)
            if state.osd_style == 'josd' and (on_slider or state.josd_slider_expand > 0.01 or on_vol or (state.josd_vol_expand or 0.0) > 0.01) then
                start_anim()
            end
            if key ~= state.hover_key or on_slider or on_vol then
                state.hover_key = key
                actions.request_render()
            end
        end
    end
end)

local hold_speed_timer = mp.add_timeout(0.35, function()
    if not state.seeking and not state.vol_dragging and not state.sb_drag
        and not state.active_popup and not state.drawer_open then
        state.hold_speed_prev = mp.get_property_number('speed', 1.0) or 1.0
        state.hold_speed_active = true
        mp.set_property_number('speed', 2.0)
        actions.request_render()
    end
end)
hold_speed_timer:kill()

local mbtn_left_for_pause = false

mp.add_forced_key_binding('MBTN_LEFT', 'ios_osd_mbtn_left', function(ev)
    if ev.event == 'down' then
        mbtn_left_for_pause = false
        hold_speed_timer:kill()

        -- 0. Highest priority: Draggable Scrollbars
        for i = #sb_hitboxes, 1, -1 do
            local sb = sb_hitboxes[i]
            if U.in_rect(state.mouse_x, state.mouse_y, sb.rect) then
                local thumb_h = math.max(12, sb.thumb_by - sb.thumb_ay)
                local track_h = math.max(1, sb.track_by - sb.track_ay)
                local usable = math.max(1, track_h - thumb_h)
                local offset = (state.mouse_y >= sb.thumb_ay and state.mouse_y <= sb.thumb_by)
                    and (state.mouse_y - sb.thumb_ay)
                    or (thumb_h / 2)
                state.sb_drag = {
                    id = sb.id,
                    track_ay = sb.track_ay,
                    usable = usable,
                    offset = offset,
                    max_scroll = sb.max_scroll,
                    set_scroll = sb.set_scroll,
                }
                set_drag_lock(true)
                update_scrollbar_drag()
                return
            end
        end

        -- 0.5 MPC-HC open menus / dialogs consume clicks first
        if state.osd_style == 'mpc' and MPC.handle_left_down(state, actions, hitboxes) then
            return
        end

        -- 1. If popup is open and clicked outside, close it
        if state.active_popup then
            if U.in_rect(state.mouse_x, state.mouse_y, state.popup_rect) then
                for i = #hitboxes, 1, -1 do
                    if U.in_rect(state.mouse_x, state.mouse_y, hitboxes[i].rect) then
                        hitboxes[i].on_click()
                        return
                    end
                end
            else
                if state.capturing_shortcut then
                    actions.stop_shortcut_capture()
                end
                if state.active_popup == 'stream_manual_dialog' then
                    actions.stop_stream_input()
                    state.stream_input_text = nil
                end
                state.active_popup = nil
                actions.request_render()
                return
            end
        end

        -- 2. Check interactive hitboxes (including Skip Intro pill when OSD is hidden)
        if state.osd_style == 'mpc' or state.vis > 0.1 or state.active_skip_segment then
            for i = #hitboxes, 1, -1 do
                if U.in_rect(state.mouse_x, state.mouse_y, hitboxes[i].rect) then
                    hitboxes[i].on_click()
                    return
                end
            end
        end

        -- 3. Close drawer if clicked outside
        if state.drawer_open and not U.in_rect(state.mouse_x, state.mouse_y, state.drawer_rect) then
            state.drawer_open = false
            start_anim()
            return
        end

        -- 4. Empty video area: wait briefly for Hold-to-2x, otherwise toggle pause on release
        mbtn_left_for_pause = true
        hold_speed_timer:resume()
    elseif ev.event == 'up' then
        hold_speed_timer:kill()
        if state.hold_speed_active then
            local prev_spd = state.hold_speed_prev or 1.0
            state.hold_speed_prev = nil
            mp.set_property_number('speed', prev_spd)
            state.hold_speed_active = false
            last_speed_toast = prev_spd
            mbtn_left_for_pause = false
            actions.request_render()
            return
        end
        if mbtn_left_for_pause then
            mbtn_left_for_pause = false
            if state.osd_style == 'mpc' then
                MPC.handle_mouse_event('click', state, actions)
            else
                mp.command('cycle pause')
            end
        end
        if state.osd_style == 'mpc' then MPC.handle_left_up(state, actions) end
        if state.seeking then actions.seek_from_mouse(true) end
        state.seeking = false
        state.last_seek_pct = nil
        state.vol_dragging = false
        if state.sb_drag then
            state.sb_drag = nil
            set_drag_lock(false)
            actions.request_render()
        end
    end
end, {complex = true})

mp.add_forced_key_binding('MBTN_LEFT_DBL', 'ios_osd_mbtn_left_dbl', function()
    if state.seeking or state.vol_dragging or state.sb_drag or is_interactive_area(state.mouse_x, state.mouse_y) then
        return
    end
    if state.osd_style == 'mpc' then
        MPC.handle_mouse_event('dblclick', state, actions)
    else
        mp.command('cycle fullscreen')
    end
end)

mp.add_forced_key_binding('MBTN_MID', 'ios_osd_mbtn_mid', function()
    if state.osd_style == 'mpc' then
        MPC.handle_mouse_event('middleclick', state, actions)
    end
end)

mp.add_forced_key_binding('MBTN_RIGHT', 'ios_osd_mbtn_right', function()
    if state.vis > 0.05 or state.active_popup or state.drawer_open then
        for i = #hitboxes, 1, -1 do
            local h = hitboxes[i]
            if h.on_right_click and U.in_rect(state.mouse_x, state.mouse_y, h.rect) then
                h.on_right_click()
                return
            end
        end
    end
    if state.osd_style == 'mpc' then
        MPC.handle_mouse_event('rightclick', state, actions)
    end
end)

mp.add_forced_key_binding('Ctrl+WHEEL_UP', 'ios_osd_ctrl_wheel_up', function()
    if state.osd_style == 'mpc' then
        MPC.handle_mouse_event('ctrl_wheel_up', state, actions)
    end
end)

mp.add_forced_key_binding('Ctrl+WHEEL_DOWN', 'ios_osd_ctrl_wheel_down', function()
    if state.osd_style == 'mpc' then
        MPC.handle_mouse_event('ctrl_wheel_down', state, actions)
    end
end)

mp.add_forced_key_binding('WHEEL_UP', 'ios_osd_wheel_up', function()
    local sc = state.ui_scale or 1.0
    if state.osd_style == 'mpc' and MPC.handle_wheel(-1, state, actions) then
        return
    elseif state.active_popup == 'shortcuts' and U.in_rect(state.mouse_x, state.mouse_y, state.popup_rect) then
        state.shortcuts_scroll_y = math.max(0, (state.shortcuts_scroll_y or 0) - math.floor(46 * sc))
        actions.request_render()
    elseif state.active_popup and U.in_rect(state.mouse_x, state.mouse_y, state.popup_rect) then
        state.popup_scroll_y = math.max(0, (state.popup_scroll_y or 0) - math.floor(36 * sc))
        actions.request_render()
    elseif state.drawer_open and state.chapters_rect and U.in_rect(state.mouse_x, state.mouse_y, state.chapters_rect) then
        state.chapters_scroll_y = math.max(0, (state.chapters_scroll_y or 0) - math.floor(32 * sc))
        actions.request_render()
    elseif state.drawer_open and U.in_rect(state.mouse_x, state.mouse_y, state.drawer_rect) then
        state.drawer_scroll_y = math.max(0, state.drawer_scroll_y - math.floor(55 * sc))
        actions.request_render()
    elseif state.vis > 0.1 and U.in_rect(state.mouse_x, state.mouse_y, state.vol_rect) then
        mp.command('no-osd add volume 5')
    elseif state.vis > 0.1 and U.in_rect(state.mouse_x, state.mouse_y, state.slider_rect) then
        mp.commandv('seek', 5, 'relative+exact')
    elseif state.osd_style == 'mpc' then
        MPC.handle_mouse_event('wheel_up', state, actions)
    else
        mp.command('no-osd add volume 5')
        wake_osd()
    end
end)

mp.add_forced_key_binding('WHEEL_DOWN', 'ios_osd_wheel_down', function()
    local sc = state.ui_scale or 1.0
    if state.osd_style == 'mpc' and MPC.handle_wheel(1, state, actions) then
        return
    elseif state.active_popup == 'shortcuts' and U.in_rect(state.mouse_x, state.mouse_y, state.popup_rect) then
        state.shortcuts_scroll_y = (state.shortcuts_scroll_y or 0) + math.floor(46 * sc)
        actions.request_render()
    elseif state.active_popup and U.in_rect(state.mouse_x, state.mouse_y, state.popup_rect) then
        state.popup_scroll_y = (state.popup_scroll_y or 0) + math.floor(36 * sc)
        actions.request_render()
    elseif state.drawer_open and state.chapters_rect and U.in_rect(state.mouse_x, state.mouse_y, state.chapters_rect) then
        state.chapters_scroll_y = (state.chapters_scroll_y or 0) + math.floor(32 * sc)
        actions.request_render()
    elseif state.drawer_open and U.in_rect(state.mouse_x, state.mouse_y, state.drawer_rect) then
        state.drawer_scroll_y = state.drawer_scroll_y + math.floor(55 * sc)
        actions.request_render()
    elseif state.vis > 0.1 and U.in_rect(state.mouse_x, state.mouse_y, state.vol_rect) then
        mp.command('no-osd add volume -5')
    elseif state.vis > 0.1 and U.in_rect(state.mouse_x, state.mouse_y, state.slider_rect) then
        mp.commandv('seek', -5, 'relative+exact')
    elseif state.osd_style == 'mpc' then
        MPC.handle_mouse_event('wheel_down', state, actions)
    else
        mp.command('no-osd add volume -5')
        wake_osd()
    end
end)

-- Property Observers (Optimized to avoid unnecessary 60fps redraws when OSD is hidden)
mp.observe_property('osd-dimensions', 'native', function(_, dim)
    if dim and dim.w > 0 and dim.h > 0 then
        state.width, state.height = dim.w, dim.h
        -- Auto-detect resolution: 4K scales by 2.0x, 2K scales by 1.6x, 1080p keeps 1.0x
        if dim.w >= 3800 or dim.h >= 2100 then
            state.ui_scale = 2.0
        elseif dim.w >= 2500 or dim.h >= 1400 then
            state.ui_scale = 1.6
        else
            state.ui_scale = 1.0
        end
        actions.request_render()
    end
end)

mp.observe_property('pause', 'bool', function(_, v)
    state.pause = v
    if state.osd_style == 'mpc' then
        MPC.on_pause_changed(v, state)
        actions.request_render()
    elseif state.vis > 0.01 or state.osd_style == 'josd' then
        actions.request_render()
    end
end)

local last_rendered_sec = -1
mp.observe_property('playback-time', 'number', function(_, v)
    local t = v or 0
    state.time = t
    if state.active_stream_session then
        update_stream_session_progress(false)
    end
    local seg_changed = check_skip_segment(t)
    local sec_int = math.floor(t)
    local ui_visible = (state.osd_style == 'mpc') and MPC.is_bottom_bar_visible(state) or (state.vis > 0.01)
    if seg_changed or (ui_visible and sec_int ~= last_rendered_sec) then
        last_rendered_sec = sec_int
        actions.request_render()
    end
end)

mp.observe_property('duration', 'number', function(_, v)
    state.duration = v or 0
    rebuild_skip_segments()
    local ui_visible = (state.osd_style == 'mpc') and MPC.is_bottom_bar_visible(state) or (state.vis > 0.01)
    if ui_visible then actions.request_render() end
end)

mp.observe_property('demuxer-cache-time', 'number', function(_, v)
    state.cache_time = v or 0
    local ui_visible = (state.osd_style == 'mpc') and MPC.is_bottom_bar_visible(state) or (state.vis > 0.01)
    if ui_visible then actions.request_render() end
end)

local I18N_main = I18N
local sub_toast_ready = false
local last_sid_val = nil
local last_vol_toast = nil
local last_mute_toast = nil
local last_speed_toast = nil
local toast_prop_cache = {}

local function watch_toast(prop, ptype, fmt_fn, dur_ms)
    mp.observe_property(prop, ptype, function(_, v)
        local key = tostring(v)
        if not sub_toast_ready then
            toast_prop_cache[prop] = key
            return
        end
        if toast_prop_cache[prop] == key then return end
        toast_prop_cache[prop] = key
        local msg = fmt_fn(v)
        if msg and msg ~= '' then
            actions.toast(msg, dur_ms or 1400)
        end
        if state.vis > 0.01 then actions.request_render() end
    end)
end

mp.observe_property('deband', 'bool', function(_, v)
    local b = (v == true)
    state.deband = b
    if sub_toast_ready and toast_prop_cache['deband'] ~= nil and toast_prop_cache['deband'] ~= b then
        actions.toast('✨ ' .. I18N_main.t(state, 'toast_deband') .. ': ' .. (b and I18N_main.t(state, 'on') or I18N_main.t(state, 'disabled')), 1600)
    end
    toast_prop_cache['deband'] = b
    if state.vis > 0.01 then actions.request_render() end
end)

watch_toast('sub-delay', 'number', function(v)
    return '⏱ ' .. I18N_main.t(state, 'opt_sub_delay') .. ': ' .. string.format('%+.1fs', v or 0)
end)
watch_toast('sub-scale', 'number', function(v)
    return '🔠 ' .. I18N_main.t(state, 'opt_sub_scale') .. ': ' .. string.format('%.2fx', v or 1.0)
end)
watch_toast('sub-pos', 'number', function(v)
    return '↕ ' .. I18N_main.t(state, 'opt_sub_pos') .. ': ' .. string.format('%d%%', math.floor((v or 100) + 0.5))
end)
watch_toast('sub-visibility', 'bool', function(v)
    return '💬 ' .. I18N_main.t(state, v and 'toast_sub_vis_on' or 'toast_sub_vis_off')
end)
watch_toast('audio-delay', 'number', function(v)
    return '⏱ ' .. I18N_main.t(state, 'opt_audio_delay') .. ': ' .. string.format('%+.1fs', v or 0)
end)
watch_toast('aid', 'native', function(v)
    local s = tostring(v or 'no')
    if s == 'no' or s == 'false' or s == '' then
        return '🔇 ' .. I18N_main.t(state, 'audio') .. ': ' .. I18N_main.t(state, 'off')
    end
    for _, t in ipairs(state.tracks or {}) do
        if t.type == 'audio' and tostring(t.id) == s then
            local lbl, bdg = I18N_main.format_audio_track(t, state, 1, 1)
            return '🔊 ' .. lbl .. (bdg and bdg ~= '' and (' (' .. bdg .. ')') or '')
        end
    end
    return '🔊 ' .. I18N_main.t(state, 'audio_track') .. ' #' .. s
end, 1800)
watch_toast('brightness', 'number', function(v)
    return '☀ ' .. I18N_main.t(state, 'pic_brightness') .. ': ' .. string.format('%+d', math.floor((v or 0) + 0.5))
end)
watch_toast('contrast', 'number', function(v)
    return '◐ ' .. I18N_main.t(state, 'pic_contrast') .. ': ' .. string.format('%+d', math.floor((v or 0) + 0.5))
end)
watch_toast('saturation', 'number', function(v)
    return '🎨 ' .. I18N_main.t(state, 'pic_saturation') .. ': ' .. string.format('%+d', math.floor((v or 0) + 0.5))
end)
watch_toast('gamma', 'number', function(v)
    return '🔆 ' .. I18N_main.t(state, 'pic_gamma') .. ': ' .. string.format('%+d', math.floor((v or 0) + 0.5))
end)
watch_toast('video-zoom', 'number', function(v)
    return '🔎 ' .. I18N_main.t(state, 'pic_zoom') .. ': ' .. string.format('%+.2f', v or 0)
end)
watch_toast('video-rotate', 'number', function(v)
    return '🔄 ' .. I18N_main.t(state, 'toast_rotate') .. ': ' .. tostring(v or 0) .. '°'
end)
watch_toast('video-aspect-override', 'string', function(v)
    local lbl = (not v or v == '' or v == '-1' or v == 'no') and 'Auto' or v
    return '📐 ' .. I18N_main.t(state, 'pic_aspect') .. ': ' .. lbl
end)
watch_toast('ontop', 'bool', function(v)
    return '📌 ' .. I18N_main.t(state, 'toast_ontop') .. ': ' .. (v and I18N_main.t(state, 'on') or I18N_main.t(state, 'disabled'))
end)
watch_toast('loop-file', 'native', function(v)
    local on = (v == true or v == 'inf' or v == 'yes')
    return '🔁 ' .. I18N_main.t(state, 'toast_loop') .. ': ' .. (on and I18N_main.t(state, 'on') or I18N_main.t(state, 'disabled'))
end)
watch_toast('ab-loop-a', 'native', function(v)
    if type(v) == 'number' then
        return '🔁 ' .. I18N_main.t(state, 'toast_ab_a') .. ' (' .. U.format_time(v) .. ')'
    elseif not mp.get_property_native('ab-loop-b') or mp.get_property_native('ab-loop-b') == 'no' then
        return '🔁 ' .. I18N_main.t(state, 'toast_ab_clear')
    end
end)
watch_toast('ab-loop-b', 'native', function(v)
    if type(v) == 'number' then
        local a = mp.get_property_number('ab-loop-a', 0)
        return '🔁 ' .. I18N_main.t(state, 'toast_ab_b') .. ': ' .. U.format_time(a) .. ' → ' .. U.format_time(v)
    end
end)

mp.observe_property('sid', 'native', function(_, v)
    local s = tostring(v or 'no')
    if not sub_toast_ready then
        last_sid_val = s
        return
    end
    if s == last_sid_val then return end
    last_sid_val = s
    if s == 'no' or s == 'false' or s == '' then
        actions.toast('💬 ' .. I18N_main.t(state, 'subtitles') .. ': ' .. I18N_main.t(state, 'off'), 1600)
    else
        local label = '#' .. s
        for _, t in ipairs(state.tracks or {}) do
            if t.type == 'sub' and tostring(t.id) == s then
                label = I18N_main.format_sub_track(t, state)
                break
            end
        end
        actions.toast('💬 ' .. label, 1800)
    end
    if state.vis > 0.01 then actions.request_render() end
end)

mp.observe_property('speed', 'number', function(_, v)
    local spd = v or 1.0
    state.speed = spd
    if sub_toast_ready and not state.hold_speed_active and last_speed_toast ~= nil and math.abs(spd - last_speed_toast) > 0.01 then
        local s_str = (math.floor(spd * 100 + 0.5) % 10 == 0) and string.format('%.1fx', spd) or string.format('%.2fx', spd)
        actions.toast('⚡ ' .. I18N.t(state, 'toast_speed') .. ': ' .. s_str, 1400)
    end
    last_speed_toast = spd
    if state.vis > 0.01 then actions.request_render() end
end)
mp.observe_property('volume', 'number', function(_, v)
    local vol = math.floor((v or 100) + 0.5)
    state.volume = vol
    if sub_toast_ready and last_vol_toast ~= nil and vol ~= last_vol_toast then
        actions.toast('🔊 ' .. I18N.t(state, 'toast_vol') .. ': ' .. tostring(vol) .. '%', 1200)
    end
    last_vol_toast = vol
    if state.vis > 0.01 then actions.request_render() end
end)
mp.observe_property('volume-max', 'number', function(_, v) state.volume_max = v or 150; if state.vis > 0.01 then actions.request_render() end end)
mp.observe_property('mute', 'bool', function(_, v)
    local m = v or false
    state.mute = m
    if sub_toast_ready and last_mute_toast ~= nil and m ~= last_mute_toast then
        actions.toast(m and ('🔇 ' .. I18N.t(state, 'toast_mute_on')) or ('🔊 ' .. I18N.t(state, 'toast_mute_off')), 1400)
    end
    last_mute_toast = m
    if state.vis > 0.01 then actions.request_render() end
end)
mp.observe_property('fullscreen', 'bool', function(_, v)
    state.fullscreen = v or false
    if state.osd_style == 'mpc' then
        MPC.on_fullscreen_changed(state.fullscreen, state)
        actions.request_render()
    elseif state.vis > 0.01 then
        actions.request_render()
    end
end)
mp.observe_property('media-title', 'string', function(_, v)
    state.media_title = v or ""
    refresh_episodes()
    if state.vis > 0.01 or state.drawer_vis > 0.01 then actions.request_render() end
end)
mp.observe_property('chapter-metadata/by-key/title', 'string', function(_, v) state.chapter_title = v or ""; if state.vis > 0.01 then actions.request_render() end end)
mp.observe_property('chapter-list', 'native', function(_, v)
    state.chapters = v or {}
    rebuild_skip_segments()
    if state.vis > 0.01 then actions.request_render() end
end)
mp.observe_property('track-list', 'native', function(_, v)
    state.tracks = v or {}
    if state.vis > 0.01 then actions.request_render() end
end)
mp.observe_property('playlist', 'native', function() refresh_episodes(); actions.request_render() end)
mp.observe_property('playlist-pos', 'number', function() refresh_episodes(); actions.request_render() end)
mp.observe_property('path', 'string', function() refresh_episodes(); actions.request_render() end)
mp.observe_property('video-params', 'native', function() update_media_info(); if state.vis > 0.01 then actions.request_render() end end)

mp.register_event('start-file', function()
    state.idle = false
    if state.active_popup == 'stream_dialog' or state.active_popup == 'stream_manual_dialog' then
        actions.close_stream_dialog()
    end
    local p = mp.get_property('path') or ''
    if p:find('://') then
        state.stream_opening = true
        state.stream_loading = true
        start_anim()
        actions.request_render()
    end
end)

mp.observe_property('eof-reached', 'bool', function(_, v)
    if v == true then
        if not last_eof_handled then
            last_eof_handled = true
            handle_playback_end_action(state.file_path)
            if state.osd_style == 'mpc' and MPC.on_eof_reached then
                MPC.on_eof_reached(state, actions)
            end
        end
    else
        last_eof_handled = false
    end
end)

mp.register_event('end-file', function(ev)
    local was_opening = state.stream_opening
    local ended_path = state.file_path
    state.stream_opening = false
    state.stream_buffering = false
    state.stream_loading = false
    if ev and ev.reason == 'error' then
        local err_detail = (ev.file_error and ev.file_error ~= '') and (' (' .. tostring(ev.file_error) .. ')') or ''
        actions.toast('⚠ ' .. I18N.t(state, 'toast_stream_err') .. err_detail, 3200)
    elseif was_opening and ev and ev.reason == 'eof' then
        actions.toast('⚠ ' .. I18N.t(state, 'toast_stream_err'), 2800)
    elseif ev and ev.reason == 'eof' and not last_eof_handled then
        last_eof_handled = true
        handle_playback_end_action(ended_path)
    end
    if state.osd_style == 'mpc' then
        MPC.on_eof(ev, state, actions)
    end
    actions.request_render()
end)

mp.observe_property('paused-for-cache', 'bool', function(_, v)
    state.stream_buffering = (v == true)
    state.stream_loading = (state.stream_opening == true) or state.stream_buffering
    if state.stream_loading then
        start_anim()
    end
    actions.request_render()
end)

mp.register_event('file-loaded', function()
    last_eof_handled = false
    state.stream_opening = false
    state.stream_loading = (state.stream_buffering == true)
    sub_toast_ready = false
    last_sid_val = tostring(mp.get_property_native('sid') or 'no')
    last_vol_toast = math.floor((mp.get_property_number('volume', 100) or 100) + 0.5)
    last_mute_toast = mp.get_property_bool('mute', false)
    last_speed_toast = mp.get_property_number('speed', 1.0) or 1.0
    if state.reloading_quality then
        state.reloading_quality = false
    else
        state.stream_quality = 'MAX'
        local cur_p = mp.get_property('path') or ''
        state.original_stream_url = cur_p:find('://') and cur_p or nil
        if state.hdr_prompt_dismissed_path and state.hdr_prompt_dismissed_path ~= cur_p then
            state.hdr_prompt_dismissed_path = nil
        end
    end
    mp.add_timeout(0.6, function() sub_toast_ready = true end)
    state.last_skipped_seg = nil
    state.active_skip_segment = nil
    state.show_skip_pill = false
    state.chapter_title = mp.get_property('chapter-metadata/by-key/title') or ""
    state.chapters = mp.get_property_native('chapter-list') or {}
    state.media_title = mp.get_property('media-title') or ""
    last_ass_text = ""
    actions.clear_overlay_thumb(45)
    actions.clear_overlay_range(50, 65)
    refresh_episodes()
    load_auto_skip_for_current_show()
    update_media_info()
    rebuild_skip_segments()
    sync_log("FILE_LOADED", string.format(
        "pl_pos=%s ep_idx=%d media_title=%s find_ep=%s",
        tostring(mp.get_property_number('playlist-pos', -1)),
        state.current_ep_index,
        tostring(state.media_title),
        state.current_find_ep and (tostring(state.current_find_ep.header_line) .. " | " .. tostring(state.current_find_ep.clean_title)) or "nil"
    ))
    -- Apply pending stream resume (position, audio track) and auto-load saved external subtitles
    local sess = state.active_stream_session
    if sess then
        sort_stream_playlist()
        refresh_episodes()
        local cur_idx = math.max(1, state.current_ep_index or 1)
        local pl_pos = mp.get_property_number('playlist-pos', -1)
        if pl_pos and pl_pos >= 0 then cur_idx = pl_pos + 1 end
        local idx_k = tostring(cur_idx)
        local saved_subs = sess.ext_subs and sess.ext_subs[idx_k]
        if type(saved_subs) == 'table' then
            for _, sp in ipairs(saved_subs) do
                if utils.file_info(sp) then
                    mp.commandv('sub-add', sp, 'select')
                end
            end
        end
        local pend = state.pending_stream_resume
        if pend and pend.index == cur_idx then
            state.pending_stream_resume = nil
            if pend.time and pend.time > 5 then
                mp.add_timeout(0.35, function()
                    mp.commandv('seek', pend.time, 'absolute+exact')
                end)
            end
            if pend.aid and pend.aid ~= '' then
                mp.set_property('aid', pend.aid)
            end
        end
        update_stream_session_progress(true)
    end

    if state.osd_style == 'mpc' then
        MPC.on_file_loaded(state, actions)
    end
    wake_osd()
    actions.request_render()
end)

mp.register_event('shutdown', function()
    MPC.on_shutdown()
    if state.active_stream_session then
        update_stream_session_progress(true)
    end
    if last_applied_sub_margin ~= base_sub_margin_y then
        mp.set_property_number('sub-margin-y', base_sub_margin_y)
    end
    if state.standalone_hdr and not state.restarting_for_hdr then
        run_toggle_hdr_script('--off')
    end
    actions.clear_overlay_thumb(45)
    actions.clear_overlay_range(50, 65)
end)

-- Thumbfast integration
mp.register_script_message('thumbfast-info', function(json)
    local data = utils.parse_json(json)
    if type(data) == 'table' then
        state.thumbnail = data
        if state.vis > 0.01 then actions.request_render() end
    end
end)

-- Script messages & Keybindings
mp.register_script_message('next', function() actions.navigate_episode(1) end)
mp.register_script_message('prev', function() actions.navigate_episode(-1) end)
mp.add_key_binding(nil, 'next', function() actions.navigate_episode(1) end)
mp.add_key_binding(nil, 'prev', function() actions.navigate_episode(-1) end)
mp.add_key_binding(nil, 'toggle-drawer', function() actions.toggle_drawer() end)
mp.add_key_binding(nil, 'skip-segment', function() actions.skip_current_segment() end)
mp.add_key_binding(nil, 'toggle-ui', function() actions.toggle_ui() end)

-- Expose persistence helpers to MPC-HC Options dialog
actions.save_osd_conf = save_osd_conf
actions.save_shortcuts_to_input_conf = save_shortcuts_to_input_conf
actions.apply_bilingual_bindings = apply_bilingual_bindings

-- Initialize Shortcuts Catalog & Bilingual Keybindings on startup
load_shortcuts_catalog()
if state.osd_style == 'mpc' then
    MPC.on_activate(state, actions)
end

-- مراقبة الإطارات المتأخرة أثناء ظهور الواجهة لتشخيص الأداء
mp.observe_property('vo-delayed-frame-count', 'number', function(_, v)
    if v and v > 0 and state.vis > 0.01 then
        mp.msg.warn('delayed frames: ' .. v .. ' vis=' .. string.format('%.2f', state.vis))
    end
end)
