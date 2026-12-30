#!/usr/bin/env bash
# Update the running NixOS system from GitHub and switch to the new build.
# Run this as the normal user (eyit); it uses sudo only for the final switch.
# It stops at the first failing step, so a bad pull or a failed build
# never touches the running system.
set -euo pipefail

REPO=/etc/nixos

cd "$REPO"

echo "==> Pulling latest changes from GitHub"
git pull --ff-only

echo "==> Checking the build (changes nothing)"
system-check

echo "==> Switching to the new build"
sudo nixos-rebuild switch --flake "path:$REPO#thinkpad"

echo "==> Done. Reboot if the kernel, microcode or boot loader changed."
