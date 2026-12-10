{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.service.selfhost.backup;

  enabled = {
    nextcloud = config.service.selfhost.nextcloud;
    git = config.service.selfhost.git;
    vault = config.service.selfhost.vault;
    sso = config.service.selfhost.sso;
    matrix = config.service.selfhost.matrix;
    jellyfin = config.service.selfhost.jellyfin;
  };

  backupRoot = "/var/backup";
  nextcloudDataDir = "/mnt/disks/nextcloud";
  mediaDir = "/mnt/disks";
  tuwunelDir = config.services.matrix-tuwunel.settings.global.database_path;
  arrApps = [
    "qbittorrent"
    "prowlarr"
    "radarr"
    "sonarr"
    "bazarr"
    "recyclarr"
    "seerr"
  ];
in
{
  config = lib.mkIf cfg {
    age.secrets = {
      "restic-password" = {
        file = ../../secrets/restic-password.age;
        owner = "root";
        group = "root";
        mode = "0400";
      };

      "restic-s3-env" = {
        file = ../../secrets/restic-s3-env.age;
        owner = "root";
        group = "root";
        mode = "0400";
      };
    };

    systemd = {
      services.restic-backups-daily.unitConfig.RequiresMountsFor = [ mediaDir ];
      tmpfiles.rules = [
        "e /var/backup/forgejo - - - 3d"
        "e /var/backup/postgresql - - - 3d"
      ];
    };

    services = {
      postgresqlBackup = lib.mkIf enabled.nextcloud {
        enable = true;
        location = "${backupRoot}/postgresql";
        databases = [ "nextcloud" ];
        startAt = "*-*-* 01:15:00";
      };

      vaultwarden.backupDir = lib.mkIf enabled.vault "${backupRoot}/vaultwarden";

      forgejo.dump = lib.mkIf enabled.git {
        enable = true;
        backupDir = "${backupRoot}/forgejo";
        interval = "*-*-* 04:31:00";
      };

      restic.backups.daily = {
        initialize = true;
        repository = "s3:https://s3.eu-west-par.io.cloud.ovh.net/majestic-gell-mann/backups";
        passwordFile = config.age.secrets."restic-password".path;
        environmentFile = config.age.secrets."restic-s3-env".path;

        paths =
          lib.optional enabled.nextcloud nextcloudDataDir
          ++ lib.optional enabled.nextcloud "${backupRoot}/postgresql"
          ++ lib.optional enabled.vault "${backupRoot}/vaultwarden"
          ++ lib.optional enabled.git "${backupRoot}/forgejo"
          ++ lib.optional enabled.sso config.services.kanidm.server.settings.online_backup.path
          ++ lib.optional enabled.matrix "${backupRoot}/tuwunel"
          ++ lib.optionals enabled.jellyfin (
            [ "${mediaDir}/jellyfin" ] ++ map (app: "${mediaDir}/${app}/config") arrApps
          );

        # RocksDB n'est pas copiable à chaud : arrêt de tuwunel le temps d'un rsync incrémental
        backupPrepareCommand = lib.optionalString enabled.matrix ''
          set -eu
          ${pkgs.systemd}/bin/systemctl stop tuwunel
          trap '${pkgs.systemd}/bin/systemctl start tuwunel' EXIT
          ${pkgs.rsync}/bin/rsync -a --delete ${tuwunelDir} ${backupRoot}/tuwunel/
        '';

        exclude = [
          "**/*.log"
          "**/*.tmp"
          "**/cache/**"
          "**/lost+found/**"
          "**/tmp/**"
          "**/MediaCover/**"
          "${mediaDir}/jellyfin/cache"
          "${mediaDir}/jellyfin/metadata"
          "${mediaDir}/jellyfin/transcodes"
          # les *.log de RocksDB sont son WAL, pas des journaux
          "!${backupRoot}/tuwunel/*.log"
        ];

        timerConfig = {
          OnCalendar = "*-*-* 05:30:00";
          Persistent = true;
          RandomizedDelaySec = "1h";
        };

        pruneOpts = [
          "--keep-daily 3"
          "--keep-weekly 2"
          "--keep-monthly 3"
          "--prune"
          "--compression=auto"
        ];
      };
    };
  };
}
