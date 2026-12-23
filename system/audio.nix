{ pkgs, ... }:
let
  rice = import ../rice-settings.nix;
  rate = rice.audio.rate;
  studio = rice.audio.studioQuantum;
  safe = rice.audio.safeQuantum;
in

assert builtins.elem studio [ 512 1024 ];
assert builtins.elem safe [ 512 1024 ];
assert safe >= studio;
{
  # Realtime scheduling for audio groups.
  security.rtkit.enable = true;

  # Music workstation: avoid HDA codec sleep/wake latency and click/pop risk,
  # move interrupt handling to threads for steadier audio, and run the kernel
  # with full preemption. The NixOS kernel is PREEMPT_DYNAMIC: `preempt=full`
  # is the common pro-audio setting from the Linux audio guides and needs no
  # RT kernel build. It costs a little battery, not stability.
  boot.kernelParams = [
    "threadirqs"
    "preempt=full"
    "snd_hda_intel.power_save=0"
  ];

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;

    # T440 music profile: prioritize stability over chasing tiny buffer sizes.
    # REAPER uses the same 512-frame default through `pw-jack reaper`.
    # audio-safe can temporarily force the safe quantum for very heavy projects.
    #
    # JACK applications are started with the pw-jack wrapper, not through a
    # global libjack path (services.pipewire.jack.enable is deprecated in 26.11):
    # `pw-jack reaper`, `pw-jack ardour`.
    extraConfig.pipewire."92-t440" = {
      "context.properties" = {
        "default.clock.rate" = rate;
        "default.clock.quantum" = studio;
        "default.clock.min-quantum" = 64;
        "default.clock.max-quantum" = safe;
      };
    };
  };

  # The ESI U22 XT is the audio interface of this laptop. USB sound cards get a
  # higher session priority than the internal HDA card, so the interface becomes
  # the default sink as soon as it is plugged in, and the internal card is used
  # when it is not. The Truthear Gate headphones sit in the U22 XT headphone
  # jack, so they follow the same default sink; volume is on the front panel.
  # The rule ships as a config package: that is the supported path in 26.11, and
  # the old environment.etc."wireplumber/..." files no longer work.
  services.pipewire.wireplumber.configPackages = [
    (pkgs.writeTextDir "share/wireplumber/wireplumber.conf.d/51-esi-u22xt-default.conf" ''
      monitor.alsa.rules = [
        {
          # Match only the ESI U22 XT (ALSA card name "U22 XT USB"). A second
          # USB sound card must not take over the default sink. WirePlumber
          # node names use "_" where the card name has spaces.
          matches = [
            { node.name = "~alsa_output\\.usb-.*U22_XT.*"; }
            { node.description = "~.*U22 XT.*"; }
          ]
          actions = {
            update-props = {
              priority.session = 3000;
            }
          }
        }
      ]
    '')
  ];

  security.pam.loginLimits = [
    { domain = "@audio"; type = "-"; item = "rtprio"; value = "95"; }
    { domain = "@audio"; type = "-"; item = "memlock"; value = "unlimited"; }
  ];

  # audio-safe switches the buffer between the studio default and a larger,
  # safer one while the project is open. See system/scripts/audio-safe.
  # `pw-jack` is in the `jack` output of the pipewire package, and `pw-metadata`
  # is in the normal output. The PipeWire module starts its services by full
  # path, so it puts neither tool in PATH. Without these two packages
  # `pw-jack reaper` prints "command not found", and `reaper-pw` stops at its
  # `pw-metadata` line before REAPER starts.
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "audio-safe" (builtins.readFile ./scripts/audio-safe))
    pkgs.pipewire
    pkgs.pipewire.jack
  ];
}
