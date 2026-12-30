#!/usr/bin/env bash
# Fetches and applies AeroThemePlasma (Windows 7 Aero look) for KDE Plasma 6.
# Run this after a rebuild that includes system/plasma.nix, as the normal user.
set -euo pipefail

REPO_URL="https://github.com/aeroshell-desktop/aerothemeplasma"
TARGET_DIRS=(
  "$HOME/.local/share/plasma/desktoptheme"
  "$HOME/.local/share/plasma/look-and-feel"
  "$HOME/.local/share/color-schemes"
  "$HOME/.local/share/icons"
  "$HOME/.local/share/aurorae/themes"
  "$HOME/.local/share/sddm/themes"
)

need() { command -v "$1" >/dev/null 2>&1 || { echo "missing command: $1" >&2; exit 1; }; }
need git

WORK="$(mktemp -d /tmp/aerothemeplasma.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

echo "Cloning AeroThemePlasma..."
git clone --depth 1 "$REPO_URL" "$WORK/aerothemeplasma"

cd "$WORK/aerothemeplasma"

# Make sure the user theme directories exist before copying.
for d in "${TARGET_DIRS[@]}"; do mkdir -p "$d"; done

# Expected source directories for the simple (theme-only) layout.
expected_sources=(desktoptheme look-and-feel color-schemes icons aurorae sddm)
found_source=0
for src in "${expected_sources[@]}"; do
  if [ -d "$src" ]; then found_source=1; fi
done

ran_installer=0
if [ -f ./install.sh ]; then
  # Upstream builds from source and installs system-wide. It needs build tools
  # and privileges; fail early with a clear message if they are missing.
  need cmake
  need make
  if ! command -v sudo >/dev/null 2>&1 && ! command -v doas >/dev/null 2>&1; then
    echo "missing command: sudo or doas" >&2
    exit 1
  fi
  echo "Running ./install.sh"
  if [ -x ./install.sh ]; then ./install.sh; else bash ./install.sh; fi
  ran_installer=1
fi

if [ "$ran_installer" -eq 0 ]; then
  if [ "$found_source" -eq 0 ]; then
    echo "ERROR: AeroThemePlasma upstream layout changed." >&2
    echo "No install.sh and none of the expected theme directories were found." >&2
    echo "Found top-level entries:" >&2
    ls -1 >&2
    exit 1
  fi

  echo "No installer script found. Copying theme files from the repository..."
  copied=0
  for src in "${expected_sources[@]}"; do
    if [ -d "$src" ]; then
      dest="$HOME/.local/share"
      case "$src" in
        desktoptheme|look-and-feel) dest="$HOME/.local/share/plasma" ;;
        aurorae) dest="$HOME/.local/share/aurorae" ;;
        sddm) dest="$HOME/.local/share/sddm" ;;
      esac
      mkdir -p "$dest/$src"
      cp -a "$src"/. "$dest/$src"/
      copied=1
    fi
  done

  if [ "$copied" -eq 0 ]; then
    echo "ERROR: no theme files were copied; upstream layout may have changed." >&2
    exit 1
  fi

  # Verify that something was actually installed.
  installed=0
  for d in "${TARGET_DIRS[@]}"; do
    if [ -n "$(ls -A "$d" 2>/dev/null)" ]; then installed=1; break; fi
  done
  if [ "$installed" -eq 0 ]; then
    echo "ERROR: AeroThemePlasma install finished but no theme files are present in:" >&2
    for d in "${TARGET_DIRS[@]}"; do echo "  $d" >&2; done
    echo "The upstream layout or installer may have changed." >&2
    exit 1
  fi
fi

echo
echo "Done. Log out and back in, then choose the Aero look in:"
echo "  System Settings -> Appearance -> Global Theme / Look and Feel"
echo "If the theme does not appear, run this script again after updating Plasma."
