# Reinstall NixOS on the T440 from the live ISO

Use this when the disk is wiped or you want the same system again.
These are the steps on the NixOS 26.11 live ISO. Type them in a terminal.

## 1. Boot the live ISO in UEFI mode

In the boot menu pick the UEFI entry of the USB stick.
To check the mode, run:

```bash
ls /sys/firmware/efi
```

If the directory does not exist, the ISO booted in legacy mode.
The installer stops. Reboot and pick the UEFI entry.

## 2. Connect the network

Use the network icon on the top bar, or run:

```bash
nmcli device wifi connect "YOUR_WIFI" password "YOUR_PASSWORD"
```

Check the link:

```bash
ping -c 3 github.com
```

## 3. Find the disk

```bash
lsblk -d -o NAME,SIZE,MODEL,TRAN,RM
```

The T440 disk is a whole disk such as `/dev/sda`.
It must show `RM` = `0`. The live USB shows `RM` = `1`.
Do not pick the USB stick.

## 4. Clone the repo

```bash
git clone https://github.com/pcpdarius22-jpg/nixos-t440-rice.git
cd nixos-t440-rice
```

## 5. Run the installer

```bash
sudo bash ./install-clean.sh --disk /dev/sda
```

Replace `/dev/sda` with your disk.
The script shows the disk and asks you to type `ERASE /dev/sda`.
It then does these steps:

1. Creates a 1 GiB EFI partition and an ext4 root partition.
2. Reads the new disk and writes `system/hardware-local.nix`.
3. Runs `nix flake check`.
4. Installs with `nixos-install --no-root-passwd`.
5. Copies the config to `/etc/nixos` and makes a local git baseline.
6. Asks for the password of `eyit` and of `root`.

`passwd` shows nothing while you type. That is normal.

If the password step fails, the disk is already installed. Set them by hand:

```bash
sudo nixos-enter --root /mnt -c "passwd eyit"
sudo nixos-enter --root /mnt -c "passwd root"
```

## 6. Reboot

```bash
reboot
```

Remove the USB stick when it asks.
Dux Greeter starts niri and logs in `eyit` to Dux Shell (DMS) by itself.

## 7. Check the install

Open a terminal and run:

```bash
nixos-version
system-doctor
rice-doctor
```

`nixos-version` must print `26.11`.
`system-doctor` must show no `FAIL`.
Set the two screens once in DMS `Settings -> Displays`:
the AOC at 1920×1080 as main, the laptop panel at 1600×900 on its right.

## What the installer gives you

- The same files, packages and desktop, because `flake.lock` pins them.
- A fresh local Git repo at `/etc/nixos`, linked as `~/nixos-config`.
- No remote yet. Add it when you want to pull later commits:

```bash
cd /etc/nixos
git remote add origin https://github.com/pcpdarius22-jpg/nixos-t440-rice.git
git fetch origin main
git reset --hard origin/main
```

`system/hardware-local.nix` is not in Git. The reset keeps your disk UUIDs.

## What is not restored

| Item | How it comes back |
|---|---|
| disk UUIDs | written by the installer from the new disk |
| the passwords | typed once by you at install time |
| files in `/home/eyit` | not restored: a reinstall starts with an empty home |

Back up `/home/eyit` before you erase the disk if you need those files.

## Rescue

- Boot menu → older generation. Ten generations are kept.
- Root on `Ctrl+Alt+F2`: `passwd eyit`.
- `sudo nixos-rebuild switch --rollback`.
- If everything hangs: `Alt+SysRq+R E I S U B`.

More detail: `docs/LAPTOP-STEPS.md` and `CHANGE-SAFETY.md`.
