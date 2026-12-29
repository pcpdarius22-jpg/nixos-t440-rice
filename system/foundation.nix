# Foundation: everything the laptop needs to boot, connect, log in and recover.
# No window manager, no desktop packages, no session scripts live here.
# Power tuning is in ./power.nix, audio in ./audio.nix. Both are pulled in by
# ./configuration.nix.
{ lib, pkgs, ... }:

{
  # ── Boot ───────────────────────────────────────────────────────────────────
  # systemd-boot with several entries is the main "do not brick me" feature:
  # if a new generation is bad, pick an older one in the boot menu.
  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 10;
    # The on-screen editor lets you add "init=/bin/sh" at boot for rescue.
    editor = true;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  # /tmp starts empty on every boot; no stale lock files or sockets.
  boot.tmp.cleanOnBoot = true;

  boot.kernel.sysctl = {
    # Magic SysRq stays on so Alt+SysRq+REISUB can reboot a hung machine.
    "kernel.sysrq" = 1;
    # The laptop swaps into zram first (see ./power.nix), so a high swappiness
    # is cheap and keeps more free RAM for applications.
    "vm.swappiness" = 100;
    # Small swap reads; better for zram and for laptop SSDs.
    "vm.page-cluster" = 0;
    # Write back dirty pages in fewer, larger batches (15 s) instead of every
    # 5 s. This is the laptop tuning Windows and macOS also do: fewer wakeups,
    # longer SSD idle time. Trade-off: a power cut or a hard hang can lose up to
    # 15 s of unsaved file data instead of 5 s. A clean shutdown loses nothing.
    "vm.dirty_writeback_centisecs" = 1500;
    "vm.dirty_expire_centisecs" = 3000;
    # This is the NMI lockup detector (it uses a performance counter), not the
    # iTCO hardware watchdog. Nothing here needs it, and it keeps a CPU awake.
    # It is a standard laptop power tuneable.
    "kernel.nmi_watchdog" = 0;
  };

  # ── Hardware ───────────────────────────────────────────────────────────────
  # WiFi and Bluetooth need the redistributable Intel firmware blobs.
  hardware.enableRedistributableFirmware = true;
  # Haswell CPU microcode fixes; loaded from initrd before the kernel starts.
  hardware.cpu.intel.updateMicrocode = true;

  hardware.bluetooth = {
    enable = true;
    # Keep the radio off at boot. Turn it on with blueman-manager (Super+Shift+b) or
    # from the quick settings menu.
    powerOnBoot = false;
  };

  # ThinkPad T440: Haswell i5-4300U + Intel HD 4400.
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [ intel-vaapi-driver ];
  };
  # Haswell is Gen7.5: the i965 driver is the right one (iHD needs Broadwell or
  # newer). sessionVariables are set by PAM at login, so graphical programs see
  # this too; environment.variables only reaches login shells.
  environment.sessionVariables.LIBVA_DRIVER_NAME = "i965";

  # Firmware updates (BIOS/SSD) from the vendor when they exist.
  services.fwupd.enable = true;

  # smartd reads the SMART data of the SSD and writes a warning to the journal
  # before the disk fails. A warning also shows on the text console (`wall`).
  # No mail agent is installed, so read the warnings with `journalctl -t smartd`.
  services.smartd.enable = true;

  # ── Network ────────────────────────────────────────────────────────────────
  networking.hostName = "thinkpad";
  networking.networkmanager.enable = true;
  # VPN plugins. 26.11 does not ship any by default. Proton VPN uses the
  # WireGuard protun plugin (from proton-vpn-api-core) and can fall back to
  # OpenVPN. Both packages also install their D-Bus policies for NetworkManager.
  networking.networkmanager.plugins = with pkgs; [
    networkmanager-openvpn
    python3Packages.proton-vpn-api-core
  ];
  # Wi-Fi power saving is off. ./power.nix sets the same value for TLP: the
  # Intel 7260 in the T440 drops links when power saving is on, and two programs
  # that set different values make the card switch state at random.
  networking.networkmanager.wifi.powersave = false;
  networking.firewall.enable = true;

  # ── Locale and time ────────────────────────────────────────────────────────
  time.timeZone = "Europe/Bucharest";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "us";
  # Readable console, because the text-only fallback must stay usable.
  # The font name is looked up in console.packages, so the package that ships
  # it must be listed too, or setfont finds nothing and keeps the default font.
  console.font = "Lat2-Terminus16";
  console.packages = [ pkgs.terminus_font ];

  # ── Nix ────────────────────────────────────────────────────────────────────
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    # Hard links identical files in the store; saves SSD space.
    auto-optimise-store = true;
  };
  nixpkgs.config.allowUnfree = true;

  # ── Logging ────────────────────────────────────────────────────────────────
  # Persistent journal, but capped so it can never fill the root filesystem.
  # NixOS 26.11 moved these keys into the typed Journal settings.
  services.journald.settings.Journal = {
    SystemMaxUse = "500M";
    SystemMaxFileSize = "50M";
    RuntimeMaxUse = "100M";
  };

  # ── Security ───────────────────────────────────────────────────────────────
  # Needed for graphical and terminal privilege prompts (udisksctl, nmcli...).
  security.polkit.enable = true;

  # ── Storage ────────────────────────────────────────────────────────────────
  # Weekly TRIM keeps the SSD write performance predictable. fstrim is used
  # instead of the "discard" mount option: batching is faster on SATA SSDs.
  services.fstrim.enable = true;
  # Do not write a file access time on every read. This is the default on macOS
  # and FreeBSD with soft updates, and it removes a large share of small writes.
  fileSystems."/".options = lib.mkAfter [ "noatime" ];
  # On-demand mount of USB media through udisksctl; no automounter daemon.
  services.udisks2.enable = true;

  # ── Maintenance ────────────────────────────────────────────────────────────
  # Keep ten system generations so a bad update can always be rolled back.
  # The timer only trims generations beyond that and then frees the store.
  systemd.services.nixos-generation-trimmer = {
    description = "Trim old NixOS system generations";
    serviceConfig = {
      Type = "oneshot";
      Nice = 19;
      IOSchedulingClass = "idle";
    };
    script = ''
      ${pkgs.nix}/bin/nix-env -p /nix/var/nix/profiles/system --delete-generations +10 || true
      ${pkgs.nix}/bin/nix-collect-garbage
    '';
  };
  systemd.timers.nixos-generation-trimmer = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "weekly";
      Persistent = true;
    };
  };

  # ── Diagnostic tools ───────────────────────────────────────────────────────
  # `system-doctor` is a read-only health report for this foundation.
  environment.systemPackages = with pkgs; [
    git
    curl
    jq
    unzip
    libva-utils
    pciutils
    usbutils
    lm_sensors
    smartmontools
    (writeShellScriptBin "system-doctor" (builtins.readFile ./scripts/system-doctor))
    # Non-activating check: evaluates and builds, switches nothing.
    # `path:` makes Nix read the working tree. Without it, /etc/nixos is a Git
    # repository and Nix copies only committed files: a new module would be
    # ignored and the check would quietly build the old system.
    (writeShellScriptBin "system-check" ''
      exec ${pkgs.nixos-rebuild}/bin/nixos-rebuild build --flake path:/etc/nixos#thinkpad "$@"
    '')
  ];

  # ── Users ──────────────────────────────────────────────────────────────────
  users.users.eyit = {
    isNormalUser = true;
    shell = pkgs.bashInteractive;
    extraGroups = [ "wheel" "networkmanager" "audio" "video" ];
    # The password is set once by install-clean.sh with `passwd eyit`.
  };

  # First release this system was installed with. Keep it at 26.05 even after
  # the inputs moved to 26.11; it only marks release-note defaults.
  system.stateVersion = "26.05";
}
