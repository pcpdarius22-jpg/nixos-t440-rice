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
    TERMINAL = "gnome-terminal";
  };

  # NixOS apps change only when you run nix-switch (flake.lock is pinned).
  # Turn off GNOME Software automatic updates for Flatpak apps too. Pin one
  # Flatpak app with flatpak-pin if you want to hold it at its current version.
  dconf.settings."org/gnome/software" = {
    download-updates = false;
    download-updates-notify = false;
  };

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

  programs.home-manager.enable = true;
}
