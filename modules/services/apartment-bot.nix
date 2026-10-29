{
    config,
    hostAddress,
    ...
}: let
    host = "apartment-bot.home.internal";
in {
    services.apartment-bot = {
        enable = true;
        environmentFile = "/persist/passwords/apartment-bot.env";
        configFile = "/var/lib/apartment-bot/config.toml";
    };

    services.caddy.virtualHosts.${host}.extraConfig = ''
        reverse_proxy localhost:${toString config.services.apartment-bot.port}
    '';

    services.unbound.settings.server.local-data = [''"${host}. IN A ${hostAddress}"''];

    nixos-core.impermanence.persist.directories = [
        {
            directory = "/var/lib/apartment-bot";
            inherit (config.services.apartment-bot) user;
        }
    ];
}
