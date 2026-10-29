{
    config,
    hostAddress,
    lib,
    ...
}: let
    host = "cert.home.internal";
in {
    services.caddy = {
        enable = true;

        globalConfig = ''
            local_certs
        '';

        virtualHosts.${host}.extraConfig = ''
            @any {
                not path /
            }
            redir @any /
            handle / {
                root * /var/lib/caddy/.local/share/caddy/pki/authorities/local/
                rewrite * /root.crt
                header {
                    Content-Disposition "attachment; filename=root.crt"
                    Content-Type "application/x-x509-ca-cert"
                }
                file_server
            }
        '';
    };

    services.nginx.enable = lib.mkForce false;

    services.unbound.settings.server.local-data = [''"${host}. IN A ${hostAddress}"''];

    nixos-core.impermanence.persist.directories = [
        {
            directory = "/var/lib/caddy";
            inherit (config.services.caddy) user;
        }
    ];

    networking.firewall.allowedTCPPorts = [80 443];
}
