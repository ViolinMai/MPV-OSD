local U = require('lib/utils')

local I18N = {}

I18N.RLM = '\226\128\143'
I18N.LRM = '\226\128\142'
I18N.RLE = '\226\128\171'
I18N.LRE = '\226\128\170'
I18N.PDF = '\226\128\172'

local dict = {
    ar = {
        settings          = 'الإعدادات',
        settings_sub      = 'السرعة، الصوت، والخيارات الإضافية',
        speed_section     = 'سرعة التشغيل',
        speed_normal      = 'عادي',
        more_section      = 'خيارات إضافية',
        subtitles         = 'الترجمة',
        subtitles_sub     = 'اختر لغة أو أوقف العرض',
        sub_browser       = 'تصفح الترجمات',
        sub_browser_sub   = 'اختر ملف ترجمة خارجي',
        audio             = 'الصوت',
        audio_sub         = 'اختر المسار الصوتي',
        episodes_drawer   = 'قائمة الحلقات',
        off               = 'إيقاف',
        on                = 'مفعّل',
        disabled          = 'متوقف',
        movie             = 'الفيلم',
        episode_prefix    = 'الحلقة',
        next_episode      = 'الحلقة التالية',
        skip_prefix       = 'تخطي',
        cat_Opening       = 'المقدمة',
        cat_Ending        = 'الخاتمة',
        cat_Recap         = 'الملخص',
        cat_Preview       = 'العرض القادم',
        sub_active_prefix = 'ترجمة:',
        load_sub_file     = 'تحميل ملف ترجمة...',
        parent_folder     = '.. (المجلد السابق)',
        no_subs_found     = 'لا توجد ملفات ترجمة هنا',
        no_audio_tracks   = 'لا توجد مسارات صوتية',
        opt_style         = 'مظهر الواجهة',
        opt_lang          = 'لغة الواجهة',
        lang_name         = 'العربية',
        opt_shortcuts     = 'إعدادات الاختصارات',
        opt_autoskip      = 'التخطي التلقائي',
        opt_skip_now      = 'تخطي الآن',
        opt_audio         = 'المسار الصوتي',
        opt_episodes      = 'قائمة الحلقات',
        opt_shaders       = 'فلاتر الشيدر (GLSL)',
        shaders_title     = 'فلاتر الشيدر',
        shaders_sub       = 'تثبيت وتفعيل ملفات .glsl بأمان',
        add_shader        = 'تثبيت / إضافة ملف شيدر (.glsl)...',
        shader_browser    = 'اختر ملف شيدر',
        shader_browser_sub= 'سيتم نسخه إلى مجلد shaders وتفعيله',
        clear_shaders     = 'تعطيل جميع الفلاتر',
        no_shaders_found  = 'لا توجد فلاتر في مجلد shaders بعد',
        opt_sharpen       = 'حدة الصورة',
        opt_reset_filters = 'إعادة ضبط فلاتر الفيديو',
        opt_more_options  = 'خيارات إضافية',
        more_options_sub  = 'مسارات المجلدات والإعدادات المتقدمة',
        opt_screenshots   = 'التقاطات الشاشة',
        screenshots_sub   = 'مجلد الحفظ، الامتداد، الضغط، والالتقاط',
        ss_dir            = 'مجلد الحفظ',
        ss_format         = 'الامتداد (Format)',
        ss_mode           = 'نمط الالتقاط',
        ss_comp           = 'ضغط PNG (0-9)',
        ss_qual           = 'جودة الصورة (%)',
        ss_take_now       = 'التقاط شاشة الآن',
        pick_ss_dir       = 'اختر مجلد لقطات الشاشة',
        opt_speed         = 'سرعة التشغيل',
        speed_sub         = 'اختر سرعة عرض الفيديو',
        opt_quality       = 'جودة البث',
        quality_sub       = 'اختر الدقة (الافتراضي: الدقة الأصلية)',
        quality_max       = 'MAX (الأصلية)',
        stream_direct     = 'DirectPlay',
        stream_transcode  = 'Transcoding',
        toast_vol         = 'الصوت',
        toast_mute_on     = 'تم كتم الصوت',
        toast_mute_off    = 'تم إلغاء كتم الصوت',
        toast_speed       = 'السرعة',
        toast_deband      = 'إزالة التدرج',
        toast_night_audio = 'الصوت الليلي',
        toast_sharpen     = 'حدة الصورة',
        toast_filters_rst = 'تمت إعادة ضبط الفلاتر',
        toast_shaders_clr = 'تم تعطيل جميع الفلاتر',
        toast_shader_add  = 'تم تثبيت وتفعيل الفلتر',
        toast_sub_loaded  = 'تم تحميل الترجمة',
        toast_pic_reset   = 'تمت إعادة ضبط الصورة',
        toast_preset_save = 'تم حفظ البروفايل',
        toast_preset_app  = 'تم تطبيق البروفايل',
        toast_preset_clr  = 'تم مسح البروفايل',
        toast_ss_saved    = 'تم حفظ لقطة الشاشة',
        toast_ss_dir      = 'تم تحديث مجلد لقطات الشاشة',
        toast_sub_dir     = 'مجلد الترجمات',
        toast_shaders_dir = 'مجلد الفلاتر',
        toast_style       = 'مظهر الواجهة',
        toast_autoskip    = 'التخطي التلقائي',
        toast_skipped     = 'تم تخطي',
        toast_auto_skip_d = 'تخطي تلقائي:',
        toast_fwd_85      = 'تقديم +85 ثانية',
        toast_no_eps      = 'لا توجد حلقات أخرى في المجلد',
        toast_dup_key     = 'اختصار مكرر',
        toast_quality     = 'جودة البث',
        stream_dialog_t   = 'تشغيل بث من رابط',
        stream_dialog_sub = 'تم اكتشاف رابط في الحافظة، هل تريد تشغيله الآن؟',
        stream_play       = 'تشغيل البث',
        stream_cancel     = 'إلغاء',
        toast_no_clip_url = 'لا يوجد رابط بث صالح في الحافظة',
        toast_stream_open = 'جاري فتح البث...',
        stream_manual_t   = 'إدخال رابط بث يدوياً',
        stream_manual_sub = 'اكتب أو الصق الرابط (Ctrl+V ثم Enter)',
        stream_manual_ph  = 'https://... أو rtsp://...',
        toast_stream_err  = 'تعذّر فتح البث — تحقق من الرابط',
        toast_bad_url     = 'صيغة الرابط غير صالحة',
        stream_loading    = 'جاري تحميل البث...',
        opt_load_file     = 'فتح ملف من الجهاز...',
        recent_streams    = 'آخر البثوث (كليك يمين للخيارات)',
        toast_pinned      = 'تم تثبيت القائمة في المفضلة',
        toast_unpinned    = 'تم إلغاء تثبيت القائمة',
        stream_ctx_pin    = '★  تثبيت في المفضلة',
        stream_ctx_unpin  = '☆  إلغاء التثبيت',
        stream_ctx_delete = '🗑  حذف من السجل',
        toast_stream_del  = 'تم حذف القائمة من السجل',
        stream_ctx_arch   = '📦  نقل للأرشيف',
        stream_ctx_unarch = '📤  إزالة من الأرشيف',
        toast_archived    = 'تم النقل إلى الأرشيف',
        toast_unarchived  = 'تمت الإزالة من الأرشيف',
        opt_stream_arch   = 'أرشيف البثوث',
        stream_arch_sub   = 'روابط وقوائم محفوظة لا تظهر في نافذة البث',
        no_archived       = 'لا توجد بثوث في الأرشيف',
        links_ready       = 'روابط جاهزة كقائمة تشغيل',
        stream_multi_sub  = 'تم اكتشاف عدة روابط في الحافظة، هل تريد تشغيلها كقائمة؟',
        toast_no_picker   = 'يرجى تثبيت zenity أو kdialog لفتح مدير الملفات',
        toast_resumed     = 'تم الاستكمال من حيث توقفت',
        opt_sub_dir       = 'مجلد الترجمات الافتراضي',
        opt_shaders_dir   = 'مجلد الفلاتر (Shaders)',
        pick_sub_dir      = 'اختر مجلد الترجمات',
        pick_shaders_dir  = 'اختر مجلد الفلاتر',
        pick_dir_sub      = 'تنقّل للمجلد ثم اضغط اختيار هذا المجلد',
        select_this_dir   = '✓  اختيار هذا المجلد',
        default_dir       = 'افتراضي',
        custom_dir        = 'مخصص',
        opt_deband        = 'إزالة التدرج (Deband)',
        opt_presets       = 'بروفايلات الفلاتر المخصصة',
        presets_sub       = 'احفظ وطبّق إعدادات الفلاتر الخاصة بك',
        preset_slot       = 'بروفايل',
        preset_empty      = 'فارغ',
        preset_save       = 'حفظ الحالي',
        preset_apply      = 'تطبيق',
        preset_clear      = 'مسح',
        opt_picture       = 'ألوان وأبعاد الصورة',
        picture_sub       = 'السطوع، التباين، الأبعاد، والتقريب',
        pic_brightness    = 'السطوع',
        pic_contrast      = 'التباين',
        pic_saturation    = 'التشبع اللوني',
        pic_gamma         = 'جاما (Gamma)',
        pic_aspect        = 'أبعاد الشاشة',
        pic_zoom          = 'التقريب (Zoom)',
        pic_reset         = 'إعادة ضبط الصورة',
        opt_chapters      = 'الفصول (Chapters)',
        chapters_sub      = 'اختر فصلاً للقفز إليه مباشرة',
        no_chapters       = 'لا توجد فصول في هذا الملف',
        opt_night_audio   = 'موازنة الصوت الليلية',
        opt_audio_delay   = 'تأخير الصوت',
        opt_sub_delay     = 'تأخير الترجمة',
        opt_sub_scale     = 'حجم الترجمة',
        opt_sub_pos       = 'موضع الترجمة',
        opt_sec_sub       = 'الترجمة الثانية',
        sec_sub_sub       = 'تظهر في أعلى الشاشة بالتزامن',
        raw_btn           = 'الأصلية',
        external_tag      = 'خارجية',
        audio_track       = 'مسار صوتي',
        sub_track         = 'مسار ترجمة',
        toast_sub_vis_on  = 'إظهار الترجمة',
        toast_sub_vis_off = 'إخفاء الترجمة',
        toast_rotate      = 'تدوير الفيديو',
        toast_ontop       = 'تثبيت النافذة',
        toast_loop        = 'تكرار الفيديو',
        toast_ab_a        = 'نقطة البداية A',
        toast_ab_b        = 'تكرار A-B',
        toast_ab_clear    = 'إلغاء تكرار A-B',
        opt_auto_hdr_swap = 'تبديل HDR/SDR تلقائياً',
        opt_standalone_eps = 'تفعيل وضع الحلقات للفيديوهات المستقلة',
        opt_after_playback = 'عند انتهاء التشغيل',
        after_playback_sub = 'الإجراء عند نهاية المسلسل أو الفيديو',
        after_nothing      = 'توقف (البقاء مفتوحاً)',
        after_repeat       = 'إعادة التشغيل',
        after_exit_fs      = 'الخروج من ملء الشاشة',
        after_exit         = 'إغلاق المشغل',
        toast_no_next_ep   = 'هذه آخر حلقة',
        toast_no_prev_ep   = 'هذه أول حلقة',
        hdr_to_hdr_t      = 'تم اكتشاف محتوى HDR',
        hdr_to_hdr_sub    = 'البروفايل الحالي SDR. هل تريد تطبيق بروفايل HDR الآن بدون إعادة تشغيل؟',
        hdr_to_sdr_t      = 'تم اكتشاف محتوى SDR',
        hdr_to_sdr_sub    = 'البروفايل الحالي HDR. هل تريد تطبيق بروفايل SDR الآن بدون إعادة تشغيل؟',
        hdr_swap_confirm  = 'تفعيل الآن',
        toast_hdr_swap    = 'جاري التبديل إلى وضع',
        toast_hdr_live_on = 'تم تطبيق بروفايل HDR مباشرة',
        toast_hdr_live_off = 'تم تطبيق بروفايل SDR مباشرة',
        style_sub         = 'اختر شكل الواجهة مباشرة',
        shortcut_notify_on = 'إشعار',
        shortcut_notify_off = 'صامت',
        reset_defaults    = 'استعادة الافتراضي',
        shortcuts_hint    = 'انقر على أي وظيفة لتغيير اختصارها • يتم تفعيل الحرف العربي والإنجليزي معاً تلقائياً',
        unbound           = 'غير مفعّل',
        press_key         = 'اضغط زراً...',
        duplicate         = 'مكرر',
    },
    en = {
        settings          = 'Settings',
        settings_sub      = 'Speed, audio, and extra options',
        speed_section     = 'Playback Speed',
        speed_normal      = 'Normal',
        more_section      = 'More Options',
        subtitles         = 'Subtitles',
        subtitles_sub     = 'Choose a language or turn off',
        sub_browser       = 'Browse Subtitles',
        sub_browser_sub   = 'Select an external subtitle file',
        audio             = 'Audio',
        audio_sub         = 'Choose audio track',
        episodes_drawer   = 'Episodes',
        off               = 'Off',
        on                = 'ON',
        disabled          = 'OFF',
        movie             = 'Movie',
        episode_prefix    = 'EP',
        next_episode      = 'Next Episode',
        skip_prefix       = 'Skip',
        cat_Opening       = 'Opening',
        cat_Ending        = 'Ending',
        cat_Recap         = 'Recap',
        cat_Preview       = 'Preview',
        sub_active_prefix = 'Subtitle:',
        load_sub_file     = 'Load from file...',
        parent_folder     = '.. (Parent Folder)',
        no_subs_found     = 'No subtitle files found',
        no_audio_tracks   = 'No audio tracks',
        opt_style         = 'OSD Style',
        opt_lang          = 'Language',
        lang_name         = 'English',
        opt_shortcuts     = 'Shortcuts',
        opt_autoskip      = 'Auto-Skip',
        opt_skip_now      = 'Skip Now',
        opt_audio         = 'Audio Tracks',
        opt_episodes      = 'Episodes Drawer',
        opt_shaders       = 'GLSL Shaders',
        shaders_title     = 'GLSL Shaders',
        shaders_sub       = 'Install & toggle .glsl shader files',
        add_shader        = 'Install / Add Shader (.glsl)...',
        shader_browser    = 'Browse Shaders',
        shader_browser_sub= 'Copies to shaders/ folder & enables it',
        clear_shaders     = 'Clear All Shaders',
        no_shaders_found  = 'No .glsl shaders installed yet',
        opt_sharpen       = 'Sharpen Filter',
        opt_reset_filters = 'Reset Video Filters',
        opt_more_options  = 'More Options',
        more_options_sub  = 'Default folders & one-time settings',
        opt_screenshots   = 'Screenshots',
        screenshots_sub   = 'Save folder, format, compression & mode',
        ss_dir            = 'Save Folder',
        ss_format         = 'Format',
        ss_mode           = 'Capture Mode',
        ss_comp           = 'PNG Compression (0-9)',
        ss_qual           = 'Image Quality (%)',
        ss_take_now       = 'Take Screenshot Now',
        pick_ss_dir       = 'Select Screenshots Folder',
        opt_speed         = 'Playback Speed',
        speed_sub         = 'Choose video playback speed',
        opt_quality       = 'Stream Quality',
        quality_sub       = 'Choose resolution (Default: Original)',
        quality_max       = 'MAX (Original)',
        stream_direct     = 'DirectPlay',
        stream_transcode  = 'Transcoding',
        toast_vol         = 'Volume',
        toast_mute_on     = 'Muted',
        toast_mute_off    = 'Unmuted',
        toast_speed       = 'Speed',
        toast_deband      = 'Deband',
        toast_night_audio = 'Night Audio',
        toast_sharpen     = 'Sharpen',
        toast_filters_rst = 'Filters Reset',
        toast_shaders_clr = 'All Shaders Cleared',
        toast_shader_add  = 'Installed & Enabled',
        toast_sub_loaded  = 'Loaded Subtitle',
        toast_pic_reset   = 'Picture Reset',
        toast_preset_save = 'Preset Saved',
        toast_preset_app  = 'Preset Applied',
        toast_preset_clr  = 'Preset Cleared',
        toast_ss_saved    = 'Screenshot Saved',
        toast_ss_dir      = 'Screenshots Folder Updated',
        toast_sub_dir     = 'Subtitles Folder',
        toast_shaders_dir = 'Shaders Folder',
        toast_style       = 'OSD Style',
        toast_autoskip    = 'Auto-Skip',
        toast_skipped     = 'Skipped',
        toast_auto_skip_d = 'Auto-Skipped',
        toast_fwd_85      = 'Forward +85s',
        toast_no_eps      = 'No other episodes found',
        toast_dup_key     = 'Duplicate Shortcut',
        toast_quality     = 'Stream Quality',
        stream_dialog_t   = 'Play Stream from URL',
        stream_dialog_sub = 'A stream link was found in your clipboard. Play it now?',
        stream_play       = 'Play Stream',
        stream_cancel     = 'Cancel',
        toast_no_clip_url = 'No valid stream URL in clipboard',
        toast_stream_open = 'Opening stream...',
        stream_manual_t   = 'Enter Stream URL Manually',
        stream_manual_sub = 'Type or paste the URL (Ctrl+V then Enter)',
        stream_manual_ph  = 'https://... or rtsp://...',
        toast_stream_err  = 'Failed to open stream — check URL',
        toast_bad_url     = 'Invalid stream URL format',
        stream_loading    = 'Loading stream...',
        opt_load_file     = 'Load Local File...',
        recent_streams    = 'Recent Streams (Right-Click for Options)',
        toast_pinned      = 'Playlist pinned to favorites',
        toast_unpinned    = 'Playlist unpinned',
        stream_ctx_pin    = '★  Pin to Favorites',
        stream_ctx_unpin  = '☆  Unpin',
        stream_ctx_delete = '🗑  Remove from History',
        toast_stream_del  = 'Removed from history',
        stream_ctx_arch   = '📦  Archive',
        stream_ctx_unarch = '📤  Unarchive',
        toast_archived    = 'Moved to Archive',
        toast_unarchived  = 'Removed from Archive',
        opt_stream_arch   = 'Stream Archive',
        stream_arch_sub   = 'Saved links & playlists hidden from dialog',
        no_archived       = 'No archived streams',
        links_ready       = 'links ready as playlist',
        stream_multi_sub  = 'Multiple stream links found in clipboard. Play as playlist?',
        toast_no_picker   = 'Install zenity or kdialog to open file picker',
        toast_resumed     = 'Resumed from last position',
        opt_sub_dir       = 'Default Subtitles Folder',
        opt_shaders_dir   = 'Shaders Folder',
        pick_sub_dir      = 'Select Subtitles Folder',
        pick_shaders_dir  = 'Select Shaders Folder',
        pick_dir_sub      = 'Navigate then click Select This Folder',
        select_this_dir   = '✓  Select This Folder',
        default_dir       = 'Default',
        custom_dir        = 'Custom',
        opt_deband        = 'Debanding (Deband)',
        opt_presets       = 'Custom Filter Presets',
        presets_sub       = 'Save & apply your own shader setups',
        preset_slot       = 'Preset',
        preset_empty      = 'Empty',
        preset_save       = 'Save Current',
        preset_apply      = 'Apply',
        preset_clear      = 'Clear',
        opt_picture       = 'Picture & Aspect',
        picture_sub       = 'Color, aspect ratio, and zoom',
        pic_brightness    = 'Brightness',
        pic_contrast      = 'Contrast',
        pic_saturation    = 'Saturation',
        pic_gamma         = 'Gamma',
        pic_aspect        = 'Aspect Ratio',
        pic_zoom          = 'Video Zoom',
        pic_reset         = 'Reset Picture',
        opt_chapters      = 'Chapters',
        chapters_sub      = 'Jump directly to a chapter',
        no_chapters       = 'No chapters available',
        opt_night_audio   = 'Night Audio (Normalize)',
        opt_audio_delay   = 'Audio Delay',
        opt_sub_delay     = 'Subtitle Delay',
        opt_sub_scale     = 'Subtitle Scale',
        opt_sub_pos       = 'Subtitle Position',
        opt_sec_sub       = 'Secondary Subtitle',
        sec_sub_sub       = 'Displayed at the top simultaneously',
        raw_btn           = 'Raw',
        external_tag      = 'External',
        audio_track       = 'Audio Track',
        sub_track         = 'Subtitle',
        toast_sub_vis_on  = 'Subtitles Visible',
        toast_sub_vis_off = 'Subtitles Hidden',
        toast_rotate      = 'Rotate',
        toast_ontop       = 'Always on Top',
        toast_loop        = 'Loop File',
        toast_ab_a        = 'A-B Loop: Point A',
        toast_ab_b        = 'A-B Loop Active',
        toast_ab_clear    = 'A-B Loop Cleared',
        opt_auto_hdr_swap = 'Auto HDR/SDR Swap',
        opt_standalone_eps = 'Episodes Mode for Standalone Videos',
        opt_after_playback = 'After Playback',
        after_playback_sub = 'Action when series or standalone video ends',
        after_nothing      = 'Stay Open (Do Nothing)',
        after_repeat       = 'Repeat Video',
        after_exit_fs      = 'Exit Fullscreen',
        after_exit         = 'Close Player (Quit)',
        toast_no_next_ep   = 'Already at last episode',
        toast_no_prev_ep   = 'Already at first episode',
        hdr_to_hdr_t      = 'HDR Content Detected',
        hdr_to_hdr_sub    = 'Current profile is SDR. Apply HDR profile live without restarting?',
        hdr_to_sdr_t      = 'SDR Content Detected',
        hdr_to_sdr_sub    = 'Current profile is HDR. Apply SDR profile live without restarting?',
        hdr_swap_confirm  = 'Switch Now',
        toast_hdr_swap    = 'Switching to',
        toast_hdr_live_on = 'HDR profile applied (Live)',
        toast_hdr_live_off = 'SDR profile applied (Live)',
        style_sub         = 'Choose interface style directly',
        shortcut_notify_on = 'Notify',
        shortcut_notify_off = 'Silent',
        reset_defaults    = 'Reset Defaults',
        shortcuts_hint    = 'Click any action to rebind • EN & AR keyboard layouts are bound automatically',
        unbound           = 'Unbound',
        press_key         = 'Press Key...',
        duplicate         = 'Duplicate',
    },
}

local lang_names = {
    ar  = {ar = 'العربية',    en = 'Arabic'},
    ara = {ar = 'العربية',    en = 'Arabic'},
    en  = {ar = 'الإنجليزية', en = 'English'},
    eng = {ar = 'الإنجليزية', en = 'English'},
    ja  = {ar = 'اليابانية',  en = 'Japanese'},
    jpn = {ar = 'اليابانية',  en = 'Japanese'},
    jp  = {ar = 'اليابانية',  en = 'Japanese'},
    fr  = {ar = 'الفرنسية',   en = 'French'},
    fre = {ar = 'الفرنسية',   en = 'French'},
    fra = {ar = 'الفرنسية',   en = 'French'},
    es  = {ar = 'الإسبانية',  en = 'Spanish'},
    spa = {ar = 'الإسبانية',  en = 'Spanish'},
    de  = {ar = 'الألمانية',  en = 'German'},
    ger = {ar = 'الألمانية',  en = 'German'},
    deu = {ar = 'الألمانية',  en = 'German'},
    ko  = {ar = 'الكورية',    en = 'Korean'},
    kor = {ar = 'الكورية',    en = 'Korean'},
    zh  = {ar = 'الصينية',    en = 'Chinese'},
    chi = {ar = 'الصينية',    en = 'Chinese'},
    zho = {ar = 'الصينية',    en = 'Chinese'},
    ru  = {ar = 'الروسية',    en = 'Russian'},
    rus = {ar = 'الروسية',    en = 'Russian'},
    it  = {ar = 'الإيطالية',  en = 'Italian'},
    ita = {ar = 'الإيطالية',  en = 'Italian'},
    pt  = {ar = 'البرتغالية', en = 'Portuguese'},
    por = {ar = 'البرتغالية', en = 'Portuguese'},
    tr  = {ar = 'التركية',    en = 'Turkish'},
    tur = {ar = 'التركية',    en = 'Turkish'},
}

function I18N.is_rtl(state)
    return (state and state.osd_lang or 'ar') == 'ar'
end

function I18N.t(state, key)
    local lang = (state and state.osd_lang == 'en') and 'en' or 'ar'
    return (dict[lang] and dict[lang][key]) or (dict.en[key]) or key
end

function I18N.skip_category(state, cat)
    if not cat or cat == '' then return '' end
    return I18N.t(state, 'cat_' .. tostring(cat))
end

function I18N.bidi(state, text)
    if not text or text == '' then return '' end
    if I18N.is_rtl(state) and U.has_arabic(text) then
        return I18N.RLE .. text .. I18N.PDF
    end
    return I18N.LRE .. text .. I18N.PDF
end

function I18N.lang_label(code, ui_lang)
    if not code or code == '' then return nil end
    local low = code:lower()
    local entry = lang_names[low]
    if entry then
        return entry[ui_lang == 'en' and 'en' or 'ar']
    end
    return nil
end

local function infer_lang_from_str(str)
    if not str or str == '' then return nil end
    local low = str:lower()
    if low:find('arab') or low:find('%.ar%.') or low:find('_ar%.') or low:find('%[ar%]') or U.has_arabic(str) then return 'ar' end
    if low:find('japan') or low:find('%.ja%.') or low:find('%.jpn%.') then return 'ja' end
    if low:find('engl') or low:find('%.en%.') or low:find('%.eng%.') then return 'en' end
    if low:find('fren') or low:find('%.fr%.') then return 'fr' end
    if low:find('span') or low:find('%.es%.') then return 'es' end
    return nil
end

local ext_lang_cache = {}

local function detect_lang_from_text(sample)
    if not sample or sample == '' then return nil end
    if U.has_arabic(sample) then return 'ar' end
    if sample:find('\227[\129-\131][\128-\191]') then return 'ja' end
    if sample:find('[\234-\237][\128-\191][\128-\191]') then return 'ko' end
    if sample:find('[\208-\209][\128-\191]') then return 'ru' end
    if sample:find('[\228-\233][\128-\191][\128-\191]') then return 'zh' end
    if sample:find('[A-Za-z][A-Za-z][A-Za-z]') then return 'en' end
    return nil
end

local function detect_lang_from_file(ext_file)
    if not ext_file or ext_file == '' then return nil end
    if ext_lang_cache[ext_file] ~= nil then
        return ext_lang_cache[ext_file] or nil
    end
    if ext_file:find('^https?://') then
        return nil
    end

    local path = ext_file:gsub('^file://', '')
    local f = io.open(path, 'rb')
    if not f then
        f = io.open(U.url_decode(path), 'rb')
    end
    if not f then
        ext_lang_cache[ext_file] = false
        return nil
    end

    local data = f:read(24576) or ''
    f:close()

    local sample = ''
    local ev_pos = data:find('%[Events%]')
    if ev_pos then
        local ev_data = data:sub(ev_pos)
        local lines = {}
        for line in ev_data:gmatch('[^\r\n]+') do
            if line:match('^Dialogue:') then
                local txt = line:match('^Dialogue:[^,]*,[^,]*,[^,]*,[^,]*,[^,]*,[^,]*,[^,]*,[^,]*,[^,]*,(.*)$')
                if txt then
                    txt = txt:gsub('{[^}]*}', ''):gsub('\\[Nn]', ' ')
                    lines[#lines + 1] = txt
                    if #lines >= 12 then break end
                end
            end
        end
        sample = table.concat(lines, ' ')
    else
        sample = data:gsub('%d%d:%d%d:%d%d[%,%.]%d%d%d%s*%-%->%s*%d%d:%d%d:%d%d[%,%.]%d%d%d', ' ')
                     :gsub('<[^>]+>', ' ')
                     :gsub('{[^}]*}', ' ')
    end

    local lang = detect_lang_from_text(sample)
    ext_lang_cache[ext_file] = lang or false
    return lang
end

local function format_audio_badge(t)
    local ch = tonumber(t['demux-channel-count']) or 0
    local ch_str = (t['demux-channels'] or ''):lower()
    local codec = (t.codec or ''):lower()

    local layout = nil
    if ch == 1 or ch_str:find('mono') then
        layout = 'Mono'
    elseif ch == 2 or ch_str:find('stereo') then
        layout = 'Stereo'
    elseif ch == 6 or ch_str:find('5%.1') then
        layout = '5.1'
    elseif ch == 8 or ch_str:find('7%.1') then
        layout = '7.1'
    elseif ch > 0 then
        layout = tostring(ch) .. 'ch'
    end

    local tag = nil
    if codec:find('truehd') then tag = 'TrueHD'
    elseif codec:find('dts') then tag = 'DTS'
    elseif codec:find('eac3') then tag = 'DD+'
    elseif codec:find('ac3') then tag = 'DD'
    elseif codec:find('flac') then tag = 'FLAC'
    elseif codec:find('opus') then tag = 'Opus'
    elseif codec:find('aac') then tag = 'AAC'
    elseif codec ~= '' then tag = codec:upper():sub(1, 5)
    end

    if layout then
        if tag == 'DTS' or tag == 'DD+' or tag == 'DD' or tag == 'TrueHD' then
            return tag .. ' ' .. layout
        end
        return layout
    end
    return tag or ''
end

function I18N.format_audio_track(t, state, same_lang_idx, same_lang_total)
    local ui_lang = (state.osd_lang == 'en') and 'en' or 'ar'
    local code = (t.lang or ''):lower()
    local badge = format_audio_badge(t)
    local title = U.trim(U.url_decode(t.title or ''))
    local detected_code = code ~= '' and code or infer_lang_from_str(title)
    local friendly = I18N.lang_label(detected_code, ui_lang)
    local lang_badge = friendly or (detected_code and detected_code ~= '' and detected_code:upper() or nil)

    if state.show_raw_names then
        local raw = title
        if raw == '' then
            if t.external and t['external-filename'] then
                local _, fname = U.split_path(t['external-filename'])
                raw = U.url_decode(fname or '')
            end
        end
        if raw == '' then
            raw = I18N.t(state, 'audio_track') .. ' ' .. tostring(t.id)
        end
        return raw, badge, lang_badge
    end

    local label
    if friendly then
        label = friendly
        if title ~= '' and #title <= 26 and not title:lower():find(friendly:lower(), 1, true)
            and not title:lower():match('^stereo$') and not title:lower():match('^5%.1$') and not title:lower():match('^2%.0$') then
            label = label .. ' — ' .. title
        elseif same_lang_total and same_lang_total > 1 then
            label = label .. ' #' .. tostring(same_lang_idx)
        end
    elseif title ~= '' then
        label = title
    else
        label = I18N.t(state, 'audio_track') .. ' ' .. tostring(t.id)
    end

    return label, badge, nil
end

function I18N.format_sub_track(t, state)
    local ui_lang = (state.osd_lang == 'en') and 'en' or 'ar'
    local code = (t.lang or ''):lower()
    local codec = (t.codec or ''):upper()
    if codec:find('ASS') or codec:find('SSA') then codec = 'ASS'
    elseif codec:find('SUBRIP') or codec:find('SRT') then codec = 'SRT'
    elseif codec:find('PGS') then codec = 'PGS'
    elseif codec:find('VTT') then codec = 'VTT'
    elseif #codec > 4 then codec = codec:sub(1, 4) end

    local badge = (codec ~= '' and codec) or 'SUB'
    local ext_file = t['external-filename'] or ''
    local _, raw_fname = U.split_path(ext_file)
    local fname = U.url_decode(raw_fname or '')
    local title = U.trim(U.url_decode(t.title or ''))

    local detected_code = code ~= '' and code or infer_lang_from_str(title) or infer_lang_from_str(fname)
    if not detected_code and t.external then
        detected_code = detect_lang_from_file(ext_file)
        if not detected_code and t.selected then
            local live_sub = mp.get_property('sub-text') or ''
            local live_lang = detect_lang_from_text(live_sub)
            if live_lang then
                detected_code = live_lang
                if ext_file ~= '' then
                    ext_lang_cache[ext_file] = live_lang
                end
            end
        end
    end

    local friendly = I18N.lang_label(detected_code, ui_lang)
    local lang_badge = friendly or (detected_code and detected_code ~= '' and detected_code:upper() or nil)

    if state.show_raw_names then
        local raw = (title ~= '') and title or (fname ~= '' and fname) or (I18N.t(state, 'sub_track') .. ' ' .. tostring(t.id))
        return raw, badge, lang_badge
    end

    if t.external then
        if friendly then
            return friendly .. ' (' .. I18N.t(state, 'external_tag') .. ')', badge, nil
        elseif fname ~= '' then
            local clean = fname:gsub('%.[^%.]+$', ''):gsub('%[[^%]]*%]', ' '):gsub('[%.%_]+', ' ')
            clean = U.trim(clean:gsub('%s+', ' '))
            return (clean ~= '' and clean or fname), badge, nil
        end
    end

    if title ~= '' and #title <= 32 then
        return title, badge, nil
    elseif friendly then
        return friendly, badge, nil
    end

    return I18N.t(state, 'sub_track') .. ' ' .. tostring(t.id), badge, nil
end

return I18N
