-- Real MPV / Cross-Platform (Linux Wayland + Windows) actions for MPC-HC Dark Theme
local utils = require('mp.utils')
local U = require('lib/utils')
local T = require('mpc/theme')
local MI = require('mpc/i18n')
local MState = require('mpc/state')

local MA = {}

local IS_WINDOWS = (package.config:sub(1, 1) == '\\')
MA.is_windows = IS_WINDOWS

local function set_status(mstate, msg, dur_ms)
    if not mstate then return end
    mstate.status_msg = tostring(msg)
    mstate.status_msg_until = mp.get_time() + ((dur_ms or 2200) / 1000.0)
end

MA.set_status = set_status

local function is_local_file(path)
    if not path or path == '' then return false end
    return path:find('://') == nil
end

local function ps_quote(s)
    return "'" .. tostring(s or ''):gsub("'", "''") .. "'"
end

local function run_ps_async(script, cb)
    mp.command_native_async({
        name = 'subprocess',
        args = {'powershell', '-NoProfile', '-STA', '-Command', script},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    }, cb)
end

function MA.open_file_picker(mstate, state, actions)
    MState.close_menus()
    actions.request_render()
    local function handle_files(files)
        if not files or #files == 0 then return end
        state.active_stream_session = nil
        mstate.stopped = false
        mp.commandv('loadfile', files[1], 'replace')
        for i = 2, #files do
            mp.commandv('loadfile', files[i], 'append')
        end
        mp.set_property_bool('pause', false)
        actions.request_render()
    end

    if IS_WINDOWS then
        local ps = [[
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.OpenFileDialog
$d.Title = 'Open Video'
$d.Multiselect = $true
$d.Filter = 'Videos|*.mkv;*.mp4;*.avi;*.webm;*.mov;*.m4v;*.ts;*.flv;*.wmv|All Files|*.*'
if ($d.ShowDialog() -eq 'OK') { $d.FileNames -join "`n" }
]]
        run_ps_async(ps, function(ok, res)
            if ok and res and res.status == 0 and res.stdout then
                local files = {}
                for line in res.stdout:gmatch('[^\r\n]+') do
                    local f = U.trim(line)
                    if f ~= '' then files[#files + 1] = f end
                end
                handle_files(files)
            end
        end)
        return
    end

    if actions.open_local_file_picker then
        actions.open_local_file_picker()
    end
end

function MA.open_directory_picker(mstate, state, actions)
    MState.close_menus()
    actions.request_render()

    local function load_dir(dir)
        dir = U.trim(dir or '')
        if dir == '' then return end
        local items = utils.readdir(dir, 'files') or {}
        local videos = {}
        for _, f in ipairs(items) do
            if f:sub(1, 1) ~= '.' and U.is_video_file(f) then
                videos[#videos + 1] = f
            end
        end
        U.natsort(videos)
        if #videos == 0 then
            set_status(mstate, MI.t(mstate, 'msg_dir_empty'), 2500)
            actions.request_render()
            return
        end
        state.active_stream_session = nil
        mstate.stopped = false
        mp.commandv('loadfile', utils.join_path(dir, videos[1]), 'replace')
        for i = 2, #videos do
            mp.commandv('loadfile', utils.join_path(dir, videos[i]), 'append')
        end
        mp.set_property_bool('pause', false)
        set_status(mstate, MI.t(mstate, 'msg_dir_loaded') .. ' (' .. tostring(#videos) .. ')', 2200)
        actions.request_render()
    end

    if IS_WINDOWS then
        local ps = [[
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.FolderBrowserDialog
$d.Description = 'Open Directory'
if ($d.ShowDialog() -eq 'OK') { $d.SelectedPath }
]]
        run_ps_async(ps, function(ok, res)
            if ok and res and res.status == 0 and res.stdout then load_dir(res.stdout) end
        end)
        return
    end

    local cmd = [[
        if command -v zenity >/dev/null 2>&1; then
            zenity --file-selection --directory --title="Open Directory"
        elif command -v kdialog >/dev/null 2>&1; then
            kdialog --getexistingdirectory "$HOME"
        elif command -v yad >/dev/null 2>&1; then
            yad --file --directory --title="Open Directory"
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
            set_status(mstate, MI.t(mstate, 'msg_no_picker'), 3000)
            actions.request_render()
            return
        end
        if res.status == 0 and res.stdout then load_dir(res.stdout) end
    end)
end

function MA.open_subtitle_picker(mstate, state, actions, on_picked)
    MState.close_menus()
    actions.request_render()
    local start_dir = (state.sub_dir and state.sub_dir ~= '') and state.sub_dir or ''
    if start_dir == '' and is_local_file(state.file_path) then
        local d = U.split_path(state.file_path)
        if d then start_dir = d end
    end

    local function handle_pick(p)
        p = U.trim(p or '')
        if p == '' then return end
        if on_picked then
            on_picked(p)
            return
        end
        mp.commandv('sub-add', p, 'select')
        if actions.record_stream_ext_sub then
            actions.record_stream_ext_sub(p)
        end
        local _, fn = U.split_path(p)
        set_status(mstate, (fn or p), 2200)
        actions.request_render()
    end

    if IS_WINDOWS then
        local init = (start_dir ~= '') and ('$d.InitialDirectory = ' .. ps_quote(start_dir)) or ''
        local ps = [[
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.OpenFileDialog
$d.Title = 'Load Subtitles'
]] .. init .. [[
$d.Filter = 'Subtitles|*.srt;*.ass;*.ssa;*.vtt;*.sub;*.sup|All Files|*.*'
if ($d.ShowDialog() -eq 'OK') { $d.FileName }
]]
        run_ps_async(ps, function(ok, res)
            if ok and res and res.status == 0 and res.stdout then handle_pick(res.stdout) end
        end)
        return
    end

    local cmd = [[
        START_DIR="$1"
        if command -v zenity >/dev/null 2>&1; then
            if [ -n "$START_DIR" ] && [ -d "$START_DIR" ]; then
                zenity --file-selection --title="Load Subtitles" --filename="$START_DIR/" \
                    --file-filter="Subtitles | *.srt *.ass *.ssa *.vtt *.sub *.sup" \
                    --file-filter="All Files | *"
            else
                zenity --file-selection --title="Load Subtitles" \
                    --file-filter="Subtitles | *.srt *.ass *.ssa *.vtt *.sub *.sup" \
                    --file-filter="All Files | *"
            fi
        elif command -v kdialog >/dev/null 2>&1; then
            kdialog --getopenfilename "${START_DIR:-$HOME}" "Subtitles (*.srt *.ass *.ssa *.vtt *.sub *.sup)"
        elif command -v yad >/dev/null 2>&1; then
            yad --file --title="Load Subtitles" --filename="${START_DIR:-$HOME}/"
        else
            exit 127
        fi
    ]]
    mp.command_native_async({
        name = 'subprocess',
        args = {'sh', '-c', cmd, '_', start_dir},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    }, function(success, res)
        if not success or not res then return end
        if res.status == 127 then
            set_status(mstate, MI.t(mstate, 'msg_no_picker'), 3000)
            actions.request_render()
            return
        end
        if res.status == 0 and res.stdout then handle_pick(res.stdout) end
    end)
end

function MA.browse_folder(mstate, state, actions, start_dir, on_picked)
    local function handle_dir(d)
        d = U.trim(d or '')
        if d ~= '' and on_picked then on_picked(d) end
    end
    if IS_WINDOWS then
        local sel = (start_dir and start_dir ~= '') and ('$d.SelectedPath = ' .. ps_quote(start_dir)) or ''
        local ps = [[
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.FolderBrowserDialog
]] .. sel .. [[
if ($d.ShowDialog() -eq 'OK') { $d.SelectedPath }
]]
        run_ps_async(ps, function(ok, res)
            if ok and res and res.status == 0 and res.stdout then handle_dir(res.stdout) end
        end)
        return
    end
    local cmd = [[
        START_DIR="$1"
        if command -v zenity >/dev/null 2>&1; then
            if [ -n "$START_DIR" ] && [ -d "$START_DIR" ]; then
                zenity --file-selection --directory --filename="$START_DIR/"
            else
                zenity --file-selection --directory
            fi
        elif command -v kdialog >/dev/null 2>&1; then
            kdialog --getexistingdirectory "${START_DIR:-$HOME}"
        elif command -v yad >/dev/null 2>&1; then
            yad --file --directory --filename="${START_DIR:-$HOME}/"
        else
            exit 127
        fi
    ]]
    mp.command_native_async({
        name = 'subprocess',
        args = {'sh', '-c', cmd, '_', start_dir or ''},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    }, function(ok, res)
        if not ok or not res then return end
        if res.status == 127 then
            set_status(mstate, MI.t(mstate, 'msg_no_picker'), 3000)
            actions.request_render()
            return
        end
        if res.status == 0 and res.stdout then handle_dir(res.stdout) end
    end)
end

function MA.open_shader_picker(mstate, state, actions, on_installed)
    if not on_installed then MState.close_menus() end
    actions.request_render()
    local start_dir = U.get_shaders_dir(state.shaders_dir) or ''

    local function handle_pick(src)
        src = U.trim(src or '')
        if src == '' then return end
        local dst, fname = U.install_shader_file(src, state.shaders_dir)
        if dst then
            mp.commandv('change-list', 'glsl-shaders', 'append', dst)
            set_status(mstate, MI.t(mstate, 'msg_shader_added') .. ': ' .. tostring(fname), 2400)
            if on_installed then on_installed(dst, fname) end
            actions.request_render()
        end
    end

    if IS_WINDOWS then
        local init = (start_dir ~= '') and ('$d.InitialDirectory = ' .. ps_quote(start_dir)) or ''
        local ps = [[
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.OpenFileDialog
$d.Title = 'Install GLSL Shader'
]] .. init .. [[
$d.Filter = 'GLSL Shaders|*.glsl;*.hook|All Files|*.*'
if ($d.ShowDialog() -eq 'OK') { $d.FileName }
]]
        run_ps_async(ps, function(ok, res)
            if ok and res and res.status == 0 and res.stdout then handle_pick(res.stdout) end
        end)
        return
    end

    local cmd = [[
        START_DIR="$1"
        if command -v zenity >/dev/null 2>&1; then
            if [ -n "$START_DIR" ] && [ -d "$START_DIR" ]; then
                zenity --file-selection --title="Install GLSL Shader" --filename="$START_DIR/" \
                    --file-filter="GLSL Shaders | *.glsl *.hook" \
                    --file-filter="All Files | *"
            else
                zenity --file-selection --title="Install GLSL Shader" \
                    --file-filter="GLSL Shaders | *.glsl *.hook" \
                    --file-filter="All Files | *"
            fi
        elif command -v kdialog >/dev/null 2>&1; then
            kdialog --getopenfilename "${START_DIR:-$HOME}" "Shaders (*.glsl *.hook)"
        elif command -v yad >/dev/null 2>&1; then
            yad --file --title="Install GLSL Shader"
        else
            exit 127
        fi
    ]]
    mp.command_native_async({
        name = 'subprocess',
        args = {'sh', '-c', cmd, '_', start_dir},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    }, function(success, res)
        if not success or not res then return end
        if res.status == 127 then
            set_status(mstate, MI.t(mstate, 'msg_no_picker'), 3000)
            actions.request_render()
            return
        end
        if res.status == 0 and res.stdout then handle_pick(res.stdout) end
    end)
end

function MA.save_copy_dialog(mstate, state, actions)
    MState.close_menus()
    local src = state.file_path or mp.get_property('path') or ''
    if not is_local_file(src) then
        set_status(mstate, MI.t(mstate, 'msg_no_local_file'), 2400)
        actions.request_render()
        return
    end
    local dir, fname = U.split_path(src)
    local suggested = utils.join_path(dir or os.getenv('HOME') or os.getenv('USERPROFILE') or '.', fname or 'copy.mkv')

    local function do_copy(dst)
        dst = U.trim(dst or '')
        if dst == '' or dst == src then return end
        set_status(mstate, MI.t(mstate, 'msg_saving_copy'), 10000)
        actions.request_render()
        if IS_WINDOWS then
            local ps = 'Copy-Item -LiteralPath ' .. ps_quote(src) .. ' -Destination ' .. ps_quote(dst) .. ' -Force'
            run_ps_async(ps, function(ok2, res2)
                set_status(mstate, (ok2 and res2 and res2.status == 0) and MI.t(mstate, 'msg_copy_saved') or MI.t(mstate, 'msg_copy_failed'), 2400)
                actions.request_render()
            end)
        else
            mp.command_native_async({
                name = 'subprocess',
                args = {'cp', '--', src, dst},
                capture_stdout = true,
                capture_stderr = true,
                playback_only = false,
            }, function(ok2, res2)
                set_status(mstate, (ok2 and res2 and res2.status == 0) and MI.t(mstate, 'msg_copy_saved') or MI.t(mstate, 'msg_copy_failed'), 2400)
                actions.request_render()
            end)
        end
    end

    if IS_WINDOWS then
        local ps = [[
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.SaveFileDialog
$d.Title = 'Save a Copy'
$d.FileName = ]] .. ps_quote(suggested) .. [[
if ($d.ShowDialog() -eq 'OK') { $d.FileName }
]]
        run_ps_async(ps, function(ok, res)
            if ok and res and res.status == 0 and res.stdout then do_copy(res.stdout) end
        end)
        return
    end

    local cmd = [[
        SUG="$1"
        if command -v zenity >/dev/null 2>&1; then
            zenity --file-selection --save --confirm-overwrite --title="Save a Copy" --filename="$SUG"
        elif command -v kdialog >/dev/null 2>&1; then
            kdialog --getsavefilename "$SUG"
        elif command -v yad >/dev/null 2>&1; then
            yad --file --save --confirm-overwrite --title="Save a Copy" --filename="$SUG"
        else
            exit 127
        fi
    ]]
    mp.command_native_async({
        name = 'subprocess',
        args = {'sh', '-c', cmd, '_', suggested},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    }, function(success, res)
        if not success or not res then return end
        if res.status == 127 then
            set_status(mstate, MI.t(mstate, 'msg_no_picker'), 3000)
            actions.request_render()
            return
        end
        if res.status == 0 and res.stdout then do_copy(res.stdout) end
    end)
end

function MA.save_image_dialog(mstate, state, actions)
    MState.close_menus()
    if state.idle then return end
    local fmt = (state.ss_format or 'png'):lower()
    local base_dir = (state.ss_dir and state.ss_dir ~= '') and state.ss_dir or (os.getenv('HOME') or os.getenv('USERPROFILE') or '.')
    local raw_name = state.media_title or 'snapshot'
    if is_local_file(state.file_path) then
        local _, fn = U.split_path(state.file_path)
        if fn and fn ~= '' then raw_name = fn:gsub('%.[^%.]+$', '') end
    end
    raw_name = raw_name:gsub('[/%\\:*?"<>|]', '_')
    local suggested = utils.join_path(base_dir, raw_name .. '_' .. os.date('%Y%m%d_%H%M%S') .. '.' .. fmt)

    local function do_save(dst)
        dst = U.trim(dst or '')
        if dst ~= '' then
            if actions.apply_screenshot_opts then actions.apply_screenshot_opts() end
            mp.commandv('screenshot-to-file', dst, state.ss_mode or 'subtitles')
            set_status(mstate, MI.t(mstate, 'msg_image_saved'), 2400)
            actions.request_render()
        end
    end

    if IS_WINDOWS then
        local ps = [[
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.SaveFileDialog
$d.Title = 'Save Image'
$d.FileName = ]] .. ps_quote(suggested) .. [[
if ($d.ShowDialog() -eq 'OK') { $d.FileName }
]]
        run_ps_async(ps, function(ok, res)
            if ok and res and res.status == 0 and res.stdout then do_save(res.stdout) end
        end)
        return
    end

    local cmd = [[
        SUG="$1"
        if command -v zenity >/dev/null 2>&1; then
            zenity --file-selection --save --confirm-overwrite --title="Save Image" --filename="$SUG"
        elif command -v kdialog >/dev/null 2>&1; then
            kdialog --getsavefilename "$SUG"
        elif command -v yad >/dev/null 2>&1; then
            yad --file --save --confirm-overwrite --title="Save Image" --filename="$SUG"
        else
            exit 127
        fi
    ]]
    mp.command_native_async({
        name = 'subprocess',
        args = {'sh', '-c', cmd, '_', suggested},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    }, function(success, res)
        if not success or not res then return end
        if res.status == 127 then
            set_status(mstate, MI.t(mstate, 'msg_no_picker'), 3000)
            actions.request_render()
            return
        end
        if res.status == 0 and res.stdout then do_save(res.stdout) end
    end)
end

function MA.export_settings_dialog(mstate, state, actions)
    local src = MState.get_ui_state_path()
    if not src then return end
    local suggested = utils.join_path(os.getenv('HOME') or os.getenv('USERPROFILE') or '.', 'mpc_ui_state_backup.json')

    local function do_export(dst)
        dst = U.trim(dst or '')
        if dst == '' then return end
        if IS_WINDOWS then
            run_ps_async('Copy-Item -LiteralPath ' .. ps_quote(src) .. ' -Destination ' .. ps_quote(dst) .. ' -Force', function(ok, res)
                set_status(mstate, (ok and res and res.status == 0) and MI.t(mstate, 'opt_msg_exported') or MI.t(mstate, 'msg_copy_failed'), 2400)
                actions.request_render()
            end)
        else
            mp.command_native_async({
                name = 'subprocess',
                args = {'cp', '--', src, dst},
                capture_stdout = true,
                capture_stderr = true,
                playback_only = false,
            }, function(ok, res)
                set_status(mstate, (ok and res and res.status == 0) and MI.t(mstate, 'opt_msg_exported') or MI.t(mstate, 'msg_copy_failed'), 2400)
                actions.request_render()
            end)
        end
    end

    if IS_WINDOWS then
        local ps = [[
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.SaveFileDialog
$d.Title = 'Export Settings'
$d.FileName = ]] .. ps_quote(suggested) .. [[
if ($d.ShowDialog() -eq 'OK') { $d.FileName }
]]
        run_ps_async(ps, function(ok, res)
            if ok and res and res.status == 0 and res.stdout then do_export(res.stdout) end
        end)
        return
    end

    local cmd = [[
        SUG="$1"
        if command -v zenity >/dev/null 2>&1; then
            zenity --file-selection --save --confirm-overwrite --title="Export Settings" --filename="$SUG"
        elif command -v kdialog >/dev/null 2>&1; then
            kdialog --getsavefilename "$SUG"
        elif command -v yad >/dev/null 2>&1; then
            yad --file --save --confirm-overwrite --title="Export Settings" --filename="$SUG"
        else
            exit 127
        fi
    ]]
    mp.command_native_async({
        name = 'subprocess',
        args = {'sh', '-c', cmd, '_', suggested},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    }, function(ok, res)
        if not ok or not res then return end
        if res.status == 127 then
            set_status(mstate, MI.t(mstate, 'msg_no_picker'), 3000)
            actions.request_render()
            return
        end
        if res.status == 0 and res.stdout then do_export(res.stdout) end
    end)
end

function MA.open_file_location(mstate, state, actions)
    MState.close_menus()
    local p = state.file_path or mp.get_property('path') or ''
    if not is_local_file(p) then
        set_status(mstate, MI.t(mstate, 'msg_no_local_file'), 2400)
        actions.request_render()
        return
    end
    if IS_WINDOWS then
        mp.command_native_async({
            name = 'subprocess',
            args = {'explorer.exe', '/select,' .. p:gsub('/', '\\')},
            detach = true,
            playback_only = false,
        }, function() end)
        return
    end
    local dir = U.split_path(p) or ''
    local cmd = [[
        FILE="$1"
        DIR="$2"
        if command -v gdbus >/dev/null 2>&1; then
            URI="file://$(python3 -c 'import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1]))' "$FILE" 2>/dev/null)"
            if [ -n "$URI" ] && gdbus call --session --dest org.freedesktop.FileManager1 \
                --object-path /org/freedesktop/FileManager1 \
                --method org.freedesktop.FileManager1.ShowItems "['$URI']" "" >/dev/null 2>&1; then
                exit 0
            fi
        fi
        if [ -n "$DIR" ] && command -v xdg-open >/dev/null 2>&1; then
            xdg-open "$DIR" >/dev/null 2>&1 &
            exit 0
        fi
        exit 1
    ]]
    mp.command_native_async({
        name = 'subprocess',
        args = {'sh', '-c', cmd, '_', p, dir},
        playback_only = false,
        capture_stdout = true,
        capture_stderr = true,
    }, function() end)
end

function MA.copy_to_clipboard(text, mstate, actions)
    if not text or text == '' then return end
    if IS_WINDOWS then
        run_ps_async('Set-Clipboard -Value ' .. ps_quote(text), function(ok, res)
            if ok and res and res.status == 0 then
                set_status(mstate, MI.t(mstate, 'dlg_copied'), 2000)
                actions.request_render()
            end
        end)
        return
    end
    local cmd = [[
        if command -v wl-copy >/dev/null 2>&1; then
            printf '%s' "$1" | wl-copy
        else
            exit 127
        fi
    ]]
    mp.command_native_async({
        name = 'subprocess',
        args = {'sh', '-c', cmd, '_', tostring(text)},
        playback_only = false,
        capture_stdout = true,
        capture_stderr = true,
    }, function(ok, res)
        if ok and res and res.status == 0 then
            set_status(mstate, MI.t(mstate, 'dlg_copied'), 2000)
            actions.request_render()
        end
    end)
end

function MA.get_clipboard_text(fallback_fn)
    if IS_WINDOWS then
        local res = mp.command_native({
            name = 'subprocess',
            args = {'powershell', '-NoProfile', '-Command', 'Get-Clipboard -Raw'},
            capture_stdout = true,
            capture_stderr = true,
            playback_only = false,
        })
        if res and res.status == 0 and res.stdout then
            return U.trim(res.stdout)
        end
        return nil
    end
    local res = mp.command_native({
        name = 'subprocess',
        args = {'wl-paste', '--no-newline'},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    })
    if res and res.status == 0 and res.stdout then
        return U.trim(res.stdout)
    end
    if fallback_fn then return fallback_fn() end
    return nil
end

function MA.stop_playback(mstate, state, actions)
    if state.idle then return end
    mp.set_property_bool('pause', true)
    mp.commandv('seek', 0, 'absolute+exact')
    mstate.stopped = true
    set_status(mstate, MI.t(mstate, 'status_stopped'), 2200)
    actions.request_render()
end

function MA.close_file(mstate, state, actions)
    mstate.stopped = false
    mp.command('stop')
    set_status(mstate, MI.t(mstate, 'msg_closed'), 1800)
    actions.request_render()
end

function MA.apply_ontop_mode(mstate)
    local mode = mstate.ontop_mode or 'never'
    if mode == 'always' then
        mp.set_property_bool('ontop', true)
    elseif mode == 'while_playing' then
        local paused = mp.get_property_bool('pause', false)
        local idle = mp.get_property_bool('idle-active', false)
        mp.set_property_bool('ontop', (not paused) and (not idle))
    else
        mp.set_property_bool('ontop', false)
    end
end

function MA.apply_title_mode(mstate)
    local tm = mstate.title_mode or 'filename'
    if tm == 'full_path' then
        mp.set_property('title', mstate.replace_filename_title and '${media-title}' or '${path}')
    elseif tm == 'none' then
        mp.set_property('title', 'MPC-HC')
    else
        mp.set_property('title', mstate.replace_filename_title and '${media-title}' or '${filename}')
    end
end

function MA.apply_audio_balance(balance)
    local b = U.clamp(-100, tonumber(balance) or 0, 100)
    mp.commandv('af', 'remove', '@mpc_balance')
    if b ~= 0 then
        local l_gain = (b > 0) and (1.0 - b / 100.0) or 1.0
        local r_gain = (b < 0) and (1.0 + b / 100.0) or 1.0
        local flt = string.format('@mpc_balance:lavfi=[pan=stereo|c0=%.2f*c0|c1=%.2f*c1]', l_gain, r_gain)
        mp.commandv('af', 'add', flt)
    end
end

function MA.apply_all_settings(mstate, state, apply_session_flags)
    T.apply_accent(mstate.accent_color or 'blue')
    if apply_session_flags then
        mp.set_property_bool('save-position-on-quit', mstate.remember_pos ~= false)
        mp.set_property('audio-display', (mstate.cover_art ~= false) and 'embedded-first' or 'no')
        mp.set_property('keep-open', (mstate.keep_open ~= false) and 'yes' or 'no')
    end
    MA.apply_title_mode(mstate)
    MA.apply_audio_balance(mstate.audio_balance or 0)
    MA.apply_ontop_mode(mstate)
end

function MA.get_video_frame_mode()
    local keep_aspect = mp.get_property_bool('keepaspect', true)
    local keep_win = mp.get_property_bool('keepaspect-window', true)
    local panscan = mp.get_property_number('panscan', 0) or 0
    local zoom = mp.get_property_number('video-zoom', 0) or 0
    local unscaled = mp.get_property('video-unscaled', 'no')
    if not keep_aspect then return 'stretch' end
    if panscan >= 0.99 then return 'outside' end
    if math.abs(zoom - 0.5) < 0.03 then return 'zoom1' end
    if math.abs(zoom - 1.0) < 0.03 then return 'zoom2' end
    if unscaled == 'downscale-big' then return 'normal' end
    if math.abs(zoom) < 0.02 and panscan < 0.02 and keep_win then return 'inside' end
    return 'inside'
end

function MA.set_video_frame_mode(mode)
    if mode == 'half' then
        mp.set_property_bool('keepaspect', true)
        mp.set_property_number('panscan', 0)
        mp.set_property('video-unscaled', 'no')
        mp.set_property_number('video-zoom', 0)
        mp.set_property_number('window-scale', 0.5)
    elseif mode == 'normal' then
        mp.set_property_bool('keepaspect', true)
        mp.set_property_number('panscan', 0)
        mp.set_property('video-unscaled', 'no')
        mp.set_property_number('video-zoom', 0)
        mp.set_property_number('window-scale', 1.0)
    elseif mode == 'double' then
        mp.set_property_bool('keepaspect', true)
        mp.set_property_number('panscan', 0)
        mp.set_property('video-unscaled', 'no')
        mp.set_property_number('video-zoom', 0)
        mp.set_property_number('window-scale', 2.0)
    elseif mode == 'stretch' then
        mp.set_property_bool('keepaspect', false)
        mp.set_property_number('panscan', 0)
        mp.set_property('video-unscaled', 'no')
        mp.set_property_number('video-zoom', 0)
    elseif mode == 'inside' then
        mp.set_property_bool('keepaspect', true)
        mp.set_property_number('panscan', 0)
        mp.set_property('video-unscaled', 'no')
        mp.set_property_number('video-zoom', 0)
    elseif mode == 'zoom1' then
        mp.set_property_bool('keepaspect', true)
        mp.set_property_number('panscan', 0)
        mp.set_property('video-unscaled', 'no')
        mp.set_property_number('video-zoom', 0.5)
    elseif mode == 'zoom2' then
        mp.set_property_bool('keepaspect', true)
        mp.set_property_number('panscan', 0)
        mp.set_property('video-unscaled', 'no')
        mp.set_property_number('video-zoom', 1.0)
    elseif mode == 'outside' then
        mp.set_property_bool('keepaspect', true)
        mp.set_property('video-unscaled', 'no')
        mp.set_property_number('video-zoom', 0)
        mp.set_property_number('panscan', 1.0)
    end
end

function MA.reset_all_filters(mstate, state, actions)
    mp.set_property_bool('deband', false)
    mp.set_property_bool('deinterlace', false)
    mp.set_property_number('sharpen', 0)
    mp.set_property_native('glsl-shaders', {})
    if state.night_audio then
        state.night_audio = false
        mp.commandv('af', 'remove', '@night')
    end
    state.deband = false
    set_status(mstate, MI.t(mstate, 'msg_filters_reset'), 2000)
    actions.request_render()
end

function MA.adjust_rate(delta, mstate, actions)
    local cur = mp.get_property_number('speed', 1.0) or 1.0
    local nxt = U.clamp(0.25, math.floor((cur + delta) * 100 + 0.5) / 100, 4.0)
    mp.set_property_number('speed', nxt)
    set_status(mstate, MI.t(mstate, 'msg_rate') .. ': ' .. string.format('%.2fx', nxt), 1500)
    actions.request_render()
end

function MA.parse_time_string(str)
    if not str then return nil end
    local s = U.trim(str)
    if s == '' then return nil end
    local h, m, sec = s:match('^(%d+):(%d+):(%d+%.?%d*)$')
    if h then
        return tonumber(h) * 3600 + tonumber(m) * 60 + tonumber(sec)
    end
    m, sec = s:match('^(%d+):(%d+%.?%d*)$')
    if m then
        return tonumber(m) * 60 + tonumber(sec)
    end
    local num = tonumber(s)
    if num and num >= 0 then
        return num
    end
    return nil
end

function MA.play_favorite(fav, mstate, state, actions)
    if not fav or not fav.path or fav.path == '' then return end
    mstate.pending_favorite = {
        path         = fav.path,
        time         = fav.time,
        remember_pos = fav.remember_pos == true,
        ab_a         = fav.ab_a,
        ab_b         = fav.ab_b,
        remember_ab  = fav.remember_ab == true,
    }
    mstate.stopped = false
    mp.commandv('loadfile', fav.path, 'replace')
    mp.set_property_bool('pause', false)
    actions.request_render()
end

function MA.apply_pending_favorite(mstate)
    local pf = mstate.pending_favorite
    if not pf then return end
    mstate.pending_favorite = nil
    mp.add_timeout(0.25, function()
        if pf.remember_pos and pf.time and pf.time > 0 then
            mp.commandv('seek', pf.time, 'absolute+exact')
        end
        if pf.remember_ab then
            if type(pf.ab_a) == 'number' then mp.set_property_number('ab-loop-a', pf.ab_a) end
            if type(pf.ab_b) == 'number' then mp.set_property_number('ab-loop-b', pf.ab_b) end
        end
    end)
end

function MA.list_installed_shaders(state)
    local sdir = U.get_shaders_dir(state.shaders_dir)
    if not sdir then return {}, sdir end
    local _, files = U.list_shader_files(sdir)
    return files or {}, sdir
end

function MA.is_shader_active(full_path)
    local list = mp.get_property_native('glsl-shaders') or {}
    for _, p in ipairs(list) do
        if p == full_path then return true end
    end
    return false
end

function MA.toggle_shader(full_path)
    if MA.is_shader_active(full_path) then
        mp.commandv('change-list', 'glsl-shaders', 'remove', full_path)
    else
        mp.commandv('change-list', 'glsl-shaders', 'append', full_path)
    end
end

function MA.format_bytes(bytes)
    if not bytes or bytes <= 0 then return '0 B' end
    if bytes >= 1024 * 1024 * 1024 then
        return string.format('%.2f GB (%s bytes)', bytes / (1024 * 1024 * 1024), tostring(bytes))
    elseif bytes >= 1024 * 1024 then
        return string.format('%.0f MB (%s bytes)', bytes / (1024 * 1024), tostring(bytes))
    elseif bytes >= 1024 then
        return string.format('%.1f KB (%s bytes)', bytes / 1024, tostring(bytes))
    end
    return tostring(bytes) .. ' bytes'
end

function MA.normalize_vcodec(vc)
    local s = (vc or ''):lower()
    if s:find('hevc') or s:find('h265') or s:find('hvc1') then return 'HEVC'
    elseif s:find('h264') or s:find('avc') then return 'H.264'
    elseif s:find('av1') or s:find('av01') then return 'AV1'
    elseif s:find('vp9') then return 'VP9'
    elseif s:find('vp8') then return 'VP8'
    elseif s:find('mpeg2') then return 'MPEG2'
    elseif s:find('mpeg4') then return 'MPEG4'
    elseif s ~= '' then return s:upper()
    end
    return nil
end

function MA.format_channels(ch)
    if not ch or ch <= 0 then return nil end
    if ch == 1 then return '1.0'
    elseif ch == 2 then return '2.0'
    elseif ch == 6 then return '5.1'
    elseif ch == 8 then return '7.1'
    end
    return tostring(ch) .. 'ch'
end

function MA.build_mediainfo_text(state)
    local lines = {}
    local p = state.file_path or mp.get_property('path') or ''
    local title = state.media_title or ''
    if title ~= '' then lines[#lines + 1] = 'Title: ' .. title end
    if p ~= '' then lines[#lines + 1] = 'Path: ' .. p end
    local fmt = mp.get_property('file-format') or ''
    if fmt ~= '' then lines[#lines + 1] = 'Format: ' .. fmt end
    local fsz = mp.get_property_number('file-size', 0) or 0
    if fsz > 0 then lines[#lines + 1] = 'File size: ' .. MA.format_bytes(fsz) end
    if state.duration and state.duration > 0 then
        lines[#lines + 1] = 'Duration: ' .. U.format_time(state.duration)
    end
    local vp = mp.get_property_native('video-params')
    local vc = MA.normalize_vcodec(mp.get_property('video-codec')) or (mp.get_property('video-codec') or '')
    local fps = mp.get_property_number('container-fps', 0) or 0
    local vbr = mp.get_property_number('video-bitrate', 0) or 0
    local hw = mp.get_property('hwdec-current') or 'no'
    if vp and vp.w and vp.h then
        lines[#lines + 1] = string.format(
            'Video: %s %dx%d %.3f fps (%s) [hwdec=%s%s]',
            vc, vp.w, vp.h, fps, tostring(vp.pixelformat or '?'), hw,
            vbr > 0 and string.format(', %d kbps', math.floor(vbr / 1000)) or ''
        )
    end
    if vp and vp.gamma and (vp.gamma == 'pq' or vp.gamma == 'hlg') then
        lines[#lines + 1] = string.format('Color: %s / %s (HDR)', tostring(vp.primaries or '?'), tostring(vp.gamma))
    elseif vp and vp.primaries then
        lines[#lines + 1] = string.format('Color: %s / %s (SDR)', tostring(vp.primaries), tostring(vp.gamma or '?'))
    end
    local ac = (mp.get_property('audio-codec-name') or ''):upper()
    local ap = mp.get_property_native('audio-params')
    local abr = mp.get_property_number('audio-bitrate', 0) or 0
    if ac ~= '' then
        lines[#lines + 1] = string.format(
            'Audio: %s %s %sHz%s',
            ac,
            ap and (MA.format_channels(ap['channel-count']) or '') or '',
            ap and tostring(ap.samplerate or '?') or '?',
            abr > 0 and string.format(' (%d kbps)', math.floor(abr / 1000)) or ''
        )
    end
    for _, t in ipairs(state.tracks or {}) do
        if t.type == 'sub' then
            lines[#lines + 1] = string.format(
                'Subtitle #%s: %s [%s]%s%s',
                tostring(t.id), tostring(t.title or t.codec or 'sub'),
                tostring(t.lang or 'und'),
                t.selected and ' (active)' or '',
                t.external and ' [external]' or ''
            )
        end
    end
    local net = mp.get_property_bool('demuxer-via-network', false)
    lines[#lines + 1] = 'Network stream: ' .. (net and 'yes' or 'no')
    return table.concat(lines, '\n')
end

-- ============================================================================
-- Custom Idle Logo / Backdrop Image Picker & BGRA Cache Builder
-- ============================================================================
function MA.browse_image_file(mstate, state, actions, start_path, on_picked)
    local start_dir = ''
    if start_path and start_path ~= '' then
        local info = utils.file_info(start_path)
        if info and info.is_dir then
            start_dir = start_path
        else
            local d = utils.split_path(start_path)
            if d and d ~= '' then start_dir = d end
        end
    end

    local function handle_pick(p)
        p = U.trim(p or '')
        if p ~= '' and on_picked then
            on_picked(p)
        end
    end

    if IS_WINDOWS then
        local init = (start_dir ~= '') and ('$d.InitialDirectory = ' .. ps_quote(start_dir)) or ''
        local ps = [[
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.OpenFileDialog
$d.Title = 'Select Logo / Backdrop Image'
]] .. init .. [[
$d.Filter = 'Images|*.png;*.jpg;*.jpeg;*.webp;*.bmp;*.gif;*.avif;*.jxl;*.svg|All Files|*.*'
if ($d.ShowDialog() -eq 'OK') { $d.FileName }
]]
        run_ps_async(ps, function(ok, res)
            if ok and res and res.status == 0 and res.stdout then handle_pick(res.stdout) end
        end)
        return
    end

    local cmd = [[
        START_DIR="$1"
        if command -v zenity >/dev/null 2>&1; then
            if [ -n "$START_DIR" ] && [ -d "$START_DIR" ]; then
                zenity --file-selection --title="Select Logo / Backdrop Image" --filename="$START_DIR/" \
                    --file-filter="Images | *.png *.jpg *.jpeg *.webp *.bmp *.gif *.avif *.jxl *.svg" \
                    --file-filter="All Files | *"
            else
                zenity --file-selection --title="Select Logo / Backdrop Image" \
                    --file-filter="Images | *.png *.jpg *.jpeg *.webp *.bmp *.gif *.avif *.jxl *.svg" \
                    --file-filter="All Files | *"
            fi
        elif command -v kdialog >/dev/null 2>&1; then
            kdialog --getopenfilename "${START_DIR:-$HOME}" "Images (*.png *.jpg *.jpeg *.webp *.bmp *.gif *.avif *.jxl *.svg)"
        elif command -v yad >/dev/null 2>&1; then
            yad --file --title="Select Logo / Backdrop Image" --filename="${START_DIR:-$HOME}/"
        else
            exit 127
        fi
    ]]
    mp.command_native_async({
        name = 'subprocess',
        args = {'sh', '-c', cmd, '_', start_dir},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    }, function(success, res)
        if not success or not res then return end
        if res.status == 127 then
            set_status(mstate, MI.t(mstate, 'msg_no_picker'), 3000)
            actions.request_render()
            return
        end
        if res.status == 0 and res.stdout then handle_pick(res.stdout) end
    end)
end

local function logo_cache_dir()
    if IS_WINDOWS then
        local base = os.getenv('LOCALAPPDATA') or os.getenv('TEMP') or '.'
        return base .. '\\mpv_mpc_logo'
    end
    local xdg = os.getenv('XDG_CACHE_HOME')
    if xdg and xdg ~= '' then return xdg .. '/mpv_mpc_logo' end
    local home = os.getenv('HOME') or os.getenv('TEMP') or '/tmp'
    return home .. '/.cache/mpv_mpc_logo'
end

local function compute_logo_dims(src_w, src_h, max_w, max_h)
    src_w = math.max(2, tonumber(src_w) or 0)
    src_h = math.max(2, tonumber(src_h) or 0)
    local scale = math.min(1.0, max_w / src_w, max_h / src_h)
    local bw = math.floor(src_w * scale)
    local bh = math.floor(src_h * scale)
    bw = math.max(2, bw - (bw % 2))
    bh = math.max(2, bh - (bh % 2))
    return bw, bh
end
MA._compute_logo_dims = compute_logo_dims

function MA.prepare_logo_image(src_path, mstate, actions)
    if not src_path or src_path == '' then return nil end
    local finfo = utils.file_info(src_path)
    if not finfo or finfo.is_dir then
        mstate.logo_cache = {src = src_path, mtime = -1, loading = false, failed = true}
        return mstate.logo_cache
    end

    local mtime = finfo.mtime or 0
    local cur = mstate.logo_cache
    if cur and cur.src == src_path and cur.mtime == mtime then
        if cur.bgra and not cur.loading and not cur.failed then
            local cinfo = utils.file_info(cur.bgra)
            if cinfo and cinfo.size >= (cur.w * cur.h * 4) then
                return cur
            end
        elseif cur.loading or cur.failed then
            return cur
        end
    end

    local cdir = logo_cache_dir()
    local bgra_path = utils.join_path(cdir, 'logo_cache.bgra')
    local cache_entry = {src = src_path, mtime = mtime, bgra = bgra_path, w = 0, h = 0, loading = true, failed = false}
    mstate.logo_cache = cache_entry

    -- Step 1: Probe natural dimensions with ffprobe
    mp.command_native_async({
        name = 'subprocess',
        args = {'ffprobe', '-v', 'error', '-select_streams', 'v:0', '-show_entries', 'stream=width,height', '-of', 'csv=p=0:s=x', src_path},
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    }, function(ok, res)
        if mstate.logo_cache ~= cache_entry then return end
        local out = (ok and res and res.status == 0 and res.stdout) or ''
        local sw, sh = out:match('(%d+)x(%d+)')
        if not sw or not sh then
            cache_entry.loading = false
            cache_entry.failed = true
            actions.request_render()
            return
        end
        local bw, bh = compute_logo_dims(tonumber(sw), tonumber(sh), 1280, 720)
        local mk_args = IS_WINDOWS
            and {'powershell', '-NoProfile', '-Command', 'New-Item -ItemType Directory -Force -Path ' .. ps_quote(cdir) .. ' | Out-Null'}
            or {'mkdir', '-p', cdir}
        -- Step 2: Ensure cache dir exists & decode to BGRA raw frame
        mp.command_native_async({
            name = 'subprocess',
            args = mk_args,
            playback_only = false,
        }, function()
            if mstate.logo_cache ~= cache_entry then return end
            mp.command_native_async({
                name = 'subprocess',
                args = {'ffmpeg', '-y', '-v', 'error', '-i', src_path, '-vf', string.format('scale=%d:%d,format=bgra', bw, bh), '-f', 'rawvideo', '-frames:v', '1', bgra_path},
                capture_stdout = true,
                capture_stderr = true,
                playback_only = false,
            }, function(ok2, res2)
                if mstate.logo_cache ~= cache_entry then return end
                local cinfo = utils.file_info(bgra_path)
                if ok2 and res2 and res2.status == 0 and cinfo and cinfo.size >= (bw * bh * 4) then
                    cache_entry.w = bw
                    cache_entry.h = bh
                    cache_entry.loading = false
                    cache_entry.failed = false
                else
                    cache_entry.loading = false
                    cache_entry.failed = true
                end
                actions.request_render()
            end)
        end)
    end)

    return cache_entry
end

function MA.get_bar_title(state)
    if not state or state.idle or ((state.file_path or '') == '' and (state.media_title or '') == '') then
        return ''
    end
    if state.is_standalone_video then
        local t = state.media_title or ''
        if t == '' and state.file_path and state.file_path ~= '' and not state.file_path:find('://') then
            local _, fn = U.split_path(state.file_path)
            t = (fn or state.file_path):gsub('%.[^%.]+$', '')
        end
        return t
    end
    if state.current_find_ep then
        local hdr = state.current_find_ep.header_line or ''
        local ep = state.current_find_ep.clean_title or ''
        if hdr ~= '' and ep ~= '' and hdr ~= ep and not ep:match('^Episode%s+%d+$') then
            return hdr .. ' — ' .. ep
        end
        return (hdr ~= '' and hdr) or ep
    end
    local hdr, ep_t = U.parse_media_metadata(
        state.media_title,
        state.file_path,
        state.current_ep_index,
        state.episodes and #state.episodes or 0
    )
    if hdr and ep_t and hdr ~= '' and ep_t ~= '' and hdr ~= ep_t then
        return hdr .. ' — ' .. ep_t
    end
    return (ep_t and ep_t ~= '' and ep_t) or (hdr and hdr ~= '' and hdr) or (state.media_title or '')
end

return MA
