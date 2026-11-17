{
    config,
    hostAddress,
    servarr,
    ...
}: let
    host = "sonarr.home.internal";
    port = config.services.sonarr.settings.server.port;
in {
    services.sonarr = {
        enable = true;
        dataDir = "/var/lib/sonarr";
        group = servarr.group;
    };

    systemd.services.sonarr.vpnConfinement = {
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
            directory = config.services.sonarr.dataDir;
            inherit (config.services.sonarr) user group;
        }
    ];
}
