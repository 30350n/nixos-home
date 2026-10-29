{
    config,
    hostAddress,
    lib,
    pkgs,
    ...
}: let
    host = "fluidd.home.internal";
    printers = {
        genius = "genius.internal";
        voron = "voron2.internal";
    };
in {
    services.fluidd = {
        enable = true;
        hostName = host;
        package = let
            endpoints = lib.mapAttrsToList (name: _: "https://${host}/${name}") printers;
        in
            pkgs.fluidd.overrideAttrs (finalAttrs: prevAttrs: {
                nativeBuildInputs = (prevAttrs.nativeBuildInputs or []) ++ (with pkgs; [jq]);
                postBuild =
                    (prevAttrs.postBuild or "")
                    + ''
                        pushd dist/
                        jq '.endpoints += ["${lib.concatStringsSep "\", \"" endpoints}"]' \
                            config.json > config.json.tmp
                        mv config.json.tmp config.json
                        popd
                    '';
            });
    };

    services.caddy.virtualHosts."${host}".extraConfig = ''
        root * ${config.services.fluidd.package}/share/fluidd/htdocs

        header /index.html Cache-Control "no-store, no-cache, must-revalidate"

        ${lib.concatMapAttrsStringSep "" (name: printer_host: ''
            handle_path /${name}/webcam* {
                reverse_proxy http://${printer_host}:8080
            }
            handle_path /${name}* {
                reverse_proxy http://${printer_host}:7125
            }
        '')
        printers}

        handle {
            try_files {path} {path}/ /index.html
            file_server
        }
    '';

    services.unbound.settings.server.local-data = [''"${host}. IN A ${hostAddress}"''];
}
