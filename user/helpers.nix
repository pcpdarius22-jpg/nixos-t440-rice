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

  # The app grid icon must start REAPER through the helper, not by itself. A
  # plain start has no `pw-jack`, so REAPER finds no audio device.
  xdg.desktopEntries.reaper = {
    name = "REAPER";
    genericName = "Digital Audio Workstation";
    exec = "reaper-pw %f";
    icon = "reaper";
    categories = [ "AudioVideo" "Audio" "Qt" ];
    mimeType = [ "application/x-reaper-project" ];
    startupNotify = true;
  };

  # Keep audio tuning in one obvious source file and emit a shell-readable copy.
  home.file.".config/rice/audio.env".text = ''
    RICE_AUDIO_RATE=${toString rice.audio.rate}
    RICE_STUDIO_QUANTUM=${toString rice.audio.studioQuantum}
    RICE_SAFE_QUANTUM=${toString rice.audio.safeQuantum}
  '';
}
