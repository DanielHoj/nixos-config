# NixOS

`thinkpad` is the T14 Gen 2i workstation. `homelab` is the planned ThinkCentre
Incus host. Both use `modules/common.nix` and `home/profiles/base.nix`.
The ThinkPad adds niri, Stylix, hardware-specific power management, Docker and
the workstation tools in `home/profiles/desktop.nix`.

## Daily use

Run from `~/nixos-config`. Home Manager runs as part of NixOS activation.

```sh
nix flake check --no-build
nix build .#nixosConfigurations.thinkpad.config.system.build.toplevel
nix store diff-closures /run/current-system ./result
```

For a desktop or kernel update, use `sudo nixos-rebuild boot --flake .#thinkpad`,
close Zen and reboot. For smaller changes, close Zen before
`sudo nixos-rebuild switch --flake .#thinkpad` so Home Manager can update its
session and shortcuts. Start a new login session to pick up PATH changes.
On the ThinkPad, `nh os build`, `nh os switch` and `nh os boot` use
`~/nixos-config` from any directory. Use `nix-tree /run/current-system`
to explore the running system's dependencies.

Press Ctrl+T in Zsh to preview files with bat, or Print → **region → annotate**
to mark up a screenshot in Satty before copying or saving it.

The Neovim config is live-linked to `~/nixos-config/home/nvim` so edits and
`lazy-lock.json` updates are immediately visible in Git.

Use `nix flake update` to refresh pins, or `nix flake update nixpkgs home-manager`
to update just those inputs. Review the lockfile, check both hosts, and build
before switching. `stateVersion` is an installation compatibility setting.

### Development

Go, Python/uv, Node, Bun and their editor tools are in the workstation profile.
For Rust, start Neovim **inside** the shell so it finds rust-analyzer and CodeLLDB:

```sh
nix develop ~/nixos-config#rust
```

Alternatively, add `use flake "$HOME/nixos-config#rust"` to a project's `.envrc`
and run `direnv allow`. DuckDB and sqlmux can also be run independently with
`nix run ~/nixos-config#duckdb` and `nix run ~/nixos-config#sqlmux`.

## Recovery

Hold Space during boot to reveal the systemd-boot menu and select a known-good
generation. To make the previous generation the default again, use
`sudo nixos-rebuild boot --rollback` and reboot. Roll back the corresponding Git
changes before rebuilding. System generations do not restore home data, the
live Neovim checkout, or browser profiles.

## Fresh ThinkPad installation

1. Back up home data (including SSH and age keys), Docker volumes, browser
   profiles and any unpublished config changes. Boot a NixOS x86_64 live USB in
   UEFI mode, Secure Boot off, and connect to the network.
2. Clone the revision you intend to deploy and check the target by model and size:

   ```sh
   nix-shell -p git --run 'git clone https://github.com/DanielHoj/nixos-config /tmp/nixos-config'
   cd /tmp/nixos-config
   lsblk -o NAME,MODEL,SIZE,FSTYPE,MOUNTPOINTS
   ```

3. **Fresh install only: the following disko command erases the entire disk
   selected in `hosts/thinkpad/disko.nix`** (`/dev/nvme0n1`). For recovery of
   an intact installation use `--mode mount` instead. Root and swap are unencrypted.

   ```sh
   rev=$(nix-shell -p jq --run "jq -r '.nodes.disko.locked.rev' flake.lock")
   sudo nix --extra-experimental-features 'nix-command flakes' run "github:nix-community/disko/$rev" -- \
     --mode destroy,format,mount --flake .#thinkpad
   findmnt -R /mnt
   ```

4. The T14 hardware config is tracked. For replacement hardware, compare it with
   `sudo nixos-generate-config --root /mnt --no-filesystems --show-hardware-config`
   and save any required changes outside the live USB before rebooting.
5. Install, set the root password when prompted, then set the local user's
   password **before rebooting**. There is no default password.

   ```sh
   sudo nixos-install --flake .#thinkpad \
     --option extra-substituters https://niri.cachix.org \
     --option extra-trusted-public-keys niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964=
   sudo nixos-enter --root /mnt -c 'passwd danielh'
   ```

6. Reboot, restore the checkout to `~/nixos-config` and restore your keys.
   Enrol with `sudo tailscale up --ssh` and optionally `fprintd-enroll`.
   Check `systemctl --failed`, `systemctl --user --failed`, `swapon --show`,
   `docker info`, screen sharing and lid suspend/resume. The 32 GiB swapfile
   backs hibernation after two hours asleep on battery.

## Homelab (planned)

Before provisioning, confirm both disko devices, enable SVM, replace the
placeholder hardware config, and verify the SSH public key in `modules/common.nix`.
Provision the host SSH key before activation, add its age recipient to `.sops.yaml`,
run `sops updatekeys secrets/secrets.yaml` and set a valid `tailscale-authkey`
using `sops`. Set the local password during installation as above for sudo.
Approve the advertised routes and exit node after enrolment.

See [Talos](talos/README.md) and [Kubernetes](kubernetes/README.md) for cluster
management. The original VM design and plan are historical notes in `docs/archive/`.
