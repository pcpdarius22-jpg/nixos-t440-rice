{ config, lib, pkgs, ... }:
{
  home.username = "eyit";
  home.homeDirectory = "/home/eyit";
  # Fresh NixOS 26.05 install: keep this pinned from now on.
  home.stateVersion = "26.05";

  imports = [ ./apps.nix ./helpers.nix ];

  home.sessionPath = [ "$HOME/.local/bin" ];

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    TERMINAL = "kitty";
  };

  # NixOS apps change only when you run nix-switch (flake.lock is pinned).
  # Flatpak apps do not update on their own either; update them with
  # `flatpak update`. Pin one Flatpak app with flatpak-pin if you want to hold
  # it at its current version.

  # First switch after the move to niri + Dux Shell: write the starter niri
  # config and the DMS keybinds/colors/layout fragments once. Later switches
  # see ~/.config/niri/config.kdl and do nothing, so DMS settings made in the
  # GUI stay. `--no-systemd` makes the niri config start `dms run` itself;
  # system/desktop.nix turns the DMS user service off for that reason.

  programs.bash = {
    enable = true;
    bashrcExtra = ''
      # The helpers are Home Manager files in ~/.local/bin.
      case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) PATH="$HOME/.local/bin:$PATH"; export PATH ;;
      esac
      PS1='\u@\h\w $ '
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

  home.activation.dmsFirstSetup = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -e "$HOME/.config/niri/config.kdl" ]; then
      run ${pkgs.dux-shell}/bin/dms setup headless --compositor niri --terminal kitty --no-systemd --skip-existing || true
    fi
  '';

  programs.home-manager.enable = true;
}
