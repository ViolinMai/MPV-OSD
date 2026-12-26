-- MPC-HC Dark Theme palette, fonts, and layout metrics.
-- NOTE: ASS color codes use BBGGRR hex format!

local Theme = {}

local IS_WIN = (package.config:sub(1, 1) == '\\')
Theme.is_windows = IS_WIN

Theme.ACCENTS = {
    {id = 'blue',    name = 'Windows Default', bgr = 'D9A124', hover_bgr = 'E8B43C'}, -- #24A1D9
    {id = 'steel',   name = 'Steel Blue',      bgr = 'DC894A', hover_bgr = 'EA9E63'}, -- #4A89DC
    {id = 'crimson', name = 'Crimson Red',     bgr = '5F4FE0', hover_bgr = '786AE8'}, -- #E04F5F
    {id = 'emerald', name = 'Emerald Green',   bgr = '71CC2E', hover_bgr = '87D94C'}, -- #2ECC71
    {id = 'amber',   name = 'Amber Gold',      bgr = '23A6F5', hover_bgr = '4FB8F7'}, -- #F5A623
    {id = 'gray',    name = 'Neutral Gray',    bgr = '8A8A8A', hover_bgr = 'A6A6A6'}, -- #8A8A8A
}

Theme.C = {
    -- Exact MPC-HC primary UI surfaces
    menubar_bg      = '282828', -- #282828 (R:40, G:40, B:40)
    menu_bg         = '282828', -- #282828
    menu_hover      = '414141', -- #414141
    menu_border     = '787878', -- #787878
    menu_sep        = '484848', -- #484848
    toolbar_bg      = '282828', -- #282828 (R:40, G:40, B:40)
    toolbar_hover   = '383838', -- #383838
    toolbar_border  = '4A4A4A', -- #4A4A4A

    -- Seekbar & volume box
    seek_bg         = '171717', -- #171717 (R:23, G:23, B:23)
    seek_fill       = '3C3C3C', -- #3C3C3C
    seek_cache      = '262626', -- #262626
    seek_tick       = '646464', -- #646464
    accent          = 'D9A124', -- #24A1D9 (cyan-blue playhead/focus)
    accent_hover    = 'E8B43C', -- #3CB4E8
    accent_dim      = '8F6818', -- #18688F

    -- Statusbar & hairlines
    statusbar_bg    = '000000', -- #000000
    statusbar_div   = '1C1C1C', -- #1C1C1C
    hairline        = '000000', -- #000000

    -- Floating dialogs
    dialog_title_bg = '0E0E0E', -- #0E0E0E
    dialog_bg       = '202020', -- #202020
    dialog_border   = '555555', -- #555555
    dialog_group    = '383838', -- #383838
    input_bg        = '171717', -- #171717
    input_border    = '4D4D4D', -- #4D4D4D
    btn_bg          = '333333', -- #333333
    btn_hover       = '424242', -- #424242
    btn_border      = '585858', -- #585858
    slider_track    = '555555', -- #555555
    tab_bg          = '1A1A1A', -- #1A1A1A
    tab_active_bg   = '282828', -- #282828
    close_hover     = '2311E8', -- #E81123

    -- Exact MPC-HC Options dialog palette
    opt_title_bg        = '000000', -- #000000
    opt_frame_bg        = '1C1C1C', -- #1C1C1C
    opt_tree_bg         = '282828', -- #282828
    opt_tree_sel        = '77644F', -- #4F6477
    opt_tree_sel_border = 'A58B6E', -- #6E8BA5
    opt_pane_bg         = '202020', -- #202020
    opt_banner_bg       = '333333', -- #333333
    opt_group_border    = '383838', -- #383838

    -- Text & icons
    text            = 'E0E0E0', -- #E0E0E0
    text_bright     = 'FFFFFF', -- #FFFFFF
    text_muted      = 'A0A0A0', -- #A0A0A0
    text_disabled   = '686868', -- #686868
    icon            = 'C8C8C8', -- #C8C8C8
    icon_hover      = 'FFFFFF', -- #FFFFFF
    icon_disabled   = '5A5A5A', -- #5A5A5A
    black           = '000000', -- #000000

    -- Tooltips & thumbnail caption
    tooltip_bg      = '252525', -- #252525
    tooltip_border  = '606060', -- #606060
    thumb_bar_bg    = '242424', -- #242424
    thumb_border    = '4A4A4A', -- #4A4A4A

    -- Docked panels (Info / Stats / Playlist)
    panel_bg         = '1B1B1B', -- #1B1B1B
    panel_header     = '262626', -- #262626
    panel_border     = '3A3A3A', -- #3A3A3A
    panel_row_hover  = '2A2A2A', -- #2A2A2A
    panel_row_active = '353535', -- #353535
    scroll_track     = '1E1E1E', -- #1E1E1E
    scroll_thumb     = '4D4D4D', -- #4D4D4D
    scroll_thumb_hov = '6E6E6E', -- #6E6E6E
    logo_bar         = '303030', -- #303030
    logo_text        = '555555', -- #555555
}

function Theme.apply_accent(id)
    local target = Theme.ACCENTS[1]
    for _, a in ipairs(Theme.ACCENTS) do
        if a.id == id then target = a; break end
    end
    Theme.C.accent = target.bgr
    Theme.C.accent_hover = target.hover_bgr
end

Theme.font_scale = 1.45

function Theme.get_scale(state)
    local w = (state and state.width) or 1280
    local h = (state and state.height) or 720
    if w >= 3800 or h >= 2100 then
        return 2.0
    elseif w >= 2500 or h >= 1400 then
        return 1.6
    elseif w >= 2000 or h >= 1120 then
        return 1.25
    end
    return (state and state.ui_scale) or 1.0
end

Theme.fonts = {
    latin = 'Segoe UI',
    ar    = 'Segoe UI',
    mono  = IS_WIN and 'Consolas' or 'DejaVu Sans Mono',
}

-- Logical pixel metrics (scaled by Theme.get_scale(state) at render time)
Theme.M = {
    menubar_h       = 26,
    menubar_pad_x   = 9,
    menubar_font    = 12.5,

    seekbar_h       = 20, -- recomputed dynamically from mstate.seekbar_height + seek_pad_y*2
    seek_pad_y      = 2,
    seek_pad_x      = 0,  -- flush edge-to-edge against both sides of the window
    seek_thumb_w    = 4,
    thumb_bar_h     = 22,

    controls_h      = 36, -- recomputed dynamically from mstate.toolbar_scale
    ctrl_btn_size   = 26,
    ctrl_btn_gap    = 6,
    ctrl_icon_size  = 15,
    ctrl_pad_x      = 10,
    vol_box_w       = 76,
    vol_box_h       = 20,
    vol_icon_size   = 16,
    vol_gap         = 8,

    statusbar_h     = 26,
    statusbar_pad_x = 9,
    statusbar_gap   = 12,
    statusbar_font  = 12,

    menu_row_h      = 26,
    menu_sep_h      = 9,
    menu_pad_y      = 4,
    menu_gutter_w   = 24,
    menu_arrow_w    = 20,
    menu_min_w      = 196,
    menu_font       = 12,
    menu_shortcut_gap = 28,
    menu_pad_right  = 10,

    playlist_w      = 290,
    panel_hdr_h     = 26,
    info_panel_h    = 48,
    stats_panel_h   = 48,
    pl_row_h        = 26,

    dialog_title_h  = 28,
    dialog_pad      = 14,
    dialog_btn_h    = 26,
    dialog_btn_w    = 80,
    dialog_font     = 12,
    tooltip_font    = 11.5,
    tooltip_pad_x   = 8,
    tooltip_pad_y   = 4,
    border_w        = 1,

    opt_w           = 840,
    opt_h           = 540,
    opt_tree_w      = 186,
    opt_banner_h    = 26,
    opt_footer_h    = 44,
    opt_row_h       = 24,
}

return Theme
