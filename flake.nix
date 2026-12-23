{
  description = "ThinkPad T440 NixOS 26.11 — foundation with a niri + Dux Shell (Wayland) desktop layer";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, ... }: {
    nixosConfigurations.thinkpad = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      # configuration.nix imports the other modules, audio.nix included.
      # Listing a module here twice would define every option twice.
      modules = [
        ./system/configuration.nix
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "backup";
          home-manager.users.eyit = import ./user/home.nix;

          # Home Manager loads dconf at boot. Without this, GIO starts
          # gvfsd-fuse there with no user session, and gvfs 1.62 crashes
          # and leaves a dead ~/.gvfs mount. Local VFS stops that.
          systemd.services."home-manager-eyit".environment.GIO_USE_VFS = "local";
        }
      ];
    };
  };
}
