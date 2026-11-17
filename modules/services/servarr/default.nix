{
    config,
    hostAddress,
    lib,
    servarr,
    ...
}: {
    imports = lib.nixos-core.autoImport ./.;

    _module.args.servarr = rec {
        vpnNamespace = "vpn";
        vpnNamespaceAddress = config.vpnNamespaces.${vpnNamespace}.namespaceAddress;

        group = "media";

        directories = rec {
            main = "/data/media";
            movies = "${main}/movies";
            tv = "${main}/tv";
            downloads = "/data/downloads";
        };
    };

    vpnNamespaces.${servarr.vpnNamespace} = {
        enable = true;
        wireguardConfigFile = "/persist/passwords/mullvad-nl-ams-wg-302.conf";
        #wireguardConfigFile = "/persist/passwords/mullvad-ch-zrh-wg-002.conf";
        allowedEgress = [hostAddress];
    };

    users.groups.${servarr.group}.gid = 169;

    systemd.tmpfiles.rules = map (
        directory: "d ${directory} 2770 root ${servarr.group} -"
    ) (builtins.attrValues servarr.directories);

    nixos-core.impermanence.persist.directories = [
        {
            directory = servarr.directories.main;
            user = "root";
            inherit (servarr) group;
        }
        {
            directory = servarr.directories.downloads;
            user = "root";
            inherit (servarr) group;
        }
    ];
}
