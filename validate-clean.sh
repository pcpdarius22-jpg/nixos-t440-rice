#!/usr/bin/env bash
# Static and helper checks for the foundation tree. Installs nothing, changes
# nothing. Exit 0 = every check passed.
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
fail=0
ok(){ printf 'OK   %s\n' "$1"; }
bad(){ printf 'FAIL %s\n' "$1"; fail=1; }
info(){ printf 'INFO %s\n' "$1"; }

printf 'Foundation pre-install static/regression validation\n\n'

printf 'Shell syntax\n'
for f in "$ROOT/install-clean.sh" "$ROOT/validate-clean.sh" "$ROOT/system/scripts/"* "$ROOT/tools/"*.sh; do
  if bash -n "$f"; then ok "bash: ${f#$ROOT/}"; else bad "bash: ${f#$ROOT/}"; fi
done

printf '\nRelease inputs\n'
grep -Fq 'github:NixOS/nixpkgs/nixos-26.11' "$ROOT/flake.nix" && ok 'nixpkgs input is nixos-26.11' || bad 'nixpkgs input release'
grep -Fq '"ref": "nixos-26.11"' "$ROOT/flake.lock" && ok 'flake.lock pins nixpkgs 26.11' || bad 'flake.lock nixpkgs ref'
! grep -Fq 'nixos-26.05' "$ROOT/flake.lock" && ok 'no 26.05 input left in flake.lock' || bad 'stale 26.05 input'
grep -Fq 'system.stateVersion = "26.05"' "$ROOT/system/foundation.nix" && ok 'system stateVersion stays 26.05' || bad 'system stateVersion'
grep -Fq 'users.users.eyit' "$ROOT/system/foundation.nix" && ok 'system account is eyit' || bad 'system account name'
! grep -rFq 'sloth' "$ROOT/system" "$ROOT/flake.nix" "$ROOT/install-clean.sh" && ok 'no old account name left' || bad 'stale old account name'

printf '\nFoundation only, no desktop layer\n'
[ ! -e "$ROOT/system/desktop.nix" ] && ok 'no desktop module' || bad 'desktop module still present'
[ ! -e "$ROOT/user" ] && ok 'no user dotfile tree' || bad 'user tree still present'
! grep -Fq 'home-manager' "$ROOT/flake.nix" && ok 'no Home Manager input' || bad 'Home Manager still wired in'
! grep -Fq 'home-manager' "$ROOT/flake.lock" && ok 'no Home Manager lock entry' || bad 'Home Manager in lock'
if grep -Eq 'programs\.sway|waybar|qutebrowser|foot|flatpak|getty|swaylock' \
     "$ROOT/system/foundation.nix" "$ROOT/system/power.nix" "$ROOT/system/audio.nix"; then
  bad 'desktop packages leaked into the foundation'
else
  ok 'foundation has no desktop coupling'
fi
grep -Fq './foundation.nix' "$ROOT/system/configuration.nix" \
  && grep -Fq './power.nix' "$ROOT/system/configuration.nix" \
  && grep -Fq './audio.nix' "$ROOT/system/configuration.nix" \
  && ok 'configuration imports foundation, power and audio' || bad 'configuration imports'
for mod in foundation power audio; do
  [ -s "$ROOT/system/$mod.nix" ] && ok "module present: system/$mod.nix" || bad "missing module: system/$mod.nix"
done

printf '\nBoot and recovery\n'
grep -Fq 'configurationLimit = 10;' "$ROOT/system/foundation.nix" && ok 'ten visible boot generations' || bad 'boot generation limit'
grep -Fq 'editor = true;' "$ROOT/system/foundation.nix" && ok 'boot menu editor enabled for rescue' || bad 'boot editor'
grep -Fq 'boot.loader.efi.canTouchEfiVariables = true;' "$ROOT/system/foundation.nix" && ok 'NVRAM boot entry allowed' || bad 'EFI variables'
grep -Fq -- '--delete-generations +10' "$ROOT/system/foundation.nix" && ok 'ten generations kept before GC' || bad 'generation retention'
grep -Fq 'boot.tmp.cleanOnBoot = true;' "$ROOT/system/foundation.nix" && ok '/tmp cleaned on boot' || bad 'tmp clean'
grep -Fq '"kernel.sysrq" = 1;' "$ROOT/system/foundation.nix" && ok 'SysRq rescue keys enabled' || bad 'sysrq'
grep -Fq 'passwd root' "$ROOT/install-clean.sh" && ok 'root recovery password is set at install' || bad 'root recovery password'
grep -Fq 'hardware.cpu.intel.updateMicrocode = true;' "$ROOT/system/foundation.nix" && ok 'Intel microcode updates enabled' || bad 'microcode'
grep -Fq 'hardware.enableRedistributableFirmware = true;' "$ROOT/system/foundation.nix" && ok 'WiFi/Bluetooth firmware enabled' || bad 'firmware'
grep -Fq 'services.fwupd.enable = true;' "$ROOT/system/foundation.nix" && ok 'fwupd enabled' || bad 'fwupd'

printf '\nInstaller safety\n'
grep -Fq 'This clean-install package intentionally ships no disk UUIDs' "$ROOT/system/hardware-configuration.nix" && ok 'hardware config is a deliberate placeholder' || bad 'hardware placeholder'
grep -Fq 'flake check "path:$WORK"' "$ROOT/install-clean.sh" && ok 'flake check runs before installation' || bad 'pre-install flake check'
grep -Fq 'target must be a whole disk' "$ROOT/install-clean.sh" && grep -Fq 'lsblk -dn -o TYPE' "$ROOT/install-clean.sh" && ok 'whole-disk target guard' || bad 'whole-disk guard'
grep -Fq 'target is marked removable' "$ROOT/install-clean.sh" && ok 'removable-media erase guard' || bad 'removable-media guard'
grep -Fq "mkfs.ext4 -F -m 1" "$ROOT/install-clean.sh" && ok 'ext4 root reserves 1%' || bad 'ext4 reserved blocks'
grep -Fq 'rm -rf "$WORK/.git"' "$ROOT/install-clean.sh" && ok 'bootstrap Git remote stripped' || bad 'Git bootstrap isolation'
grep -Fq 'foundation clean-install baseline' "$ROOT/install-clean.sh" && ok 'local Git baseline created' || bad 'Git baseline'
! grep -Fq 'magick' "$ROOT/install-clean.sh" && ok 'installer needs no image tools' || bad 'image tool dependency'

printf '\nStorage, memory and power\n'
grep -Fq 'SystemMaxUse = "500M"' "$ROOT/system/foundation.nix" && ok 'journal size capped' || bad 'journal cap'
grep -Fq 'services.journald.settings.Journal' "$ROOT/system/foundation.nix" && ok 'journal cap uses the 26.11 typed settings' || bad 'journal cap option'
grep -Fq 'services.fstrim.enable = true;' "$ROOT/system/foundation.nix" && ok 'weekly TRIM enabled' || bad 'fstrim'
grep -Fq 'settings.swap.enable' "$ROOT/system/power.nix" \
  && grep -Fq 'sizeMiB = 4096;' "$ROOT/rice-settings.nix" \
  && ok 'disk swap safety net configured' || bad 'swap file'
grep -Fq 'zramSwap' "$ROOT/system/power.nix" && grep -Fq 'memoryPercent = 25;' "$ROOT/system/power.nix" && ok 'modest 25% zram' || bad 'zram'
grep -Fq 'systemd.oomd.enable = false;' "$ROOT/system/power.nix" && ok 'unused userspace OOM daemon disabled' || bad 'oomd policy'
grep -Fq 'CPU_SCALING_GOVERNOR_ON_AC = "schedutil";' "$ROOT/system/power.nix" \
  && grep -Fq 'CPU_SCALING_GOVERNOR_ON_BAT = "schedutil";' "$ROOT/system/power.nix" \
  && ok 'Haswell governor uses schedutil' || bad 'CPU governor'
grep -Fq 'STOP_CHARGE_THRESH_BAT0 = 80;' "$ROOT/system/power.nix" \
  && grep -Fq 'STOP_CHARGE_THRESH_BAT1 = 80;' "$ROOT/system/power.nix" \
  && ok 'both batteries stop charging at 80%' || bad 'charge threshold'
grep -Fq 'services.thermald.enable = true;' "$ROOT/system/power.nix" && ok 'thermald enabled' || bad 'thermald'
! grep -Fq 'libvdpau-va-gl' "$ROOT/system/foundation.nix" && ok 'unused VDPAU bridge absent' || bad 'unused VDPAU bridge'

printf '\nConsole\n'
grep -Fq 'console.font = "Lat2-Terminus16";' "$ROOT/system/foundation.nix" && ok 'readable console font' || bad 'console font'
grep -Fq 'console.packages = [ pkgs.terminus_font ];' "$ROOT/system/foundation.nix" && ok 'console font package declared' || bad 'console font package'

printf '\nAudio profile\n'
grep -Fq 'studioQuantum = 512;' "$ROOT/rice-settings.nix" && ok 'studio quantum 512' || bad 'studio quantum'
grep -Fq 'safeQuantum = 1024;' "$ROOT/rice-settings.nix" && ok 'safe quantum 1024' || bad 'safe quantum'
grep -Fq '"default.clock.quantum" = studio;' "$ROOT/system/audio.nix" && ok 'PipeWire default follows the studio setting' || bad 'PipeWire quantum'
grep -Fq 'alsa.support32Bit = true;' "$ROOT/system/audio.nix" && ok '32-bit ALSA support' || bad '32-bit ALSA'
grep -Fq 'priority.session = 3000' "$ROOT/system/audio.nix" && ok 'USB interface wins the default sink' || bad 'default sink rule'
grep -Fq '51-esi-u22xt-default.conf' "$ROOT/system/audio.nix" && ok 'sink rule ships as a WirePlumber config package' || bad 'sink config package'
grep -Fq 'alsa_output\\.usb-' "$ROOT/system/audio.nix" && ok 'sink rule matches USB cards' || bad 'sink rule match'

printf '\nDesk checks in system-doctor\n'
grep -Fq 'section "Displays"' "$ROOT/system/scripts/system-doctor" && ok 'doctor reports the displays' || bad 'doctor displays'
grep -Fq 'section "Default audio sink"' "$ROOT/system/scripts/system-doctor" && ok 'doctor reports the default sink' || bad 'doctor sink'
grep -Fq 'want_main="1920x1080@75"' "$ROOT/system/scripts/system-doctor" && ok 'doctor expects 1920x1080@75' || bad 'doctor expected mode'
grep -Fq 'want_panel_x=1920' "$ROOT/system/scripts/system-doctor" && ok 'doctor expects the panel at x=1920' || bad 'doctor panel position'
grep -Fq 'alsa_output.usb-' "$ROOT/system/scripts/system-doctor" && ok 'doctor expects the USB interface as sink' || bad 'doctor sink match'
grep -Fq '/sys/class/drm' "$ROOT/system/scripts/system-doctor" && ok 'doctor reads screens without a desktop' || bad 'doctor DRM check'
doctor_out="$(bash "$ROOT/system/scripts/system-doctor" 2>&1 || true)"
printf '%s' "$doctor_out" | grep -Fq '== Displays ==' && ok 'doctor runs and prints the display section' || bad 'doctor display section'
printf '%s' "$doctor_out" | grep -Fq '== Default audio sink ==' && ok 'doctor runs and prints the sink section' || bad 'doctor sink section'

printf '\nDocs and manual\n'
[ -s "$ROOT/docs/LAPTOP-STEPS.md" ] && ok 'laptop steps present' || bad 'laptop steps'
[ -s "$ROOT/docs/MANUAL-REVIEW.md" ] && ok 'manual review present' || bad 'manual review'
[ -s "$ROOT/docs/DESKTOP-NOTES.md" ] && ok 'saved desktop notes present' || bad 'desktop notes'
[ -s "$ROOT/docs/nixos-manual-26.11.html" ] && ok 'offline 26.11 manual present' || bad 'offline manual'
[ -x "$ROOT/tools/check-manual-options.sh" ] && ok 'manual option checker present' || bad 'manual option checker'

if command -v nix >/dev/null 2>&1 && ! grep -Fq 'assertion = false;' "$ROOT/system/hardware-configuration.nix"; then
  nix --extra-experimental-features 'nix-command flakes' flake check "path:$ROOT" && ok 'nix flake check' || bad 'nix flake check'
else
  info 'Full Nix evaluation is deferred: the tree ships an invalid hardware placeholder. install-clean.sh replaces it and runs nix flake check before nixos-install.'
fi

printf '\n'
if [ "$fail" -eq 0 ]; then
  printf 'ALL AVAILABLE STATIC/HELPER TESTS PASSED\n'
else
  printf 'VALIDATION FAILED\n'
fi
exit "$fail"
