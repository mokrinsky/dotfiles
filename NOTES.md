# Notes

## Partitioning VPS for nixos install

Adjust storage parameters as necessary:

```bash
parted /dev/vda -- mklabel msdos
parted /dev/vda -- mkpart primary ext4 1MiB -2GiB
parted /dev/vda -- set 1 boot on
parted /dev/vda -- mkpart primary linux-swap -2GiB 100%
mkfs.ext4 -L nixos /dev/vda1
mkswap -L swap /dev/vda2
mount /dev/disk/by-label/nixos /mnt
swapon /dev/disk/by-label/swap
```

## Deploying remote nixos server that is currently in LiveCD mode

```bash
nix run github:nix-community/nixos-anywhere -- \
  --flake .#hostname \
  --phases install,reboot \
  root@hostname
```
