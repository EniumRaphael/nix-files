{
  config,
  pkgs,
  lib,
  nixName,
  ...
}:

let
  cfg = config.config-sec.autorun;
  state = "/var/lib/autorun";
  commitUrl = "https://git.enium.eu/raphael/nixos/commit";

  healthcheck = pkgs.writeShellApplication {
    name = "autorun-healthcheck";
    runtimeInputs = [
      pkgs.curl
      pkgs.getent
      pkgs.systemd
    ];
    text = ''
      systemctl is-active --quiet sshd nginx
      getent ahosts smtp.migadu.com > /dev/null
      ${lib.optionalString config.service.selfhost.vault ''
        systemctl is-active --quiet vaultwarden
        curl -fsS -o /dev/null --max-time 10 "http://[::1]:${toString config.services.vaultwarden.config.ROCKET_PORT}/alive"
      ''}
      new=$(systemctl list-units --failed --plain --no-legend | cut -d' ' -f1 | sort | comm -13 ${state}/failed-before -)
      if [ -n "$new" ]; then
        echo "[HEALTH] - New failed units: $new"
        exit 1
      fi
    '';
  };
in
{
  config = lib.mkIf cfg {
    systemd = {
      services.nixos-auto-rebuild = {
        description = "Pull, test and switch the configuration";

        # le switch lancé par ce service ne doit ni l'arrêter ni le relancer
        restartIfChanged = false;
        unitConfig.X-StopOnRemoval = false;

        path = [
          pkgs.git
          pkgs.nixos-rebuild
          pkgs.openssh
        ];

        script = ''
          set -euo pipefail
          cd /etc/nixos

          git fetch origin
          rev=$(git rev-parse origin/master)
          echo "[GIT] - ${commitUrl}/$rev"

          # deployed = dernier succès, bad = dernier échec : on ne retente pas sans nouveau push
          if [ "$rev" = "$(cat ${state}/deployed 2>/dev/null)" ] || [ "$rev" = "$(cat ${state}/bad 2>/dev/null)" ]; then
            echo "[GIT] - Nothing to deploy"
            exit 0
          fi

          git reset --hard "$rev"
          echo "$rev" > ${state}/bad
          systemctl list-units --failed --plain --no-legend | cut -d' ' -f1 | sort > ${state}/failed-before

          if nixos-rebuild test --flake /etc/nixos#${nixName} && sleep 30 && ${lib.getExe healthcheck}; then
            nixos-rebuild switch --flake /etc/nixos#${nixName}
            echo "$rev" > ${state}/deployed
            rm -f ${state}/bad
            echo "[NIX] - ${commitUrl}/$rev deployed"
          else
            echo "[NIX] - Failed, back to the current generation"
            /nix/var/nix/profiles/system/bin/switch-to-configuration test
            echo "[NIX] - ${commitUrl}/$rev not deployed (rm ${state}/bad to retry)"
            exit 1
          fi
        '';

        onFailure = lib.optional config.service.selfhost.backup "backup-failure-notify@nixos-auto-rebuild.service";

        serviceConfig = {
          Type = "oneshot";
          User = "root";
          StateDirectory = "autorun";
        };
      };

      timers.nixos-auto-rebuild = {
        description = "Set a timer to re-run the nix-configuration each hours";
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "*-*-* *:45:00";
          Persistent = true;
          RandomizedDelaySec = "5min";
        };
      };
    };
  };
}
