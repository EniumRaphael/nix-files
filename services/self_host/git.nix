{
  config,
  pkgs,
  lib,
  ...
}:

let
  gitDomain = "git.enium.eu";
  forgejoLogo = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/doc-sheet/forgejo/refs/heads/forgejo/assets/logo.svg";
    name = "forgejo.svg";
    sha256 = "sha256-rP7aZURtHBfF2OYuGLcKZhbvIN+B596T/3kaOxHUvig=";
  };
  runnerImage = variant: "docker://ghcr.io/catthehacker/ubuntu:${variant}-26.04";
  genericLabels = [
    "ubuntu-latest:${runnerImage "act"}"
    "ubuntu-26.04:${runnerImage "act"}"
    "js:${runnerImage "js"}"
    "rust:${runnerImage "rust"}"
    "go:${runnerImage "go"}"
    "dotnet:${runnerImage "dotnet"}"
    "custom:${runnerImage "custom"}"
    "flutter:docker://ghcr.io/cirruslabs/flutter:stable"
    "forty-two:docker://alexandregv/remote-42"
  ];
  mkRunner =
    {
      uuid,
      token,
      labels ? genericLabels,
      container ? { },
      hostPackages ? null,
    }:
    {
      enable = true;
      settings = {
        runner = {
          capacity = 1;
          inherit labels;
        };
        inherit container;
        server.connections.default = {
          url = "https://${gitDomain}";
          inherit uuid;
        };
      };
      secrets.server.connections.default.token_url =
        config.age.secrets."forgejo-runner-${token}-token".path;
    }
    // lib.optionalAttrs (hostPackages != null) { inherit hostPackages; };
  cfg = config.service.selfhost.git;
in
{
  config = lib.mkIf cfg {
    age.secrets = {
      "forgejo-oidc-secret" = {
        file = ../../secrets/forgejo-oidc-secret.age;
        owner = "kanidm";
        group = "forgejo";
        mode = "0440";
      };

      "forgejo-runner-generic-1-token" = {
        file = ../../secrets/forgejo-runner-generic-1-token.age;
        owner = "root";
        group = "root";
        mode = "0400";
      };

      "forgejo-runner-generic-2-token" = {
        file = ../../secrets/forgejo-runner-generic-2-token.age;
        owner = "root";
        group = "root";
        mode = "0400";
      };

      "forgejo-runner-generic-4-token" = {
        file = ../../secrets/forgejo-runner-generic-4-token.age;
        owner = "root";
        group = "root";
        mode = "0400";
      };

      "forgejo-runner-nix-token" = {
        file = ../../secrets/forgejo-runner-nix-token.age;
        owner = "root";
        group = "root";
        mode = "0400";
      };

      "forgejo-runner-generic-3-token" = {
        file = ../../secrets/forgejo-runner-generic-3-token.age;
        owner = "root";
        group = "root";
        mode = "0400";
      };

      "forgejo-runner-docker-token" = {
        file = ../../secrets/forgejo-runner-docker-token.age;
        owner = "root";
        group = "root";
        mode = "0400";
      };

      "forgejo-mail-password" = {
        file = ../../secrets/forgejo-mail-password.age;
        owner = "forgejo";
        group = "forgejo";
        mode = "0440";
      };
    };

    services = {
      kanidm.provision.systems.oauth2.forjego = {
        present = true;
        displayName = "Forjego";
        imageFile = forgejoLogo;
        originUrl = "https://git.enium.eu";
        originLanding = "https://git.enium.eu/user/oauth2/Enium/callback";
        basicSecretFile = config.age.secrets.forgejo-oidc-secret.path;
        public = false;
        enableLocalhostRedirects = false;
        allowInsecureClientDisablePkce = true;
        preferShortUsername = true;
        scopeMaps = {
          forgejo_admins = [
            "email"
            "openid"
            "profile"
            "groups"
          ];
          forgejo_users = [
            "email"
            "openid"
            "profile"
            "groups"
          ];
        };
        claimMaps = {
          groups = {
            joinType = "array";
            valuesByGroup = {
              forgejo_admins = [
                "forgejo_admins"
              ];
              forgejo_users = [
                "forgejo_users"
              ];
            };
          };
        };
      };
      forgejo = {
        enable = true;
        database.type = "postgres";

        settings = {
          server = {
            "DEFAULT.APP_NAME" = "Enium Git";
            "DEFAULT.APP_SLOGAN" = "Born2Code";
            DOMAIN = gitDomain;
            ROOT_URL = "https://${gitDomain}/";
            SSH_PORT = 42131;
            HTTP_ADDR = "::1";
            HTTP_PORT = 3042;
          };

          oauth2 = {
            ENABLED = true;
            NAME = "Enium";
            CLIENT_ID = "forgejo";
            CLIENT_SECRET = "${config.age.secrets.forgejo-oidc-secret.path}";
            SCOPES = "openid email profile groups";
            LOGIN_ATTRIBUTE_PATH = "preferred_username";
            AUTH_URL = "https://git.enium.eu/ui/oauth2";
            TOKEN_URL = "https://git.enium.eu/oauth2/token";
            API_URL = "https://git.enium.eu/oauth2/openid/forgejo/userinfo";
            REDIRECT_URI = "https://git.enium.eu/user/oauth2/Enium/callback";
            CODE_CHALLENGE_METHOD = "S256";
            ENABLE_AUTO_REGISTRATION = true;
            UPDATE_AVATAR = true;
          };

          service = {
            DISABLE_REGISTRATION = false;
            ALLOW_ONLY_EXTERNAL_REGISTRATION = true;
            SHOW_REGISTRATION_BUTTON = false;
            DISABLE_PASSWORD_SIGNIN_FORM = true;
          };
          security = {
            LOGIN_REMEMBER_DAYS = 14;
          };
          actions = {
            ENABLED = true;
            DEFAULT_ACTIONS_URL = "https://github.com";
          };
          mailer = {
            ENABLED = true;
            PROTOCOL = "smtps";
            SMTP_ADDR = "smtp.migadu.com";
            SMTP_PORT = 465;
            FROM = "git@enium.eu";
            USER = "git@enium.eu";
          };
        };
        secrets.mailer.PASSWD = config.age.secrets.forgejo-mail-password.path;
      };
      forgejo-runner.instances = {
        generic-1 = mkRunner {
          uuid = "362ea69f-4e4b-424d-9eb7-45e5de316dbb";
          token = "generic-1";
        };
        generic-2 = mkRunner {
          uuid = "3d8720af-e477-4549-a4ad-394756702a15";
          token = "generic-2";
        };
        generic-4 = mkRunner {
          uuid = "7e7a16dd-893e-4c54-98d5-eb7c06b87a15";
          token = "generic-4";
        };
        generic-3 = mkRunner {
          uuid = "c28489ce-2b14-4ea3-b13e-12d90835ebab";
          token = "generic-3";
        };
        nix = mkRunner {
          uuid = "d36e098d-ad8d-407c-9265-f78f4d634922";
          token = "nix";
          labels = [ "nix:host" ];
          hostPackages = with pkgs; [
            bash
            coreutils
            curl
            git
            gnused
            jq
            nix
          ];
        };
        docker = {
          enable = true;
          settings = {
            runner = {
              capacity = 1;
              labels = [ "docker:${runnerImage "act"}" ];
              envs = {
                DOCKER_HOST = "tcp://docker:2376";
                DOCKER_TLS_VERIFY = "1";
                DOCKER_CERT_PATH = "/certs/client";
              };
            };
            container = {
              network = "forgejo-dind";
              options = "--dns=1.1.1.1 --dns=1.0.0.1 -v forgejo-dind-certs:/certs:ro";
              valid_volumes = [ "forgejo-dind-certs" ];
              docker_host = "-";
            };
            server.connections.default = {
              url = "https://${gitDomain}";
              uuid = "141201fc-b676-484f-82d1-a8b19b77f5fd";
            };
          };
          secrets.server.connections.default.token_url =
            config.age.secrets."forgejo-runner-docker-token".path;
        };
      };
      nginx = {
        enable = true;
        virtualHosts."${gitDomain}" = {
          enableACME = true;
          forceSSL = true;
          locations."/" = {
            proxyPass = "http://[::1]:3042";
            proxyWebsockets = true;
          };
        };
      };
    };
    networking.firewall.allowedTCPPorts = [
      80
      443
    ];
    virtualisation.oci-containers.containers.forgejo-dind = {
      image = "docker:29-dind";
      environment = {
        DOCKER_TLS_CERTDIR = "/certs";
      };
      volumes = [
        "forgejo-dind-certs:/certs"
        "forgejo-dind-data:/var/lib/docker"
      ];
      cmd = [
        "--bip=10.200.0.1/24"
        "--default-address-pool=base=10.201.0.0/16,size=24"
      ];
      extraOptions = [
        "--privileged"
        "--network=forgejo-dind"
        "--network-alias=docker"
        "--hostname=docker"
        "--dns=1.1.1.1"
        "--dns=1.0.0.1"
      ];
    };

    systemd = {
      services = {
        forgejo-dind-network = {
          description = "Réseau docker dédié au runner dind";
          wantedBy = [ "multi-user.target" ];
          before = [
            "docker-forgejo-dind.service"
            "forgejo-runner-docker.service"
          ];
          after = [ "docker.service" ];
          requires = [ "docker.service" ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
          script = ''
            docker=${config.virtualisation.docker.package}/bin/docker
            $docker network inspect forgejo-dind >/dev/null 2>&1 || $docker network create forgejo-dind
          '';
        };
        docker-forgejo-dind = {
          after = [ "forgejo-dind-network.service" ];
          requires = [ "forgejo-dind-network.service" ];
        };
        forgejo-runner-docker = {
          after = [ "forgejo-dind-network.service" ];
          requires = [ "forgejo-dind-network.service" ];
        };
        forgejo-dind-prune = {
          description = "Nettoyage du cache docker du runner dind";
          serviceConfig.Type = "oneshot";
          script = ''
            ${config.virtualisation.docker.package}/bin/docker exec forgejo-dind docker system prune -af --filter until=168h
          '';
        };
      };
      timers.forgejo-dind-prune = {
        wantedBy = [
          "timers.target"
        ];
        timerConfig = {
          OnCalendar = "weekly";
          Persistent = true;
        };
      };
    };
  };
}
