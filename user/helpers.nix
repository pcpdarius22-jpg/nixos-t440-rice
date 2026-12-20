{ config, lib, pkgs, ... }:
let
  rice = import ../rice-settings.nix;
in
{
  # Shell helpers. These are plain text files in the repo on purpose: changing
  # one is a small edit, not a rebuild of a custom binary.
  home.file.".local/bin/audio-lowlatency"   = { source = ./scripts/audio-lowlatency; executable = true; };
  home.file.".local/bin/audio-normal"       = { source = ./scripts/audio-normal; executable = true; };
  home.file.".local/bin/reaper-pw"          = { source = ./scripts/reaper-pw; executable = true; };
  home.file.".local/bin/rice-doctor"        = { source = ./scripts/rice-doctor; executable = true; };
  home.file.".local/bin/rice-check"         = { source = ./scripts/rice-check; executable = true; };
  home.file.".local/bin/rice-fetch"         = { source = ./scripts/rice-fetch; executable = true; };
  home.file.".local/bin/rice-yazi"          = { source = ./scripts/rice-yazi; executable = true; };
  home.file.".local/bin/nix-sync"           = { source = ./scripts/nix-sync; executable = true; };
  home.file.".local/bin/nix-test"           = { source = ./scripts/nix-test; executable = true; };
  home.file.".local/bin/nix-apply"          = { source = ./scripts/nix-apply; executable = true; };
  home.file.".local/bin/nix-rollback"       = { source = ./scripts/nix-rollback; executable = true; };
  home.file.".local/bin/nix-snapshot"       = { source = ./scripts/nix-snapshot; executable = true; };
  home.file.".local/bin/flatpak-bootstrap"  = { source = ./scripts/flatpak-bootstrap; executable = true; };

  # The app grid must start REAPER through the helper, not by itself. A plain
  # start has no `pw-jack`, so REAPER finds no audio device.
  #
  # The key `cockos-reaper` is the file name that the REAPER package uses:
  # share/applications/cockos-reaper.desktop. Home Manager writes to
  # ~/.local/share/applications, which comes first in the search path, so this
  # file replaces the packaged one. A different key made a second icon, and the
  # name `reaper` is not an icon in the theme, so the copy showed a grey gear.
  # The icon name comes from the packaged file: `cockos-reaper`.
  #
  # The full path to the helper is used on purpose. The app grid does not always
  # get ~/.local/bin on PATH, and a failed lookup makes the icon do nothing or
  # start the plain binary, which then fails with "JACK: error creating client".
  xdg.desktopEntries.cockos-reaper = {
    name = "REAPER";
    genericName = "Digital Audio Workstation";
    comment = "Audio recording and editing";
    exec = "${config.home.homeDirectory}/.local/bin/reaper-pw %F";
    icon = "cockos-reaper";
    categories = [ "AudioVideo" "Audio" "AudioVideoEditing" "Recorder" ];
    mimeType = [
      "application/x-reaper-project"
      "application/x-reaper-project-backup"
      "application/x-reaper-theme"
    ];
    startupNotify = true;
    settings = {
      StartupWMClass = "REAPER";
    };
  };

  # Keep audio tuning in one obvious source file and emit a shell-readable copy.
  home.file.".config/rice/audio.env".text = ''
    RICE_AUDIO_RATE=${toString rice.audio.rate}
    RICE_STUDIO_QUANTUM=${toString rice.audio.studioQuantum}
    RICE_SAFE_QUANTUM=${toString rice.audio.safeQuantum}
  '';
}
