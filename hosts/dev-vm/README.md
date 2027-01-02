# PixOS headless development VM

`dev-vm` is a separate NixOS development workstation for Proxmox. It has no
desktop, display manager, browser, or PDF viewer. Connect over SSH and use the
existing PixOS terminal workflow. It does not modify `home-vpn`.

## Tools

The VM reuses `profiles/minimal/hm/packages.nix` and the existing Git, Zsh,
Neovim, LaTeX, Claude Code, and web-dev bundles. This includes the configured
Neovim plugins and language servers, herdr/herdr-nvim, OpenCode, Codex,
Claude Code, Git/lazygit, Zellij, Yazi, direnv/devenv, Rust/Cargo/Clippy,
Node.js, GCC, Python, Kubernetes CLI tools, and full TeX Live. Docker, SSH,
Tailscale, and the QEMU guest agent are enabled.

GUI applications and hardware-specific Framework services are not imported.
Accounts, API tokens, SSH private keys, Syncthing peers, and existing Tailscale
identities are not copied to the new machine.

## Define access and build

Add your SSH public key to `hosts/dev-vm/access.nix` before building. Keep
this edit local if you do not want to publish your key. SSH accepts keys
only and disallows root login. The `patrickli` user has passwordless sudo
through `wheel`. There is no default password or console autologin, so a
build with an empty key list warns that you will have no normal login path.

Build a self-contained QCOW2 disk on an x86_64 Linux Nix build machine with
the virtualization support required by NixOS's disk-image builder.

```sh
nix build .#dev-vm-image
ls -lh result/
```

The image contains the full Nix store closure, a legacy BIOS bootloader and
an ext4 root labelled `nixos` and 16 GiB of additional space. This command
builds the image locally without contacting Proxmox.

To test locally, run the following in the checkout.

```sh
nix build .#nixosConfigurations.dev-vm.config.system.build.vm
./result/bin/run-pixos-dev-vm
# From a second terminal
ssh -p 2222 patrickli@127.0.0.1
```

The runner uses 4 vCPUs, 8 GiB RAM, a 64 GiB writable disk and no graphical
window. Its SSH forward listens only on localhost. The test runner shares
the build host's Nix store by default. Use `dev-vm-image` for Proxmox.

For a later Proxmox import, use SeaBIOS, a VirtIO Block disk (`virtio0`,
guest `/dev/vda`), a VirtIO NIC bridged to the LAN, DHCP, and the QEMU guest
agent. Allocate CPU/RAM in Proxmox separately. 4 vCPUs and 8 GiB RAM match the
test runner defaults. A 128 GiB disk leaves room for builds and containers.
The guest grows its root filesystem after the imported disk is enlarged.

Enroll Tailscale with `sudo tailscale up` after first boot if wanted. This
machine does not advertise the home LAN or the campus network. Authenticate
the development tools separately after first boot.

## Update and roll back

Use the QCOW2 for the initial install only. Keep a PixOS checkout in the
guest. After this change lands on `master`, set it up once with the commands
below. Before the merge, clone with `--branch codex/headless-dev-vm`.

```sh
git clone https://github.com/Gorgeous-Patrick/PixOS.git ~/PixOS
cd ~/PixOS
nvim hosts/dev-vm/access.nix
```

**Restore the same public key in this checkout before switching.** An empty
key list removes the declarative SSH key on the next activation. Keep your
current session open until you have verified a second SSH login.

For routine updates on `master`, run these commands inside the guest. If you
cloned the PR branch, switch to `master` after it merges with `git fetch origin`
and `git switch master`.

```sh
cd ~/PixOS
git pull --ff-only
sudo nixos-rebuild switch --flake .#dev-vm
```

This activates a new system generation including Home Manager. The VM keeps
its disk, projects and account state. Reboot to load a new kernel.

To upgrade dependencies, run `nix flake update` once in a development
checkout, or `nix flake update nixpkgs` for just the main Nixpkgs input.
Review and commit the updated `flake.lock` so all hosts can use the same
pins. Each host applies the change when rebuilt. Keep `system.stateVersion`
and `home.stateVersion` unchanged during routine upgrades.

To return to the previous generation, run `sudo nixos-rebuild switch --rollback`
or select an older generation in GRUB from the Proxmox console. This leaves
Git and project data untouched. Fix or revert the problematic change before
rebuilding again.

## UMich VPN

The VM includes OpenConnect and vpnc-scripts. U-M login is unverified.
The VM does not start a campus VPN automatically or store credentials.

As checked on January 2, 2027, [U-M ITS's Linux instructions](https://documentation.its.umich.edu/vpn/vpn-linux-vpn-instructions)
were updated on December 19, 2026. They require Cisco Secure Client 5.1.21+
with its Socket Filter module, graphical SAML/SSO login through Okta, and
list Ubuntu LTS and RHEL as supported systems. NixOS and a CLI-only login
are not covered by that supported procedure. Do not assume an older
OpenConnect password/Duo command will work against the current gateway.

The documented campus-only endpoint is
`umvpn.umnet.umich.edu/umvpn-split-tunnel`. The full-tunnel endpoint is
`umvpn.umnet.umich.edu/umvpn-all-traffic`. Both require testing with a
real account to confirm whether headless OpenConnect login works.
