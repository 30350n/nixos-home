{
    config,
    hostAddress,
    ...
}: let
    host = "immich.home.internal";
in {
    services.immich = {
        enable = true;
        accelerationDevices = ["/dev/dri/renderD128"];
    };

    users.users.${config.services.immich.user}.extraGroups = ["render" "video"];

    services.caddy.virtualHosts.${host}.extraConfig = ''
        reverse_proxy localhost:${toString config.services.immich.port}
    '';

    services.unbound.settings.server.local-data = [''"${host}. IN A ${hostAddress}"''];

    nixos-core.impermanence.persist.directories = [
        {
            directory = config.services.immich.mediaLocation;
            inherit (config.services.immich) user;
        }
        {
            directory = "/var/lib/postgresql";
            user = "postgres";
        }
    ];

    nixpkgs.config.permittedInsecurePackages = ["immich-2.7.5"]; # remove when updating from 26.05
}
