{ pkgs, ... }:

{
  imports = [ ./server.nix ];

  # Keep the full PixOS CLI tool set in one place. Do not import minimal.nix:
  # its Syncthing peer configuration belongs to the existing machines.
  home.packages = import ../profiles/minimal/hm/packages.nix {
    inherit pkgs;
    inherit (pkgs) charcoal;
  };

  programs.gh.enable = true;
  programs.ripgrep.enable = true;
  home.sessionPath = [ "$HOME/.local/bin" ];
  home.file."Space/.keep".text = "";
}
