# Battery, thermal and memory policy for the ThinkPad T440.
# Nothing here changes boot behavior; a failed setting costs battery life,
# not the installation.
{ config, lib, pkgs, ... }:

let
  settings = import ../rice-settings.nix;
in
{
  # Haswell has no modern standby (S0ix). "deep" is ACPI S3: the machine really
  # powers down and holds the session in RAM. A kernel that picks "s2idle"
  # instead keeps most of the chipset awake and drains the battery overnight,
  # so the sleep state is pinned here.
  boot.kernelParams = [ "mem_sleep_default=deep" ];

  # TLP is the single owner of CPU, disk and battery power settings.
  services.tlp = {
    enable = true;
    settings = {
      # Haswell has no HWP, so from kernel 5.7 on intel_pstate runs in passive
      # mode (driver name "intel_cpufreq") and schedutil is available: it is the
      # kernel default on this path. Do not set "powersave" here: on
      # intel_cpufreq it pins the CPU near its lowest frequency.
      # Check on the laptop: `tlp-stat -p` shows the driver and the governors.
      CPU_SCALING_GOVERNOR_ON_AC = "schedutil";
      CPU_SCALING_GOVERNOR_ON_BAT = "schedutil";
      CPU_ENERGY_PERF_POLICY_ON_AC = "balance_performance";
      CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_power";
      # Wi-Fi power saving stays off on AC and on battery. The Intel 7260 card
      # in the T440 slows down and drops links when power saving is on. TLP's
      # own defaults are off on AC and on on battery, so the battery value is
      # written out here to keep one value. NetworkManager sets the same in
      # ./foundation.nix, so the two programs agree and the card stays stable.
      WIFI_PWR_ON_AC = "off";
      WIFI_PWR_ON_BAT = "off";
      # The ESI U22 XT is a USB audio interface. TLP autosuspends USB devices by
      # default, and a sleeping audio interface clicks, drops out or disappears
      # in the middle of a session. A little battery is worth a stable session.
      USB_AUTOSUSPEND = 0;
      # T440 has an internal and an external battery.
      START_CHARGE_THRESH_BAT0 = 75;
      STOP_CHARGE_THRESH_BAT0 = 80;
      START_CHARGE_THRESH_BAT1 = 75;
      STOP_CHARGE_THRESH_BAT1 = 80;
    };
  };

  # Thermal daemon stays on: Haswell laptops throttle hard without it.
  services.thermald.enable = true;

  # Plasma 6 enables power-profiles-daemon by default (mkDefault true). This
  # laptop uses TLP instead, and the two conflict, so turn it off here.
  services.power-profiles-daemon.enable = false;

  # Compressed RAM swap. Priority 100 means the kernel fills zram before it
  # touches the disk swap file below.
  zramSwap = {
    enable = true;
    memoryPercent = 25;
    priority = 100;
  };

  # Disk swap is a safety net for heavy sessions, not the main swap.
  # 12 GB RAM + 3 GB zram is usually enough, so keep the file small.
  # Hibernation is deliberately not configured: it needs a resume offset for a
  # swap file, and a failed resume is a common way to lose a working system.
  swapDevices = lib.optional settings.swap.enable {
    device = "/var/lib/swapfile";
    size = settings.swap.sizeMiB;
    priority = 10;
  };

  # The kernel OOM killer plus zram is preferred over a second userspace
  # OOM daemon on a workstation.
  systemd.oomd.enable = false;
}
