{
    config,
    hostAddress,
    servarr,
    ...
}: let
    host = "transmission.home.internal";
    port = config.services.transmission.settings.rpc-port;
in {
    services.transmission = {
        enable = true;
        group = servarr.group;

        credentialsFile = "/persist/passwords/transmission.json";
        downloadDirPermissions = null;
        settings = rec {
            download-dir = "${servarr.directories.downloads}/transmission";
            incomplete-dir = "${download-dir}/.incomplete";
            umask = "002";

            rpc-authentication-required = true;
            rpc-bind-address = "0.0.0.0";
            rpc-whitelist = "127.0.0.1,${config.vpnNamespaces.${servarr.vpnNamespace}.bridgeAddress}";
            rpc-host-whitelist = "transmission.home.internal";
        };
    };

    systemd.services.transmission.vpnConfinement = {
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

    systemd.tmpfiles.rules = let
        cfg = config.services.transmission;
    in [
        "d ${cfg.settings.download-dir} 2770 ${cfg.user} ${cfg.group} -"
        "d ${cfg.settings.incomplete-dir} 0700 ${cfg.user} ${cfg.group} -"
    ];

    nixos-core.impermanence.persist.directories = [
        {
            directory = config.services.transmission.home;
            inherit (config.services.transmission) user group;
        }
    ];
}
