{ config, lib, pkgs, ... }:
{
  home.username = "eyit";
  home.homeDirectory = "/home/eyit";
  # Fresh NixOS 26.05 install: keep this pinned from now on.
  home.stateVersion = "26.05";

  imports = [ ./apps.nix ./theme.nix ];

  home.sessionPath = [ "$HOME/.local/bin" ];
  fonts.fontconfig = {
    enable = true;
    # The rice asks for the bitmap face by name. Only the generic monospace
    # fallback changes, so web pages and documents stay natural.
    defaultFonts.monospace = [ "PxPlus IBM VGA 8x16" ];
  };

  home.sessionVariables = {
    XDG_CONFIG_HOME = "$HOME/.config";
    XDG_CACHE_HOME = "$HOME/.cache";
    XDG_DATA_HOME = "$HOME/.local/share";
    TERMINAL = "xterm";
    EDITOR = "nvim";
    VISUAL = "nvim";
    BROWSER = "qutebrowser";
  };

  # The X session. Home Manager writes ~/.xinitrc, and startx reads it.
  xsession = {
    enable = true;
    scriptPath = ".xinitrc";
    profileExtra = ''
      # startx inherits this shell, and rice-session lives in ~/.local/bin.
      export PATH="$HOME/.local/bin:$PATH"
      export XDG_SESSION_TYPE=x11
      export XDG_CURRENT_DESKTOP=Fluxbox
      export QT_QPA_PLATFORM=xcb
      export GDK_BACKEND=x11
      export MOZ_ENABLE_WAYLAND=0
      export NIXOS_OZONE_WL=0
      export SDL_VIDEODRIVER=x11
    '';
    initExtra = ''
      rice-display
      xrdb -merge "$HOME/.Xresources"
      # Keep a chosen wallpaper, or fall back to the Plan 9 stippled gray root.
      if [ -x "$HOME/.fehbg" ]; then
        "$HOME/.fehbg"
      else
        xsetroot -mod 4 4 -fg '#b0b0b0' -bg '#606060'
      fi
      # Ten minutes, then lock. The DAW can hold the screen awake itself.
      xset s 600 600
      xss-lock -- /run/wrappers/bin/slock &
      systemctl --user start dunst.service >/dev/null 2>&1 || true
      lxqt-policykit-agent &
      # rice-session starts Fluxbox or FVWM3, whichever rice-wm selected.
      # It replaces this shell, so nothing below runs.
      exec rice-session
    '';
    windowManager.fluxbox = {
      enable = true;
      init = ''
        session.styleFile: /home/eyit/.fluxbox/styles/rio
        session.screen0.toolbar.visible: true
        session.screen0.toolbar.placement: TopCenter
        session.screen0.toolbar.height: 18
        session.screen0.toolbar.widthPercent: 100
        session.screen0.toolbar.alpha: 255
        session.screen0.toolbar.autoHide: false
        session.screen0.toolbar.tools: workspacename, clock
        session.screen0.strftimeFormat: %a %b %d %H:%M
        session.screen0.workspaces: 4
        session.screen0.workspaceNames: 1,2,3,4
        session.screen0.focusModel: ClickToFocus
        session.screen0.autoRaise: true
        session.screen0.clickRaises: true
        session.screen0.defaultDeco: NORMAL
        session.screen0.tab.placement: Top
        session.screen0.tabs.usePixmap: false
        session.screen0.titlebar.left: Stick
        session.screen0.titlebar.right: Minimize Maximize Close
        session.screen0.menu.alpha: 255
        session.screen0.allowRemoteActions: true
        session.screen0.focusNewWindows: true
        session.screen0.opaqueMove: false
        session.screen0.fullMaximization: false
      '';
      keys = ''
        # Plan 9 uses the mouse. These keys are the quick path, not a tiling
        # layout. Super is Mod4.
        Mod4 t :Exec xterm
        Mod4 Return :Exec xterm
        Mod4 d :Exec dmenu_run -fn 'PxPlus IBM VGA 8x16-10' -nb '#000000' -nf '#e8e8e8' -sb '#303030' -sf '#ffffff'
        Mod4 b :Exec qutebrowser
        Mod4 e :Exec xterm -e nvim
        Mod4 y :Exec xterm -e yazi
        Mod4 x :Exec xterm -e htop
        Mod4 w :Exec 9 acme
        Mod4 Shift w :Exec 9 9term
        Mod4 r :Exec reaper-pw
        Mod4 Shift r :Exec env RICE_AUDIO_QUANTUM=1024 reaper-pw
        Mod4 Shift a :Exec xterm -e pulsemixer
        Mod4 Shift n :Exec xterm -e nmtui
        Mod4 Shift b :Exec blueman-manager
        Mod4 Shift f :Exec xterm -e bash -lc 'rice-fetch; exec bash'
        Mod4 Shift m :Exec wallpaper-menu
        Mod4 Shift d :Exec rice-display
        Mod4 p :Exec rice-plumb
        Mod4 o :Exec rice-windows
        Mod4 q :Close
        Mod4 f :Fullscreen
        Mod4 space :Maximize
        Mod4 Tab :NextWindow
        Mod4 Shift Tab :PrevWindow
        Mod4 1 :Workspace 1
        Mod4 2 :Workspace 2
        Mod4 3 :Workspace 3
        Mod4 4 :Workspace 4
        Mod4 Shift 1 :SendToWorkspace 1
        Mod4 Shift 2 :SendToWorkspace 2
        Mod4 Shift 3 :SendToWorkspace 3
        Mod4 Shift 4 :SendToWorkspace 4
        Mod4 Escape :Exec /run/wrappers/bin/slock
        Mod4 Shift s :Exec systemctl suspend
        Mod4 Shift q :Exec rice-wm stop
        Print :Exec sh -c 'maim -s | xclip -selection clipboard -t image/png'
        Mod4 Print :Exec sh -c 'mkdir -p ~/Pictures/Screenshots && maim ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png'
        XF86AudioRaiseVolume :Exec wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+
        XF86AudioLowerVolume :Exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
        XF86AudioMute :Exec wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
        XF86AudioPlay :Exec playerctl play-pause
        XF86AudioNext :Exec playerctl next
        XF86AudioPrev :Exec playerctl previous
        XF86MonBrightnessUp :Exec brightnessctl set +10%
        XF86MonBrightnessDown :Exec brightnessctl set 10%-
      '';
      menu = ''
        [begin] (rice)
          [exec] (xterm) {xterm}
          [exec] (acme) {9 acme}
          [exec] (9term) {9 9term}
          [exec] (browser) {qutebrowser}
          [exec] (files) {xterm -e yazi}
          [exec] (editor) {xterm -e nvim}
          [exec] (audio) {xterm -e pulsemixer}
          [exec] (network) {xterm -e nmtui}
          [exec] (bluetooth) {blueman-manager}
          [exec] (reaper) {reaper-pw}
          [exec] (wallpaper) {wallpaper-menu}
          [separator]
          [exec] (FVWM rio desktop) {rice-wm fvwm}
          [exec] (Fluxbox desktop) {rice-wm fluxbox}
          [separator]
          [workspaces] (Workspaces)
          [config] (Fluxbox)
          [reconfig] (Reload config)
          [restart] (Restart)
          [exit] (Exit)
        [end]
      '';
      apps = ''
        # Only the quiet content apps get a default workspace. REAPER is left
        # alone on purpose: its main window and plugin windows share the same
        # class, so a class rule would also move or maximize plugin GUIs.
        [app] (class=qutebrowser)
          [Workspace] {2}
        [end]
        [app] (class=Zathura)
          [Workspace] {4}
        [end]
        [app] (class=mpv)
          [Workspace] {4}
        [end]
      '';
    };
  };

  gtk = {
    enable = true;
    colorScheme = "dark";
    font = {
      name = "PxPlus IBM VGA 8x16";
      size = 10;
    };
  };

  programs.bash = {
    enable = true;
    profileExtra = ''
      # Start X only on tty1, and only when no display is active. The rescue
      # file ~/.disable-gui keeps the machine on a text console.
      if [ -z "''${DISPLAY:-}" ] \
         && [ -z "''${WAYLAND_DISPLAY:-}" ] \
         && [ "$(tty 2>/dev/null || true)" = "/dev/tty1" ] \
         && [ ! -e "$HOME/.disable-gui" ]; then
        startx
        printf '\nX exited. Staying on tty1. `touch ~/.disable-gui` disables autostart.\n'
      fi
    '';
    bashrcExtra = ''
      # The rice helpers are Home Manager files in ~/.local/bin.
      case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) PATH="$HOME/.local/bin:$PATH"; export PATH ;;
      esac
      PS1='\[\e[38;5;7m\]\u@\h\[\e[0m\] \w $ '
      alias htop='htop -C'
    '';
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    withRuby = false;
    withPython3 = false;
    initLua = ''
      vim.opt.number = false
      vim.opt.relativenumber = false
      vim.opt.cursorline = false
      vim.opt.termguicolors = true
      vim.opt.signcolumn = "no"
      vim.opt.laststatus = 0
      vim.opt.showmode = false
      vim.opt.ruler = false
      vim.opt.showcmd = false
      vim.opt.cmdheight = 1
      vim.opt.tabstop = 2
      vim.opt.shiftwidth = 2
      vim.opt.expandtab = true
      vim.opt.smartindent = true
      vim.opt.ignorecase = true
      vim.opt.smartcase = true
      vim.opt.updatetime = 250
      local p = vim.fn.expand("~/.config/rice/nvim-colors.lua")
      if vim.fn.filereadable(p) == 1 then dofile(p) end
    '';
  };

  programs.mpv = {
    enable = true;
    config = {
      hwdec = "auto-safe";
      vo = "gpu-next";
      keep-open = "yes";
      save-position-on-quit = "yes";
      osc = "no";
    };
  };

  programs.home-manager.enable = true;
}
