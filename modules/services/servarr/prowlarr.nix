{
    config,
    hostAddress,
    lib,
    servarr,
    ...
}: let
    host = "prowlarr.home.internal";
    port = config.services.prowlarr.settings.server.port;
    user = "prowlarr";
in {
    services.prowlarr.enable = true;

    systemd.services.prowlarr = {
        serviceConfig = {
            DynamicUser = lib.mkForce false;
            User = user;
            Group = servarr.group;
        };
        vpnConfinement = {
            enable = true;
            inherit (servarr) vpnNamespace;
        };
    };

    users.users.${user} = {
        isSystemUser = true;
        uid = 293;
        inherit (servarr) group;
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
            directory = "/var/lib/prowlarr";
            inherit user;
            inherit (servarr) group;
        }
    ];
}
