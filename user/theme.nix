{ config, lib, pkgs, ... }:
let
  rice = import ../rice-settings.nix;
in
{
  # Shell helpers. These are plain text files in the repo on purpose: changing
  # one is a small edit, not a rebuild of a custom binary.
  home.file.".local/bin/rice-display" = { source = ./scripts/rice-display; executable = true; };
  home.file.".local/bin/set-wallpaper" = { source = ./scripts/set-wallpaper; executable = true; };
  home.file.".local/bin/wallpaper-menu" = { source = ./scripts/wallpaper-menu; executable = true; };
  home.file.".local/bin/rice-fetch" = { source = ./scripts/rice-fetch; executable = true; };
  home.file.".local/bin/rice-yazi" = { source = ./scripts/rice-yazi; executable = true; };
  home.file.".local/bin/audio-lowlatency" = { source = ./scripts/audio-lowlatency; executable = true; };
  home.file.".local/bin/audio-normal" = { source = ./scripts/audio-normal; executable = true; };
  home.file.".local/bin/reaper-pw" = { source = ./scripts/reaper-pw; executable = true; };
  home.file.".local/bin/rice-doctor" = { source = ./scripts/rice-doctor; executable = true; };
  home.file.".local/bin/rice-check" = { source = ./scripts/rice-check; executable = true; };
  home.file.".local/bin/nix-sync" = { source = ./scripts/nix-sync; executable = true; };
  home.file.".local/bin/nix-test" = { source = ./scripts/nix-test; executable = true; };
  home.file.".local/bin/nix-apply" = { source = ./scripts/nix-apply; executable = true; };
  home.file.".local/bin/nix-rollback" = { source = ./scripts/nix-rollback; executable = true; };
  home.file.".local/bin/nix-snapshot" = { source = ./scripts/nix-snapshot; executable = true; };
  home.file.".local/bin/flatpak-bootstrap" = { source = ./scripts/flatpak-bootstrap; executable = true; };
  home.file.".local/bin/rice-polkit-agent" = { source = ./scripts/rice-polkit-agent; executable = true; };
  home.file.".local/bin/rice-plumb" = { source = ./scripts/rice-plumb; executable = true; };
  home.file.".local/bin/rice-windows" = { source = ./scripts/rice-windows; executable = true; };
  home.file.".local/bin/rice-wm" = { source = ./scripts/rice-wm; executable = true; };
  home.file.".local/bin/rice-session" = { source = ./scripts/rice-session; executable = true; };
  home.file.".local/bin/rice-fvwm-config" = { source = ./scripts/rice-fvwm-config; executable = true; };
  home.file.".local/bin/rice-clock" = { source = ./scripts/rice-clock; executable = true; };

  # FVWM reads ~/.fvwm/config, which rice-fvwm-config writes at session start.
  # The template, the pixmaps and the wallpaper live here, read only.
  home.file.".config/rice/fvwm".source = ./fvwm;

  # The terminal is the main text surface. PxPlus is the bitmap face from the
  # rice; Xterm draws it through Xft at 10 points.
  home.file.".Xresources".text = ''
    XTerm*faceName: PxPlus IBM VGA 8x16
    XTerm*faceSize: 10
    XTerm*background: #000000
    XTerm*foreground: #e8e8e8
    XTerm*cursorColor: #e8e8e8
    XTerm*pointerColor: #e8e8e8
    XTerm*scrollBar: false
    XTerm*saveLines: 10000
    XTerm*loginShell: true
    XTerm*utf8: 1
    XTerm*eightBitInput: false
    XTerm*metaSendsEscape: true
    XTerm*selectToClipboard: true
    XTerm*highlightSelection: false
  '';

  # Rio has one-pixel black frames, gray title bars and no decoration shadows.
  # Fluxbox can draw that exactly. Tabs are the closest Linux equivalent of
  # rio's window title strip.
  home.file.".fluxbox/styles/rio".text = ''
    *color: #000000
    *font: PxPlus IBM VGA 8x16-10

    window.borderWidth: 1
    window.borderColor: #000000
    window.title.height: 18
    window.title.focus: Flat Solid
    window.title.focus.color: #d0d0d0
    window.title.unfocus: Flat Solid
    window.title.unfocus.color: #909090
    window.label.focus: Flat Solid
    window.label.focus.color: #d0d0d0
    window.label.focus.textColor: #000000
    window.label.unfocus: Flat Solid
    window.label.unfocus.color: #909090
    window.label.unfocus.textColor: #000000
    window.handle.focus: Flat Solid
    window.handle.focus.color: #d0d0d0
    window.handle.unfocus: Flat Solid
    window.handle.unfocus.color: #909090
    window.grip.focus: Flat Solid
    window.grip.focus.color: #d0d0d0
    window.grip.unfocus: Flat Solid
    window.grip.unfocus.color: #909090

    window.button.focus: Flat Solid
    window.button.focus.color: #d0d0d0
    window.button.focus.picColor: #000000
    window.button.unfocus: Flat Solid
    window.button.unfocus.color: #909090
    window.button.unfocus.picColor: #000000
    window.button.pressed: Flat Solid
    window.button.pressed.color: #ffffff

    window.tab.focus: Flat Solid
    window.tab.focus.color: #d0d0d0
    window.tab.focus.textColor: #000000
    window.tab.unfocus: Flat Solid
    window.tab.unfocus.color: #909090
    window.tab.unfocus.textColor: #000000
    window.tab.justify: Left

    menu.frame: Flat Solid
    menu.frame.color: #d0d0d0
    menu.frame.textColor: #000000
    menu.title: Flat Solid
    menu.title.color: #000000
    menu.title.textColor: #e8e8e8
    menu.hilite: Flat Solid
    menu.hilite.color: #000000
    menu.hilite.textColor: #ffffff
    menu.borderWidth: 1
    menu.borderColor: #000000
    menu.font: PxPlus IBM VGA 8x16-10

    toolbar: Flat Solid
    toolbar.color: #000000
    toolbar.textColor: #e8e8e8
    toolbar.borderWidth: 1
    toolbar.borderColor: #000000
    toolbar.font: PxPlus IBM VGA 8x16-10
    toolbar.workspace: Flat Solid
    toolbar.workspace.color: #000000
    toolbar.workspace.textColor: #e8e8e8
    toolbar.clock: Flat Solid
    toolbar.clock.color: #000000
    toolbar.clock.textColor: #e8e8e8
    toolbar.button: Flat Solid
    toolbar.button.color: #000000
    toolbar.button.textColor: #e8e8e8
    toolbar.button.picColor: #e8e8e8
    toolbar.button.pressed: Flat Solid
    toolbar.button.pressed.color: #303030
    toolbar.button.pressed.textColor: #ffffff
    toolbar.button.pressed.picColor: #ffffff
  '';

  home.file.".config/rice/dunstrc".text = ''
    [global]
        monitor = 0
        follow = keyboard
        width = (170, 340)
        height = (0, 110)
        origin = top-center
        offset = (0, 22)
        notification_limit = 4
        font = PxPlus IBM VGA 8x16 10
        frame_width = 1
        frame_color = "#000000"
        separator_height = 0
        padding = 7
        horizontal_padding = 7
        text_icon_padding = 0
        corner_radius = 0
        icon_position = off
        markup = full
        format = <b>%s</b>\n%b
        sort = yes
        idle_threshold = 120

    [urgency_low]
        background = "#000000"
        foreground = "#808080"
        timeout = 3

    [urgency_normal]
        background = "#000000"
        foreground = "#e8e8e8"
        timeout = 5

    [urgency_critical]
        background = "#ffffff"
        foreground = "#000000"
        timeout = 0
  '';

  home.file.".config/zathura/zathurarc".text = ''
    set selection-clipboard clipboard
    set recolor false
    set default-bg "#000000"
    set default-fg "#e8e8e8"
    set statusbar-bg "#000000"
    set statusbar-fg "#e8e8e8"
    set inputbar-bg "#000000"
    set inputbar-fg "#e8e8e8"
    set highlight-color "#303030"
    set highlight-active-color "#b8b8b8"
  '';

  # Square corners at every host widget layer we control. Web content and
  # documents keep their own colors.
  home.file.".config/gtk-3.0/gtk.css".text = ''
    @define-color theme_bg_color #000000;
    @define-color theme_fg_color #e8e8e8;
    @define-color theme_base_color #000000;
    @define-color theme_text_color #e8e8e8;
    @define-color theme_selected_bg_color #303030;
    @define-color theme_selected_fg_color #ffffff;
    * { border-radius: 0; }
    window, dialog, popover, menu, tooltip, .background { background-color: #000000; color: #e8e8e8; border-radius: 0; }
    headerbar, .titlebar { background-color: #000000; color: #e8e8e8; border: 0; border-radius: 0; box-shadow: none; }
    entry, button, list, row, treeview, textview, spinbutton, combobox, notebook, tab { background-color: #000000; color: #e8e8e8; border-color: #808080; border-radius: 0; box-shadow: none; }
    decoration { border: 0; border-radius: 0; box-shadow: none; }
    selection, *:selected { background-color: #303030; color: #ffffff; }
  '';

  home.file.".config/gtk-4.0/gtk.css".text = ''
    @define-color theme_bg_color #000000;
    @define-color theme_fg_color #e8e8e8;
    @define-color theme_base_color #000000;
    @define-color theme_text_color #e8e8e8;
    @define-color theme_selected_bg_color #303030;
    @define-color theme_selected_fg_color #ffffff;
    * { border-radius: 0; }
    window, dialog, popover, menu, tooltip, .background { background-color: #000000; color: #e8e8e8; border-radius: 0; }
    headerbar, .titlebar { background-color: #000000; color: #e8e8e8; border: 0; border-radius: 0; box-shadow: none; }
    entry, button, list, row, treeview, textview, spinbutton, combobox, notebook, tab { background-color: #000000; color: #e8e8e8; border-color: #808080; border-radius: 0; box-shadow: none; }
    decoration { border: 0; border-radius: 0; box-shadow: none; }
    selection, *:selected { background-color: #303030; color: #ffffff; }
  '';

  # Keep audio tuning in one obvious source file and emit a shell-readable copy.
  home.file.".config/rice/audio.env".text = ''
    RICE_AUDIO_RATE=${toString rice.audio.rate}
    RICE_STUDIO_QUANTUM=${toString rice.audio.studioQuantum}
    RICE_SAFE_QUANTUM=${toString rice.audio.safeQuantum}
  '';

  # The PolicyKit dialog is Qt. This gives it the same square, monochrome
  # treatment without installing a full Qt theme engine.
  home.file.".config/rice/qt-square.qss".text = ''
    QWidget, QDialog, QMessageBox, QFrame, QGroupBox, QTabWidget, QTabBar::tab,
    QPushButton, QToolButton, QLineEdit, QTextEdit, QPlainTextEdit, QComboBox,
    QSpinBox, QDoubleSpinBox, QListView, QTreeView, QTableView {
      background: #000000;
      color: #e8e8e8;
      border-color: #808080;
      border-radius: 0px;
    }
    QPushButton:focus, QPushButton:hover, QToolButton:focus, QToolButton:hover,
    QTabBar::tab:selected, QLineEdit:focus, QComboBox:focus {
      background: #303030;
      color: #ffffff;
    }
  '';

  home.file.".config/rice/nvim-colors.lua".text = ''
    local set = vim.api.nvim_set_hl
    local bg = '#000000'
    local fg = '#e8e8e8'
    local dim = '#808080'
    local sel = '#303030'
    set(0, 'Normal',       { fg = fg, bg = bg })
    set(0, 'NormalFloat',  { fg = fg, bg = bg })
    set(0, 'LineNr',       { fg = dim, bg = bg })
    set(0, 'CursorLineNr', { fg = fg, bg = bg, bold = true })
    set(0, 'Visual',       { fg = fg, bg = sel })
    set(0, 'Search',       { fg = fg, bg = sel })
    set(0, 'Comment',      { fg = dim, bg = bg, italic = true })
    for _, group in ipairs({ 'String', 'Number', 'Boolean', 'Identifier', 'Statement', 'Type', 'PreProc', 'Constant', 'Function', 'Keyword' }) do
      set(0, group, { fg = fg, bg = bg })
    end
    set(0, 'StatusLine',   { fg = fg, bg = sel })
    set(0, 'StatusLineNC', { fg = dim, bg = bg })
  '';

  home.file.".config/rice/qute-colors.py".text = ''
    c.colors.webpage.bg = '#000000'
    c.colors.tabs.bar.bg = '#000000'
    c.colors.tabs.even.bg = '#000000'
    c.colors.tabs.odd.bg = '#000000'
    c.colors.tabs.even.fg = '#b8b8b8'
    c.colors.tabs.odd.fg = '#b8b8b8'
    c.colors.tabs.selected.even.bg = '#303030'
    c.colors.tabs.selected.odd.bg = '#303030'
    c.colors.tabs.selected.even.fg = '#e8e8e8'
    c.colors.tabs.selected.odd.fg = '#e8e8e8'
    c.colors.tabs.indicator.start = '#303030'
    c.colors.tabs.indicator.stop = '#b8b8b8'
    c.colors.statusbar.normal.bg = '#000000'
    c.colors.statusbar.normal.fg = '#e8e8e8'
    c.colors.statusbar.command.bg = '#000000'
    c.colors.statusbar.command.fg = '#e8e8e8'
    c.colors.statusbar.insert.bg = '#303030'
    c.colors.statusbar.insert.fg = '#e8e8e8'
    c.colors.statusbar.url.fg = '#b8b8b8'
    c.colors.statusbar.url.success.http.fg = '#e8e8e8'
    c.colors.statusbar.url.success.https.fg = '#e8e8e8'
    c.colors.statusbar.progress.bg = '#303030'
    c.colors.completion.fg = '#e8e8e8'
    c.colors.completion.odd.bg = '#000000'
    c.colors.completion.even.bg = '#000000'
    c.colors.completion.category.bg = '#000000'
    c.colors.completion.category.fg = '#b8b8b8'
    c.colors.completion.item.selected.bg = '#303030'
    c.colors.completion.item.selected.fg = '#ffffff'
    c.colors.hints.bg = '#303030'
    c.colors.hints.fg = '#e8e8e8'
  '';
}
