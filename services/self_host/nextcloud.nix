{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.service.selfhost.nextcloud;
  nextcloud-database = config.age.secrets."nextcloud-database".path;
  nextcloud-mail-password = config.age.secrets."nextcloud-mail-password".path;
  nextcloudLogo = pkgs.fetchurl {
    url = "https://upload.wikimedia.org/wikipedia/commons/6/60/Nextcloud_Logo.svg";
    name = "nextcloud.svg";
    sha256 = "sha256-hL51zJkFxUys1CoM8yUxiH8BDw111wh3Qv7eTLm+XYo=";
  };
  dataDir = "/mnt/disks/nextcloud";
  requiresDisks.unitConfig.RequiresMountsFor = [ "/mnt/disks" ];
in
{
  config = lib.mkIf cfg {
    environment.systemPackages = with pkgs; [
      php
    ];
    users = {
      groups.datausers = { };
      users.nextcloud.extraGroups = [
        "datausers"
      ];
    };

    age.secrets = {
      "nextcloud-database" = {
        file = ../../secrets/nextcloud-database.age;
        owner = "nextcloud";
        group = "nextcloud";
        mode = "0400";
      };
      "nextcloud-oidc-secret" = {
        file = ../../secrets/nextcloud-oidc-secret.age;
        owner = "kanidm";
        group = "kanidm";
        mode = "0400";
      };
      "nextcloud-mail-password" = {
        file = ../../secrets/nextcloud-mail-password.age;
        owner = "nextcloud";
        group = "nextcloud";
        mode = "0400";
      };
    };

    systemd = {
      tmpfiles.rules = [
        "d /mnt/disks 2770 root datausers -"
        "d /mnt/disks/nextcloud 0750 nextcloud nextcloud -"
        "d /mnt/disks/nextcloud/config 0750 nextcloud nextcloud -"
        "d /mnt/disks/nextcloud/data 0750 nextcloud nextcloud -"
        "d /var/log/nextcloud 0750 nextcloud nextcloud -"
      ];
      services = {
        nextcloud-setup = requiresDisks // {
          requires = [
            "postgresql.service"
          ];
          after = [
            "postgresql.service"
          ];
        };
        nextcloud-cron = requiresDisks;
        nextcloud-update-db = requiresDisks;
        phpfpm-nextcloud = requiresDisks;
      };
    };

    services = {
      postgresql = {
        enable = true;
        ensureDatabases = [
          "nextcloud"
        ];
        ensureUsers = [
          {
            name = "nextcloud";
            ensureDBOwnership = true;
          }
        ];
      };
      redis.servers.nextcloud = {
        enable = true;
        user = "nextcloud";
        group = "nextcloud";
        unixSocket = "/run/redis-nextcloud/redis.sock";
        unixSocketPerm = 770;
      };
      nextcloud = {
        enable = true;
        https = true;
        package = pkgs.nextcloud35;
        hostName = "nextcloud.parodi.tech";
        datadir = dataDir;
        config = {
          dbtype = "pgsql";
          dbname = "nextcloud";
          dbhost = "localhost";
          dbuser = "nextcloud";
          dbpassFile = nextcloud-database;
        };
        extraApps = {
          inherit (pkgs.nextcloud35Packages.apps) calendar contacts tasks;
          user_oidc = pkgs.fetchNextcloudApp {
            appName = "user_oidc";
            appVersion = "8.11.0";
            license = "agpl3Plus";
            url = "https://github.com/nextcloud-releases/user_oidc/releases/download/v8.11.0/user_oidc-v8.11.0.tar.gz";
            sha256 = "sha256-iHkgUEwvDg0FWr1mIl7ntm11b1D+Wjc5d51rLOEIYz8=";
          };
        };
        phpOptions = {
          "opcache.interned_strings_buffer" = "32";
        };
        settings = {
          trusted_domains = [
            "nextcloud.parodi.tech"
          ];
          trusted_proxies = [
            "::1"
            "127.0.0.1"
            "192.168.1.254"
          ];
          "overwrite.cli.url" = "https://nextcloud.parodi.tech";
          overwritehost = "nextcloud.parodi.tech";
          overwriteprotocol = "https";
          maintenance_window_start = 5;
          serverid = 0;
          default_phone_region = "FR";
          mail_smtpmode = "smtp";
          mail_sendmailmode = "smtp";
          mail_smtpsecure = "";
          mail_smtphost = "smtp.migadu.com";
          mail_smtpport = 587;
          mail_smtpauth = true;
          mail_smtpname = "nextcloud@infra.parodi.tech";
          mail_from_address = "nextcloud";
          mail_domain = "infra.parodi.tech";
          log_type = "file";
          logfile = "/var/log/nextcloud/nextcloud.log";
          loglevel = 2;
        };
        configureRedis = true;
        secrets.mail_smtppassword = "${nextcloud-mail-password}";
      };
      kanidm.provision.systems.oauth2 = {
        nextcloud = {
          present = true;
          displayName = "Nextcloud";
          imageFile = nextcloudLogo;
          originUrl = "https://nextcloud.parodi.tech/apps/user_oidc/code";
          originLanding = "https://nextcloud.parodi.tech/login";
          basicSecretFile = config.age.secrets.nextcloud-oidc-secret.path;
          public = false;
          enableLocalhostRedirects = false;
          allowInsecureClientDisablePkce = false;
          preferShortUsername = true;
          claimMaps = {
            groups = {
              joinType = "array";
              valuesByGroup = {
                nextcloud_admins = [ "admin" ];
              };
            };
          };
          scopeMaps = {
            nextcloud_admins = [
              "openid"
              "profile"
              "email"
              "groups"
            ];
            nextcloud_users = [
              "openid"
              "profile"
              "email"
              "groups"
            ];
          };
        };
      };
      nginx.virtualHosts."nextcloud.parodi.tech" = {
        enableACME = true;
        forceSSL = true;
        locations."~ \.php$" = {
          proxyWebsockets = true;
          recommendedProxySettings = true;
          extraConfig = ''
            fastcgi_pass unix:/run/phpfpm-nextcloud.sock;
          '';
        };
      };
    };
    security.apparmor.policies.nextcloud = {
      state = "enforce";
      profile = ''
        #include <tunables/global>
        profile nextcloud /run/current-system/sw/bin/php-fpm {
          #include <abstractions/base>
          #include <abstractions/nameservice>
          #include <abstractions/php>
          /mnt/data/nextcloud/**     rw,
          /etc/nextcloud/**         r,
          /var/log/nextcloud/**     rw,
          network unix stream,
          deny /home/**             rw,
          deny /root/**             rw,
          deny /etc/shadow          r,
          deny network inet  stream,  # Pas d'accès internet direct
          deny network inet6 stream,
        }
      '';
    };
  };
}
