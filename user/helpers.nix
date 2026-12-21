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
  home.file.".local/bin/reaper-check"       = { source = ./scripts/reaper-check; executable = true; };
  home.file.".local/bin/win-plugin"         = { source = ./scripts/win-plugin; executable = true; };
  home.file.".local/bin/nix-pull"           = { source = ./scripts/nix-pull; executable = true; };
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
  # The file name is the one that the REAPER package uses:
  # share/applications/cockos-reaper.desktop. This copy goes to
  # ~/.local/share/applications, which comes first in the search path, so it
  # replaces the packaged entry and the grid keeps one icon. The icon name
  # `cockos-reaper` comes from the packaged file. A plain `reaper` name showed a
  # grey gear, because that icon does not exist.
  #
  # A plain text file is used on purpose. `xdg.desktopEntries` wrote nothing on
  # this machine: ~/.local/share/applications stayed empty, so the grid kept the
  # packaged entry, which starts REAPER without `pw-jack`. A text file always
  # lands, and it is easy to read.
  #
  # The full path to the helper is used on purpose. The app grid does not always
  # get ~/.local/bin on PATH, and a failed lookup makes the icon do nothing or
  # start the plain binary, which then fails with "JACK: error creating client".
  home.file.".local/share/applications/cockos-reaper.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=REAPER
    GenericName=Digital Audio Workstation
    Comment=Audio recording and editing
    Exec=${config.home.homeDirectory}/.local/bin/reaper-pw %F
    Icon=cockos-reaper
    Terminal=false
    Categories=AudioVideo;Audio;AudioVideoEditing;Recorder;
    MimeType=application/x-reaper-project;application/x-reaper-project-backup;application/x-reaper-theme;
    StartupNotify=true
    StartupWMClass=REAPER
  '';

  # Keep audio tuning in one obvious source file and emit a shell-readable copy.
  home.file.".config/rice/audio.env".text = ''
    RICE_AUDIO_RATE=${toString rice.audio.rate}
    RICE_STUDIO_QUANTUM=${toString rice.audio.studioQuantum}
    RICE_SAFE_QUANTUM=${toString rice.audio.safeQuantum}
  '';
}
