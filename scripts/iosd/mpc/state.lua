-- Persistent and ephemeral state management for MPC-HC UI
local utils = require('mp.utils')

local State = {}

local UI_STATE_PATH  = '~~/mpc_ui_state.json'
local RECENT_PATH    = '~~/mpc_recent_files.json'
local FAVORITES_PATH = '~~/mpc_favorites.json'
local MAX_RECENT     = 15

local DEFAULT_TOOLBAR_BUTTONS = {
    'play_pause', 'stop', 'prev', 'rw', 'ff', 'next', 'frame_step',
}

local function copy_array(src)
    local out = {}
    for i, v in ipairs(src or {}) do out[i] = v end
    return out
end

local function copy_table(src)
    local out = {}
    for k, v in pairs(src or {}) do
        if type(v) == 'table' then
            out[k] = copy_table(v)
        else
            out[k] = v
        end
    end
    return out
end

local function expand(p)
    return mp.command_native({'expand-path', p})
end

function State.get_ui_state_path()
    return expand(UI_STATE_PATH)
end

local function read_json(path, fallback)
    local p = expand(path)
    if not p then return fallback end
    local f = io.open(p, 'r')
    if not f then return fallback end
    local raw = f:read('*a')
    f:close()
    local data = utils.parse_json(raw or '')
    if type(data) == 'table' then
        return data
    end
    return fallback
end

local function write_json(path, data)
    local p = expand(path)
    if not p then return false end
    local f = io.open(p, 'w')
    if not f then return false end
    f:write(utils.format_json(data) or '{}')
    f:close()
    return true
end

local DEFAULTS = {
    -- Core Chrome
    show_menu           = true,
    show_seekbar        = true,
    show_controls       = true,
    show_status         = true,
    show_info           = false,
    show_stats          = false,
    show_playlist       = false,
    ontop_mode          = 'never',   -- 'never' | 'always' | 'while_playing'
    after_playback      = 'nothing', -- 'nothing' | 'next_file' | 'exit_fs' | 'exit'
    mpc_lang            = 'en',      -- 'en' | 'ar'
    show_remaining_time = false,

    -- Player -> General
    title_mode             = 'filename', -- 'full_path' | 'filename' | 'none'
    replace_filename_title = false,
    keep_recent            = true,
    remember_pos           = true,
    remember_panscan       = false,
    saved_zoom             = 0,
    saved_pan_x            = 0,
    saved_pan_y            = 0,
    cover_art              = true,
    keep_open              = true,

    -- Player -> Toolbar & Layout
    toolbar_scale   = 28,
    toolbar_align   = 'left', -- 'left' | 'center' | 'right'
    custom_btn_1    = 'none',
    custom_btn_2    = 'none',
    toolbar_buttons = DEFAULT_TOOLBAR_BUTTONS,

    -- Player -> User Interface
    accent_color           = 'blue',
    seekbar_height         = 16,
    show_chapter_marks     = true,
    time_on_seekbar        = 'never', -- 'never' | 'above' | 'on'
    show_video_preview     = true,
    show_hover_time        = true,
    status_track_lang      = false,
    status_video_info      = true,
    status_audio_info      = true,
    status_fps             = false,
    status_ab_marks        = false,
    hide_windowed_controls = false,
    show_vol_pct           = true,
    custom_preset = {
        menu     = false,
        seekbar  = true,
        controls = true,
        status   = false,
        info     = false,
        stats    = false,
    },
    layout_presets = {},

    -- Player -> Mouse
    mouse_click       = 'play_pause',
    mouse_dblclick    = 'fullscreen',
    mouse_rightclick  = 'menu',
    mouse_middleclick = 'none',
    mouse_wheel       = 'volume',
    mouse_ctrl_wheel  = 'seek_large',

    -- Player -> Logo (Custom external image / backdrop)
    logo_mode          = 'external', -- 'external' | 'none'
    logo_external_path = '',
    logo_fit           = 'logo',     -- 'logo' | 'fit' | 'fill'

    -- Playback -> General & Fullscreen
    vol_step          = 5,
    speed_step        = 10, -- percent (10 -> 0.10x)
    repeat_mode       = 'playlist', -- 'file' | 'playlist'
    launch_fullscreen = false,
    exit_fs_on_eof    = false,
    hide_fs_controls  = true,
    fs_hover_mode     = 'hover', -- 'hover' | 'move'
    fs_hide_delay_ms  = 0,
    hide_fs_panels    = true,
    audio_balance     = 0, -- -100..100

    -- Subtitles -> General
    sub_delay_step_ms = 100,

    -- Tweaks
    jump_small_ms        = 1000,
    jump_medium_ms       = 5000,
    jump_large_ms        = 20000,
    nav_folder_prev_next = true,
    show_skip_button     = true,
}

State.DEFAULTS = DEFAULTS
State.DEFAULT_TOOLBAR_BUTTONS = DEFAULT_TOOLBAR_BUTTONS

local data = copy_table(DEFAULTS)

-- Persistent collections
data.recent_files = {}
data.favorites    = {}

-- Ephemeral runtime state
data.active              = false
data.stopped             = false
data.mouse_inside        = false
data.top_hover_vis       = false
data.bot_hover_vis       = false
data.pl_hover_vis        = false
data.pl_pinned           = false

data.open_top_menu       = nil
data.ctx_menu            = nil
data.submenu_path        = {}
data.menu_rects          = {}
data.top_menu_anchors    = {}
data.menubar_rect        = nil

data.active_dialog       = nil
data.dialog_rect         = nil
data.dialog_input        = ''
data.dialog_opts         = {}
data.color_drag          = nil
data.props_tab           = 'details'
data.props_scroll_y      = 0
data.props_rect          = nil
data.playlist_scroll_y   = 0
data.playlist_rect       = nil
data.fav_scroll_y        = 0
data.fav_list_rect       = nil

-- Options dialog ephemeral state
data.opt_page                   = 'player_general'
data.opt_collapsed              = {}
data.opt_draft                  = nil
data.opt_dirty                  = false
data.opt_dropdown               = nil
data.opt_slider_drag            = nil
data.opt_focus_input            = nil
data.opt_scroll_y               = 0
data.opt_tree_scroll_y          = 0
data.opt_tree_rect              = nil
data.opt_tb_cur_scroll          = 0
data.opt_tb_avail_scroll        = 0
data.opt_tb_cur_rect            = nil
data.opt_tb_avail_rect          = nil
data.opt_preset_name            = ''
data.opt_selected_preset_idx    = nil
data.opt_preset_scroll          = 0
data.opt_preset_list_rect       = nil
data.opt_pane_rect              = nil
data.opt_selected_key_idx       = nil
data.opt_selected_cur_btn       = nil
data.opt_selected_avail_btn     = nil
data.opt_selected_avail_shader  = nil
data.opt_selected_active_shader = nil
data.opt_shader_preset_slot     = '1'
data.opt_key_capture            = nil
data.opt_text_binds             = {}
data.opt_key_binds              = {}

data.status_msg          = nil
data.status_msg_until    = 0
data.logo_cache          = nil
data.logo_overlay_claimed_by_options = false
data.tooltip             = nil
data.tooltip_candidate   = nil
data.tooltip_visible     = nil
data.submenu_close_target = nil
data.last_margins        = {top = 0, bottom = 0, left = 0, right = 0}
data.active_keybinds     = {}
data.text_input_binds    = {}
data.pending_favorite    = nil

local ENUM_VALID = {
    ontop_mode     = {never=true, always=true, while_playing=true},
    after_playback = {nothing=true, ['repeat']=true, next_file=true, exit_fs=true, exit=true},
    mpc_lang       = {en=true, ar=true},
    title_mode     = {full_path=true, filename=true, none=true},
    toolbar_align  = {left=true, center=true, right=true},
    time_on_seekbar= {never=true, above=true, on=true},
    logo_mode      = {external=true, none=true},
    logo_fit       = {logo=true, fit=true, fill=true},
    repeat_mode    = {file=true, playlist=true},
    fs_hover_mode  = {hover=true, move=true},
}

local function load_all()
    local ui = read_json(UI_STATE_PATH, nil)
    if type(ui) == 'table' then
        for k, def in pairs(DEFAULTS) do
            local v = ui[k]
            if v ~= nil then
                if ENUM_VALID[k] then
                    if ENUM_VALID[k][v] then data[k] = v end
                elseif k == 'toolbar_buttons' then
                    if type(v) == 'table' and #v > 0 then
                        data.toolbar_buttons = copy_array(v)
                    end
                elseif k == 'custom_preset' then
                    if type(v) == 'table' then
                        local cp = copy_table(DEFAULTS.custom_preset)
                        for pk, pv in pairs(v) do
                            if type(pv) == 'boolean' then cp[pk] = pv end
                        end
                        data.custom_preset = cp
                    end
                elseif k == 'layout_presets' then
                    if type(v) == 'table' then
                        local clean = {}
                        for _, pr in ipairs(v) do
                            if type(pr) == 'table' and type(pr.name) == 'string' and pr.name ~= '' then
                                clean[#clean + 1] = copy_table(pr)
                            end
                        end
                        data.layout_presets = clean
                    end
                elseif type(v) == type(def) then
                    data[k] = v
                end
            end
        end
    end

    local rec = read_json(RECENT_PATH, {})
    if type(rec) == 'table' then
        data.recent_files = rec
    end

    local fav = read_json(FAVORITES_PATH, {})
    if type(fav) == 'table' then
        data.favorites = fav
    end
end

function State.get()
    return data
end

function State.save_ui()
    local payload = {}
    for k, _ in pairs(DEFAULTS) do
        local v = data[k]
        if type(v) == 'table' then
            payload[k] = copy_table(v)
        else
            payload[k] = v
        end
    end
    write_json(UI_STATE_PATH, payload)
end

function State.reset_defaults()
    for k, def in pairs(DEFAULTS) do
        if type(def) == 'table' then
            data[k] = copy_table(def)
        else
            data[k] = def
        end
    end
    State.save_ui()
end

function State.save_recent()
    write_json(RECENT_PATH, data.recent_files or {})
end

function State.add_recent(path, title)
    if not data.keep_recent then return end
    if not path or path == '' then return end
    local rec = data.recent_files or {}
    for i = #rec, 1, -1 do
        if rec[i].path == path then
            table.remove(rec, i)
        end
    end
    table.insert(rec, 1, {
        path       = path,
        title      = (title and title ~= '') and title or path,
        updated_at = os.time(),
    })
    while #rec > MAX_RECENT do
        table.remove(rec)
    end
    data.recent_files = rec
    State.save_recent()
end

function State.clear_recent()
    data.recent_files = {}
    State.save_recent()
end

function State.save_favorites()
    write_json(FAVORITES_PATH, data.favorites or {})
end

function State.add_favorite(entry)
    if not entry or not entry.path or entry.path == '' then return end
    local favs = data.favorites or {}
    entry.created_at = entry.created_at or os.time()
    favs[#favs + 1] = entry
    data.favorites = favs
    State.save_favorites()
end

function State.remove_favorite(idx)
    local favs = data.favorites or {}
    if idx >= 1 and idx <= #favs then
        table.remove(favs, idx)
        State.save_favorites()
    end
end

function State.move_favorite(idx, delta)
    local favs = data.favorites or {}
    local target = idx + delta
    if idx >= 1 and idx <= #favs and target >= 1 and target <= #favs then
        favs[idx], favs[target] = favs[target], favs[idx]
        State.save_favorites()
    end
end

function State.close_menus()
    data.open_top_menu = nil
    data.ctx_menu = nil
    data.submenu_path = {}
    data.menu_rects = {}
end

local LAYOUT_BOOL_KEYS = {
    'show_menu', 'show_seekbar', 'show_controls', 'show_status',
    'show_info', 'show_stats', 'show_playlist', 'show_vol_pct',
}

function State.save_layout_preset(name, src)
    name = tostring(name or ''):match('^%s*(.-)%s*$')
    if name == '' then return nil end
    src = src or data
    local entry = {name = name}
    for _, k in ipairs(LAYOUT_BOOL_KEYS) do
        entry[k] = (src[k] == true)
    end
    entry.toolbar_buttons = copy_array(src.toolbar_buttons or DEFAULT_TOOLBAR_BUTTONS)
    entry.toolbar_align = src.toolbar_align or 'left'
    entry.toolbar_scale = tonumber(src.toolbar_scale) or 28

    local list = data.layout_presets or {}
    local idx = nil
    for i, existing in ipairs(list) do
        if existing.name:lower() == name:lower() then
            list[i] = entry
            idx = i
            break
        end
    end
    if not idx then
        list[#list + 1] = entry
        idx = #list
    end
    data.layout_presets = list
    State.save_ui()
    return idx, entry
end

function State.apply_layout_preset(preset)
    if type(preset) ~= 'table' then return false end
    for _, k in ipairs(LAYOUT_BOOL_KEYS) do
        if preset[k] ~= nil then
            data[k] = (preset[k] == true)
        end
    end
    if type(preset.toolbar_buttons) == 'table' and #preset.toolbar_buttons > 0 then
        data.toolbar_buttons = copy_array(preset.toolbar_buttons)
    end
    if preset.toolbar_align and ENUM_VALID.toolbar_align[preset.toolbar_align] then
        data.toolbar_align = preset.toolbar_align
    end
    if preset.toolbar_scale then
        data.toolbar_scale = math.max(20, math.min(48, tonumber(preset.toolbar_scale) or 28))
    end
    data.pl_pinned = (data.show_playlist == true)
    data.pl_hover_vis = (data.show_playlist == true)
    State.save_ui()
    return true
end

function State.delete_layout_preset(idx)
    local list = data.layout_presets or {}
    if idx and idx >= 1 and idx <= #list then
        table.remove(list, idx)
        data.layout_presets = list
        State.save_ui()
        return true
    end
    return false
end

load_all()

return State
