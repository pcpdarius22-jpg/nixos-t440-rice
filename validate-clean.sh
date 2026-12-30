#!/usr/bin/env bash
# Static checks for the base system tree. This does not build the flake.
set -uo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fail=0
ok()  { printf 'OK   %s\n' "$*"; }
bad() { printf 'FAIL %s\n' "$*"; fail=1; }

printf 'Base system static validation\n\nShell syntax\n'
for f in "$ROOT/install-clean.sh" "$ROOT/validate-clean.sh" "$ROOT/update.sh" "$ROOT/install-aerothemeplasma.sh" "$ROOT/system/scripts/"*; do
  [ -f "$f" ] || continue
  if bash -n "$f" 2>/dev/null; then ok "bash: ${f#"$ROOT"/}"; else bad "bash: ${f#"$ROOT"/}"; fi
done

printf '\nRelease inputs\n'
grep -Fq 'github:NixOS/nixpkgs/nixos-26.11' "$ROOT/flake.nix" && ok 'nixpkgs input is nixos-26.11' || bad 'nixpkgs input'
grep -Fq '"rev": "458eea23fac6699754aa45b16e705cbb3ce75ef3"' "$ROOT/flake.lock" && ok 'flake.lock pins nixpkgs 26.11' || bad 'flake.lock pin'
if grep -Fq 'home-manager' "$ROOT/flake.nix" || grep -Fq 'home-manager' "$ROOT/flake.lock"; then
  bad 'Home Manager remains in the flake'
else
  ok 'Home Manager is removed from the flake'
fi
grep -Fq 'system.stateVersion = "26.05";' "$ROOT/system/foundation.nix" && ok 'system stateVersion stays 26.05' || bad 'stateVersion'
grep -Fq 'users.users.eyit = {' "$ROOT/system/foundation.nix" && ok 'system account is eyit' || bad 'account eyit'

printf '\nSystem modules\n'
[ -s "$ROOT/system/foundation.nix" ] && ok 'foundation module present' || bad 'foundation module'
[ -s "$ROOT/system/power.nix" ] && ok 'power module present' || bad 'power module'
[ -s "$ROOT/system/thermal.nix" ] && ok 'thermal module present' || bad 'thermal module'
[ -s "$ROOT/system/audio.nix" ] && ok 'audio module present' || bad 'audio module'
for mod in foundation power thermal audio plasma; do
  grep -Fq "./$mod.nix" "$ROOT/system/configuration.nix" && ok "configuration imports $mod" || bad "configuration import $mod"
done
[ -s "$ROOT/system/plasma.nix" ] && ok 'plasma module present' || bad 'plasma module'
if grep -Fq 'desktop.nix' "$ROOT/system/configuration.nix" || [ -e "$ROOT/system/desktop.nix" ]; then
  bad 'desktop module still present'
else
  ok 'no desktop module'
fi
[ ! -d "$ROOT/user" ] && ok 'user desktop tree removed' || bad 'user desktop tree remains'
[ ! -d "$ROOT/tools" ] && ok 'desktop tooling removed' || bad 'desktop tooling remains'

printf '\nFoundation checks\n'
grep -Fq 'boot.loader.systemd-boot = {' "$ROOT/system/foundation.nix" && ok 'systemd-boot with boot menu' || bad 'systemd-boot'
grep -Fq 'configurationLimit = 10;' "$ROOT/system/foundation.nix" && ok 'ten boot entries kept' || bad 'boot entry limit'
grep -Fq 'hardware.cpu.intel.updateMicrocode = true;' "$ROOT/system/foundation.nix" && ok 'Intel microcode enabled' || bad 'microcode'
grep -Fq 'networking.networkmanager.enable = true;' "$ROOT/system/foundation.nix" && ok 'NetworkManager enabled' || bad 'NetworkManager'
grep -Fq 'networking.firewall.enable = true;' "$ROOT/system/foundation.nix" && ok 'firewall enabled' || bad 'firewall'
grep -Fq 'security.polkit.enable = true;' "$ROOT/system/foundation.nix" && ok 'polkit enabled' || bad 'polkit'
grep -Fq 'services.fstrim.enable = true;' "$ROOT/system/foundation.nix" && ok 'weekly SSD TRIM' || bad 'fstrim'
grep -Fq '"noatime"' "$ROOT/system/foundation.nix" && ok 'root mount uses noatime' || bad 'noatime'
grep -Fq '(writeShellScriptBin "system-doctor"' "$ROOT/system/foundation.nix" && ok 'system-doctor installed' || bad 'system-doctor'
grep -Fq '(writeShellScriptBin "system-check"' "$ROOT/system/foundation.nix" && ok 'system-check installed' || bad 'system-check'
[ -x "$ROOT/system/scripts/system-doctor" ] && ok 'system-doctor is executable' || bad 'system-doctor mode'
[ -x "$ROOT/system/scripts/audio-safe" ] && ok 'audio-safe is executable' || bad 'audio-safe mode'

printf '\nDaily tools\n'
for tool in neovim htop tmux git curl wget jq unzip ripgrep fd fzf; do
  grep -Eq "^[[:space:]]+$tool\$" "$ROOT/system/foundation.nix" && ok "daily tool: $tool" || bad "daily tool: $tool"
done

printf '\nPower, thermal and audio\n'
grep -Fq 'CPU_SCALING_GOVERNOR_ON_AC = "schedutil";' "$ROOT/system/power.nix" && ok 'TLP uses schedutil on AC' || bad 'TLP AC governor'
grep -Fq 'WIFI_PWR_ON_BAT = "off";' "$ROOT/system/power.nix" && ok 'WiFi power save off on battery' || bad 'WiFi power save'
grep -Fq 'zramSwap = {' "$ROOT/system/power.nix" && ok 'zram swap configured' || bad 'zram'
grep -Fq 'services.thermald.enable = true;' "$ROOT/system/power.nix" && ok 'thermald enabled' || bad 'thermald'
grep -Fq 'services.thinkfan = {' "$ROOT/system/thermal.nix" && ok 'fan curve configured' || bad 'fan curve'
grep -Fq '"level full-speed" 89 32767' "$ROOT/system/thermal.nix" && ok 'fan reaches full speed above 89 C' || bad 'fan curve top'
grep -Fq 'services.pipewire = {' "$ROOT/system/audio.nix" && ok 'PipeWire enabled' || bad 'PipeWire'
grep -Fq '51-esi-u22xt-default.conf' "$ROOT/system/audio.nix" && ok 'ESI U22 XT default sink rule' || bad 'U22 XT default rule'
grep -Fq 'rtprio' "$ROOT/system/audio.nix" && ok 'realtime audio limits' || bad 'rtprio'
grep -Fq 'safeQuantum' "$ROOT/rice-settings.nix" && ok 'audio buffer settings present' || bad 'audio settings'
grep -Fq 'swap = {' "$ROOT/rice-settings.nix" && ok 'swap setting present' || bad 'swap setting'

printf '\nDesktop and extra apps are gone\n'
if grep -rEq 'programs\.sway|swayidle|swaylock|waybar|foot|fuzzel|qutebrowser|reaper|wineWow64|yabridge|carla|proton-vpn|localsend|flatpak|bottles|tty1 log|autologin' \
     "$ROOT/flake.nix" "$ROOT/system" --include='*.nix' --include='system-doctor'; then
  bad 'desktop or extra app code remains'
else
  ok 'no Sway, desktop or extra app packages'
fi
if grep -rEqi 'reaper|qutebrowser|flatpak|proton|localsend|bottles|sway' "$ROOT/system/scripts" "$ROOT/system/foundation.nix" "$ROOT/system/audio.nix"; then
  bad 'desktop app reference remains in system files'
else
  ok 'no desktop app reference in system files'
fi
if grep -Fq 'system-desktop' "$ROOT/system/foundation.nix" 2>/dev/null; then bad 'desktop coupling'; else ok 'foundation stays desktop-free'; fi

printf '\nDocs\n'
for d in README.md CHANGE-SAFETY.md docs/LAPTOP-STEPS.md docs/REINSTALL.md docs/FAN-CURVE.md; do
  [ -s "$ROOT/$d" ] && ok "doc: $d" || bad "doc: $d"
done
for d in docs/DESKTOP-NOTES.md docs/GUI-PLAN.md docs/TEST-LIVE-ISO.md docs/MANUAL-REVIEW.md ROADMAP.md; do
  [ ! -e "$ROOT/$d" ] && ok "old doc removed: $d" || bad "old doc remains: $d"
done
grep -Fq 'plasma.nix' "$ROOT/README.md" && ok 'README documents the Plasma desktop' || bad 'README desktop note'
grep -Fq 'system-doctor' "$ROOT/system/scripts/system-doctor" && ok 'system-doctor reports on the base system' || bad 'system-doctor header'

printf '\n'
if [ "$fail" -ne 0 ]; then
  printf 'STATIC CHECKS FAILED\n'
  exit 1
fi
printf 'ALL AVAILABLE STATIC TESTS PASSED\n'
printf 'INFO Full Nix evaluation is deferred: no system/hardware-local.nix in this tree.\n'
