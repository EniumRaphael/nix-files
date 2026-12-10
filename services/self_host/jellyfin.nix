{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.service.selfhost.jellyfin;
  data_dir = "/mnt/disks";

  tz = "Europe/Paris";
  puid = "1000";
  pgid = "991";

  arrNetwork = "arr";
  arrSubnet = "172.30.0.0/24";
  arrGateway = "172.30.0.1";

  viaVpn = [ "--network=container:gluetun" ];

  vpnContainers = [
    "qbittorrent"
    "flaresolverr"
    "prowlarr"
    "sonarr"
    "radarr"
    "bazarr"
    "recyclarr"
  ];
  arrContainers = [ "gluetun" ] ++ vpnContainers ++ [ "seerr" ];

  lsioEnv = {
    PUID = puid;
    PGID = pgid;
    TZ = tz;
    UMASK = "002";
  };

  mkProxy = port: {
    enableACME = true;
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString port}";
      proxyWebsockets = true;
      recommendedProxySettings = true;
    };
  };

  recyclarrConfig = pkgs.writeText "recyclarr.yml" ''
    radarr:
      movies:
        base_url: http://localhost:7878
        api_key: !env_var RADARR_API_KEY
        quality_definition:
          type: movie
        quality_profiles:
          - name: FR-Bluray-Remux-VF-VO
            reset_unmatched_scores:
              enabled: true
            upgrade:
              allowed: true
              until_quality: Bluray-Remux 1080p
              until_score: 1800
            min_format_score: -4000
            qualities:
              - name: Bluray-Remux 1080p
                qualities:
                  - Bluray-1080p
                  - Remux-1080p
        custom_formats:
          - trash_ids:
              - 533f782474f0819643c2ec0c1eeeb0ac # Language: Not French
            assign_scores_to:
              - name: FR-Bluray-Remux-VF-VO
                score: -3000
          - trash_ids:
              - 5322da05b19d857acc1e75be3edf47b3 # FR HD Bluray Tier 01
              - ed27ebfef2f323e964fb1f61391bcb35 # HD Bluray Tier 01
            assign_scores_to:
              - name: FR-Bluray-Remux-VF-VO
                score: 1800
          - trash_ids:
              - 57f34251344be2e283fc30e00e458be6 # FR HD Bluray Tier 02
              - c20c8647f2746a1f4c4262b0fbbeeeae # HD Bluray Tier 02
            assign_scores_to:
              - name: FR-Bluray-Remux-VF-VO
                score: 1750
          - trash_ids:
              - 5608c71bcebba0a5e666223bae8c9227 # HD Bluray Tier 03
            assign_scores_to:
              - name: FR-Bluray-Remux-VF-VO
                score: 1700
          - trash_ids:
              - 5583260016e0b9f683f53af41fb42e4a # FR Remux Tier 01
              - 3a3ff47579026e76d6504ebea39390de # Remux Tier 01
            assign_scores_to:
              - name: FR-Bluray-Remux-VF-VO
                score: 1000
          - trash_ids:
              - 9019d81307e68cd4a7eb06a567e833b8 # FR Remux Tier 02
              - 9f98181fe5a3fbeb0cc29340da2a468a # Remux Tier 02
            assign_scores_to:
              - name: FR-Bluray-Remux-VF-VO
                score: 950
          - trash_ids:
              - 8baaf0b3142bf4d94c42a724f034e27a # Remux Tier 03
            assign_scores_to:
              - name: FR-Bluray-Remux-VF-VO
                score: 900
          - trash_ids:
              - ed38b889b31be83fda192888e2286d83 # BR-DISK
              - 90a6f9a284dff5103f6346090e6280c8 # LQ
              - e204b80c87be9497a8a6eaff48f72905 # LQ (Release Title)
              - 48f031e76111f17ea94898f4cdc34fdc # FR LQ
              - dc98083864ea246d05a42df0d05f81cc # x265 (HD)
              - b8cd450cbfa689c0259a01d9e29ba3d6 # 3D
              - 0a3f082873eb454bde444150b70253cc # Extras
              - cae4ca30163749b891686f95532519bd # AV1
            assign_scores_to:
              - name: FR-Bluray-Remux-VF-VO
                score: -10000
  '';

  dockerUnits = lib.genAttrs (map (name: "docker-${name}") arrContainers) (_: {
    unitConfig.RequiresMountsFor = [ data_dir ];
    after = [
      "zfs-mount.service"
      "docker-network-arr.service"
    ];
    requires = [
      "zfs-mount.service"
      "docker-network-arr.service"
    ];
  });
in
{
  config = lib.mkIf cfg {
    age.secrets = {
      "wireguard-secret" = {
        file = ../../secrets/wireguard-secret.age;
        owner = "root";
        group = "root";
        mode = "0400";
      };
      "arr-api-keys" = {
        file = ../../secrets/arr-api-keys.age;
        owner = "root";
        group = "root";
        mode = "0400";
      };
    };

    virtualisation = {
      docker.enable = true;
      oci-containers = {
        backend = "docker";
        containers = {
          gluetun = {
            image = "qmcgaw/gluetun:latest";
            autoStart = true;
            extraOptions = [
              "--network=${arrNetwork}"
              "--cap-add=NET_ADMIN"
              "--device=/dev/net/tun"
            ];
            environmentFiles = [
              config.age.secrets."wireguard-secret".path
            ];
            environment = {
              VPN_SERVICE_PROVIDER = "mullvad";
              VPN_TYPE = "wireguard";
              BLOCK_MALICIOUS = "off";
              BLOCK_SURVEILLANCE = "off";
              BLOCK_ADS = "off";
              WIREGUARD_ADDRESSES = "10.68.171.41/32";
              SERVER_COUNTRIES = "Netherlands";
              TZ = tz;
              DNS_ADDRESS = "10.64.0.1";
              FIREWALL_INPUT_PORTS = "8080,8989,7878,9696,6767";
              FIREWALL_OUTBOUND_SUBNETS = arrSubnet;
            };
            ports = [
              "192.168.1.1:8080:8080"
              "127.0.0.1:8989:8989"
              "127.0.0.1:7878:7878"
              "192.168.1.1:9696:9696"
              "192.168.1.1:6767:6767"
            ];
          };

          qbittorrent = {
            image = "lscr.io/linuxserver/qbittorrent:latest";
            autoStart = true;
            dependsOn = [ "gluetun" ];
            extraOptions = viaVpn;
            environment = lsioEnv // {
              WEBUI_PORT = "8080";
            };
            volumes = [
              "${data_dir}/qbittorrent/config:/config"
              "${data_dir}:/data"
            ];
          };

          flaresolverr = {
            image = "ghcr.io/flaresolverr/flaresolverr:latest";
            autoStart = true;
            dependsOn = [ "gluetun" ];
            extraOptions = viaVpn;
            environment = {
              TZ = tz;
              LOG_LEVEL = "info";
            };
          };

          prowlarr = {
            image = "lscr.io/linuxserver/prowlarr:latest";
            autoStart = true;
            dependsOn = [ "gluetun" ];
            extraOptions = viaVpn;
            environment = lsioEnv;
            volumes = [
              "${data_dir}/prowlarr/config:/config"
            ];
          };

          radarr = {
            image = "lscr.io/linuxserver/radarr:latest";
            autoStart = true;
            dependsOn = [ "gluetun" ];
            extraOptions = viaVpn;
            environment = lsioEnv;
            volumes = [
              "${data_dir}/radarr/config:/config"
              "${data_dir}:/data"
            ];
          };

          sonarr = {
            image = "lscr.io/linuxserver/sonarr:latest";
            autoStart = true;
            dependsOn = [ "gluetun" ];
            extraOptions = viaVpn;
            environment = lsioEnv;
            volumes = [
              "${data_dir}/sonarr/config:/config"
              "${data_dir}:/data"
            ];
          };

          bazarr = {
            image = "lscr.io/linuxserver/bazarr:latest";
            autoStart = true;
            dependsOn = [ "gluetun" ];
            extraOptions = viaVpn;
            environment = lsioEnv;
            volumes = [
              "${data_dir}/bazarr/config:/config"
              "${data_dir}:/data"
            ];
          };

          recyclarr = {
            image = "ghcr.io/recyclarr/recyclarr:8";
            autoStart = true;
            dependsOn = [ "gluetun" ];
            user = "${puid}:${pgid}";
            extraOptions = viaVpn;
            environmentFiles = [
              config.age.secrets."arr-api-keys".path
            ];
            environment = {
              TZ = tz;
              CRON_SCHEDULE = "@daily";
            };
            volumes = [
              "${data_dir}/recyclarr/config:/config"
              "${recyclarrConfig}:/config/recyclarr.yml:ro"
            ];
          };

          seerr = {
            image = "ghcr.io/seerr-team/seerr:latest";
            autoStart = true;
            user = "${puid}:${pgid}";
            extraOptions = [
              "--network=${arrNetwork}"
              "--init"
            ];
            environment = {
              TZ = tz;
            };
            volumes = [
              "${data_dir}/seerr/config:/app/config"
            ];
            ports = [ "127.0.0.1:5055:5055" ];
          };
        };
      };
    };

    hardware.graphics.enable = true;
    boot.kernelModules = [ "nvidia_uvm" ];

    environment.systemPackages = with pkgs; [
      jellyfin-ffmpeg
      nvtopPackages.nvidia
    ];

    users = {
      groups.datausers.gid = lib.toInt pgid;
      users.jellyfin.extraGroups = [
        "datausers"
        "video"
        "render"
      ];
    };

    services = {
      xserver.videoDrivers = [ "nvidia" ];
      jellyfin = {
        enable = true;
        dataDir = "${data_dir}/jellyfin";
        cacheDir = "${data_dir}/jellyfin/cache";
        openFirewall = true;
      };
      nginx = {
        enable = true;
        virtualHosts = {
          "jellyfin.infra.parodi.tech" = mkProxy 8096;
          "radarr.infra.parodi.tech" = mkProxy 7878;
          "sonarr.infra.parodi.tech" = mkProxy 8989;
          "seerr.infra.parodi.tech" = mkProxy 5055;
        };
      };
    };

    networking.firewall.allowedTCPPorts = [
      80
      443
    ];

    systemd = {
      services = dockerUnits // {
        docker-network-arr = {
          description = "Réseau Docker de la suite arr";
          after = [ "docker.service" ];
          requires = [ "docker.service" ];
          wantedBy = [ "multi-user.target" ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
          script = ''
            ${pkgs.docker}/bin/docker network inspect ${arrNetwork} >/dev/null 2>&1 \
              || ${pkgs.docker}/bin/docker network create \
                   --subnet ${arrSubnet} --gateway ${arrGateway} ${arrNetwork}
          '';
        };

        jellyfin = {
          after = [
            "zfs-mount.service"
            "network-online.target"
          ];
          requires = [ "zfs-mount.service" ];
          unitConfig = {
            RequiresMountsFor = [
              "${data_dir}/movies"
              "${data_dir}/jellyfin/config"
              "${data_dir}/jellyfin/log"
            ];
          };
        };

        update-arr-containers = {
          script = ''
            containers=(${lib.concatStringsSep " " arrContainers})

            for container in "''${containers[@]}"; do
              image=$(${pkgs.docker}/bin/docker inspect --format='{{.Config.Image}}' "$container")
              echo "Pulling $image..."
              ${pkgs.docker}/bin/docker pull "$image"
            done

            for container in "''${containers[@]}"; do
              echo "Restarting $container..."
              systemctl restart "docker-$container.service"
              sleep 2
            done

            ${pkgs.docker}/bin/docker image prune -f
          '';
          serviceConfig.Type = "oneshot";
        };
      };

      timers.update-arr-containers = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "weekly";
          Persistent = true;
          RandomizedDelaySec = "5min";
        };
      };

      tmpfiles.rules = [
        "d ${data_dir} 2770 root datausers -"
        "d ${data_dir}/downloads 2770 jellyfin datausers -"
        "d ${data_dir}/downloads/radarr 2770 jellyfin datausers -"
        "d ${data_dir}/downloads/tv-sonarr 2770 jellyfin datausers -"
        "d ${data_dir}/seerr/config 2770 ${puid} datausers -"
        "d ${data_dir}/recyclarr/config 2770 ${puid} datausers -"
      ];
    };
  };
}
