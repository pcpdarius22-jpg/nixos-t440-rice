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
for f in "$ROOT/install-clean.sh" "$ROOT/validate-clean.sh" "$ROOT/system/scripts/"* "$ROOT/user/scripts/"* "$ROOT/tools/"*.sh; do
  if bash -n "$f"; then ok "bash: ${f#$ROOT/}"; else bad "bash: ${f#$ROOT/}"; fi
done

printf '\nRelease inputs\n'
grep -Fq 'github:NixOS/nixpkgs/nixos-26.11' "$ROOT/flake.nix" && ok 'nixpkgs input is nixos-26.11' || bad 'nixpkgs input release'
grep -Fq '"ref": "nixos-26.11"' "$ROOT/flake.lock" && ok 'flake.lock pins nixpkgs 26.11' || bad 'flake.lock nixpkgs ref'
! grep -Fq 'nixos-26.05' "$ROOT/flake.lock" && ok 'no 26.05 input left in flake.lock' || bad 'stale 26.05 input'
grep -Fq 'system.stateVersion = "26.05"' "$ROOT/system/foundation.nix" && ok 'system stateVersion stays 26.05' || bad 'system stateVersion'
grep -Fq 'users.users.eyit' "$ROOT/system/foundation.nix" && ok 'system account is eyit' || bad 'system account name'
! grep -rFq 'sloth' "$ROOT/system" "$ROOT/user" "$ROOT/flake.nix" "$ROOT/install-clean.sh" && ok 'no old account name left' || bad 'stale old account name'

printf '\nFoundation and desktop layer\n'
[ -s "$ROOT/system/desktop.nix" ] && ok 'desktop module present' || bad 'desktop module'
[ -s "$ROOT/user/home.nix" ] && ok 'user dotfile tree present' || bad 'user tree'
grep -Fq 'github:nix-community/home-manager/release-26.11' "$ROOT/flake.nix" && ok 'Home Manager input is release-26.11' || bad 'Home Manager input'
grep -Fq 'home-manager.nixosModules.home-manager' "$ROOT/flake.nix" && ok 'Home Manager module is wired in' || bad 'Home Manager module'
grep -Fq 'home-manager.users.eyit = import ./user/home.nix' "$ROOT/flake.nix" && ok 'Home Manager user is eyit' || bad 'Home Manager user'
grep -Fq '"ref": "release-26.11"' "$ROOT/flake.lock" && ok 'flake.lock pins home-manager 26.11' || bad 'flake.lock home-manager ref'
grep -Fq 'home.username = "eyit"' "$ROOT/user/home.nix" \
  && grep -Fq 'home.stateVersion = "26.05"' "$ROOT/user/home.nix" \
  && ok 'home-manager account is eyit and keeps stateVersion 26.05' || bad 'home-manager account'
grep -Fq './desktop.nix' "$ROOT/system/configuration.nix" && ok 'configuration imports the desktop module' || bad 'desktop import'
# A script with the same name in both trees hides the other one in PATH.
if comm -12 <(printf '%s\n' "$ROOT"/user/scripts/* | xargs -n1 basename | sort) \
            <(printf '%s\n' "$ROOT"/system/scripts/* | xargs -n1 basename | sort) | grep -q .; then
  bad 'a script name exists in both system/scripts and user/scripts'
else
  ok 'no script name is installed twice'
fi
if grep -Eq 'programs\.sway|waybar|foot|qutebrowser|flatpak|getty|swaylock' \
     "$ROOT/system/foundation.nix" "$ROOT/system/power.nix" "$ROOT/system/audio.nix"; then
  bad 'desktop packages leaked into the foundation'
else
  ok 'foundation has no desktop coupling'
fi
grep -Fq './foundation.nix' "$ROOT/system/configuration.nix" \
  && grep -Fq './power.nix' "$ROOT/system/configuration.nix" \
  && grep -Fq './thermal.nix' "$ROOT/system/configuration.nix" \
  && grep -Fq './audio.nix' "$ROOT/system/configuration.nix" \
  && ok 'configuration imports foundation, power, thermal and audio' || bad 'configuration imports'
grep -Fq 'services.getty.autologinOnce = true;' "$ROOT/system/desktop.nix" && ok 'tty autologin runs once per boot' || bad 'autologinOnce'
grep -Fq 'services.xserver = {' "$ROOT/system/desktop.nix" && ok 'X11 server enabled' || bad 'X11 server'
grep -Fq 'displayManager.startx.enable = true;' "$ROOT/system/desktop.nix" && ok 'startx starts the session' || bad 'startx'
grep -Fq 'programs.slock.enable = true;' "$ROOT/system/desktop.nix" && ok 'slock uses the setuid wrapper' || bad 'slock wrapper'
grep -Fq 'windowManager.fluxbox = {' "$ROOT/user/home.nix" && ok 'Fluxbox session enabled' || bad 'Fluxbox session'
grep -Fq 'scriptPath = ".xinitrc";' "$ROOT/user/home.nix" && ok 'Home Manager writes .xinitrc for startx' || bad 'xinitrc path'
grep -Fq 'session.screen0.toolbar.tools: workspacename, clock' "$ROOT/user/home.nix" && ok 'thin clock/workspace bar configured' || bad 'Fluxbox toolbar'
grep -Fq 'window.title.focus: Flat Solid' "$ROOT/user/theme.nix" && ok 'Fluxbox rio-style flat title bars' || bad 'Fluxbox style'

printf '\nFVWM rio desktop\n'
[ -s "$ROOT/user/fvwm/config.in" ] && ok 'FVWM config template present' || bad 'FVWM template'
[ -s "$ROOT/user/fvwm/wp.png" ] && ok 'FVWM wallpaper present' || bad 'FVWM wallpaper'
xpm_count="$(find "$ROOT/user/fvwm" -name '*.xpm' | wc -l | tr -d ' ')"
[ "$xpm_count" -eq 11 ] && ok 'eleven FVWM pixmaps present' || bad "FVWM pixmaps: $xpm_count of 11"
for p in dots.xpm dots-dark.xpm title.xpm button-square-active.xpm button-square-inactive.xpm \
         button-cross-active.xpm button-cross-inactive.xpm button-fullsquare-active.xpm \
         button-fullsquare-inactive.xpm button-lines-active.xpm button-lines-inactive.xpm; do
  [ -s "$ROOT/user/fvwm/$p" ] || bad "missing pixmap: $p"
done
grep -Fq 'EwmhBaseStruts 0 0 0 26' "$ROOT/user/fvwm/config.in" && ok 'FVWM taskbar space is reserved' || bad 'FVWM struts'
! grep -Eq 'DP-0|DP-4|HDMI-0|Mouseaccel|mouseaccel' "$ROOT/user/fvwm/config.in" && ok 'no foreign monitor names or missing programs' || bad 'FVWM machine-specific names'
grep -Fq '@W@' "$ROOT/user/fvwm/config.in" && ok 'FVWM taskbar width comes from the screen' || bad 'FVWM width placeholder'
grep -Fq 'ImagePath $[FVWM_USERDIR]:$[HOME]/.config/rice/fvwm' "$ROOT/user/fvwm/config.in" && ok 'FVWM pixmap path is set' || bad 'FVWM ImagePath'
grep -Fq 'fvwm3' "$ROOT/user/apps.nix" && ok 'FVWM3 is installed' || bad 'fvwm3 package'
grep -Fq 'stalonetray' "$ROOT/user/apps.nix" && ok 'system tray for the FVWM bar is installed' || bad 'stalonetray'
grep -Fq 'home.file.".config/rice/fvwm".source = ./fvwm;' "$ROOT/user/theme.nix" && ok 'FVWM tree is installed read only' || bad 'FVWM tree install'
for s in rice-wm rice-session rice-fvwm-config rice-clock; do
  grep -Fq ".local/bin/$s\" = { source = ./scripts/$s;" "$ROOT/user/theme.nix" && ok "script installed: $s" || bad "script install: $s"
done
grep -Fq 'exec rice-session' "$ROOT/user/home.nix" && ok '.xinitrc hands over to rice-session' || bad 'rice-session handover'
grep -Fq 'rice-wm stop' "$ROOT/user/home.nix" && ok 'Super+Shift+Q leaves X' || bad 'session exit key'
grep -Fq 'xterm' "$ROOT/user/apps.nix" && ok 'xterm is the default terminal' || bad 'xterm'
grep -Fq 'plan9port' "$ROOT/user/apps.nix" && ok 'Plan 9 tools installed' || bad 'plan9port'
grep -Fq 'brightnessctl' "$ROOT/user/home.nix" && ok 'panel brightness keys are wired' || bad 'panel brightness'
doctor_boot="$(bash "$ROOT/user/scripts/rice-doctor" 2>&1 || true)"
printf '%s' "$doctor_boot" | grep -Fq '== First boot ==' && ok 'rice-doctor prints the first-boot list' || bad 'rice-doctor first boot'
printf '%s' "$doctor_boot" | grep -Fq 'taskbar width in ~/.fvwm/config' && ok 'rice-doctor checks the bar width' || bad 'rice-doctor bar width'
printf '%s' "$doctor_boot" | grep -Fq 'pkill -x X' && ok 'rice-doctor prints the way back to login' || bad 'rice-doctor way back'
grep -Fq 'First boot checklist' "$ROOT/docs/TEST-LIVE-ISO.md" && ok 'first boot checklist in the docs' || bad 'first boot checklist'
grep -Fq 'profile.d/rice-local-bin.sh' "$ROOT/system/desktop.nix" && ok 'login shells get ~/.local/bin on PATH' || bad '~/.local/bin PATH drop-in'
grep -Fq 'local/bin is on PATH' "$ROOT/user/scripts/rice-doctor" && ok 'rice-doctor checks ~/.local/bin on PATH' || bad 'rice-doctor PATH check'
[ ! -d "$ROOT/user/sway" ] && ok 'no Sway config left' || bad 'Sway config still present'
if grep -rEq 'programs\.sway|swaymsg|waybar|footclient|wl-copy|wl-paste|grim|slurp' \
     "$ROOT/system" "$ROOT/user"; then
  bad 'Wayland-only desktop code remains'
else
  ok 'no Wayland-only desktop code remains'
fi
for mod in foundation power thermal audio; do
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
grep -Fq 'fileSystems."/".options = lib.mkAfter [ "noatime" ];' "$ROOT/system/foundation.nix" && ok 'noatime on the root filesystem' || bad 'noatime'
grep -Fq '"vm.dirty_writeback_centisecs" = 1500;' "$ROOT/system/foundation.nix" && ok 'batched writeback (15 s)' || bad 'writeback tuning'
grep -Fq '"kernel.nmi_watchdog" = 0;' "$ROOT/system/foundation.nix" && ok 'hardware watchdog timer off' || bad 'nmi watchdog'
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
grep -Fq '"mem_sleep_default=deep"' "$ROOT/system/power.nix" && ok 'suspend pinned to deep (S3)' || bad 'suspend state'
grep -Fq 'WIFI_PWR_ON_AC = "off";' "$ROOT/system/power.nix" \
  && grep -Fq 'WIFI_PWR_ON_BAT = "off";' "$ROOT/system/power.nix" \
  && ok 'TLP keeps Wi-Fi power saving off on AC and battery' || bad 'TLP wifi powersave'
grep -Fq 'networking.networkmanager.wifi.powersave = false;' "$ROOT/system/foundation.nix" && ok 'NetworkManager keeps Wi-Fi power saving off (same value as TLP)' || bad 'NetworkManager wifi powersave'
grep -Fq 'services.smartd.enable = true;' "$ROOT/system/foundation.nix" && ok 'SSD health warnings enabled (smartd)' || bad 'smartd'
grep -Fq 'USB_AUTOSUSPEND = 0;' "$ROOT/system/power.nix" && ok 'USB autosuspend off (audio interface stays awake)' || bad 'USB autosuspend'
grep -Fq 'path:/etc/nixos#thinkpad' "$ROOT/system/foundation.nix" && ok 'system-check reads the working tree, not the last commit' || bad 'system-check flake path'
grep -Fq '/sys/power/mem_sleep' "$ROOT/system/scripts/system-doctor" && ok 'doctor reports the suspend state' || bad 'doctor suspend state'

printf '\nFan curve\n'
grep -Fq 'services.thinkfan = {' "$ROOT/system/thermal.nix" && grep -Fq 'enable = true;' "$ROOT/system/thermal.nix" && ok 'thinkfan enabled' || bad 'thinkfan'
grep -Fq 'query = "/sys/class/hwmon";' "$ROOT/system/thermal.nix" && ok 'fan curve reads the coretemp sensors' || bad 'fan curve sensors'
grep -Fq 'name = "coretemp";' "$ROOT/system/thermal.nix" && ok 'sensor name is coretemp' || bad 'sensor name'
grep -Fq 'indices = [ 1 ];' "$ROOT/system/thermal.nix" && ok 'sensor index 1 (package temp) is set; thinkfan 2.0 needs it' || bad 'sensor indices'
grep -Fq 'query = "/proc/acpi/ibm/fan";' "$ROOT/system/thermal.nix" && ok 'fan curve uses the ThinkPad fan interface' || bad 'fan interface'
grep -Fq '[ 1 50 62 ]' "$ROOT/system/thermal.nix" && ok 'fan first running step: on at 55°C, off below 50°C' || bad 'fan first step'
grep -Fq '[ "level full-speed" 85 32767 ]' "$ROOT/system/thermal.nix" && ok 'fan reaches full speed above 85°C' || bad 'fan full speed'
! grep -Eq '^\s*\[[[:space:]]*[0-9]+[[:space:]]+[0-9]+[[:space:]]*\]' "$ROOT/system/thermal.nix" && ok 'no fan step is missing a limit' || bad 'fan step limits'
# thinkfan 2.0 rejects a step whose lower limit is above the previous step's
# upper limit, so every consecutive pair must overlap or touch.
awk '/^\s*\[[[:space:]]*("level full-speed"|[0-9]+)[[:space:]]+[0-9]+[[:space:]]+[0-9]+[[:space:]]*\]/ {gsub(/[\[\]",]/,""); n=split($0,a,/ +/); print a[2], a[3]}' \
  "$ROOT/system/thermal.nix" | { prev=""; okpair=1; while read -r low high; do
      if [ -n "$prev" ] && [ "$prev" -lt "$low" ]; then okpair=0; fi
      prev="$high"; done
    [ "$okpair" -eq 1 ]; } \
  && ok 'every fan step overlaps the one above it (thinkfan 2.0 rule)' || bad 'fan step overlap'
! grep -Eq '^\s*\[[[:space:]]*[0-9]+[[:space:]]+[0-9]+[[:space:]]*\]' "$ROOT/system/thermal.nix" && ok 'every fan step has a lower and an upper bound' || bad 'fan step shape'

grep -Fq 'section "Fan"' "$ROOT/system/scripts/system-doctor" && ok 'doctor reports the fan' || bad 'doctor fan section'
doctor_fan="$(bash "$ROOT/system/scripts/system-doctor" 2>&1 || true)"
printf '%s' "$doctor_fan" | grep -Fq '== Fan ==' && ok 'doctor runs and prints the fan section' || bad 'doctor fan output'
! grep -Fq 'libvdpau-va-gl' "$ROOT/system/foundation.nix" && ok 'unused VDPAU bridge absent' || bad 'unused VDPAU bridge'

printf '\nConsole\n'
grep -Fq 'console.font = "Lat2-Terminus16";' "$ROOT/system/foundation.nix" && ok 'readable console font' || bad 'console font'
grep -Fq 'environment.sessionVariables.LIBVA_DRIVER_NAME = "i965";' "$ROOT/system/foundation.nix" && ok 'VA-API driver set for graphical sessions too' || bad 'VA-API driver variable'
grep -Fq 'console.packages = [ pkgs.terminus_font ];' "$ROOT/system/foundation.nix" && ok 'console font package declared' || bad 'console font package'

printf '\nAudio profile\n'
grep -Fq 'studioQuantum = 512;' "$ROOT/rice-settings.nix" && ok 'studio quantum 512' || bad 'studio quantum'
grep -Fq 'safeQuantum = 1024;' "$ROOT/rice-settings.nix" && ok 'safe quantum 1024' || bad 'safe quantum'
grep -Fq '"default.clock.quantum" = studio;' "$ROOT/system/audio.nix" && ok 'PipeWire default follows the studio setting' || bad 'PipeWire quantum'
grep -Fq 'alsa.support32Bit = true;' "$ROOT/system/audio.nix" && ok '32-bit ALSA support' || bad '32-bit ALSA'
grep -Fq 'priority.session = 3000' "$ROOT/system/audio.nix" && ok 'USB interface wins the default sink' || bad 'default sink rule'
grep -Fq '51-esi-u22xt-default.conf' "$ROOT/system/audio.nix" && ok 'sink rule ships as a WirePlumber config package' || bad 'sink config package'
grep -Fq 'alsa_output\\.usb-' "$ROOT/system/audio.nix" && ok 'sink rule matches USB cards' || bad 'sink rule match'
! grep -Fq 'jack.enable = true;' "$ROOT/system/audio.nix" && ok 'no deprecated services.pipewire.jack option' || bad 'deprecated JACK option'
[ "$(grep -Fc '\./system/audio\.nix' "$ROOT/flake.nix")" -eq 0 ] && ok 'flake.nix does not import audio.nix twice' || bad 'duplicate audio.nix import in flake.nix'
grep -Fq 'writeShellScriptBin "audio-safe"' "$ROOT/system/audio.nix" && ok 'audio-safe tool is installed' || bad 'audio-safe tool'
! grep -rFq 'reaper-pw' "$ROOT/system" "$ROOT/README.md" && ok 'no reference to a tool that does not exist (reaper-pw)' || bad 'stale reaper-pw reference'
! grep -Fq 'nix-sync' "$ROOT/install-clean.sh" && ok 'no reference to a tool that does not exist (nix-sync)' || bad 'stale nix-sync reference'
! grep -Fq 'kept, on purpose' "$ROOT/docs/MANUAL-REVIEW.md" && ok 'manual review matches the JACK removal' || bad 'stale JACK note in manual review'
grep -Fq 'pw-jack' "$ROOT/docs/MANUAL-REVIEW.md" && grep -Fq 'pw-jack' "$ROOT/system/audio.nix" && ok 'the JACK replacement is documented in both places' || bad 'pw-jack replacement not documented'

printf '\nDesk checks in system-doctor\n'
grep -Fq 'section "Displays"' "$ROOT/system/scripts/system-doctor" && ok 'doctor reports the displays' || bad 'doctor displays'
grep -Fq 'section "Default audio sink"' "$ROOT/system/scripts/system-doctor" && ok 'doctor reports the default sink' || bad 'doctor sink'
grep -Fq 'xrandr --query' "$ROOT/system/scripts/system-doctor" && ok 'doctor reads the X11 layout with xrandr' || bad 'doctor xrandr'
grep -Fq '1920x1080' "$ROOT/system/scripts/system-doctor" && ok 'doctor expects 1920x1080' || bad 'doctor expected main mode'
grep -Fq '1600x900' "$ROOT/system/scripts/system-doctor" && ok 'doctor expects the 1600x900 panel' || bad 'doctor expected panel mode'
grep -Fq 'alsa_output.usb-' "$ROOT/system/scripts/system-doctor" && ok 'doctor expects the USB interface as sink' || bad 'doctor sink match'
grep -Fq '/sys/class/drm' "$ROOT/system/scripts/system-doctor" && ok 'doctor reads screens without a desktop' || bad 'doctor DRM check'
doctor_out="$(bash "$ROOT/system/scripts/system-doctor" 2>&1 || true)"
printf '%s' "$doctor_out" | grep -Fq '== Displays ==' && ok 'doctor runs and prints the display section' || bad 'doctor display section'
printf '%s' "$doctor_out" | grep -Fq '== Default audio sink ==' && ok 'doctor runs and prints the sink section' || bad 'doctor sink section'

printf '\nDocs and manual\n'
[ -s "$ROOT/ROADMAP.md" ] && ok 'roadmap present' || bad 'roadmap'
grep -Fq 'system/thermal.nix' "$ROOT/ROADMAP.md" && ok 'roadmap lists the fan curve' || bad 'roadmap fan entry'
[ -s "$ROOT/docs/FAN-CURVE.md" ] && ok 'fan curve check record present' || bad 'fan curve record'
grep -Fq 'thinkfan 2.0.0' "$ROOT/docs/FAN-CURVE.md" && ok 'fan curve record names the thinkfan version' || bad 'fan curve version'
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
