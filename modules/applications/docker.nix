{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.applications.docker;
in
{
  config = lib.mkIf cfg {
    virtualisation.docker = {
      enable = true;
      autoPrune = {
        enable = true;
        dates = "weekly";
      };
      daemon.settings = {
        ipv6 = true;
        fixed-cidr-v6 = "fd00:d0c:1::/64";
        ip6tables = true;
        default-address-pools = [
          {
            base = "172.17.0.0/12";
            size = 24;
          }
          {
            base = "fd00:d0c:2::/48";
            size = 64;
          }
        ];
        dns = [
          "9.9.9.10"
          "2620:fe::fe"
          "149.112.112.10"
          "2620:fe::9"
        ];
        log-driver = "local";
        log-opts = {
          max-size = "10m";
          max-file = "3";
        };
      };
    };

    environment.systemPackages = with pkgs; [
      docker
      docker-buildx
      docker-compose
    ];
  };
}
