#!/usr/bin/env bash
# Update the running NixOS system from GitHub and switch to the new build.
# Run this as the normal user (eyit); it uses sudo only for the final switch.
# It stops at the first failing step, so a failed pull or a failed build
# never touches the running system.
set -euo pipefail

REPO=/etc/nixos

cd "$REPO"

# A local-only checkout (no remote) cannot be updated from GitHub.
if ! git remote get-url origin >/dev/null 2>&1; then
  printf 'ERROR: no "origin" remote is configured.\n' >&2
  printf 'Add it once with:\n' >&2
  printf '  git remote add origin https://github.com/pcpdarius22-jpg/nixos-t440-rice.git\n' >&2
  exit 1
fi

# Do not silently throw away uncommitted work.
if ! git diff --quiet || ! git diff --cached --quiet; then
  printf 'ERROR: the working tree has uncommitted changes.\n' >&2
  printf 'Commit or stash them, or run "git reset --hard origin/main".\n' >&2
  exit 1
fi

echo "==> Pulling latest changes from GitHub"
git pull --ff-only

echo "==> Checking the build (changes nothing)"
system-check

echo "==> Switching to the new build"
sudo nixos-rebuild switch --flake "path:$REPO#thinkpad"

echo "==> Done. Reboot if the kernel, microcode or boot loader changed."
