{
    config,
    hostAddress,
    pkgs,
    ...
}: let
    cfg = config.services.inventree;
    host = "inventree.home.internal";
in {
    services.inventree = {
        enable = true;
        package = pkgs.unstable.inventree.overrideAttrs (prevAttrs: {
            patches = (prevAttrs.patches or []) ++ [./inventree-label-html.patch];
            doInstallCheck = false;
        });
        adminPasswordFile = "/persist/passwords/inventree-admin";
        domain = host;

        settings = {
            INVENTREE_EMAIL_HOST = "mail.protorack.de";
            INVENTREE_EMAIL_PORT = "465";
            INVENTREE_EMAIL_USERNAME = "inventree@protorack.de";
            INVENTREE_EMAIL_SSL = "True";
        };
    };

    systemd.services = let
        emailPasswordFile = "/persist/passwords/inventree-email.env";
    in {
        inventree-server.serviceConfig.EnvironmentFile = emailPasswordFile;
        inventree-qcluster.serviceConfig.EnvironmentFile = emailPasswordFile;
    };

    services.caddy = let
        unixSocket = config.systemd.sockets.inventree-server.socketConfig.ListenStream;
    in {
        extraConfig = ''
            (inventree-cors-headers) {
                header Allow GET,HEAD,OPTIONS
                header Access-Control-Allow-Origin *
                header Access-Control-Allow-Methods GET,HEAD,OPTIONS
                header Access-Control-Allow-Headers Authorization,Content-Type,User-Agent,traceparent

                @cors_preflight{args[0]} method OPTIONS

                handle @cors_preflight{args[0]} {
                    respond "" 204
                }
            }
        '';
        virtualHosts.${host}.extraConfig = ''
            encode gzip

            request_body {
                max_size 100MB
            }

            handle_path /static/* {
                import inventree-cors-headers static

                root * ${cfg.settings.INVENTREE_STATIC_ROOT}
                file_server
            }

            handle_path /media/* {
                import inventree-cors-headers media

                root * ${cfg.settings.INVENTREE_MEDIA_ROOT}
                file_server

                header Content-Disposition attachment

                forward_auth unix/${unixSocket} {
                    uri /auth/
                }
            }

            reverse_proxy unix/${unixSocket}
        '';
    };

    services.unbound.settings.server.local-data = [''"${host}. IN A ${hostAddress}"''];

    nixos-core.impermanence.persist.directories = [
        {
            directory = cfg.dataDir;
            inherit (cfg) user;
        }
    ];
}
