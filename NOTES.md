# Notes

## New host

Add it to `systems/fleet.toml` and describe its disks in `systems/<host>/hardware.nix` (disko, see `nadeko`).

```bash
git add systems/<host>   # the flake doesn't see untracked files
just host-key <host>     # prints an age key, add it to .sops.yaml and run again
```

## Install

Wipes the disks!

```bash
just anywhere-as-root <host> <ip> 22   # from our ISO or any Linux with root ssh
just anywhere <host>                   # reinstall a running host
just remote <host>                     # update an installed host
```

## vSphere machine

Set `vm.enable = true` for the host, options are in `modules/nixos/system/vm.nix`.

```bash
just iso-upload                        # only when the ISO has changed
just provision <host>                  # create the machine and print its IP
just anywhere-as-root <host> <ip> 22   # install
just vm <host> destroy                 # or plan, state, output...
```

After the install, set `vm.iso.enable = false` and eject the ISO, otherwise ESXi may refuse to overwrite it:

```bash
just provision <host>
```
