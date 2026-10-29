{
    config,
    hostAddress,
    ...
}: let
    host = "cockpit.home.internal";
in {
    services.cockpit = {
        enable = true;
        allowed-origins = ["https://${host}"];
    };

    services.caddy.virtualHosts.${host}.extraConfig = ''
        reverse_proxy localhost:${toString config.services.cockpit.port}
    '';

    services.unbound.settings.server.local-data = [''"${host}. IN A ${hostAddress}"''];
}
