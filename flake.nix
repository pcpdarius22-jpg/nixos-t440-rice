{
  description = "ThinkPad T440 NixOS 26.11 — foundation with a GNOME (Wayland) desktop layer";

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
          home-manager.backupFileExtension = "v12-backup";
          home-manager.overwriteBackup = true;
          home-manager.users.eyit = import ./user/home.nix;
        }
      ];
    };
  };
}
