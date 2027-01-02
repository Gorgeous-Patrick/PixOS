{ config, lib, modulesPath, pkgs, ... }:

{
  imports = [
    "${modulesPath}/profiles/qemu-guest.nix"
    ../base-hosts/server.nix
    ./access.nix
  ];

  networking.hostName = "pixos-dev";
  networking.useDHCP = true;
  networking.firewall.enable = true;

  # SeaBIOS + VirtIO Block in Proxmox. The exported image includes its store;
  # it does not depend on a shared directory from the build machine.
  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
    autoResize = true;
  };
  boot.growPartition = true;
  boot.loader.grub = {
    enable = true;
    device = "/dev/vda";
  };
  boot.kernelParams = [ "console=ttyS0,115200n8" ];
  system.stateVersion = "26.05";

  # SSH is key-only in the shared server profile. This key-authenticated
  # administrator can use sudo without a separate local password.
  security.sudo.wheelNeedsPassword = false;
  services.openssh.openFirewall = true;
  services.qemuGuest.enable = true;
  users.users.patrickli.extraGroups = [ "docker" ];
  virtualisation.docker.enable = true;

  # This VM is a Tailscale client, not a subnet router or an exit node.
  services.tailscale.enable = true;
  services.tailscale.openFirewall = true;

  pixos.bundles = {
    git.enable = true;
    zsh.enable = true;
    nvim.enable = true;
    latex = {
      enable = true;
      viewer.enable = false;
    };
    claude-code.enable = true;
    web-dev.enable = true;
  };

  # OpenConnect is available for compatibility testing. Installing it does
  # not establish that U-M's current SSO gateway supports headless login.
  # No VPN session or credential is baked in or started automatically.
  environment.systemPackages = with pkgs; [
    openconnect
    vpnc-scripts
    git-lfs
  ];

  # Defaults for `nixos-rebuild build-vm`. Proxmox assigns CPU/RAM and the
  # final disk size separately when importing dev-vm-image.
  virtualisation.vmVariant.virtualisation = {
    cores = 4;
    memorySize = 8192;
    diskSize = 65536;
    graphics = false;
    forwardPorts = [
      {
        from = "host";
        host.address = "127.0.0.1";
        host.port = 2222;
        guest.port = 22;
      }
    ];
  };

  warnings = lib.optional
    (config.users.users.patrickli.openssh.authorizedKeys.keys == [ ])
    "dev-vm: add an SSH public key in hosts/dev-vm/access.nix before building; password login and console autologin are disabled.";
}
