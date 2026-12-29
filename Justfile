# remote NixOS hosts, reachable as <host>.kolya.it
local_host := `hostname -s`

# Show this help
help:
    @{{ just_executable() }} --justfile {{ justfile() }} --list --unsorted

# Run nix flake check (also runs before switch and remote)
[group('flake')]
check *args:
    nix flake check --option allow-import-from-derivation false {{ args }}

# Show flake outputs
[group('flake')]
show:
    nix flake show

# Show flake metadata
[group('flake')]
meta:
    nix flake metadata

# Format the repo with nix fmt
[group('flake')]
format:
    nix fmt

# Run nix repl with the current flake loaded
[group('flake')]
repl:
    nix repl .

# Compare home/<a> and home/<b> file by file (extra flags go to git diff, e.g. --stat)
[group('flake')]
home-diff a="yumi" b="nikolay.mokrinsky" *args:
    -git difft --no-index --no-renames {{ args }} home/{{ a }} home/{{ b }}

# Build this Mac using darwinConfigurations.<host> in ./result
[group('deploy')]
build host=local_host: check
    nh darwin build .#darwinConfigurations.{{ host }} -o ./result --diff full

# Switch this Mac using darwinConfigurations.<host>
[group('deploy')]
switch host=local_host: check
    nh darwin switch .#darwinConfigurations.{{ host }} --diff full

# Build and switch a remote NixOS host over SSH
[group('deploy')]
remote host: check
    nh os switch --target-host {{ host }}.kolya.it -H {{ host }} --diff full --elevation-strategy empty-password --use-substitutes

# Only print what switch would do on this Mac
[group('deploy')]
dry-run host=local_host: check
    nh darwin switch .#darwinConfigurations.{{ host }} -n

# Only print what remote would do on a NixOS host
[group('deploy')]
remote-dry-run host: check
    nh os switch --target-host {{ host }}.kolya.it -H {{ host }} -n --diff full --elevation-strategy empty-password --use-substitutes

# Build ISO image based on current flake
[group('deploy')]
iso: check
    nh os build-image .#iso -H iso -o ./result-iso --diff never

# Build the ISO image and upload it to the vSphere datastore
[group('deploy')]
iso-upload: iso
    nix run .#uploadIso -- result-iso/iso/*.iso

# Run nixos-anywhere to deploy remote host (target defaults to <host>.kolya.it)
[group('deploy')]
anywhere host target=(host + ".kolya.it"): check (host-key host)
    @{{ just_executable() }} --justfile {{ justfile() }} _anywhere {{ host }} {{ target }}

# Run nixos-anywhere to deploy remote host as root (useful when remote host is booted from livecd, our ISO needs port=22)
[group('deploy')]
anywhere-as-root host target=(host + ".kolya.it") port="": check (host-key host)
    @{{ just_executable() }} --justfile {{ justfile() }} _anywhere {{ host }} root@{{ target }} {{ port }}

# Pre-generate SSH host key for <host> and re-key its sops secrets to it
[group('tools')]
host-key host:
    #!/usr/bin/env bash
    # Key is kept gpg-only in secrets/bootstrap/<host>.yaml, its age recipient goes to &<host>
    # in .sops.yaml. Re-running reuses the stored key, so reinstalls don't need re-keying.
    set -euo pipefail
    umask 077
    enc=secrets/bootstrap/{{ host }}.yaml
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT

    if [ -f "$enc" ]; then
        sops decrypt --input-type yaml --output-type binary "$enc" > "$tmp/key"
    else
        ssh-keygen -q -t ed25519 -N "" -C "root@{{ host }}" -f "$tmp/key"
        mkdir -p secrets/bootstrap
        sops encrypt --filename-override "$enc" --input-type binary --output-type yaml "$tmp/key" > "$enc"
        echo "generated new host key: $enc"
    fi

    age=$(ssh-keygen -y -f "$tmp/key" | nix run nixpkgs#ssh-to-age)
    if ! grep -q '&{{ host }} ' .sops.yaml; then
        echo "no &{{ host }} key in .sops.yaml; add it with a creation rule for the host: $age" >&2
        exit 1
    fi
    perl -pi -e 's/(&{{ host }}) age1\w+/$1 '"$age"'/' .sops.yaml

    # re-key everything that belongs to the host (no-op when the recipient didn't change)
    shopt -s nullglob
    files=(secrets/systems/{{ host }}/*.yaml secrets/{{ host }}.yaml)
    for f in "${files[@]}"; do
        [ -f "$f" ] && sops updatekeys -y "$f"
    done
    if [ "$(grep -c '\*{{ host }}$' .sops.yaml)" -gt 1 ]; then
        echo "note: *{{ host }} is used by other creation rules too, run sops updatekeys on those files" >&2
    fi

# Save the current SSH host key of a running <host> to secrets/bootstrap, to keep it across reinstalls
[group('tools')]
host-key-import host target=(host + ".kolya.it"):
    #!/usr/bin/env bash
    set -euo pipefail
    umask 077
    enc=secrets/bootstrap/{{ host }}.yaml
    if [ -f "$enc" ]; then
        echo "$enc already exists, remove it first if you really want to replace it" >&2
        exit 1
    fi
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT

    ssh {{ target }} 'sudo -n cat /var/lib/ssh/ssh_host_ed25519_key 2>/dev/null || sudo -n cat /etc/ssh/ssh_host_ed25519_key' > "$tmp/key"
    age=$(ssh-keygen -y -f "$tmp/key" | nix run nixpkgs#ssh-to-age)

    # sanity check: this must be the key the host's secrets are already encrypted for
    current=$(sed -n 's/.*&{{ host }} \(age1[a-z0-9]*\).*/\1/p' .sops.yaml)
    if [ -n "$current" ] && [ "$current" != "$age" ]; then
        echo "warning: key on {{ target }} ($age) differs from &{{ host }} in .sops.yaml ($current)" >&2
    fi

    mkdir -p secrets/bootstrap
    sops encrypt --filename-override "$enc" --input-type binary --output-type yaml "$tmp/key" > "$enc"
    echo "saved {{ target }} host key to $enc ($age)"

[private]
_anywhere host target port="":
    #!/usr/bin/env bash
    set -euo pipefail
    umask 077
    extra=$(mktemp -d)
    trap 'rm -rf "$extra"' EXIT
    mkdir -p "$extra/var/lib/ssh"
    chmod 755 "$extra" "$extra/var" "$extra/var/lib" "$extra/var/lib/ssh"
    key="$extra/var/lib/ssh/ssh_host_ed25519_key"
    sops decrypt --input-type yaml --output-type binary secrets/bootstrap/{{ host }}.yaml > "$key"
    ssh-keygen -y -f "$key" > "$key.pub"
    chmod 644 "$key.pub"
    port={{ port }}
    [ -n "$port" ] || port=$(nix eval --raw .#nixosConfigurations.{{ host }}.config.garden.services.openssh.port --apply toString)
    nix run github:nix-community/nixos-anywhere -- --flake .#{{ host }} --extra-files "$extra" -p "$port" --post-kexec-ssh-port 22 --build-on local {{ target }}

[group('tools')]
ssh-audit *args:
    nix run nixpkgs#ssh-audit -- {{ args }}

[group('terraform')]
dns task="plan" *args:
    nix run .#terraformDns.{{ task }} -- {{ args }}

# Run terraform for the virtual machine of <host>, every machine has its own state
[group('terraform')]
vm host task="plan" *args:
    nix run .#terraformVm.{{ host }}.{{ task }} -- {{ args }}

# Create or update the virtual machine of <host> and print its IP
[group('terraform')]
provision host *args: (vm host "apply" args)
