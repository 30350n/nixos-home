{
    config,
    hostAddress,
    pkgs,
    servarr,
    ...
}: let
    host = "jellyfin.home.internal";
in {
    services.jellyfin = {
        enable = true;
        package = pkgs.unstable.jellyfin;
        group = servarr.group;

        forceEncodingConfig = true;
        hardwareAcceleration = {
            enable = true;
            type = "vaapi";
            device = "/dev/dri/renderD128";
        };
        transcoding = {
            enableHardwareEncoding = true;
            hardwareEncodingCodecs.hevc = true;
            hardwareDecodingCodecs = {
                h264 = true;
                hevc = true;
                hevc10bit = true;
                vp9 = true;
            };
        };
    };

    users.users.${config.services.jellyfin.user}.extraGroups = ["render" "video"];

    systemd.tmpfiles.rules = let
        cfg = config.services.jellyfin;
    in [
        "d ${cfg.dataDir}/config 0700 ${cfg.user} ${cfg.group} -"
    ];

    services.caddy.virtualHosts.${host}.extraConfig = ''reverse_proxy localhost:8096'';

    services.unbound.settings.server.local-data = [''"${host}. IN A ${hostAddress}"''];

    nixos-core.impermanence.persist.directories = [
        {
            directory = config.services.jellyfin.dataDir;
            inherit (config.services.jellyfin) user;
        }
    ];
}
