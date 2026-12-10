{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.config-hw.network.wireguard;
  # Valeurs publiques du .conf exporté par la Freebox (pair partagé fix/framework)
  freebox = {
    address = [
      "192.168.27.76/32"
    ];
    publicKey = "YQzH/1F+z/we95VHfjCMyA2tLa168Xk11mhxw0ydv3Y=";
    endpoint = "82.67.99.77:55194";
    # Pas le DNS du .conf : celui de Free échoue à la validation DNSSEC de resolved
    dns = [
      "80.67.169.12"
      "80.67.169.40"
    ];
  };
in
{
  config = lib.mkIf cfg.enable {
    age.secrets."wireguard-raphael" = {
      file = ../../secrets/wireguard-raphael.age;
      owner = "root";
      group = "root";
      mode = "0400";
    };

    networking = {
      firewall.checkReversePath = "loose";
      wg-quick.interfaces.home = {
        autostart = false;
        address = freebox.address;
        dns = freebox.dns;
        mtu = 1360;
        privateKeyFile = config.age.secrets."wireguard-raphael".path;
        peers = [
          {
            inherit (freebox) publicKey endpoint;
            allowedIPs = [
              "0.0.0.0/0"
              "::/0"
            ];
            persistentKeepalive = 25;
          }
        ];
      };
    };
  };
}
