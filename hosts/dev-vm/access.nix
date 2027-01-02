{
  # Add your SSH *public* keys before building an image for Proxmox.
  # Private keys, API tokens and VPN credentials do not belong in the image.
  users.users.patrickli.openssh.authorizedKeys.keys = [
    # "ssh-ed25519 AAAA... your-device"
  ];
}
