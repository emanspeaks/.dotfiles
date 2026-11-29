{
  description = "@HOSTNAME@ nix-darwin system flake";

  # Written once by the dotfiles deploy from utils/templates/nix-darwin-flake.nix;
  # this copy is the machine's own to edit afterwards.
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/@NIXPKGS_REF@";
    nix-darwin.url = "github:nix-darwin/nix-darwin/@NIXDARWIN_REF@";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs@{ self, nix-darwin, nixpkgs }:
  let
    system = "@SYSTEM@";
    configuration = { pkgs, ... }: {
      # Only what the dotfiles scripts need to run. Everything else comes from
      # ./dotfiles-packages.nix, generated from the nix files of the dotfiles packages.
      environment.systemPackages = with pkgs; [
        bash
        coreutils
        findutils
        gnused
        gnugrep
        git
        curl
      ];

      nix.settings.experimental-features = "nix-command flakes";

      system.configurationRevision = self.rev or self.dirtyRev or null;

      # Used for backwards compatibility, please read the changelog before changing.
      # $ darwin-rebuild changelog
      system.stateVersion = 6;

      nixpkgs.hostPlatform = system;
      # Silences the x86_64-darwin deprecation warning of the last release that has it.
      nixpkgs.config.allowDeprecatedx86_64Darwin = system == "x86_64-darwin";

      system.primaryUser = "@USER@";
    };
  in
  {
    # $ darwin-rebuild switch  (reads /etc/nix-darwin)
    darwinConfigurations."@HOSTNAME@" = nix-darwin.lib.darwinSystem {
      modules = [ configuration ./dotfiles-packages.nix ];
    };
  };
}
