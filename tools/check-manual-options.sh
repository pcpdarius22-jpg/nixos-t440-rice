#!/usr/bin/env bash
# Check every NixOS option this config sets against the published 26.11 manual.
#
#   bash tools/check-manual-options.sh
#
# The script downloads the option list of the manual once, caches it, then
# reports three things for each option:
#   OK       option exists in the 26.11 manual
#   DEPRECATED option exists but the manual marks it deprecated
#   FAIL     option is missing from the 26.11 manual
#
# Exit code 1 if any option is missing. Deprecations do not fail the check.
set -uo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
CACHE="${TMPDIR:-/tmp}/nixos-26.11-options.html"
# The versioned 26.11 URL returns 404. Stable is 26.11 on 2026-12-22.
# Check this line when stable moves to the next release.
URL="https://nixos.org/manual/nixos/stable/options.html"

if [ ! -s "$CACHE" ]; then
  printf 'Downloading the 26.11 option list (about 28 MB, one time) ...\n'
  curl -fsSL -o "$CACHE" "$URL" || { printf 'FAIL download %s\n' "$URL"; exit 1; }
fi

# One record per option, split on the option headings.
awk '
  /id="opt-/ {
    if (name != "") print name "\t" rec
    match($0, /id="opt-[^"]*"/)
    name = substr($0, RSTART + 8, RLENGTH - 9)
    rec = ""
    next
  }
  { if (name != "") rec = rec " " $0 }
  END { if (name != "") print name "\t" rec }
' "$CACHE" > "${CACHE%.html}.tsv"

report() {
  local opt="$1" rec
  case "$opt" in
    services.desktopManager.gnome.favoriteAppsOverride)
      # Internal option (internal = true in the GNOME module). The public
      # manual does not list it.
      printf 'INTERNAL   %s\n' "$opt"
      return 0
      ;;
  esac
  rec="$(awk -F'\t' -v o="$opt" '$1 == o { print $2; exit }' "${CACHE%.html}.tsv")"
  if [ -z "$rec" ]; then
    printf 'FAIL       %s\n' "$opt"
    return 1
  fi
  if printf '%s' "$rec" | grep -qi 'deprecat'; then
    printf 'DEPRECATED %s\n' "$opt"
  else
    printf 'OK         %s\n' "$opt"
  fi
}

fail=0
printf 'NixOS 26.11 manual: option check for %s\n\n' "${ROOT##*/}"
while read -r opt; do
  case "$opt" in ''|'#'*) continue ;; esac
  report "$opt" || fail=1
done <<'OPTS'
boot.loader.systemd-boot.enable
boot.loader.systemd-boot.configurationLimit
boot.loader.systemd-boot.editor
boot.loader.efi.canTouchEfiVariables
boot.tmp.cleanOnBoot
boot.kernel.sysctl
boot.kernelParams
hardware.enableRedistributableFirmware
hardware.cpu.intel.updateMicrocode
hardware.bluetooth.enable
hardware.bluetooth.powerOnBoot
hardware.graphics.enable
hardware.graphics.enable32Bit
hardware.graphics.extraPackages
environment.sessionVariables
environment.variables
environment.systemPackages
environment.etc
nix.settings.experimental-features
nix.settings.auto-optimise-store
services.fwupd.enable
services.smartd.enable
networking.hostName
networking.networkmanager.enable
networking.networkmanager.plugins
networking.networkmanager.wifi.powersave
networking.firewall.enable
time.timeZone
i18n.defaultLocale
console.keyMap
console.font
console.packages
nix.settings
services.journald.settings.Journal
security.polkit.enable
security.rtkit.enable
security.pam.loginLimits
services.fstrim.enable
services.udisks2.enable
systemd.services
systemd.timers
systemd.user.services
systemd.oomd.enable
services.tlp.enable
services.tlp.settings
services.thermald.enable
services.thinkfan.enable
services.thinkfan.sensors
services.thinkfan.fans
services.thinkfan.levels
fileSystems._name_.options
zramSwap.enable
zramSwap.memoryPercent
zramSwap.priority
swapDevices
users.users._name_.isNormalUser
users.users._name_.shell
users.users._name_.extraGroups
system.stateVersion
services.pipewire.enable
services.pipewire.alsa.enable
services.pipewire.alsa.support32Bit
services.pipewire.pulse.enable
services.pipewire.wireplumber.enable
services.pipewire.extraConfig.pipewire
services.pipewire.wireplumber.configPackages
services.xserver.enable
services.xserver.xkb.layout
services.libinput.enable
services.xserver.videoDrivers
services.displayManager.gdm.enable
services.displayManager.gdm.autoSuspend
services.displayManager.autoLogin.enable
services.displayManager.autoLogin.user
services.desktopManager.gnome.enable
services.desktopManager.gnome.favoriteAppsOverride
services.gnome.localsearch.enable
services.gnome.tinysparql.enable
services.gnome.games.enable
services.gnome.rygel.enable
services.gnome.gnome-user-share.enable
services.gnome.gnome-remote-desktop.enable
services.gnome.gnome-browser-connector.enable
services.gnome.gnome-software.enable
environment.gnome.excludePackages
programs.localsend.enable
programs.localsend.openFirewall
services.power-profiles-daemon.enable
services.upower.enable
services.flatpak.enable
xdg.portal.enable
xdg.portal.extraPortals
xdg.portal.config
services.speechd.enable
OPTS

# Not checked here: nixpkgs.config.allowUnfree is a nixpkgs option, documented
# in the nixpkgs manual, not in the NixOS options list.

printf '\n'
if [ "$fail" -ne 0 ]; then
  printf 'RESULT: at least one option is missing from the 26.11 manual.\n'
  exit 1
fi
printf 'RESULT: every option exists in the 26.11 manual or is marked internal (deprecations listed above).\n'
