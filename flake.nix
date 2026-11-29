{
    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
        nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

        nixos-core = {
            url = "github:30350n/nixos-core";
            inputs.nixpkgs.follows = "nixpkgs";
            inputs.nixpkgs-unstable.follows = "nixpkgs-unstable";
        };

        disko = {
            url = "github:nix-community/disko";
            inputs.nixpkgs.follows = "nixpkgs";
        };

        autoaspm = {
            url = "git+https://git.notthebe.ee/notthebee/AutoASPM";
            inputs.nixpkgs.follows = "nixpkgs";
        };

        stevenblack-hosts = {
            url = "github:stevenblack/hosts";
            inputs.nixpkgs.follows = "nixpkgs";
        };

        apartment-bot = {
            url = "gitlab:bobbe/apartment-bot";
            inputs.nixpkgs.follows = "nixpkgs";
        };

        vpn-confinement.url = "github:Maroka-chan/VPN-Confinement";

        nix-minecraft = {
            url = "github:Infinidoge/nix-minecraft";
            inputs.nixpkgs.follows = "nixpkgs";
        };
    };

    outputs = {
        self,
        nixpkgs,
        nixos-core,
        disko,
        autoaspm,
        apartment-bot,
        vpn-confinement,
        nix-minecraft,
        ...
    } @ flake-inputs: {
        nixosConfigurations.default = self.nixosConfigurations.nixos-home;
        nixosConfigurations.nixos-home = nixpkgs.lib.nixosSystem {
            specialArgs = {
                inherit flake-inputs;
                inherit (nixos-core) lib;
            };
            modules = [
                nixos-core.nixosModules.nixos-core
                disko.nixosModules.disko
                autoaspm.nixosModules.autoaspm
                apartment-bot.nixosModules.apartment-bot
                vpn-confinement.nixosModules.default
                nix-minecraft.nixosModules.minecraft-servers
                ./host
                ./modules
            ];
        };
    };
}
