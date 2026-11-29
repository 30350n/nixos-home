{
    config,
    lib,
    pkgs,
    ...
}: let
    api-keys =
        if (builtins.pathExists ./api-keys.nix)
        then (import ./api-keys.nix)
        else
            lib.genAttrs [
                "home-assistant"
                "immich"
                "jellyfin"
                "radarr"
                "sonarr"
                "prowlarr"
                "transmission"
            ] (_: "");
in {
    services.homepage-dashboard = {
        enable = true;
        allowedHosts = "home.internal";

        widgets = [
            {
                greeting = {
                    text_size = "2xl";
                    text = "nixos-home";
                };
            }
            {
                resources = {
                    cpu = true;
                    memory = true;
                    uptime = true;
                    disk = "/persist";
                };
            }
            {
                openmeteo = {
                    label = "Berlin";
                    latitude = 52.4915;
                    longitude = 13.4880;
                    units = "metric";
                };
            }
            {
                datetime = {
                    text_size = "2xl";
                    format = {
                        timeStyle = "short";
                        hourCycle = "h23";
                    };
                };
            }
        ];

        services = lib.mkAfter [
            {
                Services = [
                    {
                        "Fluidd" = rec {
                            icon = "fluidd.svg";
                            href = "https://${config.services.fluidd.hostName}";
                            siteMonitor = href;
                        };
                    }
                    {
                        "Home Assistant" = rec {
                            icon = "home-assistant.svg";
                            href = "https://home-assistant.home.internal";
                            siteMonitor = href;
                            widget = {
                                type = "homeassistant";
                                url = href;
                                key = api-keys.home-assistant;
                            };
                        };
                    }
                    {
                        "Immich" = rec {
                            icon = "immich.svg";
                            href = "https://immich.home.internal";
                            siteMonitor = href;
                            widget = {
                                type = "immich";
                                url = href;
                                key = api-keys.immich;
                                version = 2;
                            };
                        };
                    }
                    {
                        "InvenTree" = rec {
                            icon = "inventree.svg";
                            href = "https://inventree.home.internal";
                            siteMonitor = href;
                        };
                    }
                    {
                        "Minecraft" = rec {
                            icon = "/icons/minecraft.svg";
                            siteMonitor = widget.url;
                            widget = {
                                type = "customapi";
                                url = "http://localhost:25585";
                                refreshInterval = 5000;
                                mappings = [
                                    {
                                        field = "server_name";
                                        label = "Server";
                                    }
                                    {
                                        field = "player_count";
                                        label = "Players";
                                    }
                                    {
                                        field = "tps";
                                        label = "TPS";
                                    }
                                    {
                                        field = "last_activity";
                                        label = "Last activity";
                                    }
                                ];
                            };
                        };
                    }
                    {
                        "Zigbee2MQTT" = rec {
                            icon = "zigbee2mqtt.svg";
                            href = "https://zigbee2mqtt.home.internal";
                            siteMonitor = href;
                        };
                    }
                ];
            }
            {
                Servarr = [
                    {
                        "Jellyfin" = rec {
                            icon = "jellyfin.svg";
                            href = "https://jellyfin.home.internal";
                            siteMonitor = href;
                            widget = {
                                type = "jellyfin";
                                url = href;
                                key = api-keys.jellyfin;
                                version = 2;
                            };
                        };
                    }
                    {
                        "Radarr" = rec {
                            icon = "radarr.svg";
                            href = "https://radarr.home.internal";
                            siteMonitor = href;
                            widget = {
                                type = "radarr";
                                url = href;
                                key = api-keys.radarr;
                            };
                        };
                    }
                    {
                        "Sonarr" = rec {
                            icon = "sonarr.svg";
                            href = "https://sonarr.home.internal";
                            siteMonitor = href;
                            widget = {
                                type = "sonarr";
                                url = href;
                                key = api-keys.sonarr;
                            };
                        };
                    }
                    {
                        "Prowlarr" = rec {
                            icon = "prowlarr.svg";
                            href = "https://prowlarr.home.internal";
                            siteMonitor = href;
                            widget = {
                                type = "prowlarr";
                                url = href;
                                key = api-keys.prowlarr;
                            };
                        };
                    }
                    {
                        "Transmission" = rec {
                            icon = "transmission.svg";
                            href = "https://transmission.home.internal";
                            siteMonitor = href;
                            widget = {
                                type = "transmission";
                                url = href;
                                username = "admin";
                                password = api-keys.transmission;
                            };
                        };
                    }
                    {
                        "MediathekArr" = rec {
                            icon = "/icons/mediathekarr.svg";
                            href = "https://mediathekarr.home.internal";
                            siteMonitor = href;
                        };
                    }
                ];
            }
            {
                Misc = [
                    {
                        Administration = [
                            {
                                Cockpit = rec {
                                    icon = "cockpit-light.svg";
                                    href = "https://cockpit.home.internal";
                                    siteMonitor = href;
                                };
                            }
                            {
                                "FRITZ!Box" = rec {
                                    icon = "avm-fritzbox.svg";
                                    href = "http://fritz.box";
                                    siteMonitor = href;
                                    widget = {
                                        type = "fritzbox";
                                        url = "http://192.168.178.1";
                                    };
                                };
                            }
                        ];
                    }
                    {
                        Devices = let
                            fluiddUrl = "https://${config.services.fluidd.hostName}";
                        in [
                            {
                                "Voron 2.4" = rec {
                                    icon = "voron.svg";
                                    href = "${fluiddUrl}/?printer=${builtins.hashString "md5" siteMonitor}";
                                    siteMonitor = "${fluiddUrl}/voron";
                                    widget = {
                                        type = "moonraker";
                                        url = siteMonitor;
                                    };
                                };
                            }
                            {
                                "Artillery Genius" = rec {
                                    icon = "/icons/artillery-genius.svg";
                                    href = "${fluiddUrl}/?printer=${builtins.hashString "md5" siteMonitor}";
                                    siteMonitor = "${fluiddUrl}/genius";
                                    widget = {
                                        type = "moonraker";
                                        url = siteMonitor;
                                    };
                                };
                            }
                        ];
                    }
                ];
            }
        ];

        settings = {
            title = config.networking.hostName;
            color = "neutral";
            headerStyle = "boxed";
            statusStyle = "dot";

            layout = [
                {Services.style = "column";}
                {Servarr.style = "column";}
                {
                    Misc = {
                        style = "column";
                        header = false;
                    };
                }
            ];
        };

        package = pkgs.homepage-dashboard.overrideAttrs (finalAttrs: prevAttrs: {
            postInstall =
                (prevAttrs.postInstall or "")
                + ''
                    ln -s ${./icons} $out/share/homepage/public/icons
                '';
        });

        customCSS = builtins.readFile ./custom.css;
    };

    services.caddy.virtualHosts."home.internal".extraConfig = ''
        reverse_proxy localhost:${toString config.services.homepage-dashboard.listenPort}
    '';
}
