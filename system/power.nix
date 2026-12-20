# Battery, thermal and memory policy for the ThinkPad T440.
# Nothing here changes boot behavior; a failed setting costs battery life,
# not the installation.
{ config, lib, pkgs, ... }:

let
  settings = import ../rice-settings.nix;
in
{
  # TLP is the single owner of CPU, disk and battery power settings.
  services.tlp = {
    enable = true;
    settings = {
      # Haswell uses the passive intel_pstate path; schedutil scales well on
      # both AC and battery without pinning the CPU at performance.
      CPU_SCALING_GOVERNOR_ON_AC = "schedutil";
      CPU_SCALING_GOVERNOR_ON_BAT = "schedutil";
      CPU_ENERGY_PERF_POLICY_ON_AC = "balance_performance";
      CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_power";
      # T440 has an internal and an external battery.
      START_CHARGE_THRESH_BAT0 = 40;
      STOP_CHARGE_THRESH_BAT0 = 80;
      START_CHARGE_THRESH_BAT1 = 40;
      STOP_CHARGE_THRESH_BAT1 = 80;
    };
  };

  # Thermal daemon stays on: Haswell laptops throttle hard without it.
  services.thermald.enable = true;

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
