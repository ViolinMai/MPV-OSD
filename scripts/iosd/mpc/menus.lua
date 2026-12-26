-- MPC-HC Dark Theme Cascading Desktop Menu Engine + All 7 Menu Builders
local utils = require('mp.utils')
local U = require('lib/utils')
local T = require('mpc/theme')
local MUI = require('mpc/ui')
local MI = require('mpc/i18n')
local MA = require('mpc/actions')
local MState = require('mpc/state')

local Menus = {}

-- Forward declarations for dialog openers (injected from init.lua to avoid cycles)
local dialog_opener = nil
function Menus.set_dialog_opener(fn)
    dialog_opener = fn
end

local submenu_close_timer = nil
local function cancel_submenu_close()
    if submenu_close_timer then
        submenu_close_timer:kill()
        submenu_close_timer = nil
    end
end
Menus.cancel_submenu_close = cancel_submenu_close

local function open_dialog(name, state, mstate, actions)
    MState.close_menus()
    if dialog_opener then
        dialog_opener(name, state, mstate, actions)
    end
end

local function sep()
    return {type = 'sep'}
end

-- ============================================================================
-- Reusable Submenu Builders (100% Real MPV Actions)
-- ============================================================================

local function build_stream_history_sub(state, mstate, actions)
    local items = {}
    local list = (actions.get_visible_stream_history and actions.get_visible_stream_history()) or {}
    if #list == 0 then
        items[#items + 1] = {label = MI.t(mstate, 'no_stream_history'), disabled = true}
    else
        for _, entry in ipairs(list) do
            local lbl = (entry.pinned and '★ ' or '') .. (entry.title or 'Stream')
            if entry.urls and #entry.urls > 1 then
                lbl = lbl .. ' (' .. tostring(#entry.urls) .. ')'
            end
            items[#items + 1] = {
                label = lbl,
                action = function()
                    if actions.play_stream_urls and entry.urls then
                        actions.play_stream_urls(entry.urls, entry)
                    end
                end,
            }
        end
    end
    items[#items + 1] = sep()
    items[#items + 1] = {
        label = MI.t(mstate, 'stream_archive'),
        action = function()
            state.popup_scroll_y = 0
            state.active_popup = 'stream_archive'
            actions.request_render()
        end,
    }
    return items
end

local function build_hdr_profile_sub(state, mstate, actions)
    return {
        {
            label = MI.t(mstate, 'opt_auto_hdr_swap'),
            checked = state.auto_hdr_swap == true,
            action = function()
                if actions.toggle_auto_hdr_swap then actions.toggle_auto_hdr_swap() end
            end,
        },
        {
            label = MI.t(mstate, 'opt_standalone_eps'),
            checked = state.standalone_episodes == true,
            action = function()
                if actions.toggle_standalone_episodes then actions.toggle_standalone_episodes() end
            end,
        },
        sep(),
        {
            label = MI.t(mstate, 'hdr_switch_hdr'),
            disabled = state.idle,
            action = function()
                if actions.perform_hdr_swap then actions.perform_hdr_swap(true) end
            end,
        },
        {
            label = MI.t(mstate, 'hdr_switch_sdr'),
            disabled = state.idle,
            action = function()
                if actions.perform_hdr_swap then actions.perform_hdr_swap(false) end
            end,
        },
    }
end

local function build_recent_files(state, mstate, actions)
    local items = {}
    local rec = mstate.recent_files or {}
    if #rec == 0 then
        items[#items + 1] = {label = MI.t(mstate, 'no_recent_files'), disabled = true}
    else
        for i, entry in ipairs(rec) do
            local lbl = entry.title or entry.path or ''
            if #lbl > 58 then lbl = lbl:sub(1, 55) .. '...' end
            items[#items + 1] = {
                label = tostring(i) .. '. ' .. lbl,
                action = function()
                    mstate.stopped = false
                    mp.commandv('loadfile', entry.path, 'replace')
                    mp.set_property_bool('pause', false)
                end,
            }
        end
        items[#items + 1] = sep()
        items[#items + 1] = {
            label = MI.t(mstate, 'clear_recent_files'),
            action = function()
                MState.clear_recent()
                MA.set_status(mstate, MI.t(mstate, 'msg_recent_clear'), 1800)
            end,
        }
    end
    return items
end

local function build_subtitles_file_sub(state, mstate, actions)
    local has_media = not state.idle
    local vis = mp.get_property_bool('sub-visibility', true)
    local dstep = math.max(0.01, (tonumber(mstate.sub_delay_step_ms) or 100) / 1000.0)
    return {
        {
            label = MI.t(mstate, 'load_subtitles'),
            action = function() MA.open_subtitle_picker(mstate, state, actions) end,
        },
        {
            label = MI.t(mstate, 'reload_subtitles'),
            disabled = not has_media,
            action = function()
                mp.command('sub-reload')
                MA.set_status(mstate, MI.t(mstate, 'msg_sub_reloaded'), 1800)
            end,
        },
        {
            label = MI.t(mstate, 'toggle_subtitles'),
            checked = has_media and vis,
            disabled = not has_media,
            action = function() mp.command('no-osd cycle sub-visibility') end,
        },
        sep(),
        {
            label = string.format('Delay +%.2fs', dstep),
            disabled = not has_media,
            action = function() mp.commandv('add', 'sub-delay', dstep) end,
        },
        {
            label = string.format('Delay -%.2fs', dstep),
            disabled = not has_media,
            action = function() mp.commandv('add', 'sub-delay', -dstep) end,
        },
        {
            label = MI.t(mstate, 'sub_delay_reset'),
            disabled = not has_media,
            action = function() mp.set_property_number('sub-delay', 0) end,
        },
        sep(),
        {
            label = MI.t(mstate, 'sub_size_inc'),
            disabled = not has_media,
            action = function() mp.command('add sub-scale 0.05') end,
        },
        {
            label = MI.t(mstate, 'sub_size_dec'),
            disabled = not has_media,
            action = function() mp.command('add sub-scale -0.05') end,
        },
        {
            label = MI.t(mstate, 'sub_size_rst'),
            disabled = not has_media,
            action = function() mp.set_property_number('sub-scale', 1.0) end,
        },
        {
            label = MI.t(mstate, 'sub_pos_up'),
            disabled = not has_media,
            action = function() mp.command('add sub-pos -1') end,
        },
        {
            label = MI.t(mstate, 'sub_pos_dn'),
            disabled = not has_media,
            action = function() mp.command('add sub-pos 1') end,
        },
    }
end

local function build_presets_sub(state, mstate, actions)
    local items = {
        {
            label = MI.t(mstate, 'preset_minimal'),
            action = function()
                mstate.show_menu = false
                mstate.show_seekbar = false
                mstate.show_controls = false
                mstate.show_status = false
                mstate.pl_pinned = false
                MState.save_ui()
            end,
        },
        {
            label = MI.t(mstate, 'preset_compact'),
            action = function()
                mstate.show_menu = false
                mstate.show_seekbar = true
                mstate.show_controls = false
                mstate.show_status = true
                mstate.pl_pinned = false
                MState.save_ui()
            end,
        },
        {
            label = MI.t(mstate, 'preset_normal'),
            action = function()
                mstate.show_menu = true
                mstate.show_seekbar = true
                mstate.show_controls = true
                mstate.show_status = true
                mstate.pl_pinned = false
                MState.save_ui()
            end,
        },
    }
    local saved = mstate.layout_presets or {}
    if #saved > 0 then
        items[#items + 1] = sep()
        for _, pr in ipairs(saved) do
            local p = pr
            items[#items + 1] = {
                label = p.name,
                action = function()
                    MState.apply_layout_preset(p)
                    MA.set_status(mstate, MI.t(mstate, 'msg_preset_saved') .. ': ' .. tostring(p.name), 1800)
                end,
            }
        end
    end
    items[#items + 1] = sep()
    items[#items + 1] = {
        label = MI.t(mstate, 'preset_manage'),
        action = function()
            mstate.opt_page = 'player_ui'
            open_dialog('options', state, mstate, actions)
        end,
    }
    return items
end

local function build_zoom_sub(state, mstate, actions)
    local ws = mp.get_property_number('window-scale', 1.0) or 1.0
    local z = mp.get_property_number('video-zoom', 0) or 0
    return {
        {
            label = MI.t(mstate, 'zoom_50'),
            radio = (math.abs(ws - 0.5) < 0.02 and math.abs(z) < 0.02),
            action = function() mp.set_property_number('video-zoom', 0); mp.set_property_number('window-scale', 0.5) end,
        },
        {
            label = MI.t(mstate, 'zoom_100'),
            radio = (math.abs(ws - 1.0) < 0.02 and math.abs(z) < 0.02),
            action = function() mp.set_property_number('video-zoom', 0); mp.set_property_number('window-scale', 1.0) end,
        },
        {
            label = MI.t(mstate, 'zoom_200'),
            radio = (math.abs(ws - 2.0) < 0.02 and math.abs(z) < 0.02),
            action = function() mp.set_property_number('video-zoom', 0); mp.set_property_number('window-scale', 2.0) end,
        },
        {
            label = MI.t(mstate, 'zoom_autofit'),
            action = function()
                mp.set_property_number('video-zoom', 0)
                mp.set_property_number('panscan', 0)
                mp.set_property_bool('keepaspect', true)
                mp.set_property_number('window-scale', 1.0)
            end,
        },
    }
end

local function build_aspect_ratio_sub(state, mstate, actions)
    local cur = mp.get_property('video-aspect-override', '-1') or '-1'
    local opts = {
        {val = '-1',     lbl = MI.t(mstate, 'ar_default')},
        {val = '4:3',    lbl = '4:3'},
        {val = '5:4',    lbl = '5:4'},
        {val = '16:9',   lbl = '16:9'},
        {val = '16:10',  lbl = '16:10'},
        {val = '2.35:1', lbl = '2.35:1'},
    }
    local items = {}
    for _, o in ipairs(opts) do
        local is_cur = (o.val == '-1' and (cur == '-1' or cur == '' or cur == 'no')) or (cur == o.val)
        items[#items + 1] = {
            label = o.lbl,
            radio = is_cur,
            action = function() mp.set_property('video-aspect-override', o.val) end,
        }
    end
    return items
end

local function build_video_frame_sub(state, mstate, actions)
    local cur = MA.get_video_frame_mode()
    local fs = state.fullscreen == true
    return {
        {label = MI.t(mstate, 'vf_half'),    disabled = fs, action = function() MA.set_video_frame_mode('half') end},
        {label = MI.t(mstate, 'vf_normal'),  disabled = fs, action = function() MA.set_video_frame_mode('normal') end},
        {label = MI.t(mstate, 'vf_double'),  disabled = fs, action = function() MA.set_video_frame_mode('double') end},
        {label = MI.t(mstate, 'vf_stretch'), radio = (cur == 'stretch'), action = function() MA.set_video_frame_mode('stretch') end},
        {label = MI.t(mstate, 'vf_inside'),  radio = (cur == 'inside'),  action = function() MA.set_video_frame_mode('inside') end},
        {label = MI.t(mstate, 'vf_zoom1'),   radio = (cur == 'zoom1'),   action = function() MA.set_video_frame_mode('zoom1') end},
        {label = MI.t(mstate, 'vf_zoom2'),   radio = (cur == 'zoom2'),   action = function() MA.set_video_frame_mode('zoom2') end},
        {label = MI.t(mstate, 'vf_outside'), radio = (cur == 'outside'), action = function() MA.set_video_frame_mode('outside') end},
        sep(),
        {label = MI.t(mstate, 'aspect_ratio'), submenu = build_aspect_ratio_sub},
    }
end

local function build_pns_sub(state, mstate, actions)
    return {
        {label = MI.t(mstate, 'pns_inc'),     action = function() mp.command('add video-zoom 0.05') end},
        {label = MI.t(mstate, 'pns_dec'),     action = function() mp.command('add video-zoom -0.05') end},
        sep(),
        {label = MI.t(mstate, 'pns_left'),    action = function() mp.command('add video-pan-x -0.02') end},
        {label = MI.t(mstate, 'pns_right'),   action = function() mp.command('add video-pan-x 0.02') end},
        {label = MI.t(mstate, 'pns_up'),      action = function() mp.command('add video-pan-y -0.02') end},
        {label = MI.t(mstate, 'pns_down'),    action = function() mp.command('add video-pan-y 0.02') end},
        sep(),
        {
            label = MI.t(mstate, 'pns_rot_cw'),
            action = function()
                local r = ((mp.get_property_number('video-rotate', 0) or 0) + 90) % 360
                mp.set_property_number('video-rotate', r)
            end,
        },
        {
            label = MI.t(mstate, 'pns_rot_ccw'),
            action = function()
                local r = ((mp.get_property_number('video-rotate', 0) or 0) - 90) % 360
                mp.set_property_number('video-rotate', r)
            end,
        },
        sep(),
        {
            label = MI.t(mstate, 'pns_reset'),
            action = function()
                mp.set_property_number('video-zoom', 0)
                mp.set_property_number('video-pan-x', 0)
                mp.set_property_number('video-pan-y', 0)
                mp.set_property_number('video-rotate', 0)
            end,
        },
    }
end

local function build_ontop_sub(state, mstate, actions)
    local cur = mstate.ontop_mode or 'never'
    local opts = {
        {id = 'never',         key = 'ontop_never'},
        {id = 'always',        key = 'ontop_always'},
        {id = 'while_playing', key = 'ontop_playing'},
    }
    local items = {}
    for _, o in ipairs(opts) do
        items[#items + 1] = {
            label = MI.t(mstate, o.key),
            radio = (cur == o.id),
            action = function()
                mstate.ontop_mode = o.id
                MA.apply_ontop_mode(mstate)
                MState.save_ui()
            end,
        }
    end
    return items
end

local function build_style_sub(state, mstate, actions)
    return {
        {label = 'iOSD',   radio = (state.osd_style == 'iosd'), action = function() actions.set_osd_style('iosd') end},
        {label = 'jOSD',   radio = (state.osd_style == 'josd'), action = function() actions.set_osd_style('josd') end},
        {label = 'MPC-HC', radio = (state.osd_style == 'mpc'),  action = function() actions.set_osd_style('mpc') end},
    }
end

local function build_lang_sub(state, mstate, actions)
    return {
        {
            label = MI.t(mstate, 'lang_en'),
            radio = (mstate.mpc_lang == 'en'),
            action = function()
                mstate.mpc_lang = 'en'
                MState.save_ui()
            end,
        },
        {
            label = MI.t(mstate, 'lang_ar'),
            radio = (mstate.mpc_lang == 'ar'),
            action = function()
                mstate.mpc_lang = 'ar'
                MState.save_ui()
            end,
        },
    }
end

local function build_repeat_sub(state, mstate, actions)
    local lf = mp.get_property_native('loop-file')
    local lp = mp.get_property_native('loop-playlist')
    local loop_f = (lf == true or lf == 'inf' or lf == 'yes')
    local loop_p = (lp == true or lp == 'inf' or lp == 'yes')
    local ab_a = mp.get_property_native('ab-loop-a')
    local ab_b = mp.get_property_native('ab-loop-b')
    return {
        {
            label = MI.t(mstate, 'repeat_forever'),
            checked = loop_f,
            action = function() mp.set_property('loop-file', loop_f and 'no' or 'inf') end,
        },
        {
            label = MI.t(mstate, 'repeat_playlist'),
            checked = loop_p,
            action = function() mp.set_property('loop-playlist', loop_p and 'no' or 'inf') end,
        },
        sep(),
        {
            label = MI.t(mstate, 'ab_set_a') .. (type(ab_a) == 'number' and (' (' .. U.format_time(ab_a) .. ')') or ''),
            disabled = state.idle,
            action = function()
                mp.set_property_number('ab-loop-a', mp.get_property_number('time-pos', 0) or 0)
                MA.set_status(mstate, MI.t(mstate, 'msg_ab_set_a'), 1800)
            end,
        },
        {
            label = MI.t(mstate, 'ab_set_b') .. (type(ab_b) == 'number' and (' (' .. U.format_time(ab_b) .. ')') or ''),
            disabled = state.idle,
            action = function()
                mp.set_property_number('ab-loop-b', mp.get_property_number('time-pos', 0) or 0)
                MA.set_status(mstate, MI.t(mstate, 'msg_ab_set_b'), 1800)
            end,
        },
        {
            label = MI.t(mstate, 'ab_reset'),
            disabled = (type(ab_a) ~= 'number' and type(ab_b) ~= 'number'),
            action = function()
                mp.set_property('ab-loop-a', 'no')
                mp.set_property('ab-loop-b', 'no')
                MA.set_status(mstate, MI.t(mstate, 'msg_ab_cleared'), 1800)
            end,
        },
    }
end

local function build_rate_sub(state, mstate, actions)
    local cur = mp.get_property_number('speed', 1.0) or 1.0
    local rates = {0.25, 0.50, 0.75, 0.90, 1.00, 1.10, 1.25, 1.50, 1.75, 2.00, 3.00, 4.00}
    local items = {}
    for _, r in ipairs(rates) do
        items[#items + 1] = {
            label = string.format('%.2f x', r),
            radio = (math.abs(cur - r) < 0.01),
            action = function()
                mp.set_property_number('speed', r)
                MA.set_status(mstate, MI.t(mstate, 'msg_rate') .. ': ' .. string.format('%.2fx', r), 1500)
            end,
        }
    end
    return items
end

local function build_filters_sub(state, mstate, actions)
    local deband = mp.get_property_bool('deband', false)
    local deint = mp.get_property_bool('deinterlace', false)
    local hw = mp.get_property('hwdec', 'no') or 'no'
    local hw_on = (hw ~= 'no' and hw ~= 'false' and hw ~= '')
    local sharp = mp.get_property_number('sharpen', 0) or 0
    return {
        {
            label = MI.t(mstate, 'filter_deband'),
            checked = deband,
            action = function() actions.toggle_deband() end,
        },
        {
            label = MI.t(mstate, 'filter_night'),
            checked = state.night_audio == true,
            action = function() actions.toggle_night_audio() end,
        },
        {
            label = MI.t(mstate, 'filter_deint'),
            checked = deint,
            action = function() mp.set_property_bool('deinterlace', not deint) end,
        },
        {
            label = MI.t(mstate, 'filter_hwdec'),
            checked = hw_on,
            action = function() mp.set_property('hwdec', hw_on and 'no' or 'auto-safe') end,
        },
        sep(),
        {
            label = MI.t(mstate, 'filter_sharp_inc') .. (sharp ~= 0 and string.format(' (%.2f)', sharp) or ''),
            action = function()
                mp.set_property_number('sharpen', U.clamp(-1.0, sharp + 0.2, 5.0))
            end,
        },
        {
            label = MI.t(mstate, 'filter_sharp_dec'),
            action = function()
                mp.set_property_number('sharpen', U.clamp(-1.0, sharp - 0.2, 5.0))
            end,
        },
        {
            label = MI.t(mstate, 'filter_sharp_rst'),
            disabled = math.abs(sharp) < 0.01,
            action = function() mp.set_property_number('sharpen', 0) end,
        },
        sep(),
        {
            label = MI.t(mstate, 'filter_reset_all'),
            action = function() MA.reset_all_filters(mstate, state, actions) end,
        },
    }
end

local function build_shaders_sub(state, mstate, actions)
    local active_list = mp.get_property_native('glsl-shaders') or {}
    local files, sdir = MA.list_installed_shaders(state)
    local items = {
        {
            label = MI.t(mstate, 'clear_shaders'),
            disabled = (#active_list == 0),
            action = function()
                mp.set_property_native('glsl-shaders', {})
                MA.set_status(mstate, MI.t(mstate, 'msg_shaders_clear'), 1800)
            end,
        },
        {
            label = MI.t(mstate, 'install_shader'),
            action = function() MA.open_shader_picker(mstate, state, actions) end,
        },
        sep(),
    }

    if #files == 0 then
        items[#items + 1] = {label = MI.t(mstate, 'no_shaders'), disabled = true}
    else
        for _, fn in ipairs(files) do
            local full = utils.join_path(sdir, fn)
            local is_on = MA.is_shader_active(full)
            items[#items + 1] = {
                label = fn,
                checked = is_on,
                action = function() MA.toggle_shader(full) end,
            }
        end
    end

    -- Include saved custom presets if any exist
    local presets = state.custom_presets or {}
    local pkeys = {}
    for k, _ in pairs(presets) do pkeys[#pkeys + 1] = k end
    if #pkeys > 0 then
        table.sort(pkeys)
        items[#items + 1] = sep()
        for _, k in ipairs(pkeys) do
            items[#items + 1] = {
                label = MI.t(mstate, 'custom_presets') .. ' #' .. tostring(k),
                action = function()
                    actions.apply_custom_preset(k)
                end,
            }
        end
    end
    return items
end

local function format_track_label(t, mstate)
    local parts = {}
    if t.lang and t.lang ~= '' then parts[#parts + 1] = '[' .. t.lang:upper() .. ']' end
    if t.title and t.title ~= '' then
        parts[#parts + 1] = t.title
    elseif t.codec and t.codec ~= '' then
        parts[#parts + 1] = t.codec:upper()
    else
        parts[#parts + 1] = 'Track #' .. tostring(t.id)
    end
    if t.external then parts[#parts + 1] = '(ext)' end
    return table.concat(parts, ' ')
end

local function build_audio_tracks_sub(state, mstate, actions)
    local cur = tostring(mp.get_property_native('aid') or 'no')
    local items = {}
    for _, t in ipairs(state.tracks or {}) do
        if t.type == 'audio' then
            local tid = tostring(t.id)
            local ch = MA.format_channels(t['demux-channel-count'])
            local lbl = format_track_label(t, mstate) .. (ch and (' ' .. ch) or '')
            items[#items + 1] = {
                label = lbl,
                radio = (cur == tid) or (t.selected == true),
                action = function() mp.set_property_native('aid', t.id) end,
            }
        end
    end
    if #items == 0 then
        return {{label = MI.t(mstate, 'no_tracks'), disabled = true}}
    end
    items[#items + 1] = sep()
    items[#items + 1] = {
        label = MI.t(mstate, 'track_off'),
        radio = (cur == 'no' or cur == 'false'),
        action = function() mp.set_property('aid', 'no') end,
    }
    return items
end

local function build_sub_tracks_sub(state, mstate, actions, is_secondary)
    local prop = is_secondary and 'secondary-sid' or 'sid'
    local cur = tostring(mp.get_property_native(prop) or 'no')
    local items = {
        {
            label = MI.t(mstate, 'track_off'),
            radio = (cur == 'no' or cur == 'false' or cur == ''),
            action = function() mp.set_property(prop, 'no') end,
        },
        sep(),
    }
    local count = 0
    for _, t in ipairs(state.tracks or {}) do
        if t.type == 'sub' then
            count = count + 1
            local tid = tostring(t.id)
            items[#items + 1] = {
                label = format_track_label(t, mstate),
                radio = (cur == tid),
                action = function()
                    mp.set_property_native(prop, t.id)
                    if not is_secondary then
                        mp.set_property_bool('sub-visibility', true)
                    end
                end,
            }
        end
    end
    if count == 0 then
        items[#items + 1] = {label = MI.t(mstate, 'no_tracks'), disabled = true}
    end
    if not is_secondary then
        items[#items + 1] = sep()
        items[#items + 1] = {
            label = MI.t(mstate, 'show_raw_names'),
            checked = state.show_raw_names == true,
            action = function()
                if actions.toggle_raw_names then actions.toggle_raw_names() end
            end,
        }
        items[#items + 1] = {
            label = MI.t(mstate, 'load_subtitles'),
            action = function() MA.open_subtitle_picker(mstate, state, actions) end,
        }
    end
    return items
end

local function build_video_tracks_sub(state, mstate, actions)
    local cur = tostring(mp.get_property_native('vid') or 'no')
    local items = {}
    for _, t in ipairs(state.tracks or {}) do
        if t.type == 'video' and not t.albumart and not t.image then
            local tid = tostring(t.id)
            local res = (t['demux-w'] and t['demux-h']) and string.format('%dx%d', t['demux-w'], t['demux-h']) or ''
            local lbl = format_track_label(t, mstate) .. (res ~= '' and (' ' .. res) or '')
            items[#items + 1] = {
                label = lbl,
                radio = (cur == tid) or (t.selected == true),
                action = function() mp.set_property_native('vid', t.id) end,
            }
        end
    end
    local sq = actions.get_stream_qualities and actions.get_stream_qualities() or {}
    if #sq > 0 then
        if #items > 0 then items[#items + 1] = sep() end
        for _, q in ipairs(sq) do
            items[#items + 1] = {
                label = MI.t(mstate, 'stream_quality') .. ': ' .. (q.label or q.id),
                radio = q.active == true,
                action = function() actions.set_stream_quality(q) end,
            }
        end
    end
    if #items == 0 then
        return {{label = MI.t(mstate, 'no_tracks'), disabled = true}}
    end
    return items
end

local function build_volume_sub(state, mstate, actions)
    local vstep = math.max(1, tonumber(mstate.vol_step) or 5)
    return {
        {label = MI.t(mstate, 'vol_up'),   action = function() mp.commandv('no-osd', 'add', 'volume', vstep) end},
        {label = MI.t(mstate, 'vol_down'), action = function() mp.commandv('no-osd', 'add', 'volume', -vstep) end},
        sep(),
        {label = MI.t(mstate, 'vol_mute'), checked = state.mute == true, action = function() mp.command('cycle mute') end},
    }
end

local function build_after_playback_sub(state, mstate, actions)
    local cur = mstate.after_playback or 'nothing'
    local opts = {
        {id = 'nothing',   key = 'after_nothing'},
        {id = 'repeat',    key = 'after_repeat'},
        {id = 'next_file', key = 'after_next_file'},
        {id = 'exit_fs',   key = 'after_exit_fs'},
        {id = 'exit',      key = 'after_exit'},
    }
    local items = {}
    for _, o in ipairs(opts) do
        items[#items + 1] = {
            label = MI.t(mstate, o.key),
            radio = (cur == o.id),
            action = function()
                mstate.after_playback = o.id
                MState.save_ui()
                if actions and actions.set_after_playback and o.id ~= 'next_file' then
                    actions.set_after_playback(o.id, true)
                end
            end,
        }
    end
    return items
end

local function build_chapters_sub(state, mstate, actions)
    local chs = state.chapters or {}
    local cur_t = state.time or 0
    local items = {
        {label = MI.t(mstate, 'prev_chapter'), disabled = (#chs == 0), action = function() mp.commandv('add', 'chapter', -1) end},
        {label = MI.t(mstate, 'next_chapter'), disabled = (#chs == 0), action = function() mp.commandv('add', 'chapter', 1) end},
        sep(),
    }
    if #chs == 0 then
        items[#items + 1] = {label = MI.t(mstate, 'no_chapters'), disabled = true}
    else
        local active_i = 0
        for i, ch in ipairs(chs) do
            if ch.time and cur_t >= ch.time then active_i = i end
        end
        for i, ch in ipairs(chs) do
            local ts = U.format_time(ch.time or 0)
            local lbl = ts .. ' - ' .. ((ch.title and ch.title ~= '') and ch.title or ('Chapter ' .. i))
            items[#items + 1] = {
                label = lbl,
                radio = (i == active_i),
                action = function() mp.commandv('seek', ch.time or 0, 'absolute+exact') end,
            }
        end
    end
    items[#items + 1] = sep()
    items[#items + 1] = {
        label = MI.t(mstate, 'auto_skip_op'),
        checked = state.auto_skip == true,
        action = function() actions.toggle_auto_skip_for_show() end,
    }
    return items
end

-- ============================================================================
-- Top-Level Menu Builders (File, View, Play, Navigate, Favorites, Help, Context)
-- ============================================================================

local function build_file_menu(state, mstate, actions)
    local has_media = not state.idle
    local is_local = has_media and state.file_path and state.file_path ~= '' and not state.file_path:find('://')
    return {
        {
            label = MI.t(mstate, 'quick_open_file'),
            shortcut = 'Ctrl+Q',
            action = function() MA.open_file_picker(mstate, state, actions) end,
        },
        sep(),
        {
            label = MI.t(mstate, 'open_file_url'),
            shortcut = 'Ctrl+O',
            action = function() actions.open_stream_dialog() end,
        },
        {
            label = MI.t(mstate, 'open_directory'),
            action = function() MA.open_directory_picker(mstate, state, actions) end,
        },
        {
            label = MI.t(mstate, 'recent_files'),
            submenu = build_recent_files,
        },
        {
            label = MI.t(mstate, 'stream_history'),
            submenu = build_stream_history_sub,
        },
        {
            label = MI.t(mstate, 'close_file'),
            shortcut = 'Ctrl+C',
            disabled = not has_media,
            action = function() MA.close_file(mstate, state, actions) end,
        },
        sep(),
        {
            label = MI.t(mstate, 'save_copy'),
            disabled = not is_local,
            action = function() MA.save_copy_dialog(mstate, state, actions) end,
        },
        {
            label = MI.t(mstate, 'save_image'),
            shortcut = 'Alt+I',
            disabled = not has_media,
            action = function() MA.save_image_dialog(mstate, state, actions) end,
        },
        {
            label = MI.t(mstate, 'save_image_quick'),
            disabled = not has_media,
            action = function() actions.take_screenshot() end,
        },
        sep(),
        {
            label = MI.t(mstate, 'subtitles'),
            submenu = build_subtitles_file_sub,
        },
        sep(),
        {
            label = MI.t(mstate, 'properties'),
            shortcut = 'Shift+F10',
            disabled = not has_media,
            action = function() open_dialog('properties', state, mstate, actions) end,
        },
        {
            label = MI.t(mstate, 'open_file_location'),
            shortcut = 'Ctrl+Shift+F10',
            disabled = not is_local,
            action = function() MA.open_file_location(mstate, state, actions) end,
        },
        sep(),
        {
            label = MI.t(mstate, 'exit'),
            shortcut = 'Alt+X',
            action = function() mp.command('quit') end,
        },
    }
end

local function build_view_menu(state, mstate, actions)
    local items = {
        {
            label = mstate.show_menu and MI.t(mstate, 'hide_menu') or MI.t(mstate, 'show_menu'),
            shortcut = 'Ctrl+0',
            action = function() mstate.show_menu = not mstate.show_menu; MState.save_ui() end,
        },
        {
            label = MI.t(mstate, 'seek_bar'),
            shortcut = 'Ctrl+1',
            checked = mstate.show_seekbar,
            action = function() mstate.show_seekbar = not mstate.show_seekbar; MState.save_ui() end,
        },
        {
            label = MI.t(mstate, 'controls'),
            shortcut = 'Ctrl+2',
            checked = mstate.show_controls,
            action = function() mstate.show_controls = not mstate.show_controls; MState.save_ui() end,
        },
        {
            label = MI.t(mstate, 'information'),
            shortcut = 'Ctrl+3',
            checked = mstate.show_info,
            action = function() mstate.show_info = not mstate.show_info; MState.save_ui() end,
        },
        {
            label = MI.t(mstate, 'statistics'),
            shortcut = 'Ctrl+4',
            checked = mstate.show_stats,
            action = function() mstate.show_stats = not mstate.show_stats; MState.save_ui() end,
        },
        {
            label = MI.t(mstate, 'status'),
            shortcut = 'Ctrl+5',
            checked = mstate.show_status,
            action = function() mstate.show_status = not mstate.show_status; MState.save_ui() end,
        },
        {
            label = MI.t(mstate, 'playlist'),
            shortcut = 'Ctrl+7',
            checked = mstate.show_playlist,
            action = function()
                mstate.show_playlist = not mstate.show_playlist
                mstate.pl_pinned = mstate.show_playlist
                mstate.pl_hover_vis = mstate.show_playlist
                MState.save_ui()
            end,
        },
        {label = MI.t(mstate, 'presets'), submenu = build_presets_sub},
        sep(),
        {
            label = MI.t(mstate, 'full_screen'),
            shortcut = 'F11',
            checked = state.fullscreen == true,
            action = function() mp.command('cycle fullscreen') end,
        },
        {label = MI.t(mstate, 'zoom'), submenu = build_zoom_sub},
        sep(),
        {label = MI.t(mstate, 'video_frame'), submenu = build_video_frame_sub},
        {label = MI.t(mstate, 'pns_adjust'), submenu = build_pns_sub},
        sep(),
        {label = MI.t(mstate, 'on_top'), submenu = build_ontop_sub},
    }
    if not state.from_find then
        items[#items + 1] = {label = MI.t(mstate, 'hdr_profile'), submenu = build_hdr_profile_sub}
    end
    items[#items + 1] = {label = MI.t(mstate, 'osd_style'), submenu = build_style_sub}
    items[#items + 1] = {label = MI.t(mstate, 'language'), submenu = build_lang_sub}
    items[#items + 1] = sep()
    items[#items + 1] = {
        label = MI.t(mstate, 'options_menu'),
        shortcut = 'O',
        action = function() open_dialog('options', state, mstate, actions) end,
    }
    return items
end

local function build_play_menu(state, mstate, actions)
    local has_media = not state.idle
    local is_playing = has_media and (not state.pause) and (not mstate.stopped)
    return {
        {
            label = MI.t(mstate, 'play_pause'),
            shortcut = 'Space',
            checked = is_playing,
            disabled = not has_media,
            action = function()
                if mstate.stopped then
                    mstate.stopped = false
                    mp.set_property_bool('pause', false)
                else
                    mp.command('cycle pause')
                end
            end,
        },
        {
            label = MI.t(mstate, 'stop'),
            shortcut = '.',
            disabled = not has_media,
            action = function() MA.stop_playback(mstate, state, actions) end,
        },
        {
            label = MI.t(mstate, 'frame_step'),
            shortcut = 'Ctrl+Alt+Right',
            disabled = not has_media,
            action = function() mp.command('frame-step') end,
        },
        {
            label = MI.t(mstate, 'frame_step_back'),
            shortcut = 'Ctrl+Alt+Left',
            disabled = not has_media,
            action = function() mp.command('frame-back-step') end,
        },
        {label = MI.t(mstate, 'repeat_menu'), submenu = build_repeat_sub},
        sep(),
        {label = MI.t(mstate, 'playback_rate'), submenu = build_rate_sub},
        {
            label = MI.t(mstate, 'decrease_rate'),
            shortcut = 'Ctrl+Down',
            action = function() MA.adjust_rate(-math.max(0.01, (tonumber(mstate.speed_step) or 10) / 100.0), mstate, actions) end,
        },
        {
            label = MI.t(mstate, 'increase_rate'),
            shortcut = 'Ctrl+Up',
            action = function() MA.adjust_rate(math.max(0.01, (tonumber(mstate.speed_step) or 10) / 100.0), mstate, actions) end,
        },
        {
            label = MI.t(mstate, 'reset_rate'),
            shortcut = 'Ctrl+R',
            action = function()
                mp.set_property_number('speed', 1.0)
                MA.set_status(mstate, MI.t(mstate, 'msg_rate') .. ': 1.00x', 1500)
            end,
        },
        sep(),
        {label = MI.t(mstate, 'filters'), submenu = build_filters_sub},
        {
            label = MI.t(mstate, 'color_controls'),
            action = function() open_dialog('color_controls', state, mstate, actions) end,
        },
        {label = MI.t(mstate, 'shaders'), submenu = build_shaders_sub},
        sep(),
        {label = MI.t(mstate, 'audio_track'),   submenu = build_audio_tracks_sub},
        {label = MI.t(mstate, 'sub_track'),     submenu = function(s, ms, a) return build_sub_tracks_sub(s, ms, a, false) end},
        {label = MI.t(mstate, 'sec_sub_track'), submenu = function(s, ms, a) return build_sub_tracks_sub(s, ms, a, true) end},
        {label = MI.t(mstate, 'video_track'),   submenu = build_video_tracks_sub},
        sep(),
        {label = MI.t(mstate, 'volume'),         submenu = build_volume_sub},
        {label = MI.t(mstate, 'after_playback'), submenu = build_after_playback_sub},
    }
end

local function build_navigate_menu(state, mstate, actions)
    local has_media = not state.idle
    local has_eps = (not state.is_standalone_video) and (state.episodes ~= nil) and (#state.episodes > 1)
    local cur_i = state.current_ep_index or 0
    local has_prev_ep = has_eps and cur_i > 1
    local has_next_ep = has_eps and cur_i > 0 and cur_i < #state.episodes
    local has_chs = state.chapters and #state.chapters > 0
    return {
        {
            label = MI.t(mstate, 'previous'),
            disabled = not (has_prev_ep or ((not has_eps) and has_chs)),
            action = function()
                if has_prev_ep then actions.navigate_episode(-1)
                elseif (not has_eps) and has_chs then mp.commandv('add', 'chapter', -1) end
            end,
        },
        {
            label = MI.t(mstate, 'next'),
            disabled = not (has_next_ep or ((not has_eps) and has_chs)),
            action = function()
                if has_next_ep then actions.navigate_episode(1)
                elseif (not has_eps) and has_chs then mp.commandv('add', 'chapter', 1) end
            end,
        },
        {
            label = MI.t(mstate, 'go_to'),
            shortcut = 'Ctrl+G',
            disabled = not has_media,
            action = function() open_dialog('goto', state, mstate, actions) end,
        },
        {label = MI.t(mstate, 'chapters'), submenu = build_chapters_sub},
    }
end

local function build_favorites_menu(state, mstate, actions)
    local favs = mstate.favorites or {}
    local items = {
        {
            label = MI.t(mstate, 'add_favorite'),
            disabled = state.idle,
            action = function() open_dialog('add_favorite', state, mstate, actions) end,
        },
        {
            label = MI.t(mstate, 'organize_favorites'),
            action = function() open_dialog('organize_favorites', state, mstate, actions) end,
        },
    }
    if #favs > 0 then
        items[#items + 1] = sep()
        for _, fav in ipairs(favs) do
            local lbl = fav.name or fav.path or ''
            if fav.remember_pos and fav.time and fav.time > 0 then
                lbl = lbl .. '  [' .. U.format_time(fav.time) .. ']'
            end
            items[#items + 1] = {
                label = lbl,
                action = function() MA.play_favorite(fav, mstate, state, actions) end,
            }
        end
    end
    return items
end

local function build_help_menu(state, mstate, actions)
    return {
        {
            label = MI.t(mstate, 'keyboard_shortcuts'),
            action = function()
                state.shortcut_notice = nil
                state.active_popup = 'shortcuts'
                actions.request_render()
            end,
        },
        {
            label = MI.t(mstate, 'display_mpv_stats'),
            action = function() mp.command('script-binding stats/display-stats-toggle') end,
        },
        sep(),
        {
            label = MI.t(mstate, 'about'),
            action = function() open_dialog('about', state, mstate, actions) end,
        },
    }
end

local function build_context_menu(state, mstate, actions)
    local has_media = not state.idle
    local is_playing = has_media and (not state.pause) and (not mstate.stopped)
    return {
        {label = MI.t(mstate, 'menu_file'), submenu = build_file_menu},
        sep(),
        {
            label = MI.t(mstate, 'play_pause'),
            shortcut = 'Space',
            checked = is_playing,
            disabled = not has_media,
            action = function()
                if mstate.stopped then
                    mstate.stopped = false
                    mp.set_property_bool('pause', false)
                else
                    mp.command('cycle pause')
                end
            end,
        },
        {
            label = MI.t(mstate, 'stop'),
            shortcut = '.',
            disabled = not has_media,
            action = function() MA.stop_playback(mstate, state, actions) end,
        },
        {label = MI.t(mstate, 'repeat_menu'), submenu = build_repeat_sub},
        {label = MI.t(mstate, 'playback_rate'), submenu = build_rate_sub},
        sep(),
        {
            label = MI.t(mstate, 'full_screen'),
            shortcut = 'F11',
            checked = state.fullscreen == true,
            action = function() mp.command('cycle fullscreen') end,
        },
        {label = MI.t(mstate, 'zoom'), submenu = build_zoom_sub},
        sep(),
        {label = MI.t(mstate, 'video_frame'), submenu = build_video_frame_sub},
        {label = MI.t(mstate, 'pns_adjust'), submenu = build_pns_sub},
        sep(),
        {label = MI.t(mstate, 'menu_navigate'), submenu = build_navigate_menu},
        {label = MI.t(mstate, 'menu_favorites'), submenu = build_favorites_menu},
        sep(),
        {label = MI.t(mstate, 'filters'), submenu = build_filters_sub},
        {
            label = MI.t(mstate, 'color_controls'),
            action = function() open_dialog('color_controls', state, mstate, actions) end,
        },
        {label = MI.t(mstate, 'shaders'), submenu = build_shaders_sub},
        sep(),
        {label = MI.t(mstate, 'audio_track'),   submenu = build_audio_tracks_sub},
        {label = MI.t(mstate, 'sub_track'),     submenu = function(s, ms, a) return build_sub_tracks_sub(s, ms, a, false) end},
        {label = MI.t(mstate, 'sec_sub_track'), submenu = function(s, ms, a) return build_sub_tracks_sub(s, ms, a, true) end},
        {label = MI.t(mstate, 'video_track'),   submenu = build_video_tracks_sub},
        sep(),
        {label = MI.t(mstate, 'volume'),         submenu = build_volume_sub},
        {label = MI.t(mstate, 'after_playback'), submenu = build_after_playback_sub},
        sep(),
        {label = MI.t(mstate, 'menu_view'), submenu = build_view_menu},
        {
            label = MI.t(mstate, 'properties'),
            shortcut = 'Shift+F10',
            disabled = not has_media,
            action = function() open_dialog('properties', state, mstate, actions) end,
        },
        {
            label = MI.t(mstate, 'options_menu'),
            shortcut = 'O',
            action = function() open_dialog('options', state, mstate, actions) end,
        },
        sep(),
        {
            label = MI.t(mstate, 'exit'),
            shortcut = 'Alt+X',
            action = function() mp.command('quit') end,
        },
    }
end

local TOP_BUILDERS = {
    file      = build_file_menu,
    view      = build_view_menu,
    play      = build_play_menu,
    navigate  = build_navigate_menu,
    favorites = build_favorites_menu,
    help      = build_help_menu,
}

-- Exposed for unit testing & verification
Menus.builders = {
    file      = build_file_menu,
    view      = build_view_menu,
    play      = build_play_menu,
    navigate  = build_navigate_menu,
    favorites = build_favorites_menu,
    help      = build_help_menu,
    context   = build_context_menu,
}

-- ============================================================================
-- Cascading Menu Popup Renderer
-- ============================================================================

local function measure_menu(items, sc, mstate)
    local fs = T.M.menu_font * sc
    local row_h = math.floor(T.M.menu_row_h * sc)
    local sep_h = math.floor(T.M.menu_sep_h * sc)
    local pad_y = math.floor(T.M.menu_pad_y * sc)
    local gutter = math.floor(T.M.menu_gutter_w * sc)
    local arrow_w = math.floor(T.M.menu_arrow_w * sc)
    local pad_r = math.floor(T.M.menu_pad_right * sc)
    local sc_gap = math.floor(T.M.menu_shortcut_gap * sc)

    local max_lbl = 0
    local max_sc = 0
    local has_arrow = false
    local total_h = pad_y * 2

    for _, it in ipairs(items) do
        if it.type == 'sep' then
            total_h = total_h + sep_h
        else
            total_h = total_h + row_h
            local lw = MUI.estimate_text_width(it.label or '', fs, false)
            if lw > max_lbl then max_lbl = lw end
            if it.shortcut and it.shortcut ~= '' then
                local sw = MUI.estimate_text_width(it.shortcut, fs, false)
                if sw > max_sc then max_sc = sw end
            end
            if it.submenu then has_arrow = true end
        end
    end

    local w = gutter + max_lbl
    if max_sc > 0 then w = w + sc_gap + max_sc end
    if has_arrow then w = w + arrow_w else w = w + pad_r end
    w = math.max(math.floor(T.M.menu_min_w * sc), w)
    return w, total_h
end

local function render_menu_level(ass, items, ax, ay, parent_rect, level, state, mstate, actions, align_right_edge, anchor_bottom)
    local sc = T.get_scale(state)
    local rtl = MI.is_rtl(mstate)
    local fs = T.M.menu_font * sc
    local row_h = math.floor(T.M.menu_row_h * sc)
    local sep_h = math.floor(T.M.menu_sep_h * sc)
    local pad_y = math.floor(T.M.menu_pad_y * sc)
    local gutter = math.floor(T.M.menu_gutter_w * sc)
    local arrow_w = math.floor(T.M.menu_arrow_w * sc)
    local pad_r = math.floor(T.M.menu_pad_right * sc)
    local vw, vh = state.width, state.height

    local mw, mh = measure_menu(items, sc, mstate)
    if align_right_edge then
        ax = ax - mw
    end
    if anchor_bottom then
        ay = ay - mh
    end
    -- Clamp horizontally (flip opposite side of parent when overflowing)
    if rtl then
        if ax < 4 then
            if parent_rect then
                ax = math.min(vw - mw - 4, parent_rect.bx - 1)
            else
                ax = 4
            end
        end
        if ax + mw > vw - 4 then
            ax = math.max(4, vw - mw - 4)
        end
    else
        if ax + mw > vw - 4 then
            if parent_rect then
                ax = math.max(4, parent_rect.ax - mw)
            else
                ax = math.max(4, vw - mw - 4)
            end
        end
    end
    -- Clamp vertically
    if ay + mh > vh - 4 then
        ay = math.max(4, vh - mh - 4)
    end
    ax = math.floor(math.max(2, ax))
    ay = math.floor(math.max(2, ay))

    local box_rect = {ax = ax, ay = ay, bx = ax + mw, by = ay + mh}
    mstate.menu_rects[#mstate.menu_rects + 1] = box_rect

    -- Crisp #2C2C2C menu box with 1px #787878 border
    MUI.draw_rect(ass, box_rect.ax, box_rect.ay, box_rect.bx, box_rect.by, {
        color = T.C.menu_bg,
        opacity = 0.99,
        border = 1,
        border_color = T.C.menu_border,
        border_opacity = 1.0,
    })

    local y = ay + pad_y
    local active_sub_idx = mstate.submenu_path[level] and mstate.submenu_path[level].index or nil
    local next_sub_spec = nil
    local in_this_box = U.in_rect(state.mouse_x, state.mouse_y, box_rect)
    if in_this_box and level > 1 then
        cancel_submenu_close()
    end

    for idx, it in ipairs(items) do
        if it.type == 'sep' then
            local sy = y + math.floor(sep_h / 2)
            MUI.draw_line(ass, ax + 6, sy, ax + mw - 6, sy, T.C.menu_sep, 1.0, 1)
            y = y + sep_h
        else
            local r = {ax = ax + 1, ay = y, bx = ax + mw - 1, by = y + row_h}
            local hov = (not it.disabled) and U.in_rect(state.mouse_x, state.mouse_y, r)
            local is_sub_open = (active_sub_idx == idx) and (it.submenu ~= nil)

            if hov then
                if it.submenu then
                    cancel_submenu_close()
                    mstate.submenu_path[level] = {index = idx, rect = r}
                    for d = #mstate.submenu_path, level + 1, -1 do
                        mstate.submenu_path[d] = nil
                    end
                    active_sub_idx = idx
                    is_sub_open = true
                elseif in_this_box and active_sub_idx ~= nil then
                    -- 180ms grace delay so diagonal pointer movement into child submenu stays open
                    if not submenu_close_timer then
                        local lvl_snap = level
                        submenu_close_timer = mp.add_timeout(0.18, function()
                            submenu_close_timer = nil
                            for d = #mstate.submenu_path, lvl_snap, -1 do
                                mstate.submenu_path[d] = nil
                            end
                            actions.request_render()
                        end)
                    end
                end
            end

            if hov or is_sub_open then
                MUI.draw_rect(ass, r.ax, r.ay, r.bx, r.by, {color = T.C.menu_hover, opacity = 1.0})
            end

            local cy = y + math.floor(row_h / 2)
            local txt_color = it.disabled and T.C.text_disabled or ((hov or is_sub_open) and T.C.text_bright or T.C.text)

            -- Gutter check / radio bullet
            local g_cx = rtl and (ax + mw - math.floor(gutter / 2)) or (ax + math.floor(gutter / 2))
            if it.checked then
                MUI.draw_icon(ass, 'check', g_cx, cy, math.floor(11 * sc), txt_color, 1.0)
            elseif it.radio then
                MUI.draw_icon(ass, 'radio_dot', g_cx, cy, math.floor(9 * sc), txt_color, 1.0)
            end

            -- Label
            local lbl_disp = MI.bidi(mstate, it.label or '')
            if rtl then
                local clip_l = ax + (it.submenu and arrow_w or pad_r)
                MUI.draw_text(ass, ax + mw - gutter, cy, 6, U.ass_escape(lbl_disp), {
                    size = fs,
                    color = txt_color,
                    clip = string.format('\\clip(%d,%d,%d,%d)', clip_l, y, ax + mw - gutter + 2, y + row_h),
                })
            else
                local clip_r = ax + mw - (it.submenu and arrow_w or pad_r)
                MUI.draw_text(ass, ax + gutter, cy, 4, U.ass_escape(lbl_disp), {
                    size = fs,
                    color = txt_color,
                    clip = string.format('\\clip(%d,%d,%d,%d)', ax + gutter - 2, y, clip_r, y + row_h),
                })
            end

            -- Shortcut hint
            if it.shortcut and it.shortcut ~= '' then
                MUI.draw_text(ass, rtl and (ax + pad_r) or (ax + mw - pad_r), cy, rtl and 4 or 6, U.ass_escape(it.shortcut), {
                    size = fs * 0.94,
                    color = it.disabled and T.C.text_disabled or T.C.text_muted,
                })
            end

            -- Submenu chevron arrow
            if it.submenu then
                local a_cx = rtl and (ax + math.floor(arrow_w / 2)) or (ax + mw - math.floor(arrow_w / 2))
                MUI.draw_icon(ass, rtl and 'chevron_left' or 'chevron_right', a_cx, cy, math.floor(10 * sc),
                    it.disabled and T.C.text_disabled or T.C.icon, 1.0)
                if is_sub_open then
                    local sub_items = (type(it.submenu) == 'function') and it.submenu(state, mstate, actions) or it.submenu
                    if rtl then
                        next_sub_spec = {items = sub_items, ax = box_rect.ax + 1, ay = r.ay - pad_y, parent = box_rect, align_right = true}
                    else
                        next_sub_spec = {items = sub_items, ax = box_rect.bx - 1, ay = r.ay - pad_y, parent = box_rect, align_right = false}
                    end
                end
            end

            if not it.disabled then
                actions.register_hitbox(r, function()
                    if it.submenu then
                        mstate.submenu_path[level] = {index = idx, rect = r}
                        actions.request_render()
                    elseif it.action then
                        MState.close_menus()
                        it.action()
                        actions.request_render()
                    end
                end)
            end

            y = y + row_h
        end
    end

    if next_sub_spec and next_sub_spec.items and #next_sub_spec.items > 0 then
        render_menu_level(ass, next_sub_spec.items, next_sub_spec.ax, next_sub_spec.ay,
            next_sub_spec.parent, level + 1, state, mstate, actions, next_sub_spec.align_right)
    end
end

function Menus.render(ass, state, mstate, actions)
    mstate.menu_rects = {}
    local rtl = MI.is_rtl(mstate)

    if mstate.open_top_menu then
        local builder = TOP_BUILDERS[mstate.open_top_menu]
        local anchor = mstate.top_menu_anchors[mstate.open_top_menu]
        if builder and anchor then
            local items = builder(state, mstate, actions)
            render_menu_level(ass, items, rtl and anchor.bx or anchor.ax, anchor.by + 1, nil, 1, state, mstate, actions, rtl)
        end
    elseif mstate.ctx_menu then
        local cm = mstate.ctx_menu
        local items
        if cm.kind == 'audio_tracks' then
            items = build_audio_tracks_sub(state, mstate, actions)
        elseif cm.kind == 'sub_tracks' then
            items = build_sub_tracks_sub(state, mstate, actions, false)
            items[#items + 1] = sep()
            items[#items + 1] = {
                label = MI.t(mstate, 'load_subtitles'),
                action = function() MA.open_subtitle_picker(mstate, state, actions) end,
            }
        else
            items = build_context_menu(state, mstate, actions)
        end
        render_menu_level(ass, items, cm.x, cm.y, nil, 1, state, mstate, actions, rtl, cm.anchor_bottom == true)
    end
end

return Menus
