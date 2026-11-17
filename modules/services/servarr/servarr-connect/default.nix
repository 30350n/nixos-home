{
    config,
    hostAddress,
    lib,
    pkgs,
    servarr,
    ...
}: let
    script = pkgs.replaceVars ./servarr_connect.py ({
        inherit hostAddress;
        inherit (servarr) vpnNamespaceAddress;
        radarrRootFolder = servarr.directories.movies;
        sonarrRootFolder = servarr.directories.tv;
        transmissionPort = toString config.services.transmission.settings.rpc-port;
        transmissionCredentialsFile = config.services.transmission.credentialsFile;
        mediathekArrPort = config.systemd.services.mediathekarr.environment.port;
    }
    // lib.mergeAttrsList (
        map (service: {
            "${service}Port" = toString config.services.${service}.settings.server.port;
            "${service}ConfigFile" = "${config.services.${service}.dataDir}/config.xml";
        }) ["radarr" "sonarr" "prowlarr"]
    ));
    servarr-connect = pkgs.python3.pkgs.buildPythonApplication {
        pname = "servarr-connect";
        version = "1.0";
        pyproject = false;
        dontUnpack = true;
        dependencies = with pkgs.python3.pkgs; [httpx];
        installPhase = ''
            install -Dm755 ${script} $out/bin/servarr-connect
        '';
    };
in {
    systemd.services.servarr-connect = rec {
        wantedBy = ["multi-user.target"];
        wants = ["sonarr.service" "radarr.service" "prowlarr.service" "transmission.service"];
        after = wants;
        serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = lib.getExe servarr-connect;
        };
    };
}
