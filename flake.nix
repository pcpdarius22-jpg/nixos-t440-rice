{
  description = "ThinkPad T440 NixOS 26.11 — recoverable foundation, no desktop layer";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { nixpkgs, ... }: {
    nixosConfigurations.thinkpad = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      # configuration.nix imports the other modules, audio.nix included.
      # Listing a module here twice would define every option twice.
      modules = [
        ./system/configuration.nix
      ];
    };
  };
}
