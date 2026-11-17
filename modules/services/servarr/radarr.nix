{
    config,
    hostAddress,
    servarr,
    ...
}: let
    host = "radarr.home.internal";
    port = config.services.radarr.settings.server.port;
in {
    services.radarr = {
        enable = true;
        dataDir = "/var/lib/radarr";
        group = servarr.group;
    };

    systemd.services.radarr.vpnConfinement = {
        enable = true;
        inherit (servarr) vpnNamespace;
    };

    vpnNamespaces.${servarr.vpnNamespace}.portMappings = [
        {
            from = port;
            to = port;
        }
    ];

    services.caddy.virtualHosts.${host}.extraConfig = ''
        reverse_proxy ${servarr.vpnNamespaceAddress}:${toString port}
    '';

    services.unbound.settings.server.local-data = [''"${host}. IN A ${hostAddress}"''];

    nixos-core.impermanence.persist.directories = [
        {
            directory = config.services.radarr.dataDir;
            inherit (config.services.radarr) user group;
        }
    ];
}
