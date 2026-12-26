-- Full 18-Page MPC-HC Dark Theme Options Dialog
local utils = require('mp.utils')
local U = require('lib/utils')
local T = require('mpc/theme')
local MUI = require('mpc/ui')
local MI = require('mpc/i18n')
local MA = require('mpc/actions')
local MState = require('mpc/state')
local Controls = require('mpc/controls')
local W = require('mpc/widgets')

local Options = {}

-- Exact tree matching MPC-HC screenshots (Windows-only / fake pages omitted)
local TREE = {
    {id = 'cat_player', key = 'opt_cat_player', default_page = 'player_general', children = {
        {id = 'player_general',   key = 'opt_pg_general'},
        {id = 'player_toolbar',   key = 'opt_pg_toolbar'},
        {id = 'player_tb_layout', key = 'opt_pg_tb_layout'},
        {id = 'player_ui',        key = 'opt_pg_ui'},
        {id = 'player_keys',      key = 'opt_pg_keys'},
        {id = 'player_mouse',     key = 'opt_pg_mouse'},
        {id = 'player_logo',      key = 'opt_pg_logo'},
    }},
    {id = 'cat_playback', key = 'opt_cat_playback', default_page = 'playback_general', children = {
        {id = 'playback_general',    key = 'opt_pg_general'},
        {id = 'playback_output',     key = 'opt_pg_output'},
        {id = 'playback_shaders',    key = 'opt_pg_shaders'},
        {id = 'playback_fullscreen', key = 'opt_pg_fullscreen'},
    }},
    {id = 'cat_filters', key = 'opt_cat_filters', default_page = 'filters_audio', children = {
        {id = 'filters_audio', key = 'opt_pg_audio_sw'},
    }},
    {id = 'cat_subtitles', key = 'opt_cat_subtitles', default_page = 'subtitles_general', children = {
        {id = 'subtitles_general', key = 'opt_pg_general'},
        {id = 'subtitles_style',   key = 'opt_pg_sub_style'},
        {id = 'subtitles_misc',    key = 'opt_pg_sub_misc'},
    }},
    {id = 'tweaks',   key = 'opt_pg_tweaks'},
    {id = 'misc',     key = 'opt_pg_misc'},
    {id = 'advanced', key = 'opt_pg_advanced'},
}

local PAGE_TITLE_KEY = {
    player_general      = 'opt_pg_general',
    player_toolbar      = 'opt_pg_toolbar',
    player_tb_layout    = 'opt_pg_tb_layout',
    player_ui           = 'opt_pg_ui',
    player_keys         = 'opt_pg_keys',
    player_mouse        = 'opt_pg_mouse',
    player_logo         = 'opt_pg_logo',
    playback_general    = 'opt_pg_general',
    playback_output     = 'opt_pg_output',
    playback_shaders    = 'opt_pg_shaders',
    playback_fullscreen = 'opt_pg_fullscreen',
    filters_audio       = 'opt_pg_audio_sw',
    subtitles_general   = 'opt_pg_general',
    subtitles_style     = 'opt_pg_sub_style',
    subtitles_misc      = 'opt_pg_sub_misc',
    tweaks              = 'opt_pg_tweaks',
    misc                = 'opt_pg_misc',
    advanced            = 'opt_pg_advanced',
}

Options.PAGE_IDS = {
    'player_general', 'player_toolbar', 'player_tb_layout', 'player_ui',
    'player_keys', 'player_mouse', 'player_logo',
    'playback_general', 'playback_output', 'playback_shaders', 'playback_fullscreen',
    'filters_audio',
    'subtitles_general', 'subtitles_style', 'subtitles_misc',
    'tweaks', 'misc', 'advanced',
}

local function copy_arr(t)
    local o = {}
    for i, v in ipairs(t or {}) do o[i] = v end
    return o
end

local function copy_map(t)
    local o = {}
    for k, v in pairs(t or {}) do o[k] = v end
    return o
end

local function stop_captures(mstate)
    for _, bn in ipairs(mstate.opt_text_binds or {}) do mp.remove_key_binding(bn) end
    mstate.opt_text_binds = {}
    mstate.opt_focus_input = nil
    for _, bn in ipairs(mstate.opt_key_binds or {}) do mp.remove_key_binding(bn) end
    mstate.opt_key_binds = {}
    mstate.opt_key_capture = nil
end

Options.stop_captures = stop_captures

local function start_text_capture(mstate, id, get_val, set_val, actions)
    stop_captures(mstate)
    mstate.opt_focus_input = id
    local function bind(key, name, fn, flags)
        mp.add_forced_key_binding(key, name, fn, flags)
        mstate.opt_text_binds[#mstate.opt_text_binds + 1] = name
    end
    bind('ESC', 'mpc_otxt_esc', function() stop_captures(mstate); actions.request_render() end)
    bind('ENTER', 'mpc_otxt_ent', function() stop_captures(mstate); actions.request_render() end)
    bind('KP_ENTER', 'mpc_otxt_kp', function() stop_captures(mstate); actions.request_render() end)
    bind('BS', 'mpc_otxt_bs', function()
        local s = tostring(get_val() or '')
        if s ~= '' then
            set_val(s:gsub('[%z\1-\127\194-\244][\128-\191]*$', ''))
            mstate.opt_dirty = true
            actions.request_render()
        end
    end, {repeatable = true})
    bind('Ctrl+u', 'mpc_otxt_clr', function()
        set_val(''); mstate.opt_dirty = true; actions.request_render()
    end)
    bind('Ctrl+v', 'mpc_otxt_pst', function()
        local clip = MA.get_clipboard_text(actions.get_clipboard_text)
        if clip and clip ~= '' then
            set_val(tostring(get_val() or '') .. clip:gsub('[\r\n]+', ''))
            mstate.opt_dirty = true
            actions.request_render()
        end
    end)
    bind('SPACE', 'mpc_otxt_spc', function()
        set_val(tostring(get_val() or '') .. ' ')
        mstate.opt_dirty = true
        actions.request_render()
    end)
    bind('ANY_UNICODE', 'mpc_otxt_uni', function(ev)
        if ev and (ev.event == 'down' or ev.event == 'repeat') and ev.key_text and ev.key_text ~= '' then
            local b = ev.key_text:byte(1)
            if b and b >= 32 then
                set_val(tostring(get_val() or '') .. ev.key_text)
                mstate.opt_dirty = true
                actions.request_render()
            end
        end
    end, {repeatable = true, complex = true})
    actions.request_render()
end

local CAPTURE_KEYS = {
    'a','b','c','d','e','f','g','h','i','j','k','l','m','n','o','p','q','r','s','t','u','v','w','x','y','z',
    'A','B','C','D','E','F','G','H','I','J','K','L','M','N','O','P','Q','R','S','T','U','V','W','X','Y','Z',
    '0','1','2','3','4','5','6','7','8','9',
    'SPACE','TAB','ENTER','BS','DEL','HOME','END','PGUP','PGDWN','LEFT','RIGHT','UP','DOWN',
    '[',']',';',"'",',','.','/','`','-','=',
}
for i = 1, 12 do CAPTURE_KEYS[#CAPTURE_KEYS + 1] = 'F' .. i end
for i = 97, 122 do
    local ch = string.char(i)
    CAPTURE_KEYS[#CAPTURE_KEYS + 1] = 'Ctrl+' .. ch
    CAPTURE_KEYS[#CAPTURE_KEYS + 1] = 'Alt+' .. ch
end

local function start_key_capture(mstate, state, item, actions)
    stop_captures(mstate)
    mstate.opt_key_capture = item
    local function bind(key, name, fn)
        mp.add_forced_key_binding(key, name, fn)
        mstate.opt_key_binds[#mstate.opt_key_binds + 1] = name
    end
    bind('ESC', 'mpc_okc_esc', function() stop_captures(mstate); actions.request_render() end)
    for idx, k in ipairs(CAPTURE_KEYS) do
        bind(k, 'mpc_okc_' .. idx, function()
            if k == 'BS' or k == 'DEL' then
                item.key = ''
            else
                item.key = U.normalize_key(k)
            end
            stop_captures(mstate)
            if actions.apply_bilingual_bindings then actions.apply_bilingual_bindings() end
            if actions.save_shortcuts_to_input_conf then actions.save_shortcuts_to_input_conf() end
            actions.request_render()
        end)
    end
    actions.request_render()
end

local function snapshot(state, mstate)
    local d = {}
    for k, _ in pairs(MState.DEFAULTS) do
        if k == 'toolbar_buttons' then d[k] = copy_arr(mstate[k])
        elseif k == 'custom_preset' then d[k] = copy_map(mstate[k])
        else d[k] = mstate[k] end
    end
    -- Live MPV properties staged in draft
    d._slang = mp.get_property('slang', '') or ''
    d._alang = mp.get_property('alang', '') or ''
    d._vo = mp.get_property('vo', 'gpu-next') or 'gpu-next'
    d._gpu_api = mp.get_property('gpu-api', 'auto') or 'auto'
    d._hwdec = mp.get_property('hwdec', 'auto-safe') or 'auto-safe'
    d._video_sync = mp.get_property('video-sync', 'audio') or 'audio'
    d._deband = mp.get_property_bool('deband', false)
    d._interpolation = mp.get_property_bool('interpolation', false)
    d._audio_device = mp.get_property('audio-device', 'auto') or 'auto'
    d._audio_exclusive = mp.get_property_bool('audio-exclusive', false)
    d._replaygain = mp.get_property('replaygain', 'no') or 'no'
    d._replaygain_preamp = mp.get_property_number('replaygain-preamp', 0) or 0
    d._replaygain_clip = mp.get_property_bool('replaygain-clip', true)
    d._audio_delay_ms = math.floor(((mp.get_property_number('audio-delay', 0) or 0) * 1000) + 0.5)
    d._sub_pos = math.floor((mp.get_property_number('sub-pos', 100) or 100) + 0.5)
    d._sub_scale = math.floor(((mp.get_property_number('sub-scale', 1.0) or 1.0) * 100) + 0.5)
    d._sub_ass_override = mp.get_property('sub-ass-override', 'yes') or 'yes'
    d._sub_scale_with_window = mp.get_property_bool('sub-scale-with-window', true)
    d._sub_use_margins = mp.get_property_bool('sub-use-margins', true)
    d._sub_font = mp.get_property('sub-font', 'Noto Sans') or 'Noto Sans'
    d._sub_font_size = math.floor((mp.get_property_number('sub-font-size', 48) or 48) + 0.5)
    d._sub_bold = mp.get_property_bool('sub-bold', false)
    d._sub_italic = mp.get_property_bool('sub-italic', false)
    d._sub_align_x = mp.get_property('sub-align-x', 'center') or 'center'
    d._sub_align_y = mp.get_property('sub-align-y', 'bottom') or 'bottom'
    d._sub_margin_x = math.floor((mp.get_property_number('sub-margin-x', 20) or 20) + 0.5)
    d._sub_margin_y = math.floor((mp.get_property_number('sub-margin-y', 40) or 40) + 0.5)
    d._sub_border_style = mp.get_property('sub-border-style', 'outline-and-shadow') or 'outline-and-shadow'
    d._sub_border_size = mp.get_property_number('sub-border-size', 1.5) or 1.5
    d._sub_shadow_offset = mp.get_property_number('sub-shadow-offset', 1.0) or 1.0
    d._sub_color = mp.get_property('sub-color', '#FFFFFF') or '#FFFFFF'
    d._sub_border_color = mp.get_property('sub-border-color', '#000000') or '#000000'
    d._sub_shadow_color = mp.get_property('sub-shadow-color', '#000000') or '#000000'
    d._sub_forced_only = mp.get_property_bool('sub-forced-events-only', false)
    d._sub_auto = mp.get_property('sub-auto', 'fuzzy') or 'fuzzy'
    d._audio_file_auto = mp.get_property('audio-file-auto', 'fuzzy') or 'fuzzy'
    d._cursor_autohide = mp.get_property('cursor-autohide', '1000') or '1000'
    d._hr_seek = mp.get_property('hr-seek', 'yes') or 'yes'
    d._sub_dir = state.sub_dir or ''
    d._ss_dir = state.ss_dir or ''
    d._ss_format = state.ss_format or 'png'
    d._ss_mode = state.ss_mode or 'subtitles'
    d._night_audio = state.night_audio == true
    d._auto_skip = state.auto_skip == true
    d._auto_hdr_swap = state.auto_hdr_swap == true
    d._standalone_episodes = state.standalone_episodes == true
    d._osd_style = state.osd_style or 'mpc'
    return d
end

function Options.open(state, mstate, actions)
    stop_captures(mstate)
    mstate.opt_dropdown = nil
    mstate.opt_slider_drag = nil
    mstate.opt_scroll_y = 0
    mstate.opt_draft = snapshot(state, mstate)
    mstate.opt_dirty = false
    mstate.active_dialog = 'options'
    actions.request_render()
end

function Options.close(mstate, actions)
    stop_captures(mstate)
    mstate.opt_dropdown = nil
    mstate.opt_slider_drag = nil
    mstate.opt_draft = nil
    mstate.opt_dirty = false
    mstate.active_dialog = nil
    mstate.dialog_rect = nil
    if actions and actions.clear_overlay_thumb then
        actions.clear_overlay_thumb(44)
    end
    actions.request_render()
end

function Options.apply(state, mstate, actions)
    local d = mstate.opt_draft
    if not d then return end
    for k, _ in pairs(MState.DEFAULTS) do
        if k == 'toolbar_buttons' then mstate[k] = copy_arr(d[k])
        elseif k == 'custom_preset' then mstate[k] = copy_map(d[k])
        elseif k == 'layout_presets' then
            -- Live-persisted by Save / Delete in Player -> User Interface
        else mstate[k] = d[k] end
    end
    MState.save_ui()
    MA.apply_all_settings(mstate, state, true)

    mp.set_property('slang', d._slang or '')
    mp.set_property('alang', d._alang or '')
    mp.set_property('hwdec', d._hwdec or 'auto-safe')
    mp.set_property('video-sync', d._video_sync or 'audio')
    mp.set_property_bool('deband', d._deband == true)
    state.deband = (d._deband == true)
    mp.set_property_bool('interpolation', d._interpolation == true)
    mp.set_property('audio-device', d._audio_device or 'auto')
    mp.set_property_bool('audio-exclusive', d._audio_exclusive == true)
    mp.set_property('replaygain', d._replaygain or 'no')
    mp.set_property_number('replaygain-preamp', tonumber(d._replaygain_preamp) or 0)
    mp.set_property_bool('replaygain-clip', d._replaygain_clip ~= false)
    mp.set_property_number('audio-delay', (tonumber(d._audio_delay_ms) or 0) / 1000.0)
    mp.set_property_number('sub-pos', tonumber(d._sub_pos) or 100)
    mp.set_property_number('sub-scale', (tonumber(d._sub_scale) or 100) / 100.0)
    mp.set_property('sub-ass-override', d._sub_ass_override or 'yes')
    mp.set_property_bool('sub-scale-with-window', d._sub_scale_with_window ~= false)
    mp.set_property_bool('sub-use-margins', d._sub_use_margins ~= false)
    mp.set_property('sub-font', d._sub_font or 'Noto Sans')
    mp.set_property_number('sub-font-size', tonumber(d._sub_font_size) or 48)
    mp.set_property_bool('sub-bold', d._sub_bold == true)
    mp.set_property_bool('sub-italic', d._sub_italic == true)
    mp.set_property('sub-align-x', d._sub_align_x or 'center')
    mp.set_property('sub-align-y', d._sub_align_y or 'bottom')
    mp.set_property_number('sub-margin-x', tonumber(d._sub_margin_x) or 20)
    mp.set_property_number('sub-margin-y', tonumber(d._sub_margin_y) or 40)
    mp.set_property('sub-border-style', d._sub_border_style or 'outline-and-shadow')
    mp.set_property_number('sub-border-size', tonumber(d._sub_border_size) or 1.5)
    mp.set_property_number('sub-shadow-offset', tonumber(d._sub_shadow_offset) or 1.0)
    mp.set_property('sub-color', d._sub_color or '#FFFFFF')
    mp.set_property('sub-border-color', d._sub_border_color or '#000000')
    mp.set_property('sub-shadow-color', d._sub_shadow_color or '#000000')
    mp.set_property_bool('sub-forced-events-only', d._sub_forced_only == true)
    mp.set_property('sub-auto', d._sub_auto or 'fuzzy')
    mp.set_property('audio-file-auto', d._audio_file_auto or 'fuzzy')
    mp.set_property('cursor-autohide', tostring(d._cursor_autohide or '1000'))
    mp.set_property('hr-seek', d._hr_seek or 'yes')

    local iosd_dirty = (state.sub_dir ~= d._sub_dir) or (state.ss_dir ~= d._ss_dir)
        or (state.ss_format ~= d._ss_format) or (state.ss_mode ~= d._ss_mode)
    state.sub_dir = d._sub_dir or ''
    state.ss_dir = d._ss_dir or ''
    state.ss_format = d._ss_format or 'png'
    state.ss_mode = d._ss_mode or 'subtitles'
    if iosd_dirty then
        if actions.apply_screenshot_opts then actions.apply_screenshot_opts() end
        if actions.save_osd_conf then actions.save_osd_conf() end
    end

    if (d._night_audio == true) ~= (state.night_audio == true) and actions.toggle_night_audio then
        actions.toggle_night_audio()
    end
    if (d._auto_skip == true) ~= (state.auto_skip == true) and actions.toggle_auto_skip_for_show then
        actions.toggle_auto_skip_for_show()
    end
    if not state.from_find and (d._auto_hdr_swap == true) ~= (state.auto_hdr_swap == true) and actions.toggle_auto_hdr_swap then
        actions.toggle_auto_hdr_swap()
    end
    if (d._standalone_episodes == true) ~= (state.standalone_episodes == true) and actions.toggle_standalone_episodes then
        actions.toggle_standalone_episodes()
    end

    if actions.set_after_playback and mstate.after_playback ~= 'next_file' then
        actions.set_after_playback(mstate.after_playback, true)
    end
    mstate.opt_dirty = false
    MA.set_status(mstate, MI.t(mstate, 'opt_msg_applied'), 1800)

    if d._osd_style and d._osd_style ~= state.osd_style and actions.set_osd_style then
        actions.set_osd_style(d._osd_style)
        return
    end
    actions.request_render()
end

function Options.update_slider_drag(state, mstate, actions)
    local sd = mstate.opt_slider_drag
    if not sd then return end
    local p = U.clamp(0, (state.mouse_x - sd.track_ax) / math.max(1, sd.track_bx - sd.track_ax), 1)
    sd.on_change(math.floor(sd.min + p * (sd.max - sd.min) + 0.5))
    actions.request_render()
end

function Options.handle_wheel(delta, state, mstate, actions)
    local sc = T.get_scale(state)
    local step = delta * math.floor(32 * sc)
    local mx, my = state.mouse_x, state.mouse_y
    if mstate.opt_tree_rect and U.in_rect(mx, my, mstate.opt_tree_rect) then
        mstate.opt_tree_scroll_y = math.max(0, (mstate.opt_tree_scroll_y or 0) + step)
        actions.request_render()
        return true
    end
    if mstate.opt_page == 'player_tb_layout' then
        if mstate.opt_tb_cur_rect and U.in_rect(mx, my, mstate.opt_tb_cur_rect) then
            mstate.opt_tb_cur_scroll = math.max(0, (mstate.opt_tb_cur_scroll or 0) + step)
            actions.request_render()
            return true
        end
        if mstate.opt_tb_avail_rect and U.in_rect(mx, my, mstate.opt_tb_avail_rect) then
            mstate.opt_tb_avail_scroll = math.max(0, (mstate.opt_tb_avail_scroll or 0) + step)
            actions.request_render()
            return true
        end
    end
    if mstate.opt_page == 'player_ui' and mstate.opt_preset_list_rect and U.in_rect(mx, my, mstate.opt_preset_list_rect) then
        mstate.opt_preset_scroll = math.max(0, (mstate.opt_preset_scroll or 0) + step)
        actions.request_render()
        return true
    end
    if mstate.opt_pane_rect and U.in_rect(mx, my, mstate.opt_pane_rect) then
        mstate.opt_scroll_y = math.max(0, (mstate.opt_scroll_y or 0) + step)
        actions.request_render()
        return true
    end
    return false
end

local function dirty(mstate, actions)
    mstate.opt_dirty = true
    actions.request_render()
end

local function find_label(opts, val)
    for _, o in ipairs(opts) do
        if o.val == val then return o.label end
    end
    return tostring(val or '')
end

local function draw_lbl(ass, x, y, w, cy, text, sc, mstate, opts)
    opts = opts or {}
    local rtl = MI.is_rtl(mstate)
    local lx = rtl and (x + w) or x
    local align = rtl and 6 or 4
    MUI.draw_text(ass, lx, cy, align, U.ass_escape(MI.bidi(mstate, text or '')), {
        size = (opts.size or 11.5) * sc,
        bold = opts.bold,
        color = opts.color or T.C.text,
        clip = opts.clip,
    })
end

local function ctrl_x(x, w, offset, cw, rtl)
    if rtl then
        return x + w - offset - cw
    end
    return x + offset
end

-- ============================================================================
-- 18 Individual Page Renderers
-- ============================================================================

local function render_player_general(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local col_w = math.floor((w - 12 * sc) / 2)
    local x2 = x + col_w + math.floor(12 * sc)
    local gh1 = math.floor(136 * sc)
    W.groupbox(ass, x, y, x + col_w, y + gh1, MI.t(mstate, 'opt_grp_titlebar'), sc, mstate)
    local gy = y + math.floor(20 * sc)
    for _, it in ipairs({
        {'full_path', 'opt_tb_full_path'},
        {'filename',  'opt_tb_filename'},
        {'none',      'opt_tb_none'},
    }) do
        gy = gy + W.radio(ass, x + 12 * sc, gy, col_w - 24 * sc, MI.t(mstate, it[2]), d.title_mode == it[1], true, state, mstate, actions, function()
            d.title_mode = it[1]; dirty(mstate, actions)
        end) + 4 * sc
    end
    W.checkbox(ass, x + 12 * sc, gy + 4 * sc, col_w - 24 * sc, MI.t(mstate, 'opt_tb_replace'), d.replace_filename_title, true, state, mstate, actions, function()
        d.replace_filename_title = not d.replace_filename_title; dirty(mstate, actions)
    end)

    W.groupbox(ass, x2, y, x2 + col_w, y + gh1, MI.t(mstate, 'opt_grp_other'), sc, mstate)
    local oy = y + math.floor(22 * sc)
    oy = oy + W.checkbox(ass, x2 + 12 * sc, oy, col_w - 24 * sc, MI.t(mstate, 'opt_cover_art'), d.cover_art, true, state, mstate, actions, function()
        d.cover_art = not d.cover_art; dirty(mstate, actions)
    end) + 6 * sc
    W.checkbox(ass, x2 + 12 * sc, oy, col_w - 24 * sc, MI.t(mstate, 'opt_keep_open'), d.keep_open, true, state, mstate, actions, function()
        d.keep_open = not d.keep_open; dirty(mstate, actions)
    end)

    local hy = y + gh1 + math.floor(14 * sc)
    W.groupbox(ass, x, hy, x + w, hy + math.floor(108 * sc), MI.t(mstate, 'opt_grp_history'), sc, mstate)
    local hiy = hy + math.floor(22 * sc)
    hiy = hiy + W.checkbox(ass, x + 12 * sc, hiy, w - 24 * sc, MI.t(mstate, 'opt_keep_recent'), d.keep_recent, true, state, mstate, actions, function()
        d.keep_recent = not d.keep_recent; dirty(mstate, actions)
    end) + 4 * sc
    hiy = hiy + W.checkbox(ass, x + 12 * sc, hiy, w - 24 * sc, MI.t(mstate, 'opt_remember_pos'), d.remember_pos, true, state, mstate, actions, function()
        d.remember_pos = not d.remember_pos; dirty(mstate, actions)
    end) + 4 * sc
    W.checkbox(ass, x + 12 * sc, hiy, w - 24 * sc, MI.t(mstate, 'opt_remember_pns'), d.remember_panscan, true, state, mstate, actions, function()
        d.remember_panscan = not d.remember_panscan; dirty(mstate, actions)
    end)
end

local function render_player_toolbar(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    W.groupbox(ass, x, y, x + w, y + math.floor(96 * sc), MI.t(mstate, 'opt_grp_tb_style'), sc, mstate)
    draw_lbl(ass, x + 14 * sc, y, w - 28 * sc, y + 32 * sc, MI.t(mstate, 'opt_tb_scale'), sc, mstate, {size = 11.8})
    W.spinner(ass, ctrl_x(x, w, 170 * sc, 72 * sc, rtl), y + 21 * sc, 72 * sc, 22 * sc, tostring(d.toolbar_scale), 'px', true, state, mstate, actions,
        function() d.toolbar_scale = U.clamp(20, d.toolbar_scale - 2, 48); dirty(mstate, actions) end,
        function() d.toolbar_scale = U.clamp(20, d.toolbar_scale + 2, 48); dirty(mstate, actions) end)

    local align_opts = {
        {val = 'left',   label = MI.t(mstate, 'opt_align_left')},
        {val = 'center', label = MI.t(mstate, 'opt_align_center')},
        {val = 'right',  label = MI.t(mstate, 'opt_align_right')},
    }
    draw_lbl(ass, x + 14 * sc, y, w - 28 * sc, y + 64 * sc, MI.t(mstate, 'opt_tb_align'), sc, mstate, {size = 11.8})
    W.dropdown(ass, 'tb_align', ctrl_x(x, w, 170 * sc, 220 * sc, rtl), y + 53 * sc, 220 * sc, 22 * sc, find_label(align_opts, d.toolbar_align), align_opts, true, state, mstate, actions,
        function(v) d.toolbar_align = v; dirty(mstate, actions) end)

    local btn_opts = {{val = 'none', label = MI.t(mstate, 'btn_none')}}
    for _, id in ipairs(Controls.ALL_BUTTON_IDS) do
        local meta = Controls.BTN_META[id]
        btn_opts[#btn_opts + 1] = {val = id, label = MI.t(mstate, meta.label_key)}
    end
    local cy = y + math.floor(112 * sc)
    W.groupbox(ass, x, cy, x + w, cy + math.floor(96 * sc), MI.t(mstate, 'opt_grp_custom_btns'), sc, mstate)
    draw_lbl(ass, x + 14 * sc, cy, w - 28 * sc, cy + 32 * sc, MI.t(mstate, 'opt_custom_btn_1'), sc, mstate, {size = 11.8})
    W.dropdown(ass, 'cb1', ctrl_x(x, w, 170 * sc, 220 * sc, rtl), cy + 21 * sc, 220 * sc, 22 * sc, find_label(btn_opts, d.custom_btn_1), btn_opts, true, state, mstate, actions,
        function(v) d.custom_btn_1 = v; dirty(mstate, actions) end)
    draw_lbl(ass, x + 14 * sc, cy, w - 28 * sc, cy + 64 * sc, MI.t(mstate, 'opt_custom_btn_2'), sc, mstate, {size = 11.8})
    W.dropdown(ass, 'cb2', ctrl_x(x, w, 170 * sc, 220 * sc, rtl), cy + 53 * sc, 220 * sc, 22 * sc, find_label(btn_opts, d.custom_btn_2), btn_opts, true, state, mstate, actions,
        function(v) d.custom_btn_2 = v; dirty(mstate, actions) end)
end

local function render_player_tb_layout(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local mid_w = math.floor(44 * sc)
    local list_w = math.floor((w - mid_w) / 2)
    local list_h = math.floor(h - 62 * sc)
    local ly = y + math.floor(20 * sc)
    local cur_x = rtl and (x + list_w + mid_w) or x
    local avl_x = rtl and x or (x + list_w + mid_w)
    local mid_x = x + list_w + math.floor((mid_w - math.floor(28 * sc)) / 2)

    local cur_box = {ax = cur_x, ay = ly, bx = cur_x + list_w, by = ly + list_h}
    local avl_box = {ax = avl_x, ay = ly, bx = avl_x + list_w, by = ly + list_h}
    mstate.opt_tb_cur_rect = cur_box
    mstate.opt_tb_avail_rect = avl_box

    draw_lbl(ass, cur_x, y, list_w, y + 8 * sc, MI.t(mstate, 'opt_cur_buttons'), sc, mstate, {color = T.C.text_muted})
    draw_lbl(ass, avl_x, y, list_w, y + 8 * sc, MI.t(mstate, 'opt_avail_buttons'), sc, mstate, {color = T.C.text_muted})
    MUI.draw_rect(ass, cur_box.ax, cur_box.ay, cur_box.bx, cur_box.by, {color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.input_border})
    MUI.draw_rect(ass, avl_box.ax, avl_box.ay, avl_box.bx, avl_box.by, {color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.input_border})

    local rh = math.floor(23 * sc)
    local view_h = math.max(1, list_h - 4)
    local act_w = math.floor(22 * sc)

    -- Current Buttons (scrollable + inline × remove button)
    local cur_set = {}
    local cur_max_s = math.max(0, #d.toolbar_buttons * rh - view_h)
    mstate.opt_tb_cur_scroll = U.clamp(0, mstate.opt_tb_cur_scroll or 0, cur_max_s)
    local cur_clip = string.format('\\clip(%d,%d,%d,%d)', cur_box.ax + 1, cur_box.ay + 1, cur_box.bx - 1, cur_box.by - 1)
    for i, id in ipairs(d.toolbar_buttons) do
        cur_set[id] = true
        local ry = ly + 2 + (i - 1) * rh - mstate.opt_tb_cur_scroll
        if ry + rh > cur_box.ay + 1 and ry < cur_box.by - 1 then
            local r_top = math.max(cur_box.ay + 1, ry)
            local r_bot = math.min(cur_box.by - 1, ry + rh)
            local is_sel = (mstate.opt_selected_cur_btn == i)
            local rr = {ax = cur_box.ax + 1, ay = r_top, bx = cur_box.bx - 1, by = r_bot}
            if is_sel then
                MUI.draw_rect(ass, cur_box.ax + 1, ry, cur_box.bx - 1, ry + rh, {color = T.C.opt_tree_sel, opacity = 1.0, clip = cur_clip})
            end
            local meta = Controls.BTN_META[id]
            if meta then
                if rtl then
                    MUI.draw_icon(ass, meta.icon, cur_box.bx - 14 * sc, ry + rh / 2, 11 * sc, T.C.icon, 1.0)
                    MUI.draw_text(ass, cur_box.bx - 28 * sc, ry + rh / 2, 6, U.ass_escape(MI.bidi(mstate, MI.t(mstate, meta.label_key))), {
                        size = 11.5 * sc, color = is_sel and T.C.text_bright or T.C.text,
                        clip = string.format('\\clip(%d,%d,%d,%d)', cur_box.ax + act_w + 6, cur_box.ay + 1, cur_box.bx - 26 * sc, cur_box.by - 1),
                    })
                else
                    MUI.draw_icon(ass, meta.icon, cur_box.ax + 14 * sc, ry + rh / 2, 11 * sc, T.C.icon, 1.0)
                    MUI.draw_text(ass, cur_box.ax + 28 * sc, ry + rh / 2, 4, U.ass_escape(MI.t(mstate, meta.label_key)), {
                        size = 11.5 * sc, color = is_sel and T.C.text_bright or T.C.text,
                        clip = string.format('\\clip(%d,%d,%d,%d)', cur_box.ax + 26 * sc, cur_box.ay + 1, cur_box.bx - act_w - 6, cur_box.by - 1),
                    })
                end
            end
            local rem_r = rtl
                and {ax = cur_box.ax + 3, ay = math.max(r_top, ry + 2), bx = cur_box.ax + 3 + act_w, by = math.min(r_bot, ry + rh - 2)}
                or {ax = cur_box.bx - 3 - act_w, ay = math.max(r_top, ry + 2), bx = cur_box.bx - 3, by = math.min(r_bot, ry + rh - 2)}
            local can_rem = (#d.toolbar_buttons > 1)
            local rem_hov = can_rem and U.in_rect(state.mouse_x, state.mouse_y, rem_r)
            if rem_hov then
                MUI.draw_rect(ass, rem_r.ax, rem_r.ay, rem_r.bx, rem_r.by, {color = T.C.close_hover, opacity = 1.0, clip = cur_clip})
            end
            MUI.draw_text(ass, (rem_r.ax + rem_r.bx) / 2, ry + rh / 2, 5, '×', {
                size = 12 * sc, bold = true,
                color = can_rem and (rem_hov and T.C.text_bright or T.C.text_muted) or T.C.text_disabled,
                clip = cur_clip,
            })
            actions.register_hitbox(rr, function() mstate.opt_selected_cur_btn = i; actions.request_render() end)
            if can_rem then
                local idx_snap = i
                actions.register_hitbox(rem_r, function()
                    if d.toolbar_buttons[idx_snap] and #d.toolbar_buttons > 1 then
                        table.remove(d.toolbar_buttons, idx_snap)
                        mstate.opt_selected_cur_btn = nil
                        dirty(mstate, actions)
                    end
                end)
            end
        end
    end

    -- Available Buttons (scrollable + inline + add button)
    local avail = {}
    for _, id in ipairs(Controls.ALL_BUTTON_IDS) do
        if not cur_set[id] then avail[#avail + 1] = id end
    end
    local avl_max_s = math.max(0, #avail * rh - view_h)
    mstate.opt_tb_avail_scroll = U.clamp(0, mstate.opt_tb_avail_scroll or 0, avl_max_s)
    local avl_clip = string.format('\\clip(%d,%d,%d,%d)', avl_box.ax + 1, avl_box.ay + 1, avl_box.bx - 1, avl_box.by - 1)
    for i, id in ipairs(avail) do
        local ry = ly + 2 + (i - 1) * rh - mstate.opt_tb_avail_scroll
        if ry + rh > avl_box.ay + 1 and ry < avl_box.by - 1 then
            local r_top = math.max(avl_box.ay + 1, ry)
            local r_bot = math.min(avl_box.by - 1, ry + rh)
            local is_sel = (mstate.opt_selected_avail_btn == id)
            local rr = {ax = avl_box.ax + 1, ay = r_top, bx = avl_box.bx - 1, by = r_bot}
            if is_sel then
                MUI.draw_rect(ass, avl_box.ax + 1, ry, avl_box.bx - 1, ry + rh, {color = T.C.opt_tree_sel, opacity = 1.0, clip = avl_clip})
            end
            local meta = Controls.BTN_META[id]
            if meta then
                if rtl then
                    MUI.draw_icon(ass, meta.icon, avl_box.bx - 14 * sc, ry + rh / 2, 11 * sc, T.C.icon, 1.0)
                    MUI.draw_text(ass, avl_box.bx - 28 * sc, ry + rh / 2, 6, U.ass_escape(MI.bidi(mstate, MI.t(mstate, meta.label_key))), {
                        size = 11.5 * sc, color = is_sel and T.C.text_bright or T.C.text,
                        clip = string.format('\\clip(%d,%d,%d,%d)', avl_box.ax + act_w + 6, avl_box.ay + 1, avl_box.bx - 26 * sc, avl_box.by - 1),
                    })
                else
                    MUI.draw_icon(ass, meta.icon, avl_box.ax + 14 * sc, ry + rh / 2, 11 * sc, T.C.icon, 1.0)
                    MUI.draw_text(ass, avl_box.ax + 28 * sc, ry + rh / 2, 4, U.ass_escape(MI.t(mstate, meta.label_key)), {
                        size = 11.5 * sc, color = is_sel and T.C.text_bright or T.C.text,
                        clip = string.format('\\clip(%d,%d,%d,%d)', avl_box.ax + 26 * sc, avl_box.ay + 1, avl_box.bx - act_w - 6, avl_box.by - 1),
                    })
                end
            end
            local add_r = rtl
                and {ax = avl_box.ax + 3, ay = math.max(r_top, ry + 2), bx = avl_box.ax + 3 + act_w, by = math.min(r_bot, ry + rh - 2)}
                or {ax = avl_box.bx - 3 - act_w, ay = math.max(r_top, ry + 2), bx = avl_box.bx - 3, by = math.min(r_bot, ry + rh - 2)}
            local add_hov = U.in_rect(state.mouse_x, state.mouse_y, add_r)
            if add_hov then
                MUI.draw_rect(ass, add_r.ax, add_r.ay, add_r.bx, add_r.by, {color = T.C.accent, opacity = 1.0, clip = avl_clip})
            end
            MUI.draw_text(ass, (add_r.ax + add_r.bx) / 2, ry + rh / 2, 5, '+', {
                size = 12.5 * sc, bold = true,
                color = add_hov and T.C.text_bright or T.C.accent,
                clip = avl_clip,
            })
            actions.register_hitbox(rr, function() mstate.opt_selected_avail_btn = id; actions.request_render() end)
            local id_snap = id
            actions.register_hitbox(add_r, function()
                d.toolbar_buttons[#d.toolbar_buttons + 1] = id_snap
                mstate.opt_selected_avail_btn = nil
                dirty(mstate, actions)
            end)
        end
    end

    -- Middle add / remove arrow buttons
    local bsz = math.floor(28 * sc)
    local mid_y = ly + math.floor(list_h / 2)
    W.button(ass, mid_x, mid_y - bsz - 4, mid_x + bsz, mid_y - 4, rtl and '→' or '←', false, not mstate.opt_selected_avail_btn, state, mstate, actions, function()
        if mstate.opt_selected_avail_btn then
            d.toolbar_buttons[#d.toolbar_buttons + 1] = mstate.opt_selected_avail_btn
            mstate.opt_selected_avail_btn = nil
            dirty(mstate, actions)
        end
    end)
    W.button(ass, mid_x, mid_y + 4, mid_x + bsz, mid_y + bsz + 4, rtl and '←' or '→', false, not mstate.opt_selected_cur_btn, state, mstate, actions, function()
        local si = mstate.opt_selected_cur_btn
        if si and d.toolbar_buttons[si] and #d.toolbar_buttons > 1 then
            table.remove(d.toolbar_buttons, si)
            mstate.opt_selected_cur_btn = nil
            dirty(mstate, actions)
        end
    end)

    local by_f = ly + list_h + math.floor(10 * sc)
    local bh = math.floor(24 * sc)
    local up_x = rtl and (cur_x + list_w - 32 * sc) or cur_x
    local dn_x = rtl and (cur_x + list_w - 70 * sc) or (cur_x + 38 * sc)
    W.button(ass, up_x, by_f, up_x + 32 * sc, by_f + bh, '↑', false, not (mstate.opt_selected_cur_btn and mstate.opt_selected_cur_btn > 1), state, mstate, actions, function()
        local i = mstate.opt_selected_cur_btn
        if i and i > 1 then
            d.toolbar_buttons[i], d.toolbar_buttons[i - 1] = d.toolbar_buttons[i - 1], d.toolbar_buttons[i]
            mstate.opt_selected_cur_btn = i - 1; dirty(mstate, actions)
        end
    end)
    W.button(ass, dn_x, by_f, dn_x + 32 * sc, by_f + bh, '↓', false, not (mstate.opt_selected_cur_btn and mstate.opt_selected_cur_btn < #d.toolbar_buttons), state, mstate, actions, function()
        local i = mstate.opt_selected_cur_btn
        if i and i < #d.toolbar_buttons then
            d.toolbar_buttons[i], d.toolbar_buttons[i + 1] = d.toolbar_buttons[i + 1], d.toolbar_buttons[i]
            mstate.opt_selected_cur_btn = i + 1; dirty(mstate, actions)
        end
    end)
    local def_x = rtl and avl_x or (avl_x + list_w - 86 * sc)
    W.button(ass, def_x, by_f, def_x + 86 * sc, by_f + bh, MI.t(mstate, 'opt_default'), false, false, state, mstate, actions, function()
        d.toolbar_buttons = copy_arr(MState.DEFAULT_TOOLBAR_BUTTONS)
        mstate.opt_selected_cur_btn = nil; dirty(mstate, actions)
    end)
end

local function render_player_ui(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local col_w = math.floor((w - 12 * sc) / 2)
    local c1x = rtl and (x + col_w + math.floor(12 * sc)) or x
    local x2 = rtl and x or (x + col_w + math.floor(12 * sc))

    -- Primary column: Theme, Seekbar, Hover, Status Bar Elements
    W.groupbox(ass, c1x, y, c1x + col_w, y + math.floor(54 * sc), MI.t(mstate, 'opt_grp_theme'), sc, mstate)
    local acc_opts = {}
    for _, a in ipairs(T.ACCENTS) do acc_opts[#acc_opts + 1] = {val = a.id, label = a.name} end
    draw_lbl(ass, c1x + 12 * sc, y, col_w - 24 * sc, y + 32 * sc, MI.t(mstate, 'opt_accent_color'), sc, mstate)
    local acc_w = col_w - 128 * sc
    W.dropdown(ass, 'accent', ctrl_x(c1x, col_w, 115 * sc, acc_w, rtl), y + 21 * sc, acc_w, 22 * sc, find_label(acc_opts, d.accent_color), acc_opts, true, state, mstate, actions,
        function(v) d.accent_color = v; dirty(mstate, actions) end)

    local sy = y + math.floor(62 * sc)
    W.groupbox(ass, c1x, sy, c1x + col_w, sy + math.floor(104 * sc), MI.t(mstate, 'opt_grp_seekbar'), sc, mstate)
    draw_lbl(ass, c1x + 12 * sc, sy, col_w - 24 * sc, sy + 30 * sc, MI.t(mstate, 'opt_seek_height'), sc, mstate)
    W.spinner(ass, ctrl_x(c1x, col_w, 135 * sc, 64 * sc, rtl), sy + 19 * sc, 64 * sc, 22 * sc, tostring(d.seekbar_height), 'px', true, state, mstate, actions,
        function() d.seekbar_height = U.clamp(12, d.seekbar_height - 2, 32); dirty(mstate, actions) end,
        function() d.seekbar_height = U.clamp(12, d.seekbar_height + 2, 32); dirty(mstate, actions) end)
    W.checkbox(ass, c1x + 12 * sc, sy + 48 * sc, col_w - 24 * sc, MI.t(mstate, 'opt_show_chapters'), d.show_chapter_marks, true, state, mstate, actions,
        function() d.show_chapter_marks = not d.show_chapter_marks; dirty(mstate, actions) end)
    local ts_opts = {
        {val = 'never', label = MI.t(mstate, 'opt_time_never')},
        {val = 'above', label = MI.t(mstate, 'opt_time_above')},
        {val = 'on',    label = MI.t(mstate, 'opt_time_on')},
    }
    draw_lbl(ass, c1x + 12 * sc, sy, col_w - 24 * sc, sy + 82 * sc, MI.t(mstate, 'opt_time_on_seek'), sc, mstate)
    local ts_w = col_w - 148 * sc
    W.dropdown(ass, 'time_seek', ctrl_x(c1x, col_w, 135 * sc, ts_w, rtl), sy + 72 * sc, ts_w, 22 * sc, find_label(ts_opts, d.time_on_seekbar), ts_opts, true, state, mstate, actions,
        function(v) d.time_on_seekbar = v; dirty(mstate, actions) end)

    local hy = sy + math.floor(112 * sc)
    W.groupbox(ass, c1x, hy, c1x + col_w, hy + math.floor(66 * sc), MI.t(mstate, 'opt_grp_seek_hover'), sc, mstate)
    W.checkbox(ass, c1x + 12 * sc, hy + 18 * sc, col_w - 24 * sc, MI.t(mstate, 'opt_show_preview'), d.show_video_preview, true, state, mstate, actions,
        function() d.show_video_preview = not d.show_video_preview; dirty(mstate, actions) end)
    W.checkbox(ass, c1x + 12 * sc, hy + 40 * sc, col_w - 24 * sc, MI.t(mstate, 'opt_show_hover_time'), d.show_hover_time, true, state, mstate, actions,
        function() d.show_hover_time = not d.show_hover_time; dirty(mstate, actions) end)

    local ey = hy + math.floor(74 * sc)
    W.groupbox(ass, c1x, ey, c1x + col_w, ey + math.floor(132 * sc), MI.t(mstate, 'opt_grp_status_els'), sc, mstate)
    local sty = ey + math.floor(18 * sc)
    for _, it in ipairs({
        {'status_track_lang', 'opt_st_track_lang'},
        {'status_video_info', 'opt_st_video_info'},
        {'status_audio_info', 'opt_st_audio_info'},
        {'status_fps',        'opt_st_fps'},
        {'status_ab_marks',   'opt_st_ab_marks'},
    }) do
        sty = sty + W.checkbox(ass, c1x + 12 * sc, sty, col_w - 24 * sc, MI.t(mstate, it[2]), d[it[1]], true, state, mstate, actions, function()
            d[it[1]] = not d[it[1]]; dirty(mstate, actions)
        end) + 2 * sc
    end

    -- Secondary column: Language/Style, Window Behavior, Custom Preset (4)
    W.groupbox(ass, x2, y, x2 + col_w, y + math.floor(84 * sc), MI.t(mstate, 'opt_grp_language'), sc, mstate)
    local l_opts = {{val = 'en', label = 'English'}, {val = 'ar', label = 'العربية (Arabic)'}}
    draw_lbl(ass, x2 + 12 * sc, y, col_w - 24 * sc, y + 30 * sc, MI.t(mstate, 'language') .. ':', sc, mstate)
    local lw_dd = col_w - 108 * sc
    W.dropdown(ass, 'mpc_lang', ctrl_x(x2, col_w, 95 * sc, lw_dd, rtl), y + 20 * sc, lw_dd, 22 * sc, find_label(l_opts, d.mpc_lang), l_opts, true, state, mstate, actions,
        function(v) d.mpc_lang = v; dirty(mstate, actions) end)
    local s_opts = {{val = 'mpc', label = 'MPC-HC'}, {val = 'iosd', label = 'iOSD'}, {val = 'josd', label = 'jOSD'}}
    draw_lbl(ass, x2 + 12 * sc, y, col_w - 24 * sc, y + 60 * sc, MI.t(mstate, 'osd_style') .. ':', sc, mstate)
    W.dropdown(ass, 'osd_style', ctrl_x(x2, col_w, 95 * sc, lw_dd, rtl), y + 50 * sc, lw_dd, 22 * sc, find_label(s_opts, d._osd_style), s_opts, true, state, mstate, actions,
        function(v) d._osd_style = v; dirty(mstate, actions) end)

    local wy = y + math.floor(94 * sc)
    W.groupbox(ass, x2, wy, x2 + col_w, wy + math.floor(68 * sc), MI.t(mstate, 'opt_grp_win_beh'), sc, mstate)
    W.checkbox(ass, x2 + 12 * sc, wy + 18 * sc, col_w - 24 * sc, MI.t(mstate, 'opt_hide_win_ctrl'), d.hide_windowed_controls, true, state, mstate, actions,
        function() d.hide_windowed_controls = not d.hide_windowed_controls; dirty(mstate, actions) end)
    W.checkbox(ass, x2 + 12 * sc, wy + 40 * sc, col_w - 24 * sc, MI.t(mstate, 'opt_show_vol_pct'), d.show_vol_pct, true, state, mstate, actions,
        function() d.show_vol_pct = not d.show_vol_pct; dirty(mstate, actions) end)

    local py = wy + math.floor(78 * sc)
    local ph_p = math.max(math.floor(170 * sc), math.floor(214 * sc))
    W.groupbox(ass, x2, py, x2 + col_w, py + ph_p, MI.t(mstate, 'opt_grp_layout_presets'), sc, mstate)
    local p_pad = math.floor(10 * sc)
    local save_w = math.floor(86 * sc)
    local p_gap = math.floor(6 * sc)
    local in_w = col_w - p_pad * 2 - save_w - p_gap
    local row_y = py + math.floor(20 * sc)
    local tb_x = rtl and (x2 + p_pad + save_w + p_gap) or (x2 + p_pad)
    local sv_x = rtl and (x2 + p_pad) or (x2 + p_pad + in_w + p_gap)
    local name_disp = (mstate.opt_preset_name and mstate.opt_preset_name ~= '') and mstate.opt_preset_name or MI.t(mstate, 'opt_preset_name_ph')
    W.textbox(ass, 'preset_name', tb_x, row_y, in_w, 22 * sc, name_disp, true, state, mstate, actions, function()
        start_text_capture(mstate, 'preset_name', function() return mstate.opt_preset_name or '' end, function(v) mstate.opt_preset_name = v end, actions)
    end)
    W.button(ass, sv_x, row_y, sv_x + save_w, row_y + 22 * sc, MI.t(mstate, 'opt_preset_save_cur'), false, false, state, mstate, actions, function()
        local nm = U.trim(mstate.opt_preset_name or '')
        if nm == '' then
            nm = 'Preset ' .. tostring(#(mstate.layout_presets or {}) + 1)
        end
        local snap = {
            show_menu       = mstate.show_menu,
            show_seekbar    = mstate.show_seekbar,
            show_controls   = mstate.show_controls,
            show_status     = mstate.show_status,
            show_info       = mstate.show_info,
            show_stats      = mstate.show_stats,
            show_playlist   = mstate.show_playlist,
            show_vol_pct    = d.show_vol_pct,
            toolbar_buttons = d.toolbar_buttons,
            toolbar_align   = d.toolbar_align,
            toolbar_scale   = d.toolbar_scale,
        }
        local idx = MState.save_layout_preset(nm, snap)
        mstate.opt_preset_name = ''
        mstate.opt_selected_preset_idx = idx
        stop_captures(mstate)
        MA.set_status(mstate, MI.t(mstate, 'msg_layout_saved') .. ': ' .. nm, 1800)
        actions.request_render()
    end)

    -- Scrollable saved presets list
    local pl_ay = row_y + math.floor(28 * sc)
    local btn_h = math.floor(24 * sc)
    local pl_by = py + ph_p - btn_h - math.floor(14 * sc)
    local pl_rect = {ax = x2 + p_pad, ay = pl_ay, bx = x2 + col_w - p_pad, by = pl_by}
    mstate.opt_preset_list_rect = pl_rect
    MUI.draw_rect(ass, pl_rect.ax, pl_rect.ay, pl_rect.bx, pl_rect.by, {
        color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.input_border,
    })

    local presets = mstate.layout_presets or {}
    if #presets == 0 then
        MUI.draw_text(ass, (pl_rect.ax + pl_rect.bx) / 2, (pl_rect.ay + pl_rect.by) / 2, 5,
            U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'opt_preset_empty'))), {size = 11 * sc, color = T.C.text_disabled})
    else
        local prh = math.floor(22 * sc)
        local p_vh = math.max(1, pl_rect.by - pl_rect.ay - 2)
        local p_max = math.max(0, #presets * prh - p_vh)
        mstate.opt_preset_scroll = U.clamp(0, mstate.opt_preset_scroll or 0, p_max)
        local p_clip = string.format('\\clip(%d,%d,%d,%d)', pl_rect.ax + 1, pl_rect.ay + 1, pl_rect.bx - 1, pl_rect.by - 1)
        for i, pr in ipairs(presets) do
            local pry = pl_rect.ay + 1 + (i - 1) * prh - mstate.opt_preset_scroll
            if pry + prh > pl_rect.ay + 1 and pry < pl_rect.by - 1 then
                local is_sel = (mstate.opt_selected_preset_idx == i)
                local rr = {ax = pl_rect.ax + 1, ay = math.max(pl_rect.ay + 1, pry), bx = pl_rect.bx - 1, by = math.min(pl_rect.by - 1, pry + prh)}
                if is_sel then
                    MUI.draw_rect(ass, pl_rect.ax + 1, pry, pl_rect.bx - 1, pry + prh, {color = T.C.opt_tree_sel, opacity = 1.0, clip = p_clip})
                end
                MUI.draw_text(ass, rtl and (pl_rect.bx - 8 * sc) or (pl_rect.ax + 8 * sc), pry + prh / 2, rtl and 6 or 4,
                    U.ass_escape(MI.bidi(mstate, pr.name)), {
                        size = 11.5 * sc, color = is_sel and T.C.text_bright or T.C.text, clip = p_clip,
                    })
                local idx_snap = i
                actions.register_hitbox(rr, function()
                    mstate.opt_selected_preset_idx = idx_snap
                    actions.request_render()
                end)
            end
        end
    end

    local sel_idx = mstate.opt_selected_preset_idx
    local sel_pr = sel_idx and presets[sel_idx] or nil
    local act_bw = math.floor((col_w - p_pad * 2 - p_gap) / 2)
    local act_by = pl_by + math.floor(6 * sc)
    local app_x = rtl and (x2 + p_pad + act_bw + p_gap) or (x2 + p_pad)
    local del_x = rtl and (x2 + p_pad) or (x2 + p_pad + act_bw + p_gap)
    W.button(ass, app_x, act_by, app_x + act_bw, act_by + btn_h, MI.t(mstate, 'opt_preset_apply'), false, not sel_pr, state, mstate, actions, function()
        if sel_pr and MState.apply_layout_preset(sel_pr) then
            d.show_menu = mstate.show_menu
            d.show_seekbar = mstate.show_seekbar
            d.show_controls = mstate.show_controls
            d.show_status = mstate.show_status
            d.show_info = mstate.show_info
            d.show_stats = mstate.show_stats
            d.show_playlist = mstate.show_playlist
            d.show_vol_pct = mstate.show_vol_pct
            d.toolbar_buttons = copy_arr(mstate.toolbar_buttons)
            d.toolbar_align = mstate.toolbar_align
            d.toolbar_scale = mstate.toolbar_scale
            MA.set_status(mstate, MI.t(mstate, 'msg_preset_saved') .. ': ' .. sel_pr.name, 1800)
            actions.request_render()
        end
    end)
    W.button(ass, del_x, act_by, del_x + act_bw, act_by + btn_h, MI.t(mstate, 'dlg_delete'), false, not sel_pr, state, mstate, actions, function()
        if sel_idx and MState.delete_layout_preset(sel_idx) then
            mstate.opt_selected_preset_idx = nil
            MA.set_status(mstate, MI.t(mstate, 'msg_preset_deleted'), 1500)
            actions.request_render()
        end
    end)
end

local function render_player_keys(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local hdr_lbl = mstate.opt_key_capture and (MI.t(mstate, 'opt_key_press') .. '  [' .. mstate.opt_key_capture.title .. ']') or MI.t(mstate, 'opt_key_prompt')
    draw_lbl(ass, x, y, w, y + 8 * sc, hdr_lbl, sc, mstate, {
        size = 11.2, color = mstate.opt_key_capture and T.C.accent or T.C.text_muted,
    })

    local tbl_ay = y + math.floor(24 * sc)
    local tbl_by = y + h - math.floor(38 * sc)
    local rh = math.floor(22 * sc)
    MUI.draw_rect(ass, x, tbl_ay, x + w, tbl_by, {color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.input_border})
    MUI.draw_rect(ass, x + 1, tbl_ay + 1, x + w - 1, tbl_ay + rh, {color = T.C.opt_banner_bg, opacity = 1.0})

    local cmd_ax, cmd_bx, key_ax, key_bx, not_ax, not_bx
    if rtl then
        not_ax = x + 1
        not_bx = x + math.floor(w * 0.16)
        key_ax = not_bx
        key_bx = x + math.floor(w * 0.44)
        cmd_ax = key_bx
        cmd_bx = x + w - 1
    else
        cmd_ax = x + 1
        cmd_bx = x + math.floor(w * 0.56)
        key_ax = cmd_bx
        key_bx = x + math.floor(w * 0.84)
        not_ax = key_bx
        not_bx = x + w - 1
    end
    local not_cx = math.floor((not_ax + not_bx) / 2)

    MUI.draw_text(ass, rtl and (cmd_bx - 8 * sc) or (cmd_ax + 8 * sc), tbl_ay + rh / 2, rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'opt_col_command'))), {size = 11.5 * sc, bold = true, color = T.C.text_bright})
    MUI.draw_text(ass, math.floor((key_ax + key_bx) / 2), tbl_ay + rh / 2, 5, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'opt_col_key'))), {size = 11.5 * sc, bold = true, color = T.C.text_bright})
    MUI.draw_text(ass, not_cx, tbl_ay + rh / 2, 5, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'opt_col_notify'))), {size = 11.5 * sc, bold = true, color = T.C.text_bright})

    local list = state.shortcut_catalog or {}
    local body_ay = tbl_ay + rh + 1
    local view_h = math.max(1, tbl_by - body_ay)
    local max_s = math.max(0, #list * rh - view_h)
    mstate.opt_scroll_y = U.clamp(0, mstate.opt_scroll_y or 0, max_s)
    local clip = string.format('\\clip(%d,%d,%d,%d)', x + 1, body_ay, x + w - 1, tbl_by - 1)
    local cmd_clip = string.format('\\clip(%d,%d,%d,%d)', cmd_ax + 4, body_ay, cmd_bx - 6, tbl_by - 1)

    for i, item in ipairs(list) do
        local ry = body_ay + (i - 1) * rh - mstate.opt_scroll_y
        if ry + rh > body_ay and ry < tbl_by then
            local row_top = math.max(body_ay, ry)
            local row_bot = math.min(tbl_by - 1, ry + rh)
            local rr = {ax = x + 1, ay = row_top, bx = x + w - 1, by = row_bot}
            local n_cell = {ax = not_ax, ay = row_top, bx = not_bx, by = row_bot}
            local is_sel = (mstate.opt_selected_key_idx == i)
            local is_cap = (mstate.opt_key_capture == item)
            if is_cap or is_sel then
                MUI.draw_rect(ass, x + 1, ry, x + w - 1, ry + rh, {color = is_cap and T.C.accent_dim or T.C.opt_tree_sel, opacity = 1.0, clip = clip})
            end
            MUI.draw_text(ass, rtl and (cmd_bx - 8 * sc) or (cmd_ax + 8 * sc), ry + rh / 2, rtl and 6 or 4, U.ass_escape(item.title), {
                size = 11.2 * sc, color = is_sel and T.C.text_bright or T.C.text,
                clip = cmd_clip,
            })
            local key_disp = '-'
            if is_cap then
                key_disp = '...'
            elseif item.key and item.key ~= '' then
                local en_k, ar_k = U.get_bilingual_pair(item.key)
                key_disp = ar_k and (en_k .. ' / ' .. ar_k) or item.key
            end
            MUI.draw_text(ass, math.floor((key_ax + key_bx) / 2), ry + rh / 2, 5, U.ass_escape(key_disp), {
                size = 11.2 * sc, color = is_cap and T.C.text_bright or T.C.accent, clip = clip,
            })
            if ry + rh / 2 >= body_ay and ry + rh / 2 <= tbl_by - 1 then
                MUI.draw_checkbox(ass, not_cx, ry + rh / 2, math.floor(12 * sc), item.notify ~= false, true, 1.0)
            end
            -- Register row hitbox FIRST, then Notify cell hitbox so clicking Notify toggles cleanly
            actions.register_hitbox(rr, function()
                mstate.opt_selected_key_idx = i
                start_key_capture(mstate, state, item, actions)
            end)
            actions.register_hitbox(n_cell, function()
                if actions.toggle_shortcut_notify then
                    actions.toggle_shortcut_notify(item)
                end
            end)
        end
    end

    local by_f = tbl_by + math.floor(8 * sc)
    local bh = math.floor(24 * sc)
    local sel_item = mstate.opt_selected_key_idx and list[mstate.opt_selected_key_idx] or nil
    local bx1 = rtl and (x + w - 124 * sc) or x
    local bx2 = rtl and (x + w - 260 * sc) or (x + 132 * sc)
    W.button(ass, bx1, by_f, bx1 + 124 * sc, by_f + bh, MI.t(mstate, 'opt_reset_selected'), false, not sel_item, state, mstate, actions, function()
        if sel_item then
            sel_item.key = sel_item.default_key or ''
            if actions.apply_bilingual_bindings then actions.apply_bilingual_bindings() end
            if actions.save_shortcuts_to_input_conf then actions.save_shortcuts_to_input_conf() end
            actions.request_render()
        end
    end)
    W.button(ass, bx2, by_f, bx2 + 128 * sc, by_f + bh, MI.t(mstate, 'opt_reset_all_keys'), false, false, state, mstate, actions, function()
        if actions.reset_default_shortcuts then actions.reset_default_shortcuts() end
    end)
end

local function render_player_mouse(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local ma_opts = {
        {val = 'none',         label = MI.t(mstate, 'ma_none')},
        {val = 'play_pause',   label = MI.t(mstate, 'ma_play_pause')},
        {val = 'fullscreen',   label = MI.t(mstate, 'ma_fullscreen')},
        {val = 'menu',         label = MI.t(mstate, 'ma_menu')},
        {val = 'mute',         label = MI.t(mstate, 'ma_mute')},
        {val = 'vol_up',       label = MI.t(mstate, 'ma_vol_up')},
        {val = 'vol_down',     label = MI.t(mstate, 'ma_vol_down')},
        {val = 'seek_small_f', label = MI.t(mstate, 'ma_seek_small_f')},
        {val = 'seek_small_b', label = MI.t(mstate, 'ma_seek_small_b')},
        {val = 'seek_med_f',   label = MI.t(mstate, 'ma_seek_med_f')},
        {val = 'seek_med_b',   label = MI.t(mstate, 'ma_seek_med_b')},
        {val = 'seek_large_f', label = MI.t(mstate, 'ma_seek_large_f')},
        {val = 'seek_large_b', label = MI.t(mstate, 'ma_seek_large_b')},
        {val = 'zoom_in',      label = MI.t(mstate, 'ma_zoom_in')},
        {val = 'zoom_out',     label = MI.t(mstate, 'ma_zoom_out')},
        {val = 'rate_up',      label = MI.t(mstate, 'ma_rate_up')},
        {val = 'rate_dn',      label = MI.t(mstate, 'ma_rate_dn')},
    }
    local wheel_opts = {
        {val = 'none',       label = MI.t(mstate, 'ma_none')},
        {val = 'volume',     label = 'Volume Up / Down'},
        {val = 'seek_small', label = 'Jump (small)'},
        {val = 'seek_med',   label = 'Jump (medium)'},
        {val = 'seek_large', label = 'Jump (large)'},
        {val = 'zoom',       label = 'Zoom In / Out'},
    }
    W.groupbox(ass, x, y, x + w, y + math.floor(236 * sc), MI.t(mstate, 'opt_grp_mouse_btns'), sc, mstate)
    local rows = {
        {'mouse_click',       'opt_m_click',      ma_opts},
        {'mouse_dblclick',    'opt_m_dblclick',   ma_opts},
        {'mouse_rightclick',  'opt_m_right',      ma_opts},
        {'mouse_middleclick', 'opt_m_middle',     ma_opts},
        {'mouse_wheel',       'opt_m_wheel',      wheel_opts},
        {'mouse_ctrl_wheel',  'opt_m_ctrl_wheel', wheel_opts},
    }
    local rtl = MI.is_rtl(mstate)
    local ry = y + math.floor(24 * sc)
    for _, row in ipairs(rows) do
        draw_lbl(ass, x + 14 * sc, ry, w - 28 * sc, ry + 11 * sc, MI.t(mstate, row[2]), sc, mstate, {size = 11.8})
        W.dropdown(ass, 'm_' .. row[1], ctrl_x(x, w, 160 * sc, 240 * sc, rtl), ry, 240 * sc, 22 * sc, find_label(row[3], d[row[1]]), row[3], true, state, mstate, actions,
            function(v) d[row[1]] = v; dirty(mstate, actions) end)
        ry = ry + math.floor(33 * sc)
    end
    local def_bx = rtl and x or (x + w - 88 * sc)
    W.button(ass, def_bx, y + math.floor(248 * sc), def_bx + 88 * sc, y + math.floor(274 * sc), MI.t(mstate, 'opt_default'), false, false, state, mstate, actions, function()
        d.mouse_click = 'play_pause'; d.mouse_dblclick = 'fullscreen'; d.mouse_rightclick = 'menu'
        d.mouse_middleclick = 'none'; d.mouse_wheel = 'volume'; d.mouse_ctrl_wheel = 'seek_large'
        dirty(mstate, actions)
    end)
end

local function render_player_logo(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local pw = math.min(math.floor(340 * sc), w - math.floor(16 * sc))
    local ph = math.floor(172 * sc)
    local px = x + math.floor((w - pw) / 2)
    local py = y + math.floor(8 * sc)

    MUI.draw_rect(ass, px, py, px + pw, py + ph, {
        color = T.C.statusbar_bg, opacity = 1.0, border = 1, border_color = T.C.opt_group_border,
    })

    local has_ext = (d.logo_mode == 'external') and (d.logo_external_path ~= nil and d.logo_external_path ~= '')
    local show_preview = false
    if has_ext then
        local cache = MA.prepare_logo_image(d.logo_external_path, mstate, actions)
        if cache and cache.bgra and not cache.loading and not cache.failed and cache.w > 0 and cache.h > 0 then
            if not mstate.opt_dropdown and actions.set_overlay_thumb then
                local pad = math.floor(6 * sc)
                local max_w = math.max(10, pw - pad * 2)
                local max_h = math.max(10, ph - pad * 2)
                local dw, dh
                if d.logo_fit == 'fill' then
                    dw, dh = max_w, max_h
                else
                    local sc_img = math.min(max_w / cache.w, max_h / cache.h)
                    dw = math.max(2, math.floor(cache.w * sc_img))
                    dh = math.max(2, math.floor(cache.h * sc_img))
                end
                local dx = px + math.floor((pw - dw) / 2)
                local dy = py + math.floor((ph - dh) / 2)
                actions.set_overlay_thumb(44, dx, dy, cache.bgra, cache.w, cache.h, dw, dh)
                mstate.logo_overlay_claimed_by_options = true
                show_preview = true
            end
        elseif cache and cache.loading then
            MUI.draw_text(ass, px + pw / 2, py + ph / 2, 5, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'opt_logo_loading'))), {
                size = 11.5 * sc, color = T.C.text_muted,
            })
        elseif cache and cache.failed then
            MUI.draw_text(ass, px + pw / 2, py + ph / 2, 5, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'opt_logo_invalid'))), {
                size = 11.5 * sc, color = '6666FF',
            })
        end
    else
        local empty_key = (d.logo_mode == 'none') and 'opt_logo_none' or 'opt_logo_empty'
        MUI.draw_text(ass, px + pw / 2, py + ph / 2, 5, U.ass_escape(MI.bidi(mstate, MI.t(mstate, empty_key))), {
            size = 11.2 * sc, color = T.C.text_disabled,
            clip = string.format('\\clip(%d,%d,%d,%d)', px + 6, py + 4, px + pw - 6, py + ph - 4),
        })
    end
    if not show_preview and actions.clear_overlay_thumb then
        actions.clear_overlay_thumb(44)
    end

    local ry = py + ph + math.floor(14 * sc)
    ry = ry + W.radio(ass, x + 12 * sc, ry, w - 24 * sc, MI.t(mstate, 'opt_logo_external'), d.logo_mode == 'external', true, state, mstate, actions, function()
        d.logo_mode = 'external'; dirty(mstate, actions)
    end) + math.floor(8 * sc)

    local ext_on = (d.logo_mode == 'external')
    local btn_browse_w = math.floor(78 * sc)
    local btn_clr_w = math.floor(58 * sc)
    local gap = math.floor(6 * sc)
    local lbl_w = math.floor(92 * sc)
    local tb_w = math.max(80, w - 24 * sc - lbl_w - btn_browse_w - btn_clr_w - gap * 3)

    if rtl then
        local bx = x + 12 * sc
        W.button(ass, bx, ry, bx + btn_clr_w, ry + 22 * sc, MI.t(mstate, 'opt_logo_clear'), false, not (ext_on and d.logo_external_path ~= ''), state, mstate, actions, function()
            d.logo_external_path = ''; mstate.logo_cache = nil; dirty(mstate, actions)
        end)
        bx = bx + btn_clr_w + gap
        W.button(ass, bx, ry, bx + btn_browse_w, ry + 22 * sc, MI.t(mstate, 'opt_browse'), false, not ext_on, state, mstate, actions, function()
            MA.browse_image_file(mstate, state, actions, d.logo_external_path, function(p)
                d.logo_external_path = p; d.logo_mode = 'external'; mstate.logo_cache = nil; dirty(mstate, actions)
            end)
        end)
        bx = bx + btn_browse_w + gap
        W.textbox(ass, 'logo_path', bx, ry, tb_w, 22 * sc, d.logo_external_path, ext_on, state, mstate, actions,
            function() start_text_capture(mstate, 'logo_path', function() return d.logo_external_path end, function(v) d.logo_external_path = v end, actions) end)
        draw_lbl(ass, x + 12 * sc, ry, w - 24 * sc, ry + 11 * sc, MI.t(mstate, 'opt_logo_path'), sc, mstate)
    else
        draw_lbl(ass, x + 12 * sc, ry, lbl_w, ry + 11 * sc, MI.t(mstate, 'opt_logo_path'), sc, mstate)
        local bx = x + 12 * sc + lbl_w + gap
        W.textbox(ass, 'logo_path', bx, ry, tb_w, 22 * sc, d.logo_external_path, ext_on, state, mstate, actions,
            function() start_text_capture(mstate, 'logo_path', function() return d.logo_external_path end, function(v) d.logo_external_path = v end, actions) end)
        bx = bx + tb_w + gap
        W.button(ass, bx, ry, bx + btn_browse_w, ry + 22 * sc, MI.t(mstate, 'opt_browse'), false, not ext_on, state, mstate, actions, function()
            MA.browse_image_file(mstate, state, actions, d.logo_external_path, function(p)
                d.logo_external_path = p; d.logo_mode = 'external'; mstate.logo_cache = nil; dirty(mstate, actions)
            end)
        end)
        bx = bx + btn_browse_w + gap
        W.button(ass, bx, ry, bx + btn_clr_w, ry + 22 * sc, MI.t(mstate, 'opt_logo_clear'), false, not (ext_on and d.logo_external_path ~= ''), state, mstate, actions, function()
            d.logo_external_path = ''; mstate.logo_cache = nil; dirty(mstate, actions)
        end)
    end

    ry = ry + math.floor(32 * sc)
    local fit_opts = {
        {val = 'logo', label = MI.t(mstate, 'opt_logo_fit_logo')},
        {val = 'fit',  label = MI.t(mstate, 'opt_logo_fit_fit')},
        {val = 'fill', label = MI.t(mstate, 'opt_logo_fit_fill')},
    }
    draw_lbl(ass, x + 12 * sc, ry, w - 24 * sc, ry + 11 * sc, MI.t(mstate, 'opt_logo_fit'), sc, mstate)
    W.dropdown(ass, 'logo_fit', ctrl_x(x, w, 120 * sc, 210 * sc, rtl), ry, 210 * sc, 22 * sc, find_label(fit_opts, d.logo_fit), fit_opts, ext_on, state, mstate, actions,
        function(v) d.logo_fit = v; dirty(mstate, actions) end)

    ry = ry + math.floor(36 * sc)
    W.radio(ass, x + 12 * sc, ry, w - 24 * sc, MI.t(mstate, 'opt_logo_none'), d.logo_mode == 'none', true, state, mstate, actions, function()
        d.logo_mode = 'none'; dirty(mstate, actions)
    end)
end

local function render_playback_general(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local col_w = math.floor((w - 12 * sc) / 2)
    local c1x = rtl and (x + col_w + math.floor(12 * sc)) or x
    local x2 = rtl and x or (x + col_w + math.floor(12 * sc))

    W.groupbox(ass, x, y, x + w, y + math.floor(72 * sc), MI.t(mstate, 'opt_grp_audio'), sc, mstate)
    local vol = math.floor((state.volume or 100) + 0.5)
    draw_lbl(ass, c1x + 14 * sc, y, col_w - 28 * sc, y + 26 * sc, MI.t(mstate, 'volume') .. ': ' .. tostring(vol) .. '%', sc, mstate, {size = 11.2, color = T.C.text_muted})
    W.slider(ass, 'pb_vol', c1x + 14 * sc, y + 38 * sc, col_w - 18 * sc, vol, 0, state.volume_max or 150, 'Min', 'Max', state, mstate, actions,
        function(v) mp.set_property_number('volume', v) end)
    draw_lbl(ass, x2 + 10 * sc, y, col_w - 24 * sc, y + 26 * sc, 'Balance: ' .. tostring(d.audio_balance), sc, mstate, {size = 11.2, color = T.C.text_muted})
    W.slider(ass, 'pb_bal', x2 + 10 * sc, y + 38 * sc, col_w - 22 * sc, d.audio_balance, -100, 100, 'L', 'R', state, mstate, actions,
        function(v) d.audio_balance = v; MA.apply_audio_balance(v); dirty(mstate, actions) end)

    local cy = y + math.floor(82 * sc)
    W.groupbox(ass, c1x, cy, c1x + col_w, cy + math.floor(88 * sc), MI.t(mstate, 'opt_grp_control'), sc, mstate)
    draw_lbl(ass, c1x + 12 * sc, cy, col_w - 24 * sc, cy + 30 * sc, MI.t(mstate, 'opt_vol_step'), sc, mstate)
    W.spinner(ass, ctrl_x(c1x, col_w, 120 * sc, 64 * sc, rtl), cy + 19 * sc, 64 * sc, 22 * sc, tostring(d.vol_step), '%', true, state, mstate, actions,
        function() d.vol_step = U.clamp(1, d.vol_step - 1, 25); dirty(mstate, actions) end,
        function() d.vol_step = U.clamp(1, d.vol_step + 1, 25); dirty(mstate, actions) end)
    draw_lbl(ass, c1x + 12 * sc, cy, col_w - 24 * sc, cy + 62 * sc, MI.t(mstate, 'opt_speed_step'), sc, mstate)
    W.spinner(ass, ctrl_x(c1x, col_w, 120 * sc, 64 * sc, rtl), cy + 51 * sc, 64 * sc, 22 * sc, tostring(d.speed_step), '%', true, state, mstate, actions,
        function() d.speed_step = U.clamp(1, d.speed_step - 5, 50); dirty(mstate, actions) end,
        function() d.speed_step = U.clamp(1, d.speed_step + 5, 50); dirty(mstate, actions) end)

    W.groupbox(ass, x2, cy, x2 + col_w, cy + math.floor(88 * sc), MI.t(mstate, 'opt_grp_def_tracks'), sc, mstate)
    draw_lbl(ass, x2 + 12 * sc, cy, col_w - 24 * sc, cy + 30 * sc, MI.t(mstate, 'opt_pref_subs'), sc, mstate)
    local trk_w = col_w - 110 * sc
    W.textbox(ass, 'slang', ctrl_x(x2, col_w, 95 * sc, trk_w, rtl), cy + 19 * sc, trk_w, 22 * sc, d._slang, true, state, mstate, actions,
        function() start_text_capture(mstate, 'slang', function() return d._slang end, function(v) d._slang = v end, actions) end)
    draw_lbl(ass, x2 + 12 * sc, cy, col_w - 24 * sc, cy + 62 * sc, MI.t(mstate, 'opt_pref_audio'), sc, mstate)
    W.textbox(ass, 'alang', ctrl_x(x2, col_w, 95 * sc, trk_w, rtl), cy + 51 * sc, trk_w, 22 * sc, d._alang, true, state, mstate, actions,
        function() start_text_capture(mstate, 'alang', function() return d._alang end, function(v) d._alang = v end, actions) end)

    local py = cy + math.floor(98 * sc)
    local rm_opts = {{val = 'file', label = MI.t(mstate, 'opt_mode_file')}, {val = 'playlist', label = MI.t(mstate, 'opt_mode_playlist')}}
    W.groupbox(ass, c1x, py, c1x + col_w, py + math.floor(96 * sc), MI.t(mstate, 'opt_grp_playback'), sc, mstate)
    local prop = (d.repeat_mode == 'file') and 'loop-file' or 'loop-playlist'
    local cur_rep = mp.get_property_native(prop)
    local is_rep = (cur_rep == true or cur_rep == 'inf' or cur_rep == 'yes')
    W.radio(ass, c1x + 12 * sc, py + 18 * sc, col_w - 24 * sc, MI.t(mstate, 'opt_repeat_once'), not is_rep, true, state, mstate, actions, function()
        mp.set_property('loop-file', 'no'); mp.set_property('loop-playlist', 'no'); actions.request_render()
    end)
    W.radio(ass, c1x + 12 * sc, py + 40 * sc, col_w - 24 * sc, MI.t(mstate, 'opt_repeat_forever'), is_rep, true, state, mstate, actions, function()
        mp.set_property(prop, 'inf'); actions.request_render()
    end)
    draw_lbl(ass, c1x + 12 * sc, py, col_w - 24 * sc, py + 76 * sc, MI.t(mstate, 'opt_repeat_mode'), sc, mstate)
    local rm_w = col_w - 130 * sc
    W.dropdown(ass, 'rep_mode', ctrl_x(c1x, col_w, 115 * sc, rm_w, rtl), py + 65 * sc, rm_w, 22 * sc, find_label(rm_opts, d.repeat_mode), rm_opts, true, state, mstate, actions,
        function(v) d.repeat_mode = v; dirty(mstate, actions) end)

    local af_opts = {
        {val = 'nothing',   label = MI.t(mstate, 'after_nothing')},
        {val = 'repeat',    label = MI.t(mstate, 'after_repeat')},
        {val = 'next_file', label = MI.t(mstate, 'after_next_file')},
        {val = 'exit_fs',   label = MI.t(mstate, 'after_exit_fs')},
        {val = 'exit',      label = MI.t(mstate, 'after_exit')},
    }
    W.groupbox(ass, x2, py, x2 + col_w, py + math.floor(96 * sc), MI.t(mstate, 'opt_grp_after_pb'), sc, mstate)
    W.dropdown(ass, 'after_pb', x2 + 12 * sc, py + 24 * sc, col_w - 24 * sc, 22 * sc, find_label(af_opts, d.after_playback), af_opts, true, state, mstate, actions,
        function(v) d.after_playback = v; dirty(mstate, actions) end)
    W.checkbox(ass, x2 + 12 * sc, py + 58 * sc, col_w - 24 * sc, MI.t(mstate, 'opt_autoload_audio'), d._audio_file_auto ~= 'no', true, state, mstate, actions, function()
        d._audio_file_auto = (d._audio_file_auto == 'no') and 'fuzzy' or 'no'; dirty(mstate, actions)
    end)
end

local function render_playback_output(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local show_hdr_opt = (not state.from_find)
    local vid_gh = math.floor((show_hdr_opt and 194 or 170) * sc)
    W.groupbox(ass, x, y, x + w, y + vid_gh, MI.t(mstate, 'opt_grp_vid_rend'), sc, mstate)
    local hw_opts = {
        {val = 'no', label = 'Software (no)'}, {val = 'auto-safe', label = 'auto-safe'},
        {val = 'auto', label = 'auto'}, {val = 'vaapi', label = 'vaapi'},
        {val = 'nvdec', label = 'nvdec'}, {val = 'd3d11va', label = 'd3d11va'},
    }
    local sync_opts = {
        {val = 'audio', label = 'audio'},
        {val = 'display-resample', label = 'display-resample'},
        {val = 'display-vdrop', label = 'display-vdrop'},
    }
    draw_lbl(ass, x + 14 * sc, y, w - 28 * sc, y + 30 * sc, MI.t(mstate, 'opt_vo_driver'), sc, mstate)
    MUI.draw_text(ass, rtl and (x + 14 * sc) or (x + 160 * sc), y + 30 * sc, 4, tostring(d._vo) .. '  (API: ' .. tostring(d._gpu_api) .. ')', {size = 11.5 * sc, mono = true, color = T.C.text_muted})
    draw_lbl(ass, x + 14 * sc, y, w - 28 * sc, y + 62 * sc, MI.t(mstate, 'opt_hwdec'), sc, mstate)
    W.dropdown(ass, 'hwdec', ctrl_x(x, w, 160 * sc, 240 * sc, rtl), y + 51 * sc, 240 * sc, 22 * sc, find_label(hw_opts, d._hwdec), hw_opts, true, state, mstate, actions,
        function(v) d._hwdec = v; dirty(mstate, actions) end)
    draw_lbl(ass, x + 14 * sc, y, w - 28 * sc, y + 96 * sc, MI.t(mstate, 'opt_video_sync'), sc, mstate)
    W.dropdown(ass, 'vsync', ctrl_x(x, w, 160 * sc, 240 * sc, rtl), y + 85 * sc, 240 * sc, 22 * sc, find_label(sync_opts, d._video_sync), sync_opts, true, state, mstate, actions,
        function(v) d._video_sync = v; dirty(mstate, actions) end)
    W.checkbox(ass, x + 14 * sc, y + 122 * sc, w - 28 * sc, MI.t(mstate, 'opt_deband'), d._deband, true, state, mstate, actions,
        function() d._deband = not d._deband; dirty(mstate, actions) end)
    W.checkbox(ass, x + 14 * sc, y + 148 * sc, w - 28 * sc, MI.t(mstate, 'opt_interpolation'), d._interpolation, true, state, mstate, actions,
        function() d._interpolation = not d._interpolation; dirty(mstate, actions) end)
    if show_hdr_opt then
        W.checkbox(ass, x + 14 * sc, y + 172 * sc, w - 28 * sc, MI.t(mstate, 'opt_auto_hdr_swap'), d._auto_hdr_swap, true, state, mstate, actions,
            function() d._auto_hdr_swap = not d._auto_hdr_swap; dirty(mstate, actions) end)
    end

    local ay = y + vid_gh + math.floor(14 * sc)
    W.groupbox(ass, x, ay, x + w, ay + math.floor(96 * sc), MI.t(mstate, 'opt_grp_aud_rend'), sc, mstate)
    local dev_opts = {{val = 'auto', label = 'Auto'}}
    local devs = mp.get_property_native('audio-device-list') or {}
    for _, dv in ipairs(devs) do
        if dv.name then dev_opts[#dev_opts + 1] = {val = dv.name, label = dv.description or dv.name} end
    end
    draw_lbl(ass, x + 14 * sc, ay, w - 28 * sc, ay + 32 * sc, MI.t(mstate, 'opt_audio_dev'), sc, mstate)
    local adev_w = w - 180 * sc
    W.dropdown(ass, 'adev', ctrl_x(x, w, 160 * sc, adev_w, rtl), ay + 21 * sc, adev_w, 22 * sc, find_label(dev_opts, d._audio_device), dev_opts, true, state, mstate, actions,
        function(v) d._audio_device = v; dirty(mstate, actions) end)
    W.checkbox(ass, x + 14 * sc, ay + 58 * sc, w - 28 * sc, MI.t(mstate, 'opt_audio_excl'), d._audio_exclusive, true, state, mstate, actions,
        function() d._audio_exclusive = not d._audio_exclusive; dirty(mstate, actions) end)
end

local function render_playback_shaders(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    MUI.draw_text(ass, x, y + 8 * sc, 4, MI.t(mstate, 'opt_shaders_desc'), {size = 11.5 * sc, color = T.C.text_muted})
    local files, sdir = MA.list_installed_shaders(state)
    local active = mp.get_property_native('glsl-shaders') or {}

    local top_h = math.floor(170 * sc)
    local lw = math.floor(w * 0.64)
    local rx = x + lw + math.floor(12 * sc)
    local rw = w - lw - math.floor(12 * sc)
    local ly = y + math.floor(24 * sc)
    MUI.draw_rect(ass, x, ly, x + lw, ly + top_h, {color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.input_border})
    local rh = math.floor(22 * sc)
    for i, fn in ipairs(files) do
        local ry = ly + 2 + (i - 1) * rh
        if ry + rh <= ly + top_h then
            local full = utils.join_path(sdir, fn)
            local sel = (mstate.opt_selected_avail_shader == full)
            local rr = {ax = x + 1, ay = ry, bx = x + lw - 1, by = ry + rh}
            if sel then MUI.draw_rect(ass, rr.ax, rr.ay, rr.bx, rr.by, {color = T.C.opt_tree_sel, opacity = 1.0}) end
            MUI.draw_text(ass, x + 8 * sc, ry + rh / 2, 4, U.ass_escape(fn), {size = 11.2 * sc, color = sel and T.C.text_bright or T.C.text})
            actions.register_hitbox(rr, function() mstate.opt_selected_avail_shader = full; actions.request_render() end)
        end
    end

    W.button(ass, rx, ly, rx + rw, ly + 26 * sc, MI.t(mstate, 'opt_add_active'), false, not mstate.opt_selected_avail_shader, state, mstate, actions, function()
        if mstate.opt_selected_avail_shader then
            mp.commandv('change-list', 'glsl-shaders', 'append', mstate.opt_selected_avail_shader)
            actions.request_render()
        end
    end)
    W.button(ass, rx, ly + 32 * sc, rx + rw, ly + 58 * sc, MI.t(mstate, 'opt_add_shader_file'), false, false, state, mstate, actions, function()
        MA.open_shader_picker(mstate, state, actions)
    end)

    W.groupbox(ass, rx, ly + 68 * sc, rx + rw, ly + top_h, MI.t(mstate, 'opt_shader_presets'), sc, mstate)
    local slot_opts = {{val='1',label='Slot 1'},{val='2',label='Slot 2'},{val='3',label='Slot 3'},{val='4',label='Slot 4'}}
    W.dropdown(ass, 'sh_slot', rx + 8 * sc, ly + 88 * sc, rw - 16 * sc, 22 * sc, find_label(slot_opts, mstate.opt_shader_preset_slot), slot_opts, true, state, mstate, actions,
        function(v) mstate.opt_shader_preset_slot = v end)
    local bw = math.floor((rw - 24 * sc) / 3)
    W.button(ass, rx + 8 * sc, ly + 118 * sc, rx + 8 * sc + bw, ly + 142 * sc, MI.t(mstate, 'opt_load'), false, false, state, mstate, actions, function()
        if actions.apply_custom_preset then actions.apply_custom_preset(mstate.opt_shader_preset_slot) end
    end)
    W.button(ass, rx + 12 * sc + bw, ly + 118 * sc, rx + 12 * sc + bw * 2, ly + 142 * sc, MI.t(mstate, 'opt_save'), false, false, state, mstate, actions, function()
        if actions.save_custom_preset then actions.save_custom_preset(mstate.opt_shader_preset_slot) end
    end)
    W.button(ass, rx + 16 * sc + bw * 2, ly + 118 * sc, rx + rw - 8 * sc, ly + 142 * sc, MI.t(mstate, 'opt_delete'), false, false, state, mstate, actions, function()
        if actions.clear_custom_preset then actions.clear_custom_preset(mstate.opt_shader_preset_slot) end
    end)

    local ay = ly + top_h + math.floor(14 * sc)
    local ah = h - (ay - y) - math.floor(8 * sc)
    W.groupbox(ass, x, ay, x + w, ay + ah, MI.t(mstate, 'opt_active_shaders'), sc, mstate)
    local alx, aly, alw, alh = x + 10 * sc, ay + 20 * sc, w - 58 * sc, ah - 30 * sc
    MUI.draw_rect(ass, alx, aly, alx + alw, aly + alh, {color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.input_border})
    for i, sp in ipairs(active) do
        local ry = aly + 2 + (i - 1) * rh
        if ry + rh <= aly + alh then
            local _, bn = U.split_path(sp)
            local sel = (mstate.opt_selected_active_shader == i)
            local rr = {ax = alx + 1, ay = ry, bx = alx + alw - 1, by = ry + rh}
            if sel then MUI.draw_rect(ass, rr.ax, rr.ay, rr.bx, rr.by, {color = T.C.opt_tree_sel, opacity = 1.0}) end
            MUI.draw_text(ass, alx + 8 * sc, ry + rh / 2, 4, U.ass_escape(bn or sp), {size = 11.2 * sc, color = sel and T.C.text_bright or T.C.text})
            actions.register_hitbox(rr, function() mstate.opt_selected_active_shader = i; actions.request_render() end)
        end
    end
    local abx = alx + alw + math.floor(8 * sc)
    local si = mstate.opt_selected_active_shader
    W.button(ass, abx, aly, abx + 30 * sc, aly + 24 * sc, '↑', false, not (si and si > 1), state, mstate, actions, function()
        if si and si > 1 then
            active[si], active[si - 1] = active[si - 1], active[si]
            mp.set_property_native('glsl-shaders', active)
            mstate.opt_selected_active_shader = si - 1; actions.request_render()
        end
    end)
    W.button(ass, abx, aly + 30 * sc, abx + 30 * sc, aly + 54 * sc, '↓', false, not (si and si < #active), state, mstate, actions, function()
        if si and si < #active then
            active[si], active[si + 1] = active[si + 1], active[si]
            mp.set_property_native('glsl-shaders', active)
            mstate.opt_selected_active_shader = si + 1; actions.request_render()
        end
    end)
    W.button(ass, abx, aly + 60 * sc, abx + 30 * sc, aly + 84 * sc, '×', false, not (si and active[si]), state, mstate, actions, function()
        if si and active[si] then
            mp.commandv('change-list', 'glsl-shaders', 'remove', active[si])
            mstate.opt_selected_active_shader = nil; actions.request_render()
        end
    end)
end

local function render_playback_fullscreen(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    W.groupbox(ass, x, y, x + w, y + math.floor(196 * sc), MI.t(mstate, 'opt_grp_fs'), sc, mstate)
    local fy = y + math.floor(20 * sc)
    fy = fy + W.checkbox(ass, x + 14 * sc, fy, w - 28 * sc, MI.t(mstate, 'opt_launch_fs'), d.launch_fullscreen, true, state, mstate, actions,
        function() d.launch_fullscreen = not d.launch_fullscreen; dirty(mstate, actions) end) + 6 * sc
    fy = fy + W.checkbox(ass, x + 14 * sc, fy, w - 28 * sc, MI.t(mstate, 'opt_exit_fs_eof'), d.exit_fs_on_eof, true, state, mstate, actions,
        function() d.exit_fs_on_eof = not d.exit_fs_on_eof; dirty(mstate, actions) end) + 6 * sc
    fy = fy + W.checkbox(ass, x + 14 * sc, fy, w - 28 * sc, MI.t(mstate, 'opt_hide_fs_ctrl'), d.hide_fs_controls, true, state, mstate, actions,
        function() d.hide_fs_controls = not d.hide_fs_controls; dirty(mstate, actions) end) + 8 * sc

    local hm_opts = {
        {val = 'hover', label = MI.t(mstate, 'opt_fs_mode_hover')},
        {val = 'move',  label = MI.t(mstate, 'opt_fs_mode_move')},
    }
    local rtl = MI.is_rtl(mstate)
    draw_lbl(ass, x + 14 * sc, fy, w - 28 * sc, fy + 11 * sc, MI.t(mstate, 'opt_fs_hover_mode'), sc, mstate)
    W.dropdown(ass, 'fs_hm', ctrl_x(x, w, 140 * sc, 180 * sc, rtl), fy, 180 * sc, 22 * sc, find_label(hm_opts, d.fs_hover_mode), hm_opts, d.hide_fs_controls, state, mstate, actions,
        function(v) d.fs_hover_mode = v; dirty(mstate, actions) end)
    fy = fy + math.floor(32 * sc)
    draw_lbl(ass, x + 14 * sc, fy, w - 28 * sc, fy + 11 * sc, MI.t(mstate, 'opt_fs_hide_delay'), sc, mstate)
    W.spinner(ass, ctrl_x(x, w, 140 * sc, 80 * sc, rtl), fy, 80 * sc, 22 * sc, tostring(d.fs_hide_delay_ms), 'ms', d.hide_fs_controls, state, mstate, actions,
        function() d.fs_hide_delay_ms = U.clamp(0, d.fs_hide_delay_ms - 250, 5000); dirty(mstate, actions) end,
        function() d.fs_hide_delay_ms = U.clamp(0, d.fs_hide_delay_ms + 250, 5000); dirty(mstate, actions) end)

    fy = fy + math.floor(38 * sc)
    W.checkbox(ass, x + 14 * sc, fy, w - 28 * sc, MI.t(mstate, 'opt_hide_fs_panels'), d.hide_fs_panels, true, state, mstate, actions,
        function() d.hide_fs_panels = not d.hide_fs_panels; dirty(mstate, actions) end)
end

local function render_filters_audio(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local ry = y + math.floor(10 * sc)
    ry = ry + W.checkbox(ass, x + 10 * sc, ry, w - 20 * sc, MI.t(mstate, 'opt_aud_norm'), d._night_audio, true, state, mstate, actions,
        function() d._night_audio = not d._night_audio; dirty(mstate, actions) end) + 14 * sc
    local rg_opts = {{val='no',label='Off'},{val='track',label='Track'},{val='album',label='Album'}}
    draw_lbl(ass, x + 10 * sc, ry, w - 20 * sc, ry + 11 * sc, MI.t(mstate, 'opt_replaygain'), sc, mstate)
    W.dropdown(ass, 'rg', ctrl_x(x, w, 190 * sc, 180 * sc, rtl), ry, 180 * sc, 22 * sc, find_label(rg_opts, d._replaygain), rg_opts, true, state, mstate, actions,
        function(v) d._replaygain = v; dirty(mstate, actions) end)
    ry = ry + math.floor(36 * sc)
    draw_lbl(ass, x + 10 * sc, ry, w - 20 * sc, ry + 11 * sc, MI.t(mstate, 'opt_preamp'), sc, mstate)
    W.spinner(ass, ctrl_x(x, w, 190 * sc, 80 * sc, rtl), ry, 80 * sc, 22 * sc, string.format('%.1f', d._replaygain_preamp), 'dB', true, state, mstate, actions,
        function() d._replaygain_preamp = U.clamp(-15, d._replaygain_preamp - 1, 15); dirty(mstate, actions) end,
        function() d._replaygain_preamp = U.clamp(-15, d._replaygain_preamp + 1, 15); dirty(mstate, actions) end)
    ry = ry + math.floor(36 * sc)
    ry = ry + W.checkbox(ass, x + 10 * sc, ry, w - 20 * sc, MI.t(mstate, 'opt_aud_clip'), d._replaygain_clip, true, state, mstate, actions,
        function() d._replaygain_clip = not d._replaygain_clip; dirty(mstate, actions) end) + 14 * sc
    draw_lbl(ass, x + 10 * sc, ry, w - 20 * sc, ry + 11 * sc, MI.t(mstate, 'opt_aud_shift'), sc, mstate)
    W.spinner(ass, ctrl_x(x, w, 190 * sc, 88 * sc, rtl), ry, 88 * sc, 22 * sc, tostring(d._audio_delay_ms), 'ms', true, state, mstate, actions,
        function() d._audio_delay_ms = d._audio_delay_ms - 50; dirty(mstate, actions) end,
        function() d._audio_delay_ms = d._audio_delay_ms + 50; dirty(mstate, actions) end)
end

local function render_subtitles_general(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local ry = y + math.floor(14 * sc)
    draw_lbl(ass, x + 12 * sc, ry, w - 24 * sc, ry + 11 * sc, MI.t(mstate, 'opt_sub_vpos'), sc, mstate)
    W.spinner(ass, ctrl_x(x, w, 200 * sc, 76 * sc, rtl), ry, 76 * sc, 22 * sc, tostring(d._sub_pos), '%', true, state, mstate, actions,
        function() d._sub_pos = U.clamp(0, d._sub_pos - 2, 100); dirty(mstate, actions) end,
        function() d._sub_pos = U.clamp(0, d._sub_pos + 2, 100); dirty(mstate, actions) end)
    ry = ry + math.floor(34 * sc)
    draw_lbl(ass, x + 12 * sc, ry, w - 24 * sc, ry + 11 * sc, MI.t(mstate, 'opt_sub_delay_step'), sc, mstate)
    W.spinner(ass, ctrl_x(x, w, 200 * sc, 76 * sc, rtl), ry, 76 * sc, 22 * sc, tostring(d.sub_delay_step_ms), 'ms', true, state, mstate, actions,
        function() d.sub_delay_step_ms = U.clamp(10, d.sub_delay_step_ms - 50, 1000); dirty(mstate, actions) end,
        function() d.sub_delay_step_ms = U.clamp(10, d.sub_delay_step_ms + 50, 1000); dirty(mstate, actions) end)
    ry = ry + math.floor(34 * sc)
    draw_lbl(ass, x + 12 * sc, ry, w - 24 * sc, ry + 11 * sc, MI.t(mstate, 'opt_sub_scale'), sc, mstate)
    W.spinner(ass, ctrl_x(x, w, 200 * sc, 76 * sc, rtl), ry, 76 * sc, 22 * sc, tostring(d._sub_scale), '%', true, state, mstate, actions,
        function() d._sub_scale = U.clamp(25, d._sub_scale - 5, 300); dirty(mstate, actions) end,
        function() d._sub_scale = U.clamp(25, d._sub_scale + 5, 300); dirty(mstate, actions) end)
    ry = ry + math.floor(34 * sc)
    local ov_opts = {{val='no',label='no'},{val='yes',label='yes'},{val='force',label='force'},{val='scale',label='scale'},{val='strip',label='strip'}}
    draw_lbl(ass, x + 12 * sc, ry, w - 24 * sc, ry + 11 * sc, MI.t(mstate, 'opt_ass_override'), sc, mstate)
    W.dropdown(ass, 'ass_ov', ctrl_x(x, w, 200 * sc, 150 * sc, rtl), ry, 150 * sc, 22 * sc, find_label(ov_opts, d._sub_ass_override), ov_opts, true, state, mstate, actions,
        function(v) d._sub_ass_override = v; dirty(mstate, actions) end)
    ry = ry + math.floor(40 * sc)
    ry = ry + W.checkbox(ass, x + 12 * sc, ry, w - 24 * sc, MI.t(mstate, 'opt_sub_scale_win'), d._sub_scale_with_window, true, state, mstate, actions,
        function() d._sub_scale_with_window = not d._sub_scale_with_window; dirty(mstate, actions) end) + 6 * sc
    W.checkbox(ass, x + 12 * sc, ry, w - 24 * sc, MI.t(mstate, 'opt_sub_in_video'), not d._sub_use_margins, true, state, mstate, actions,
        function() d._sub_use_margins = not d._sub_use_margins; dirty(mstate, actions) end)
end

local function render_subtitles_style(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local col_w = math.floor((w - 12 * sc) / 2)
    local c1x = rtl and (x + col_w + math.floor(12 * sc)) or x
    local x2 = rtl and x or (x + col_w + math.floor(12 * sc))

    W.groupbox(ass, c1x, y, c1x + col_w, y + math.floor(128 * sc), MI.t(mstate, 'opt_grp_font'), sc, mstate)
    local fonts = {
        {val='Calibri',label='Calibri'}, {val='Noto Sans',label='Noto Sans'},
        {val='Noto Sans Arabic',label='Noto Sans Arabic'}, {val='Cairo',label='Cairo'},
        {val='SF Pro Display',label='SF Pro Display'}, {val='Segoe UI',label='Segoe UI'},
    }
    draw_lbl(ass, c1x + 12 * sc, y, col_w - 24 * sc, y + 30 * sc, MI.t(mstate, 'opt_font_name'), sc, mstate)
    local fn_w = col_w - 88 * sc
    W.dropdown(ass, 'sub_fn', ctrl_x(c1x, col_w, 76 * sc, fn_w, rtl), y + 19 * sc, fn_w, 22 * sc, d._sub_font, fonts, true, state, mstate, actions,
        function(v) d._sub_font = v; dirty(mstate, actions) end)
    draw_lbl(ass, c1x + 12 * sc, y, col_w - 24 * sc, y + 64 * sc, MI.t(mstate, 'opt_font_size'), sc, mstate)
    W.spinner(ass, ctrl_x(c1x, col_w, 76 * sc, 72 * sc, rtl), y + 53 * sc, 72 * sc, 22 * sc, tostring(d._sub_font_size), '', true, state, mstate, actions,
        function() d._sub_font_size = U.clamp(12, d._sub_font_size - 2, 120); dirty(mstate, actions) end,
        function() d._sub_font_size = U.clamp(12, d._sub_font_size + 2, 120); dirty(mstate, actions) end)
    W.checkbox(ass, c1x + 12 * sc, y + 88 * sc, 100 * sc, MI.t(mstate, 'opt_font_bold'), d._sub_bold, true, state, mstate, actions,
        function() d._sub_bold = not d._sub_bold; dirty(mstate, actions) end)
    W.checkbox(ass, c1x + 120 * sc, y + 88 * sc, 100 * sc, MI.t(mstate, 'opt_font_italic'), d._sub_italic, true, state, mstate, actions,
        function() d._sub_italic = not d._sub_italic; dirty(mstate, actions) end)

    W.groupbox(ass, x2, y, x2 + col_w, y + math.floor(128 * sc), MI.t(mstate, 'opt_grp_align'), sc, mstate)
    local ax_map, ay_map = {'left','center','right'}, {'top','center','bottom'}
    for r_i, ay_v in ipairs(ay_map) do
        for c_i, ax_v in ipairs(ax_map) do
            W.radio(ass, x2 + 16 * sc + (c_i - 1) * 24 * sc, y + 22 * sc + (r_i - 1) * 22 * sc, 20 * sc, '',
                d._sub_align_x == ax_v and d._sub_align_y == ay_v, true, state, mstate, actions, function()
                    d._sub_align_x = ax_v; d._sub_align_y = ay_v; dirty(mstate, actions)
                end)
        end
    end
    draw_lbl(ass, x2 + 106 * sc, y, col_w - 118 * sc, y + 36 * sc, MI.t(mstate, 'opt_margin_x'), sc, mstate, {size = 11})
    W.spinner(ass, x2 + (rtl and 106 or 178) * sc, y + 25 * sc, 64 * sc, 22 * sc, tostring(d._sub_margin_x), '', true, state, mstate, actions,
        function() d._sub_margin_x = U.clamp(0, d._sub_margin_x - 2, 200); dirty(mstate, actions) end,
        function() d._sub_margin_x = U.clamp(0, d._sub_margin_x + 2, 200); dirty(mstate, actions) end)
    draw_lbl(ass, x2 + 106 * sc, y, col_w - 118 * sc, y + 70 * sc, MI.t(mstate, 'opt_margin_y'), sc, mstate, {size = 11})
    W.spinner(ass, x2 + (rtl and 106 or 178) * sc, y + 59 * sc, 64 * sc, 22 * sc, tostring(d._sub_margin_y), '', true, state, mstate, actions,
        function() d._sub_margin_y = U.clamp(0, d._sub_margin_y - 2, 200); dirty(mstate, actions) end,
        function() d._sub_margin_y = U.clamp(0, d._sub_margin_y + 2, 200); dirty(mstate, actions) end)

    local by = y + math.floor(140 * sc)
    W.groupbox(ass, c1x, by, c1x + col_w, by + math.floor(124 * sc), MI.t(mstate, 'opt_grp_border'), sc, mstate)
    W.radio(ass, c1x + 12 * sc, by + 20 * sc, col_w - 24 * sc, MI.t(mstate, 'opt_border_outline'), d._sub_border_style ~= 'opaque-box', true, state, mstate, actions,
        function() d._sub_border_style = 'outline-and-shadow'; dirty(mstate, actions) end)
    W.radio(ass, c1x + 12 * sc, by + 42 * sc, col_w - 24 * sc, MI.t(mstate, 'opt_border_box'), d._sub_border_style == 'opaque-box', true, state, mstate, actions,
        function() d._sub_border_style = 'opaque-box'; dirty(mstate, actions) end)
    draw_lbl(ass, c1x + 12 * sc, by, col_w - 24 * sc, by + 76 * sc, MI.t(mstate, 'opt_border_w'), sc, mstate)
    W.spinner(ass, ctrl_x(c1x, col_w, 90 * sc, 66 * sc, rtl), by + 65 * sc, 66 * sc, 22 * sc, string.format('%.1f', d._sub_border_size), '', true, state, mstate, actions,
        function() d._sub_border_size = U.clamp(0, d._sub_border_size - 0.5, 8); dirty(mstate, actions) end,
        function() d._sub_border_size = U.clamp(0, d._sub_border_size + 0.5, 8); dirty(mstate, actions) end)
    draw_lbl(ass, c1x + 12 * sc, by, col_w - 24 * sc, by + 104 * sc, MI.t(mstate, 'opt_shadow_off'), sc, mstate)
    W.spinner(ass, ctrl_x(c1x, col_w, 90 * sc, 66 * sc, rtl), by + 93 * sc, 66 * sc, 22 * sc, string.format('%.1f', d._sub_shadow_offset), '', true, state, mstate, actions,
        function() d._sub_shadow_offset = U.clamp(0, d._sub_shadow_offset - 0.5, 8); dirty(mstate, actions) end,
        function() d._sub_shadow_offset = U.clamp(0, d._sub_shadow_offset + 0.5, 8); dirty(mstate, actions) end)

    local col_opts = {
        {val='#FFFFFF',label='White'}, {val='#FFFF00',label='Yellow'},
        {val='#D0D0D0',label='Light Gray'}, {val='#000000',label='Black'},
        {val='#404040',label='Dark Gray'}, {val='#00FFFF',label='Cyan'},
    }
    W.groupbox(ass, x2, by, x2 + col_w, by + math.floor(124 * sc), MI.t(mstate, 'opt_grp_colors'), sc, mstate)
    for i, ci in ipairs({{'_sub_color','opt_col_primary'},{'_sub_border_color','opt_col_outline'},{'_sub_shadow_color','opt_col_shadow'}}) do
        local ry = by + 20 * sc + (i - 1) * 32 * sc
        draw_lbl(ass, x2 + 12 * sc, ry, col_w - 24 * sc, ry + 11 * sc, MI.t(mstate, ci[2]), sc, mstate)
        local cw = col_w - 102 * sc
        W.dropdown(ass, 'scol_' .. i, ctrl_x(x2, col_w, 88 * sc, cw, rtl), ry, cw, 22 * sc, find_label(col_opts, d[ci[1]]), col_opts, true, state, mstate, actions,
            function(v) d[ci[1]] = v; dirty(mstate, actions) end)
    end
end

local function render_subtitles_misc(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local ry = y + math.floor(10 * sc)
    ry = ry + W.checkbox(ass, x + 12 * sc, ry, w - 24 * sc, MI.t(mstate, 'opt_prefer_forced'), d._sub_forced_only, true, state, mstate, actions,
        function() d._sub_forced_only = not d._sub_forced_only; dirty(mstate, actions) end) + 12 * sc
    local sa_opts = {{val='no',label='no'},{val='exact',label='exact'},{val='fuzzy',label='fuzzy'},{val='all',label='all'}}
    draw_lbl(ass, x + 12 * sc, ry, w - 24 * sc, ry + 11 * sc, MI.t(mstate, 'opt_sub_auto'), sc, mstate)
    W.dropdown(ass, 'sub_auto', ctrl_x(x, w, 150 * sc, 160 * sc, rtl), ry, 160 * sc, 22 * sc, find_label(sa_opts, d._sub_auto), sa_opts, true, state, mstate, actions,
        function(v) d._sub_auto = v; dirty(mstate, actions) end)
    ry = ry + math.floor(36 * sc)
    local tb_w = w - 256 * sc
    draw_lbl(ass, x + 12 * sc, ry, w - 24 * sc, ry + 11 * sc, MI.t(mstate, 'opt_sub_dir'), sc, mstate)
    W.textbox(ass, 'sub_dir', ctrl_x(x, w, 150 * sc, tb_w, rtl), ry, tb_w, 22 * sc, d._sub_dir, true, state, mstate, actions,
        function() start_text_capture(mstate, 'sub_dir', function() return d._sub_dir end, function(v) d._sub_dir = v end, actions) end)
    local br_x = rtl and (x + 12 * sc) or (x + w - 98 * sc)
    W.button(ass, br_x, ry, br_x + 86 * sc, ry + 22 * sc, MI.t(mstate, 'opt_browse'), false, false, state, mstate, actions, function()
        MA.browse_folder(mstate, state, actions, d._sub_dir, function(p) d._sub_dir = p; dirty(mstate, actions) end)
    end)

    local sy = ry + math.floor(42 * sc)
    W.groupbox(ass, x, sy, x + w, sy + math.floor(124 * sc), MI.t(mstate, 'opt_grp_ss'), sc, mstate)
    draw_lbl(ass, x + 12 * sc, sy, w - 24 * sc, sy + 32 * sc, MI.t(mstate, 'opt_ss_dir'), sc, mstate)
    local ss_w = w - 226 * sc
    W.textbox(ass, 'ss_dir', ctrl_x(x, w, 120 * sc, ss_w, rtl), sy + 21 * sc, ss_w, 22 * sc, d._ss_dir, true, state, mstate, actions,
        function() start_text_capture(mstate, 'ss_dir', function() return d._ss_dir end, function(v) d._ss_dir = v end, actions) end)
    W.button(ass, br_x, sy + 21 * sc, br_x + 86 * sc, sy + 43 * sc, MI.t(mstate, 'opt_browse'), false, false, state, mstate, actions, function()
        MA.browse_folder(mstate, state, actions, d._ss_dir, function(p) d._ss_dir = p; dirty(mstate, actions) end)
    end)
    local fmt_opts = {{val='png',label='PNG'},{val='jpg',label='JPG'},{val='webp',label='WEBP'},{val='jxl',label='JXL'},{val='avif',label='AVIF'}}
    local md_opts = {{val='subtitles',label='Subtitles'},{val='video',label='Video Only'},{val='window',label='Window'}}
    draw_lbl(ass, x + 12 * sc, sy, w - 24 * sc, sy + 68 * sc, MI.t(mstate, 'opt_ss_fmt'), sc, mstate)
    W.dropdown(ass, 'ss_fmt', ctrl_x(x, w, 120 * sc, 130 * sc, rtl), sy + 57 * sc, 130 * sc, 22 * sc, find_label(fmt_opts, d._ss_format), fmt_opts, true, state, mstate, actions,
        function(v) d._ss_format = v; dirty(mstate, actions) end)
    draw_lbl(ass, x + 12 * sc, sy, w - 24 * sc, sy + 98 * sc, MI.t(mstate, 'opt_ss_mode'), sc, mstate)
    W.dropdown(ass, 'ss_mode', ctrl_x(x, w, 120 * sc, 150 * sc, rtl), sy + 87 * sc, 150 * sc, 22 * sc, find_label(md_opts, d._ss_mode), md_opts, true, state, mstate, actions,
        function(v) d._ss_mode = v; dirty(mstate, actions) end)
end

local function render_tweaks(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    W.groupbox(ass, x, y, x + w, y + math.floor(62 * sc), MI.t(mstate, 'opt_grp_jumps'), sc, mstate)
    W.spinner(ass, x + 14 * sc, y + 24 * sc, 96 * sc, 22 * sc, tostring(d.jump_small_ms), '', true, state, mstate, actions,
        function() d.jump_small_ms = U.clamp(500, d.jump_small_ms - 500, 10000); dirty(mstate, actions) end,
        function() d.jump_small_ms = U.clamp(500, d.jump_small_ms + 500, 10000); dirty(mstate, actions) end)
    W.spinner(ass, x + 122 * sc, y + 24 * sc, 96 * sc, 22 * sc, tostring(d.jump_medium_ms), '', true, state, mstate, actions,
        function() d.jump_medium_ms = U.clamp(1000, d.jump_medium_ms - 1000, 60000); dirty(mstate, actions) end,
        function() d.jump_medium_ms = U.clamp(1000, d.jump_medium_ms + 1000, 60000); dirty(mstate, actions) end)
    W.spinner(ass, x + 230 * sc, y + 24 * sc, 96 * sc, 22 * sc, tostring(d.jump_large_ms), '', true, state, mstate, actions,
        function() d.jump_large_ms = U.clamp(5000, d.jump_large_ms - 5000, 120000); dirty(mstate, actions) end,
        function() d.jump_large_ms = U.clamp(5000, d.jump_large_ms + 5000, 120000); dirty(mstate, actions) end)
    W.button(ass, x + 344 * sc, y + 24 * sc, x + 430 * sc, y + 46 * sc, MI.t(mstate, 'opt_default'), false, false, state, mstate, actions, function()
        d.jump_small_ms = 1000; d.jump_medium_ms = 5000; d.jump_large_ms = 20000; dirty(mstate, actions)
    end)

    local ty = y + math.floor(78 * sc)
    ty = ty + W.checkbox(ass, x + 12 * sc, ty, w - 24 * sc, MI.t(mstate, 'opt_auto_hide_cur'), tostring(d._cursor_autohide) ~= 'no', true, state, mstate, actions,
        function() d._cursor_autohide = (tostring(d._cursor_autohide) == 'no') and '1000' or 'no'; dirty(mstate, actions) end) + 8 * sc
    ty = ty + W.checkbox(ass, x + 12 * sc, ty, w - 24 * sc, MI.t(mstate, 'opt_nav_folder'), d.nav_folder_prev_next, true, state, mstate, actions,
        function() d.nav_folder_prev_next = not d.nav_folder_prev_next; dirty(mstate, actions) end) + 8 * sc
    ty = ty + W.checkbox(ass, x + 12 * sc, ty, w - 24 * sc, MI.t(mstate, 'opt_standalone_eps'), d._standalone_episodes == true, true, state, mstate, actions,
        function() d._standalone_episodes = not (d._standalone_episodes == true); dirty(mstate, actions) end) + 8 * sc
    ty = ty + W.checkbox(ass, x + 12 * sc, ty, w - 24 * sc, MI.t(mstate, 'opt_fast_seek'), d._hr_seek == 'no', true, state, mstate, actions,
        function() d._hr_seek = (d._hr_seek == 'no') and 'yes' or 'no'; dirty(mstate, actions) end) + 8 * sc
    ty = ty + W.checkbox(ass, x + 12 * sc, ty, w - 24 * sc, MI.t(mstate, 'opt_auto_skip_op'), d._auto_skip, true, state, mstate, actions,
        function() d._auto_skip = not d._auto_skip; dirty(mstate, actions) end) + 8 * sc
    W.checkbox(ass, x + 12 * sc, ty, w - 24 * sc, MI.t(mstate, 'opt_show_skip_btn'), d.show_skip_button ~= false, true, state, mstate, actions,
        function() d.show_skip_button = not (d.show_skip_button ~= false); dirty(mstate, actions) end)
end

local function render_misc(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    W.groupbox(ass, x, y, x + math.floor(240 * sc), y + math.floor(72 * sc), MI.t(mstate, 'opt_grp_color_ctrl'), sc, mstate)
    W.button(ass, x + 16 * sc, y + 26 * sc, x + 160 * sc, y + 52 * sc, MI.t(mstate, 'opt_open'), false, false, state, mstate, actions, function()
        Options.close(mstate, actions)
        mstate.active_dialog = 'color_controls'
        actions.request_render()
    end)

    local my = y + math.floor(92 * sc)
    W.groupbox(ass, x, my, x + w, my + math.floor(74 * sc), MI.t(mstate, 'opt_grp_settings_mg'), sc, mstate)
    W.button(ass, x + 16 * sc, my + 28 * sc, x + 170 * sc, my + 54 * sc, MI.t(mstate, 'opt_reset'), false, false, state, mstate, actions, function()
        MState.reset_defaults()
        mstate.opt_draft = snapshot(state, mstate)
        mstate.opt_dirty = false
        MA.apply_all_settings(mstate, state)
        MA.set_status(mstate, MI.t(mstate, 'opt_msg_reset'), 2000)
        actions.request_render()
    end)
    W.button(ass, x + 186 * sc, my + 28 * sc, x + 340 * sc, my + 54 * sc, MI.t(mstate, 'opt_export'), false, false, state, mstate, actions, function()
        MA.export_settings_dialog(mstate, state, actions)
    end)
end

local function render_advanced(ass, x, y, w, h, d, state, mstate, actions)
    local sc = T.get_scale(state)
    draw_lbl(ass, x, y, w, y + 8 * sc, MI.t(mstate, 'opt_adv_note'), sc, mstate, {size = 11.2, color = T.C.text_muted})
    local tbl_ay = y + math.floor(24 * sc)
    local tbl_by = y + h - math.floor(8 * sc)
    local rh = math.floor(22 * sc)
    local col_val_x = x + math.floor(w * 0.56)
    MUI.draw_rect(ass, x, tbl_ay, x + w, tbl_by, {color = T.C.input_bg, opacity = 1.0, border = 1, border_color = T.C.input_border})
    MUI.draw_rect(ass, x + 1, tbl_ay + 1, x + w - 1, tbl_ay + rh, {color = T.C.opt_banner_bg, opacity = 1.0})
    MUI.draw_text(ass, x + 8 * sc, tbl_ay + rh / 2, 4, MI.t(mstate, 'opt_col_name'), {size = 11.5 * sc, bold = true, color = T.C.text_bright})
    MUI.draw_text(ass, col_val_x, tbl_ay + rh / 2, 4, MI.t(mstate, 'opt_col_value'), {size = 11.5 * sc, bold = true, color = T.C.text_bright})

    local adv_keys = {
        'show_menu', 'show_seekbar', 'show_controls', 'show_status',
        'show_info', 'show_stats', 'show_playlist', 'show_remaining_time',
        'show_chapter_marks', 'show_video_preview', 'show_hover_time',
        'show_vol_pct', 'hide_windowed_controls', 'hide_fs_controls', 'hide_fs_panels',
        'keep_recent', 'remember_pos', 'remember_panscan', 'cover_art', 'keep_open',
        'seekbar_height', 'toolbar_scale', 'vol_step', 'speed_step',
        'fs_hide_delay_ms', 'sub_delay_step_ms', 'jump_small_ms', 'jump_medium_ms', 'jump_large_ms',
    }
    local body_ay = tbl_ay + rh + 1
    local view_h = math.max(1, tbl_by - body_ay)
    local max_s = math.max(0, #adv_keys * rh - view_h)
    mstate.opt_scroll_y = U.clamp(0, mstate.opt_scroll_y or 0, max_s)
    local clip = string.format('\\clip(%d,%d,%d,%d)', x + 1, body_ay, x + w - 1, tbl_by - 1)

    for i, k in ipairs(adv_keys) do
        local ry = body_ay + (i - 1) * rh - mstate.opt_scroll_y
        if ry + rh > body_ay and ry < tbl_by then
            local rr = {ax = x + 1, ay = math.max(body_ay, ry), bx = x + w - 1, by = math.min(tbl_by - 1, ry + rh)}
            local hov = (not mstate.opt_dropdown) and U.in_rect(state.mouse_x, state.mouse_y, rr)
            if hov then MUI.draw_rect(ass, x + 1, ry, x + w - 1, ry + rh, {color = T.C.panel_row_hover, opacity = 1.0, clip = clip}) end
            MUI.draw_text(ass, x + 8 * sc, ry + rh / 2, 4, k, {size = 11.2 * sc, mono = true, color = T.C.text, clip = clip})
            MUI.draw_text(ass, col_val_x, ry + rh / 2, 4, tostring(d[k]), {
                size = 11.2 * sc, mono = true,
                color = (type(d[k]) == 'boolean' and d[k]) and T.C.accent or T.C.text_muted, clip = clip,
            })
            if type(d[k]) == 'boolean' then
                actions.register_hitbox(rr, function() d[k] = not d[k]; dirty(mstate, actions) end)
            end
        end
    end
end

local PAGE_RENDERERS = {
    player_general      = render_player_general,
    player_toolbar      = render_player_toolbar,
    player_tb_layout    = render_player_tb_layout,
    player_ui           = render_player_ui,
    player_keys         = render_player_keys,
    player_mouse        = render_player_mouse,
    player_logo         = render_player_logo,
    playback_general    = render_playback_general,
    playback_output     = render_playback_output,
    playback_shaders    = render_playback_shaders,
    playback_fullscreen = render_playback_fullscreen,
    filters_audio       = render_filters_audio,
    subtitles_general   = render_subtitles_general,
    subtitles_style     = render_subtitles_style,
    subtitles_misc      = render_subtitles_misc,
    tweaks              = render_tweaks,
    misc                = render_misc,
    advanced            = render_advanced,
}

-- ============================================================================
-- Main Options Window Shell
-- ============================================================================

function Options.render(ass, state, mstate, actions)
    if not mstate.opt_draft then mstate.opt_draft = snapshot(state, mstate) end
    local d = mstate.opt_draft
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local dw = math.min(math.floor(T.M.opt_w * sc), state.width - 24)
    local dh = math.min(math.floor(T.M.opt_h * sc), state.height - 24)
    local ax = math.floor((state.width - dw) / 2)
    local ay = math.floor((state.height - dh) / 2)
    local bx, by = ax + dw, ay + dh
    local th = math.floor(T.M.dialog_title_h * sc)
    local foot_h = math.floor(T.M.opt_footer_h * sc)
    local tree_w = math.floor(T.M.opt_tree_w * sc)
    local banner_h = math.floor(T.M.opt_banner_h * sc)

    mstate.dialog_rect = {ax = ax, ay = ay, bx = bx, by = by}

    -- Outer frame (#1C1C1C)
    MUI.draw_rect(ass, ax, ay, bx, by, {
        color = T.C.opt_frame_bg, opacity = 1.0, border = 1, border_color = T.C.dialog_border,
    })
    -- Title bar (#000000)
    MUI.draw_rect(ass, ax + 1, ay + 1, bx - 1, ay + th, {color = T.C.opt_title_bg, opacity = 1.0})
    MUI.draw_text(ass, rtl and (bx - 10 * sc) or (ax + 10 * sc), ay + th / 2, rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, MI.t(mstate, 'opt_title'))), {size = 12.5 * sc, color = T.C.text_bright})
    local cls_r = rtl and {ax = ax + 1, ay = ay + 1, bx = ax + 36 * sc, by = ay + th}
        or {ax = bx - 36 * sc, ay = ay + 1, bx = bx - 1, by = ay + th}
    local cls_hov = U.in_rect(state.mouse_x, state.mouse_y, cls_r)
    if cls_hov then MUI.draw_rect(ass, cls_r.ax, cls_r.ay, cls_r.bx, cls_r.by, {color = T.C.close_hover, opacity = 1.0}) end
    MUI.draw_icon(ass, 'close_x', (cls_r.ax + cls_r.bx) / 2, (cls_r.ay + cls_r.by) / 2, 10 * sc, cls_hov and T.C.text_bright or T.C.icon, 1.0)
    actions.register_hitbox(cls_r, function() Options.close(mstate, actions) end)

    -- Tree Sidebar (#282828): Left in LTR, Right in RTL (scrollable + clipped)
    local body_ay = ay + th + math.floor(6 * sc)
    local body_by = by - foot_h
    local tx = rtl and (bx - math.floor(6 * sc) - tree_w) or (ax + math.floor(6 * sc))
    mstate.opt_tree_rect = {ax = tx, ay = body_ay, bx = tx + tree_w, by = body_by}
    MUI.draw_rect(ass, tx, body_ay, tx + tree_w, body_by, {
        color = T.C.opt_tree_bg, opacity = 1.0, border = 1, border_color = T.C.opt_group_border,
    })

    local row_h = math.floor(T.M.opt_row_h * sc)
    local tree_rows = {}
    for _, node in ipairs(TREE) do
        local has_children = (node.children ~= nil)
        local collapsed = mstate.opt_collapsed[node.id] == true
        tree_rows[#tree_rows + 1] = {is_child = false, node = node, has_children = has_children, collapsed = collapsed}
        if has_children and not collapsed then
            for _, ch in ipairs(node.children) do
                tree_rows[#tree_rows + 1] = {is_child = true, ch = ch}
            end
        end
    end

    local tree_view_h = math.max(1, body_by - body_ay - 2)
    local total_tree_h = #tree_rows * row_h + math.floor(8 * sc)
    local max_tree_s = math.max(0, total_tree_h - tree_view_h)
    mstate.opt_tree_scroll_y = U.clamp(0, mstate.opt_tree_scroll_y or 0, max_tree_s)
    local sb_w = (max_tree_s > 0) and math.floor(7 * sc) or 0
    local t_ax = rtl and (tx + 1 + sb_w) or (tx + 1)
    local t_bx = rtl and (tx + tree_w - 1) or (tx + tree_w - 1 - sb_w)
    local tree_clip = string.format('\\clip(%d,%d,%d,%d)', t_ax, body_ay + 1, t_bx, body_by - 1)

    for idx, tr in ipairs(tree_rows) do
        local ry = body_ay + math.floor(4 * sc) + (idx - 1) * row_h - mstate.opt_tree_scroll_y
        if ry + row_h > body_ay + 1 and ry < body_by - 1 then
            local r_top = math.max(body_ay + 1, ry)
            local r_bot = math.min(body_by - 1, ry + row_h)
            local rr = {ax = t_ax, ay = r_top, bx = t_bx, by = r_bot}
            if not tr.is_child then
                local node = tr.node
                local is_sel = (mstate.opt_page == node.id)
                if is_sel then
                    MUI.draw_rect(ass, t_ax, ry, t_bx, ry + row_h, {
                        color = T.C.opt_tree_sel, opacity = 1.0, border = 1, border_color = T.C.opt_tree_sel_border, clip = tree_clip,
                    })
                end
                if tr.has_children then
                    local ci = tr.collapsed and (rtl and 'caret_left' or 'caret_right') or 'caret_down'
                    MUI.draw_icon(ass, ci, rtl and (t_bx - 11 * sc) or (t_ax + 11 * sc), ry + row_h / 2, 8 * sc, T.C.icon, 1.0)
                end
                local n_tx = rtl and (t_bx - (tr.has_children and 21 or 11) * sc) or (t_ax + (tr.has_children and 21 or 11) * sc)
                MUI.draw_text(ass, n_tx, ry + row_h / 2, rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, MI.t(mstate, node.key))), {
                    size = 11.5 * sc, color = is_sel and T.C.text_bright or T.C.text, clip = tree_clip,
                })
                actions.register_hitbox(rr, function()
                    if tr.has_children then
                        mstate.opt_collapsed[node.id] = not tr.collapsed
                        if node.default_page then mstate.opt_page = node.default_page end
                    else
                        if mstate.opt_page == 'player_logo' and node.id ~= 'player_logo' and actions.clear_overlay_thumb then
                            actions.clear_overlay_thumb(44)
                        end
                        mstate.opt_page = node.id
                    end
                    mstate.opt_scroll_y = 0; mstate.opt_dropdown = nil; stop_captures(mstate)
                    actions.request_render()
                end)
            else
                local ch = tr.ch
                local cs = (mstate.opt_page == ch.id)
                if cs then
                    MUI.draw_rect(ass, t_ax, ry, t_bx, ry + row_h, {
                        color = T.C.opt_tree_sel, opacity = 1.0, border = 1, border_color = T.C.opt_tree_sel_border, clip = tree_clip,
                    })
                end
                local c_tx = rtl and (t_bx - 25 * sc) or (t_ax + 25 * sc)
                MUI.draw_text(ass, c_tx, ry + row_h / 2, rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, MI.t(mstate, ch.key))), {
                    size = 11.2 * sc, color = cs and T.C.text_bright or T.C.text, clip = tree_clip,
                })
                actions.register_hitbox(rr, function()
                    if mstate.opt_page == 'player_logo' and ch.id ~= 'player_logo' and actions.clear_overlay_thumb then
                        actions.clear_overlay_thumb(44)
                    end
                    mstate.opt_page = ch.id; mstate.opt_scroll_y = 0; mstate.opt_dropdown = nil; stop_captures(mstate)
                    actions.request_render()
                end)
            end
        end
    end

    if max_tree_s > 0 then
        local tr_ax = rtl and (tx + 2) or (tx + tree_w - sb_w)
        local tr_bx = rtl and (tx + sb_w) or (tx + tree_w - 2)
        local tr_ay = body_ay + 2
        local tr_by = body_by - 2
        local tr_h = math.max(10, tr_by - tr_ay)
        local track_r = {ax = tr_ax, ay = tr_ay, bx = tr_bx, by = tr_by}
        local th_h = math.max(math.floor(20 * sc), math.floor(tr_h * (tree_view_h / total_tree_h)))
        local pct = mstate.opt_tree_scroll_y / max_tree_s
        local th_ay = tr_ay + math.floor(pct * (tr_h - th_h))
        local thumb_r = {ax = tr_ax + 1, ay = th_ay, bx = tr_bx - 1, by = th_ay + th_h}
        local sb_hov, sb_drag = actions.is_scrollbar_active('mpc_opt_tree_sb', track_r)
        MUI.draw_rect(ass, track_r.ax, track_r.ay, track_r.bx, track_r.by, {color = T.C.scroll_track, opacity = 1.0})
        MUI.draw_rect(ass, thumb_r.ax, thumb_r.ay, thumb_r.bx, thumb_r.by, {
            color = (sb_hov or sb_drag) and T.C.scroll_thumb_hov or T.C.scroll_thumb, opacity = 1.0,
        })
        actions.register_scrollbar(track_r, thumb_r, max_tree_s, tree_view_h, total_tree_h,
            function() return mstate.opt_tree_scroll_y or 0 end,
            function(v) mstate.opt_tree_scroll_y = U.clamp(0, v, max_tree_s) end,
            'mpc_opt_tree_sb'
        )
    end

    -- Content Pane (#202020) with #333333 Header Banner: Right in LTR, Left in RTL
    local px = rtl and (ax + math.floor(8 * sc)) or (tx + tree_w + math.floor(8 * sc))
    local pw = rtl and (tx - px - math.floor(8 * sc)) or (bx - px - math.floor(8 * sc))
    mstate.opt_pane_rect = {ax = px, ay = body_ay, bx = px + pw, by = body_by}
    MUI.draw_rect(ass, px, body_ay, px + pw, body_by, {
        color = T.C.opt_pane_bg, opacity = 1.0, border = 1, border_color = T.C.opt_group_border,
    })
    MUI.draw_rect(ass, px + 1, body_ay + 1, px + pw - 1, body_ay + banner_h, {color = T.C.opt_banner_bg, opacity = 1.0})
    local title_key = PAGE_TITLE_KEY[mstate.opt_page] or 'opt_pg_general'
    MUI.draw_text(ass, rtl and (px + pw - 10 * sc) or (px + 10 * sc), body_ay + banner_h / 2, rtl and 6 or 4, U.ass_escape(MI.bidi(mstate, MI.t(mstate, title_key))), {
        size = 12.2 * sc, bold = true, color = T.C.text_bright,
    })

    local renderer = PAGE_RENDERERS[mstate.opt_page] or render_player_general
    local pad = math.floor(12 * sc)
    renderer(ass, px + pad, body_ay + banner_h + pad, pw - pad * 2, (body_by - body_ay) - banner_h - pad * 2, d, state, mstate, actions)

    -- Footer Buttons: OK / Cancel / Apply (Right in LTR, Left in RTL)
    local bw = math.floor(82 * sc)
    local bh = math.floor(26 * sc)
    local b_ay = by - foot_h + math.floor((foot_h - bh) / 2)
    if rtl then
        local b_ax = ax + math.floor(12 * sc)
        W.button(ass, b_ax, b_ay, b_ax + bw, b_ay + bh, MI.t(mstate, 'opt_ok'), true, false, state, mstate, actions, function()
            if mstate.opt_dirty then Options.apply(state, mstate, actions) end
            Options.close(mstate, actions)
        end)
        b_ax = b_ax + bw + math.floor(8 * sc)
        W.button(ass, b_ax, b_ay, b_ax + bw, b_ay + bh, MI.t(mstate, 'opt_cancel'), false, false, state, mstate, actions, function()
            Options.close(mstate, actions)
        end)
        b_ax = b_ax + bw + math.floor(8 * sc)
        W.button(ass, b_ax, b_ay, b_ax + bw, b_ay + bh, MI.t(mstate, 'opt_apply'), false, not mstate.opt_dirty, state, mstate, actions, function()
            Options.apply(state, mstate, actions)
        end)
    else
        local b_ax = bx - math.floor(12 * sc) - bw
        W.button(ass, b_ax, b_ay, b_ax + bw, b_ay + bh, MI.t(mstate, 'opt_apply'), false, not mstate.opt_dirty, state, mstate, actions, function()
            Options.apply(state, mstate, actions)
        end)
        b_ax = b_ax - bw - math.floor(8 * sc)
        W.button(ass, b_ax, b_ay, b_ax + bw, b_ay + bh, MI.t(mstate, 'opt_cancel'), false, false, state, mstate, actions, function()
            Options.close(mstate, actions)
        end)
        b_ax = b_ax - bw - math.floor(8 * sc)
        W.button(ass, b_ax, b_ay, b_ax + bw, b_ay + bh, MI.t(mstate, 'opt_ok'), true, false, state, mstate, actions, function()
            if mstate.opt_dirty then Options.apply(state, mstate, actions) end
            Options.close(mstate, actions)
        end)
    end

    -- Render active dropdown overlay LAST so its hitboxes take highest priority!
    W.render_dropdown_overlay(ass, state, mstate, actions)
end

return Options
