{
    config,
    hostAddress,
    pkgs,
    servarr,
    ...
}: let
    package = pkgs.callPackage ./package.nix {};
    host = "mediathekarr.home.internal";
    port = 5007;
    user = "mediathekarr";
in {
    systemd.services.mediathekarr = {
        description = "MediathekArr Downloader";
        wantedBy = ["multi-user.target"];
        after = ["mediathekarr-server.service"];
        wants = ["mediathekarr-server.service"];
        environment = {
            CONFIG_PATH = "/var/lib/mediathekarr";
            DOWNLOAD_COMPLETE_PATH = "${servarr.directories.downloads}/mediathekarr";
            DOWNLOAD_INCOMPLETE_PATH = "${servarr.directories.downloads}/mediathekarr/.incomplete";
            Kestrel__Endpoints__Http__Url = "http://[::]:${toString port}";
            port = toString port;
        };
        serviceConfig = {
            ExecStart = "${package}/bin/MediathekArrDownloader";
            WorkingDirectory = "${package}/lib/mediathekarr";
            StateDirectory = "mediathekarr";
            User = user;
            Group = servarr.group;
            UMask = "0002";
        };
    };

    systemd.services.mediathekarr-server = {
        description = "MediathekArr Server";
        wantedBy = ["multi-user.target"];
        serviceConfig = {
            ExecStart = "${package}/bin/MediathekArrServer";
            WorkingDirectory = "${package}/lib/mediathekarr";
            User = user;
            Group = servarr.group;
        };
    };

    networking.firewall.interfaces."${servarr.vpnNamespace}-br".allowedTCPPorts = [port];

    users.users.${user} = {
        isSystemUser = true;
        uid = 298;
        group = servarr.group;
    };

    systemd.tmpfiles.rules = let
        cfg = config.systemd.services.mediathekarr;
    in [
        "d ${cfg.environment.DOWNLOAD_COMPLETE_PATH} 2775 ${user} ${servarr.group} -"
        "d ${cfg.environment.DOWNLOAD_INCOMPLETE_PATH} 0700 ${user} ${servarr.group} -"
    ];

    services.caddy.virtualHosts.${host}.extraConfig = ''reverse_proxy localhost:${toString port}'';

    services.unbound.settings.server.local-data = [
        ''"${host}. IN A ${hostAddress}"''
    ];

    nixos-core.impermanence.persist.directories = [
        {
            directory = "/var/lib/mediathekarr";
            inherit user;
            inherit (servarr) group;
        }
    ];
}
