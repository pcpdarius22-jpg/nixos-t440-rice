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
! grep -rFq 'sloth' "$ROOT/system" "$ROOT/user" "$ROOT/flake.nix" "$ROOT/install-clean.sh" "$ROOT/docs/LAPTOP-STEPS.md" && ok 'no old account name left' || bad 'stale old account name'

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
printf '\nSway desktop rice\n'
grep -Fq 'programs.sway = {' "$ROOT/system/desktop.nix" && ok 'Sway enabled' || bad 'Sway module'
grep -Fq 'xwayland.enable = true;' "$ROOT/system/desktop.nix" && ok 'XWayland enabled for REAPER and Wine' || bad 'XWayland'
grep -Fq 'services.getty.autologinUser = "eyit";' "$ROOT/system/desktop.nix" && ok 'tty1 logs in eyit by itself' || bad 'getty autologin'
grep -Fq 'services.getty.autologinOnce = true;' "$ROOT/system/desktop.nix" && ok 'autologin starts the desktop once per boot' || bad 'getty autologinOnce'
grep -Fq 'services.blueman.enable = true;' "$ROOT/system/desktop.nix" && ok 'blueman Bluetooth panel enabled' || bad 'blueman'
grep -Fq 'services.speechd.enable = false;' "$ROOT/system/desktop.nix" && ok 'speechd off' || bad 'speechd off'
grep -Fq 'systemd.user.services.rice-polkit-agent = {' "$ROOT/system/desktop.nix" && ok 'polkit agent user service present' || bad 'polkit agent service'
grep -Fq 'systemd.user.services.rice-window-placement = {' "$ROOT/system/desktop.nix" && ok 'window placement user service present' || bad 'placement service'
grep -Fq 'find_swaysock()' "$ROOT/user/scripts/rice-window-placement" && ok 'window placement waits for the Sway socket' || bad 'placement socket wait'
grep -Fq 'StartLimitIntervalSec = 0;' "$ROOT/system/desktop.nix" && ok 'window placement service never stops retrying' || bad 'placement restart limit'
grep -Fq 'fonts.packages = with pkgs; [ ultimate-oldschool-pc-font-pack ];' "$ROOT/system/desktop.nix" && ok 'bitmap font installed' || bad 'bitmap font'
grep -Fq 'profile.d/rice-local-bin.sh' "$ROOT/system/desktop.nix" && ok 'login shells get ~/.local/bin on PATH' || bad '~/.local/bin PATH drop-in'
if grep -rEq 'desktopManager\.gnome|displayManager\.gdm|displayManager\.autoLogin|services\.gnome\.|environment\.gnome\.|gnome-terminal|gnome-shell|favoriteAppsOverride' "$ROOT/system" "$ROOT/user" "$ROOT/flake.nix" --include='*.nix'; then
  bad 'GNOME desktop code remains'
else
  ok 'GNOME desktop code is removed'
fi
if grep -rEq '^[[:space:]]*(firefox|gparted|gnome-terminal|nano|mesa-demos|epiphany|gnome-software|gnome-tour|cheese|snapshot|simple-scan|gnome-maps|gnome-contacts)$' "$ROOT/system/desktop.nix" "$ROOT/user/apps.nix"; then
  bad 'GNOME or live ISO bloat apps remain'
else
  ok 'no GNOME or live ISO bloat apps installed'
fi
if grep -rEqi 'retroarch' "$ROOT/system" "$ROOT/user" "$ROOT/docs" --include='*.nix' --include='*.md'; then
  bad 'RetroArch is still mentioned'
else
  ok 'RetroArch is not in the config or docs'
fi
[ -s "$ROOT/user/sway/config" ] && ok 'Sway config present' || bad 'Sway config missing'
grep -Fq 'output DP-1 position 0 0 mode 1920x1080@75Hz' "$ROOT/user/sway/config" && ok 'AOC on DP-1 at 1920x1080@75' || bad 'DP-1 output'
grep -Fq 'output HDMI-A-1 position 0 0 mode 1920x1080@75Hz' "$ROOT/user/sway/config" && ok 'AOC on HDMI-A-1 at 1920x1080@75' || bad 'HDMI-A-1 output'
grep -Fq 'output eDP-1 disable' "$ROOT/user/sway/config" && ok 'laptop panel is off (monitor only)' || bad 'eDP-1 output'
! grep -Fq 'fullscreen enable' "$ROOT/user/scripts/rice-window-placement" && ok 'placement does not force fullscreen' || bad 'forced fullscreen remains'
grep -Fq '"cpu": { "format": "cpu {usage}%"' "$ROOT/user/scripts/theme-sync" && ok 'Waybar bottom bar shows CPU usage' || bad 'Waybar CPU module'
grep -Fq 'bindsym $mod+r exec reaper-pw' "$ROOT/user/sway/config" && ok 'Super+R starts REAPER through reaper-pw' || bad 'REAPER key binding'
grep -Fq 'RICE_STUDIO_QUANTUM=1024 reaper-pw' "$ROOT/user/sway/config" && ok 'Super+Shift+R uses the 1024 safe quantum' || bad 'safe quantum key binding'
grep -Fq 'exec_always rice-session' "$ROOT/user/sway/config" && ok 'rice-session starts with Sway' || bad 'rice-session hook'
[ -s "$ROOT/user/theme.nix" ] && ok 'theme module present' || bad 'theme module'
grep -Fq './theme.nix' "$ROOT/user/home.nix" && ok 'home.nix imports the theme module' || bad 'theme import'
grep -Fq './helpers.nix' "$ROOT/user/home.nix" && ok 'home.nix imports the helpers' || bad 'helpers import'
for s in theme-sync set-wallpaper wallpaper-menu rice-status rice-session rice-foot rice-polkit-agent rice-plumb rice-windows rice-window-placement rice-clipboard; do
  grep -Fq ".local/bin/$s\"" "$ROOT/user/theme.nix" && ok "Sway helper installed: $s" || bad "Sway helper install: $s"
done
grep -Fq 'programs.qutebrowser = {' "$ROOT/user/apps.nix" && ok 'qutebrowser configured' || bad 'qutebrowser'
grep -Fq 'services.dunst = {' "$ROOT/user/apps.nix" && ok 'dunst notifications configured' || bad 'dunst'
grep -Fq 'systemd.user.services.rice-cliphist-text = {' "$ROOT/user/home.nix" && ok 'clipboard history user service present' || bad 'cliphist service'
grep -Fq 'theme-sync" --startup' "$ROOT/user/home.nix" && ok 'tty1 profile prepares the theme and starts Sway' || bad 'sway autostart'
grep -Fq 'touch ~/.disable-gui' "$ROOT/user/home.nix" && ok '~/.disable-gui keeps tty1 text-only' || bad 'disable-gui guard'
grep -Fq 'services.flatpak.enable = true;' "$ROOT/system/desktop.nix" && ok 'Flatpak is enabled for Bottles' || bad 'Flatpak is not enabled'
grep -Fq 'proton-vpn ]' "$ROOT/system/desktop.nix" && ok 'Proton VPN app is installed' || bad 'Proton VPN app missing'
grep -Fq 'networkmanager-openvpn' "$ROOT/system/foundation.nix" \
  && grep -Fq 'proton-vpn-api-core' "$ROOT/system/foundation.nix" \
  && ok 'NetworkManager has the Proton VPN and OpenVPN plugins' || bad 'VPN plugins missing'
grep -Fq 'protonvpn-app' "$ROOT/docs/DESKTOP-NOTES.md" && ok 'Proton VPN use is documented' || bad 'Proton VPN docs'
grep -Fq 'com.usebottles.bottles' "$ROOT/user/scripts/bottles-setup" && ok 'bottles-setup installs Bottles from Flathub' || bad 'bottles-setup'
grep -Fq 'flatpak mask --user' "$ROOT/user/scripts/flatpak-pin" && ok 'flatpak-pin can stop app updates' || bad 'flatpak-pin'
grep -Fq 'programs.localsend.enable = true;' "$ROOT/system/desktop.nix" \
  && grep -Fq 'programs.localsend.openFirewall = true;' "$ROOT/system/desktop.nix" \
  && ok 'LocalSend is installed and opens its firewall ports' || bad 'LocalSend'
grep -Fq 'chown "$RUN_USER:$RUN_GROUP" -- "$OUT"' "$ROOT/user/scripts/laptop-report" \
  && ok 'laptop-report gives the .txt to the sudo user' || bad 'laptop-report owner'
grep -Fq 'charge_control_end_threshold' "$ROOT/user/scripts/laptop-report" \
  && grep -Fq 'charge_control_end_threshold' "$ROOT/system/scripts/system-doctor" \
  && ok 'battery checks read charge_control_end_threshold' || bad 'battery end threshold'
! grep -Fq 'charge_control_stop_threshold' "$ROOT/user/scripts/laptop-report" \
  && ! grep -Fq 'charge_control_stop_threshold' "$ROOT/system/scripts/system-doctor" \
  && ok 'no battery check reads the wrong stop threshold file' || bad 'wrong battery threshold file'
grep -Fq 'bluetooth display-manager.service smartd' "$ROOT/user/scripts/laptop-report" \
  && ok 'laptop-report checks display-manager.service' || bad 'laptop-report display-manager check'
grep -Fq 'run_root_with_user_env system-doctor' "$ROOT/user/scripts/laptop-report" \
  && ok 'sudo laptop-report runs system-doctor as root' || bad 'laptop-report root system-doctor'
! grep -Fq '/home/eyit' "$ROOT/user/scripts/laptop-report" \
  && ok 'laptop-report uses the sudo user home' || bad 'laptop-report hardcodes a home path'
grep -Fq '.nodes.nixpkgs.locked.rev' "$ROOT/user/scripts/laptop-report" \
  && ok 'laptop-report reads the real nixpkgs revision' || bad 'laptop-report nixpkgs revision'
grep -Fq 'user_service_active pipewire' "$ROOT/system/scripts/system-doctor" \
  && grep -Fq 'wpctl status >/dev/null 2>&1' "$ROOT/system/scripts/system-doctor" \
  && ok 'system-doctor detects PipeWire for the sudo user' || bad 'doctor PipeWire root check'
grep -Fq 'user_command wpctl inspect @DEFAULT_AUDIO_SINK@' "$ROOT/system/scripts/system-doctor" \
  && ok 'system-doctor checks the sink as the sudo user, not as root' || bad 'doctor sink sudo check'
grep -Fq '/sys/class/backlight/intel_backlight' "$ROOT/system/scripts/system-doctor" \
  && grep -Fq '/sys/class/backlight/intel_backlight' "$ROOT/user/scripts/rice-doctor" \
  && ok 'brightness checks prefer intel_backlight over acpi_video0' || bad 'brightness device choice'
grep -Fq 'Sway is running in this session' "$ROOT/user/scripts/rice-doctor" \
  && ! grep -Fq 'gnome-shell' "$ROOT/user/scripts/rice-doctor" \
  && ok 'rice-doctor checks the real Sway process' || bad 'rice-doctor shell check'
grep -Fq 'run_user git -C /etc/nixos' "$ROOT/user/scripts/laptop-report" \
  && ok 'laptop-report reads the config Git checkout as the report user' || bad 'laptop-report git owner'
grep -Fq 'Ignoring duplicate name' "$ROOT/user/scripts/laptop-report" \
  && ok 'laptop-report journal section removes the known noise' || bad 'laptop-report journal noise'
grep -Fq 'repo_git()' "$ROOT/user/scripts/nix-switch" \
  && ! grep -Eq '(^|[^_])git -C "\$DIR"' "$ROOT/user/scripts/nix-switch" \
  && ok 'nix-switch runs Git as the sudo user, not as root' || bad 'nix-switch Git owner'
grep -Fq 'XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=sway XDG_SESSION_DESKTOP=sway WAYLAND_DISPLAY="$WAYLAND_DISPLAY_RUN"' "$ROOT/user/scripts/laptop-report" \
  && ok 'laptop-report sets the Sway session for rice-doctor' || bad 'laptop-report Wayland session'
grep -Fq 'Then start REAPER with Super+R' "$ROOT/docs/DESKTOP-NOTES.md" \
  && awk '/^## /{h=$0} /Then start REAPER with Super\+R/{y=1} /^## Flatpak, Bottles and updates/{if(y) ok=1} END{exit !ok}' "$ROOT/docs/DESKTOP-NOTES.md" \
  && ok 'Flatpak section stays below the yabridge steps' || bad 'Flatpak section order'
if grep -rEq 'fvwm|fluxbox|startx|slock|xinitrc|stalonetray' "$ROOT/system" "$ROOT/user" \
     --include='*.nix' --include='*.sh'; then
  bad 'old X11 rice code remains'
else
  ok 'no FVWM, Fluxbox or startx code remains'
fi
[ ! -d "$ROOT/user/fvwm" ] && ok 'FVWM tree is removed' || bad 'FVWM tree still present'
[ -s "$ROOT/user/helpers.nix" ] && ok 'helper module present' || bad 'helper module'
grep -Fq './helpers.nix' "$ROOT/user/home.nix" && ok 'home.nix imports the helpers' || bad 'helpers import'
for s in rice-doctor rice-check rice-fetch reaper-pw reaper-check win-plugin nix-switch bottles-setup flatpak-pin laptop-report cpu-mode; do
  grep -Fq ".local/bin/$s\"" "$ROOT/user/helpers.nix" && ok "script installed: $s" || bad "script install: $s"
done
for s in reaper-check win-plugin nix-switch; do
  bash -n "$ROOT/user/scripts/$s" && ok "bash syntax: user/scripts/$s" || bad "bash syntax: user/scripts/$s"
done
grep -Fq 'yabridgectl sync' "$ROOT/user/scripts/win-plugin" && ok 'win-plugin runs yabridgectl sync' || bad 'win-plugin does not run sync'
grep -Eq '(^|[;&|][[:space:]]*)yabridgectl set' "$ROOT/user/scripts/win-plugin" \
  && bad 'win-plugin runs the broken yabridgectl set' || ok 'win-plugin avoids yabridgectl set'
grep -Fq 'unzip' "$ROOT/user/scripts/win-plugin" && bad 'win-plugin still unpacks' || ok 'win-plugin installs nothing'
grep -Fq 'yabridgectl add' "$ROOT/user/scripts/win-plugin" && ok 'win-plugin adds the folder' || bad 'win-plugin does not add the folder'
grep -Fq 'pkgs.buildFHSEnv' "$ROOT/user/apps.nix" && ok 'linux-plugin uses an FHS environment for prebuilt Linux installers' || bad 'linux-plugin FHS environment missing'
grep -Fq 'name = "linux-plugin";' "$ROOT/user/apps.nix" && ok 'linux-plugin has the expected name' || bad 'linux-plugin name'
grep -Fq '    linux-plugin' "$ROOT/user/apps.nix" && ok 'linux-plugin is installed' || bad 'linux-plugin not installed'
grep -Fq 'linux-plugin ./install.sh' "$ROOT/docs/DESKTOP-NOTES.md" && ok 'Linux plugin install steps are documented' || bad 'Linux plugin docs'
grep -Fq 'clock.quantum' "$ROOT/user/scripts/reaper-check" && ok 'reaper-check reads the PipeWire quantum' || bad 'reaper-check quantum check'
# Run the same expression against a real pw-metadata line.
printf '%s\n' "update: id:0 key:'clock.quantum' value:'512' type:'Spa:Int'" \
  | awk -F"'" '$2=="clock.quantum"{print $4; exit}' | grep -Fxq 512 \
  && ok 'the quantum line is understood (512)' || bad 'the quantum line is not understood'
! grep -Fq 'pgrep' "$ROOT/user/scripts/reaper-check" && ok 'reaper-check needs no procps package' || bad 'reaper-check needs procps'
grep -Fq 'if [ -r "$HOME/.config/rice/audio.env" ]; then' "$ROOT/user/scripts/rice-doctor" \
  && ok 'rice-doctor survives a missing audio profile' || bad 'rice-doctor stops on a missing audio profile'
grep -Fq 'full speed above 89 °C' "$ROOT/README.md" && ok 'README fan limit matches the curve' || bad 'README fan limit'
grep -Fq '/etc/nixos/flake.nix' "$ROOT/user/scripts/nix-switch" && ok 'nix-switch finds /etc/nixos' || bad 'nix-switch does not find /etc/nixos'
grep -Fq '/etc/nixos/flake.nix' "$ROOT/user/scripts/nix-snapshot" && ok 'nix-snapshot finds /etc/nixos' || bad 'nix-snapshot does not find /etc/nixos'
grep -Fq 'Exec=$HELPER %F' "$ROOT/user/scripts/reaper-check" && ok 'reaper-check reads the icon file' || bad 'reaper-check icon check'
grep -Fq 'hardware-local.nix' "$ROOT/user/scripts/nix-switch" && ok 'nix-switch says the disk data stays' || bad 'nix-switch warning'
grep -Fq 'nix flake check' "$ROOT/user/scripts/nix-switch" && ok 'nix-switch checks the flake before every rebuild' || bad 'nix-switch flake check'
grep -Fq 'reset --hard origin/main' "$ROOT/user/scripts/nix-switch" && grep -Fq 'ask "Pull these commits' "$ROOT/user/scripts/nix-switch" && ok 'nix-switch shows and asks before a hard reset' || bad 'nix-switch pull review'
grep -Fq 'origin/main..HEAD' "$ROOT/user/scripts/nix-switch" && ok 'nix-switch stops when local commits are ahead of origin/main' || bad 'nix-switch ahead guard'
grep -Fq 'remote get-url origin' "$ROOT/user/scripts/nix-switch" && grep -Fq 'remote add origin https://github.com/pcpdarius22-jpg/nixos-t440-rice.git' "$ROOT/user/scripts/nix-switch" && ok 'nix-switch adds origin when it is missing' || bad 'nix-switch missing origin'
grep -Fq 'stash push --include-untracked' "$ROOT/user/scripts/nix-switch" && ok 'nix-switch saves dirty changes in a Git stash' || bad 'nix-switch dirty guard'
grep -Fq 'runuser -u "$user" -- env' "$ROOT/user/scripts/nix-switch" \
  && ok 'nix-switch runs rice-doctor as the sudo user, not as root' || bad 'nix-switch root rice-doctor'
grep -Fq 'PATH="$home/.local/bin:$home/.nix-profile/bin:/etc/profiles/per-user/$user/bin:' "$ROOT/user/scripts/nix-switch" \
  && ok 'nix-switch doctor PATH keeps ~/.local/bin, both profiles and the existing PATH' || bad 'nix-switch doctor PATH'
grep -Fq 'main "$@"' "$ROOT/user/scripts/nix-switch" \
  && ok 'nix-switch reads the whole file before option 1 replaces it' || bad 'nix-switch self-update guard'
grep -Fq 'PATH="$RUN_HOME/.local/bin:' "$ROOT/user/scripts/laptop-report" \
  && ok 'laptop-report adds ~/.local/bin to the user PATH' || bad 'laptop-report user PATH'
# Run the ahead guard against a temporary repository. It must stop before any
# reset and leave the local commit in place.
guard_tmp="$(mktemp -d)"
git init -q --bare --initial-branch=main "$guard_tmp/origin.git"
git init -q --initial-branch=main "$guard_tmp/repo"
git -C "$guard_tmp/repo" config user.email test@example.invalid
git -C "$guard_tmp/repo" config user.name "Test"
printf 'seed\n' > "$guard_tmp/repo/flake.nix"
git -C "$guard_tmp/repo" add flake.nix
git -C "$guard_tmp/repo" commit -qm seed
git -C "$guard_tmp/repo" remote add origin "$guard_tmp/origin.git"
git -C "$guard_tmp/repo" push -q -u origin main
printf 'local\n' > "$guard_tmp/repo/local.txt"
git -C "$guard_tmp/repo" add local.txt
git -C "$guard_tmp/repo" commit -qm 'local ahead'
guard_before="$(git -C "$guard_tmp/repo" rev-parse HEAD)"
guard_out="$(printf '1\n\n0\n' | NIXOS_CONFIG_DIR="$guard_tmp/repo" bash "$ROOT/user/scripts/nix-switch" 2>&1 || true)"
guard_after="$(git -C "$guard_tmp/repo" rev-parse HEAD)"
if [ "$guard_before" = "$guard_after" ] \
  && printf '%s' "$guard_out" | grep -Fq 'local commit(s)' \
  && [ -f "$guard_tmp/repo/local.txt" ]; then
  ok 'nix-switch guard test: local commit stops the pull and stays in place'
else
  bad 'nix-switch guard test: local commit was not protected'
fi
rm -rf "$guard_tmp"
! grep -Fq 'org/gnome/software' "$ROOT/user/home.nix" && ok 'no dead GNOME Software settings left' || bad 'dead GNOME Software settings remain'
! grep -Fq 'GRUB' "$ROOT/user/scripts/nix-switch" && ok 'nix-switch says boot menu, not GRUB' || bad 'nix-switch mentions GRUB'
for s in nix-pull nix-test nix-apply nix-sync; do
  [ ! -e "$ROOT/user/scripts/$s" ] && ok "old helper removed: $s" || bad "old helper still present: $s"
done
grep -Fq 'exec pw-jack' "$ROOT/user/scripts/reaper-pw" && bad 'reaper-pw uses exec and skips cleanup' || ok 'reaper-pw keeps its cleanup trap'
grep -Fq 'trap cleanup EXIT' "$ROOT/user/scripts/reaper-pw" && ok 'reaper-pw restores the quantum on exit' || bad 'reaper-pw cleanup trap'
grep -Fq 'reaper-libs.env' "$ROOT/user/helpers.nix" && ok 'Linux plugin libraries are written for REAPER' || bad 'reaper-libs.env missing'
grep -Fq 'reaper-libs.env' "$ROOT/user/scripts/reaper-pw" && ok 'reaper-pw adds Linux plugin libraries' || bad 'reaper-pw plugin libraries'
for s in rice-wm rice-fvwm-config rice-clock rice-display flatpak-bootstrap; do
  [ ! -e "$ROOT/user/scripts/$s" ] && ok "old rice script removed: $s" || bad "old rice script still present: $s"
done
for s in rice-session rice-foot rice-polkit-agent rice-window-placement rice-windows rice-plumb rice-clipboard rice-status theme-sync set-wallpaper wallpaper-menu; do
  [ -x "$ROOT/user/scripts/$s" ] && ok "Sway script present: $s" || bad "Sway script missing: $s"
done
grep -Fq 'brightnessctl' "$ROOT/user/apps.nix" && ok 'brightness control installed' || bad 'brightnessctl'
grep -Fq 'wineWow64Packages.stable' "$ROOT/user/apps.nix" && ok 'Wine stays for Windows plugins' || bad 'Wine'
grep -Fq 'reaper' "$ROOT/user/apps.nix" && ok 'REAPER is installed' || bad 'REAPER'
grep -Fq 'home.file.".local/share/applications/cockos-reaper.desktop".text' "$ROOT/user/helpers.nix" \
  && ok 'the REAPER icon replaces the packaged file' || bad 'REAPER icon does not replace the packaged file'
! grep -Fq 'xdg.desktopEntries.' "$ROOT/user/helpers.nix" && ok 'no second REAPER entry in the app grid' || bad 'REAPER has two app grid entries'
grep -Fq 'Exec=${config.home.homeDirectory}/.local/bin/reaper-pw %F' "$ROOT/user/helpers.nix" \
  && ok 'the REAPER icon calls the helper by full path, so PATH does not matter' || bad 'REAPER icon depends on PATH'
grep -Fq 'Icon=cockos-reaper' "$ROOT/user/helpers.nix" && ok 'the REAPER icon uses the icon name of the package' || bad 'REAPER icon name is not cockos-reaper'
grep -Fq 'StartupWMClass=REAPER' "$ROOT/user/helpers.nix" && ok 'the grid groups the REAPER window with its icon' || bad 'REAPER window class is not set'
grep -Fxq '    yabridge' "$ROOT/user/apps.nix" && ok 'yabridge is installed for Windows plugins' || bad 'yabridge is missing'
grep -Fxq '    yabridgectl' "$ROOT/user/apps.nix" && ok 'yabridgectl is installed' || bad 'yabridgectl is missing'
doctor_boot="$(bash "$ROOT/user/scripts/rice-doctor" 2>&1 || true)"
printf '%s' "$doctor_boot" | grep -Fq '== First boot ==' && ok 'rice-doctor prints the first-boot list' || bad 'rice-doctor first boot'
grep -Fq "ok 'Sway is running in this session'" "$ROOT/user/scripts/rice-doctor" && ok 'rice-doctor checks Sway' || bad 'rice-doctor Sway check'
printf '%s' "$doctor_boot" | grep -Fq 'log in as eyit, then run: sway' && ok 'rice-doctor prints the way back to the desktop' || bad 'rice-doctor way back'
printf '%s' "$doctor_boot" | grep -Fq '== Window policy/session ==' && ok 'rice-doctor prints the session section' || bad 'rice-doctor session section'
grep -Fq 'First boot checklist' "$ROOT/docs/TEST-LIVE-ISO.md" && ok 'first boot checklist in the docs' || bad 'first boot checklist'
grep -Fq 'profile.d/rice-local-bin.sh' "$ROOT/system/desktop.nix" && ok 'login shells get ~/.local/bin on PATH' || bad '~/.local/bin PATH drop-in'
grep -Fq 'local/bin is on PATH' "$ROOT/user/scripts/rice-doctor" && ok 'rice-doctor checks ~/.local/bin on PATH' || bad 'rice-doctor PATH check'
grep -rEq 'programs\.sway|swaymsg|waybar|footclient|wl-copy|wl-paste|grim|slurp' "$ROOT/system/desktop.nix" "$ROOT/user" \
  && ok 'Sway and Wayland-only desktop code is present again' || bad 'Sway desktop code missing'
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
grep -Fq 'powerOnBoot = false;' "$ROOT/system/foundation.nix" && ok 'Bluetooth radio stays off at boot' || bad 'Bluetooth powerOnBoot'

printf '\nInstaller safety\n'
grep -Fq 'This clean-install package intentionally ships no disk UUIDs' "$ROOT/system/hardware-configuration.nix" && ok 'hardware config is a deliberate placeholder' || bad 'hardware placeholder'
grep -Fq 'flake check "path:$WORK"' "$ROOT/install-clean.sh" && ok 'flake check runs before installation' || bad 'pre-install flake check'
grep -Fq 'target must be a whole disk' "$ROOT/install-clean.sh" && grep -Fq 'lsblk -dn -o TYPE' "$ROOT/install-clean.sh" && ok 'whole-disk target guard' || bad 'whole-disk guard'
grep -Fq 'target is marked removable' "$ROOT/install-clean.sh" && ok 'removable-media erase guard' || bad 'removable-media guard'
grep -Fq "mkfs.ext4 -F -m 1" "$ROOT/install-clean.sh" && ok 'ext4 root reserves 1%' || bad 'ext4 reserved blocks'
grep -Fq 'rm -rf "$WORK/.git"' "$ROOT/install-clean.sh" && ok 'bootstrap Git remote stripped' || bad 'Git bootstrap isolation'
grep -Fq 'foundation clean-install baseline' "$ROOT/install-clean.sh" && ok 'local Git baseline created' || bad 'Git baseline'
grep -Fq 'git -C /etc/nixos init -q -b main' "$ROOT/install-clean.sh" && ok 'local Git baseline uses main' || bad 'Git baseline branch'
grep -Fq 'git remote add origin https://github.com/pcpdarius22-jpg/nixos-t440-rice.git' "$ROOT/install-clean.sh" && ok 'installer tells how to add origin' || bad 'installer origin instruction'
! grep -Fq 'magick' "$ROOT/install-clean.sh" && ok 'installer needs no image tools' || bad 'image tool dependency'

printf '\nReproducible rebuild and rollback\n'
grep -Fq 'builtins.pathExists ./hardware-local.nix' "$ROOT/system/configuration.nix" \
  && ok 'the real hardware file is imported when it exists' || bad 'hardware-local import'
grep -Fq 'system/hardware-local.nix' "$ROOT/.gitignore" \
  && ok 'the real hardware file stays out of Git' || bad 'hardware-local is not ignored'
grep -Fq 'cp /mnt/etc/nixos/hardware-configuration.nix "$WORK/system/hardware-local.nix"' "$ROOT/install-clean.sh" \
  && ok 'the installer writes the real hardware file outside Git' || bad 'installer hardware file target'
grep -Fq 'generated hardware-local.nix has no root filesystem' "$ROOT/install-clean.sh" \
  && ok 'the installer rejects a generated file without a root filesystem' || bad 'installer root filesystem guard'
grep -Fq '"narHash"' "$ROOT/flake.lock" && ok 'flake.lock pins exact store hashes' || bad 'flake.lock narHash'
grep -Fq '## Reinstall from zero' "$ROOT/docs/LAPTOP-STEPS.md" \
  && ok 'the docs explain a reinstall from zero' || bad 'reinstall docs'
grep -Fq '## Go back one generation' "$ROOT/docs/LAPTOP-STEPS.md" \
  && ok 'the docs explain the rollback to one generation' || bad 'rollback docs'
grep -Fq 'not restored: a reinstall starts with an empty home' "$ROOT/docs/LAPTOP-STEPS.md" \
  && ok 'the docs say a reinstall does not bring back /home' || bad 'reinstall home note'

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
grep -Fq 'START_CHARGE_THRESH_BAT0 = 75;' "$ROOT/system/power.nix" \
  && grep -Fq 'START_CHARGE_THRESH_BAT1 = 75;' "$ROOT/system/power.nix" \
  && grep -Fq 'STOP_CHARGE_THRESH_BAT0 = 80;' "$ROOT/system/power.nix" \
  && grep -Fq 'STOP_CHARGE_THRESH_BAT1 = 80;' "$ROOT/system/power.nix" \
  && ok 'both batteries charge from 75% to 80%' || bad 'charge threshold'
! grep -Fq '40–80' "$ROOT/ROADMAP.md" "$ROOT/docs/LAPTOP-STEPS.md" \
  && grep -Fq '75–80' "$ROOT/ROADMAP.md" \
  && grep -Fq '75–80' "$ROOT/docs/LAPTOP-STEPS.md" \
  && ok 'docs match the 75-80% charge window' || bad 'stale charge window docs'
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
grep -Fq 'booted kernel and initrd match' "$ROOT/system/scripts/system-doctor" && ok 'doctor warns when this boot uses an older generation' || bad 'doctor booted generation check'
journal_noise='dbus-broker(-launch)?\[[0-9]+\]: Ignoring duplicate name|gkr-pam: couldn.t unlock the login keyring'
journal_sample="Dec 22 19:17:27 thinkpad dbus-broker-launch[1724]: Ignoring duplicate name 'org.freedesktop.IBus' in service file '/nix/store/x-ibus.service'
Dec 22 20:12:39 thinkpad (d-stdio-bridge)[3430]: gkr-pam: couldn't unlock the login keyring.
Dec 22 19:41:43 thinkpad kernel: i915 0000:00:02.0: [drm] *ERROR* Atomic update failure on pipe B (start=117310 end=117311)
Dec 22 19:41:44 thinkpad systemd-coredump[1454]: Process 1430 (.gvfsd-fuse-wra) of user 1000 dumped core.
                                                 Stack trace of thread 1430:
                                                 #0  0x000075723dea8432 __syscall_cancel_arch (libc.so.6 + 0xa8432)
Dec 22 19:41:45 thinkpad kernel: real problem happened"
journal_left="$(printf '%s\n' "$journal_sample" | grep -vE "$journal_noise" | grep -vE '^[[:space:]]' | grep -c . || true)"
[ "$journal_left" -eq 3 ] && ok 'journal warning ignores dbus-broker duplicate names and the autologin keyring line, keeps the i915 error, and counts a coredump stack trace once' || bad 'journal noise filter'
grep -Fq 'journal_noise=' "$ROOT/system/scripts/system-doctor" && ok 'system-doctor defines the journal noise filter' || bad 'system-doctor journal noise filter'
grep -Fq 'home-manager-eyit".environment.GIO_USE_VFS = "local"' "$ROOT/flake.nix" && ok 'Home Manager activation does not start gvfsd-fuse (gvfs 1.62 boot crash)' || bad 'Home Manager gvfs workaround'

printf '\nFan curve\n'
grep -Fq 'services.thinkfan = {' "$ROOT/system/thermal.nix" && grep -Fq 'enable = true;' "$ROOT/system/thermal.nix" && ok 'thinkfan enabled' || bad 'thinkfan'
grep -Fq 'query = "/sys/class/hwmon";' "$ROOT/system/thermal.nix" && ok 'fan curve reads the coretemp sensors' || bad 'fan curve sensors'
grep -Fq 'name = "coretemp";' "$ROOT/system/thermal.nix" && ok 'sensor name is coretemp' || bad 'sensor name'
grep -Fq 'indices = [ 1 ];' "$ROOT/system/thermal.nix" && ok 'sensor index 1 (package temp) is set; thinkfan 2.0 needs it' || bad 'sensor indices'
grep -Fq 'query = "/proc/acpi/ibm/fan";' "$ROOT/system/thermal.nix" && ok 'fan curve uses the ThinkPad fan interface' || bad 'fan interface'
grep -Fq '[ 1 55 68 ]' "$ROOT/system/thermal.nix" && ok 'fan first running step: on at 60°C, off below 55°C' || bad 'fan first step'
grep -Fq '[ "level full-speed" 89 32767 ]' "$ROOT/system/thermal.nix" && ok 'fan reaches full speed above 89°C' || bad 'fan full speed'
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
grep -Fq '"preempt=full"' "$ROOT/system/audio.nix" && ok 'kernel full preemption for audio' || bad 'preempt=full'
grep -Fq 'alsa.support32Bit = true;' "$ROOT/system/audio.nix" && ok '32-bit ALSA support' || bad '32-bit ALSA'
grep -Fq 'priority.session = 3000' "$ROOT/system/audio.nix" && ok 'USB interface wins the default sink' || bad 'default sink rule'
grep -Fq '"default.clock.allowed-rates" = [ rate ];' "$ROOT/system/audio.nix" && ok 'PipeWire allowed rates pinned to 48000' || bad 'allowed-rates'
grep -Fq '52-esi-u22xt-no-suspend.conf' "$ROOT/system/audio.nix" && ok 'ESI no-suspend rule ships as a WirePlumber config package' || bad 'no-suspend config package'
grep -Fq 'node.suspend-timeout-seconds = 0;' "$ROOT/system/audio.nix" && ok 'ESI U22 XT nodes never idle-suspend' || bad 'suspend-timeout rule'
grep -Fq 'item = "nice"; value = "-11";' "$ROOT/system/audio.nix" && ok '@audio gets nice -11' || bad 'nice pam limit'
grep -Fq 'ulimit -r' "$ROOT/user/scripts/reaper-check" && ok 'reaper-check tests the eyit realtime priority limit' || bad 'reaper-check ulimit check'
grep -Fq '51-esi-u22xt-default.conf' "$ROOT/system/audio.nix" && ok 'sink rule ships as a WirePlumber config package' || bad 'sink config package'
grep -Fq 'alsa_output\\.usb-' "$ROOT/system/audio.nix" && ok 'sink rule matches USB cards' || bad 'sink rule match'
! grep -Fq 'jack.enable = true;' "$ROOT/system/audio.nix" && ok 'no deprecated services.pipewire.jack option' || bad 'deprecated JACK option'
[ "$(grep -Fc '\./system/audio\.nix' "$ROOT/flake.nix")" -eq 0 ] && ok 'flake.nix does not import audio.nix twice' || bad 'duplicate audio.nix import in flake.nix'
grep -Fq 'writeShellScriptBin "audio-safe"' "$ROOT/system/audio.nix" && ok 'audio-safe tool is installed' || bad 'audio-safe tool'
grep -Fq 'RICE_SAFE_QUANTUM' "$ROOT/system/scripts/audio-safe" && ok 'audio-safe reads the safe quantum from audio.env' || bad 'audio-safe env'
grep -Fq 'U22_XT' "$ROOT/system/audio.nix" && ok 'sink rule matches only the ESI U22 XT' || bad 'sink rule too broad'
grep -Fq '".local/bin/reaper-pw"' "$ROOT/user/helpers.nix" && ok 'reaper-pw exists and is installed' || bad 'reaper-pw is missing'
! grep -Fq 'nix-sync' "$ROOT/install-clean.sh" && ok 'no reference to a removed helper (nix-sync)' || bad 'stale nix-sync reference'
! grep -rFq 'v12-backup' "$ROOT/flake.nix" "$ROOT/docs" && ok 'no stale backup suffix' || bad 'stale backup suffix'
grep -Fq 'home-manager.backupFileExtension = "backup";' "$ROOT/flake.nix" && ok 'Home Manager backup suffix is plain backup' || bad 'backup suffix'
! grep -Fq 'overwriteBackup = true' "$ROOT/flake.nix" && ok 'Home Manager will not silently overwrite a backup' || bad 'overwriteBackup'
! grep -Fq 'kept, on purpose' "$ROOT/docs/MANUAL-REVIEW.md" && ok 'manual review matches the JACK removal' || bad 'stale JACK note in manual review'
grep -Fq 'pw-jack' "$ROOT/docs/MANUAL-REVIEW.md" && grep -Fq 'pw-jack' "$ROOT/system/audio.nix" && ok 'the JACK replacement is documented in both places' || bad 'pw-jack replacement not documented'
grep -Fq 'pkgs.pipewire.jack' "$ROOT/system/audio.nix" && ok 'pw-jack is installed, not only mentioned' || bad 'pw-jack missing from systemPackages'

printf '\nDesk checks in system-doctor\n'
grep -Fq 'section "Displays"' "$ROOT/system/scripts/system-doctor" && ok 'doctor reports the displays' || bad 'doctor displays'
grep -Fq 'section "Default audio sink"' "$ROOT/system/scripts/system-doctor" && ok 'doctor reports the default sink' || bad 'doctor sink'
! grep -Fq 'xrandr --query' "$ROOT/system/scripts/system-doctor" && ! grep -Fq 'have xrandr' "$ROOT/system/scripts/system-doctor" && ok 'doctor does not depend on xrandr (Wayland)' || bad 'doctor xrandr check'
grep -Fq '~/.config/sway/config' "$ROOT/system/scripts/system-doctor" && ok 'doctor points to the Sway config for the layout' || bad 'doctor layout pointer'
grep -Fq 'alsa_output.usb-' "$ROOT/system/scripts/system-doctor" && ok 'doctor expects the USB interface as sink' || bad 'doctor sink match'
grep -Fq '/sys/class/drm' "$ROOT/system/scripts/system-doctor" && ok 'doctor reads screens without a desktop' || bad 'doctor DRM check'
doctor_out="$(bash "$ROOT/system/scripts/system-doctor" 2>&1 || true)"
printf '%s' "$doctor_out" | grep -Fq '== Displays ==' && ok 'doctor runs and prints the display section' || bad 'doctor display section'
printf '%s' "$doctor_out" | grep -Fq '== Default audio sink ==' && ok 'doctor runs and prints the sink section' || bad 'doctor sink section'

printf '\nControl Center (terminal app)\n'
CC="$ROOT/user/scripts/nix-control-center"
[ -s "$CC" ] && ok 'Control Center source present' || bad 'Control Center source missing'
if command -v bash >/dev/null 2>&1; then
  if bash -n "$CC"; then ok 'Control Center shell syntax'; else bad 'Control Center shell syntax'; fi
else
  info 'bash missing; Control Center syntax check skipped'
fi
grep -Fq '".local/bin/nix-control-center" = { source = ./scripts/nix-control-center; executable = true; }' "$ROOT/user/helpers.nix" \
  && ok 'Control Center is installed by helpers.nix as a terminal script' || bad 'Control Center install'
! grep -Fq 'pygobject3' "$ROOT/user/helpers.nix" && ! grep -Fq 'libadwaita' "$ROOT/user/helpers.nix" \
  && ok 'Control Center needs no GTK or PyGObject' || bad 'Control Center still uses GTK'
! [ -e "$ROOT/user/gui/nix-control-center.py" ] \
  && ok 'old GTK Control Center source is gone' || bad 'old GTK Control Center source remains'
! grep -rFq 't440-control-center' "$ROOT/user" "$ROOT/docs" "$ROOT/README.md" \
  && ok 'old t440-control-center name is gone' || bad 'old t440-control-center name remains'
grep -Fq 'rice-foot -a controlcenter' "$ROOT/user/helpers.nix" \
  && grep -Fq 'Terminal=false' "$ROOT/user/helpers.nix" \
  && ok 'Control Center desktop entry opens in a Foot window' || bad 'Control Center desktop entry'
grep -Fq 'Name=Nix Control Center' "$ROOT/user/helpers.nix" \
  && grep -Fq 'Nix Control Center' "$CC" \
  && ok 'Control Center is named Nix Control Center' || bad 'Control Center name'
for s in rice-doctor system-doctor laptop-report audio-lowlatency audio-normal \
         nix-switch nix-snapshot nix-rollback reaper-pw reaper-check win-plugin \
         bottles-setup flatpak-pin cpu-mode; do
  grep -Fq "$s" "$CC" \
    && ok "Control Center lists helper: $s" || bad "Control Center does not list helper: $s"
done
grep -Fq 'system_snapshot()' "$CC" && grep -Fq 'System snapshot' "$CC" \
  && ok 'Control Center has a system snapshot page' || bad 'Control Center system page missing'
grep -Fq 'menu_desktop()' "$CC" \
  && ok 'Control Center has a desktop and scripts menu' || bad 'Control Center scripts menu missing'
for s in "$ROOT"/user/scripts/* "$ROOT"/system/scripts/*; do
  n="$(basename "$s")"
  [ "$n" = nix-control-center ] && continue
  grep -Fq "$n" "$CC" \
    && ok "Control Center lists repo script: $n" || bad "Control Center does not list repo script: $n"
done
for n in install-clean.sh validate-clean.sh tools/check-manual-options.sh system-check; do
  grep -Fq "$n" "$CC" \
    && ok "Control Center lists repo tool: $n" || bad "Control Center does not list repo tool: $n"
done
grep -Fq '/proc/acpi/ibm/fan' "$CC" \
  && grep -Fq 'scaling_governor' "$CC" \
  && ok 'system snapshot reads fan and CPU governor' || bad 'system snapshot reads'
grep -Fq 'scaling_governor' "$ROOT/user/scripts/cpu-mode" \
  && grep -Fq 'performance|schedutil' "$ROOT/user/scripts/cpu-mode" \
  && ok 'cpu-mode switches the governor safely' || bad 'cpu-mode script'
grep -Fq 'Run this with sudo: sudo cpu-mode' "$ROOT/user/scripts/cpu-mode" \
  && ok 'cpu-mode needs root and says so' || bad 'cpu-mode root guard'
grep -Fq 'once="${1:-}"' "$ROOT/user/scripts/nix-switch" \
  && ok 'nix-switch takes an action number for the Control Center' || bad 'nix-switch action argument'
bad_action="$(NIXOS_CONFIG_DIR="$ROOT" bash "$ROOT/user/scripts/nix-switch" 9 2>&1 || true)"
printf '%s' "$bad_action" | grep -Fq 'Unknown action: 9' \
  && ok 'nix-switch rejects an unknown action number' || bad 'nix-switch unknown action'
grep -Fq 'rice-foot' "$CC" \
  && ok 'Control Center opens its desktop launcher in Foot' || bad 'Control Center terminal path'
! grep -Fq 'gnome-terminal' "$CC" "$ROOT/user/helpers.nix" \
  && ok 'Control Center has no GNOME Terminal dependency' || bad 'Control Center still calls gnome-terminal'

printf '\nDocs and manual\n'
[ -s "$ROOT/ROADMAP.md" ] && ok 'roadmap present' || bad 'roadmap'
grep -Fq 'system/thermal.nix' "$ROOT/ROADMAP.md" && ok 'roadmap lists the fan curve' || bad 'roadmap fan entry'
[ -s "$ROOT/docs/FAN-CURVE.md" ] && ok 'fan curve check record present' || bad 'fan curve record'
grep -Fq 'thinkfan 2.0.0' "$ROOT/docs/FAN-CURVE.md" && ok 'fan curve record names the thinkfan version' || bad 'fan curve version'
[ -s "$ROOT/docs/LAPTOP-STEPS.md" ] && ok 'laptop steps present' || bad 'laptop steps'
grep -Fq 'path:.#thinkpad' "$ROOT/docs/TEST-LIVE-ISO.md" \
  && ok 'VM build reads the untracked hardware file with path:' || bad 'VM build flake path'
! grep -Fq 'cp -a system/hardware-configuration.nix system/hardware-local.nix' "$ROOT/docs/LAPTOP-STEPS.md" \
  && ok 'laptop steps do not copy the placeholder over hardware-local.nix' || bad 'laptop steps hardware copy'
[ -s "$ROOT/docs/MANUAL-REVIEW.md" ] && ok 'manual review present' || bad 'manual review'
[ -s "$ROOT/docs/DESKTOP-NOTES.md" ] && ok 'saved desktop notes present' || bad 'desktop notes'
[ -s "$ROOT/docs/nixos-manual-26.11.html" ] && ok 'offline 26.11 manual present' || bad 'offline manual'
[ -x "$ROOT/tools/check-manual-options.sh" ] && ok 'manual option checker present' || bad 'manual option checker'
grep -Fq 'https://nixos.org/manual/nixos/stable/options.html' "$ROOT/tools/check-manual-options.sh" \
  && ok 'manual option checker uses the live options URL' || bad 'manual option checker URL'
grep -Fq 'INTERNAL' "$ROOT/tools/check-manual-options.sh" \
  && ok 'manual option checker handles the internal GNOME option' || bad 'manual option checker internal option'

if command -v nix >/dev/null 2>&1 && { [ -e "$ROOT/system/hardware-local.nix" ] || ! grep -Fq 'assertion = false;' "$ROOT/system/hardware-configuration.nix"; }; then
  nix --extra-experimental-features 'nix-command flakes' flake check "path:$ROOT" && ok 'nix flake check' || bad 'nix flake check'
else
  info 'Full Nix evaluation is deferred: no system/hardware-local.nix in this tree, so the placeholder is active. install-clean.sh writes that file and runs nix flake check before nixos-install.'
fi

printf '\n'
if [ "$fail" -eq 0 ]; then
  printf 'ALL AVAILABLE STATIC/HELPER TESTS PASSED\n'
else
  printf 'VALIDATION FAILED\n'
fi
exit "$fail"
