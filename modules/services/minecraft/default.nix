{
    config,
    flake-inputs,
    lib,
    pkgs,
    ...
}: let
    secretsFile = "/persist/passwords/minecraft.env";
    minecraft-server-stats = pkgs.callPackage ./minecraft-server-stats {};
in {
    imports = lib.nixos-core.autoImport ./servers;

    options.services.minecraft-servers.servers = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submodule {
            config = {
                autoStart = false;
                jvmOpts = "-Xms8G -Xmx8G";
                serverProperties = {
                    enable-rcon = true;
                    "rcon.port" = 25575;
                    "rcon.password" = "@MC_RCON_PASSWORD@";
                    white-list = true;
                };
            };
        });
    };

    config = {
        environment.systemPackages = with pkgs; [tmux];

        services.minecraft-servers = {
            enable = true;
            eula = true;
            openFirewall = true;
            environmentFile = secretsFile;
            dataDir = "/var/lib/minecraft-servers";
        };

        nixpkgs.overlays = [
            flake-inputs.nix-minecraft.overlay
        ];

        systemd.services.minecraft-server-stats = {
            wantedBy = ["multi-user.target"];
            serviceConfig = {
                ExecStart = lib.getExe minecraft-server-stats;
                EnvironmentFile = secretsFile;
                DynamicUser = true;
                Restart = "always";
            };
        };

        nixos-core.impermanence.persist.directories = [
            {
                directory = config.services.minecraft-servers.dataDir;
                inherit (config.services.minecraft-servers) user;
            }
        ];
    };
}
