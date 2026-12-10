{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.config-hw.network;
  ipv6 = import ./ipv6.nix {
    inherit config pkgs lib;
  };
  wireguard = import ./wireguard.nix {
    inherit config pkgs lib;
  };
in
{
  imports = [
    ipv6
    wireguard
  ];
  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        systemd.network.enable = true;
        networking = {
          firewall.enable = true;
          useNetworkd = true;
          wireless.iwd = {
            enable = cfg.wireless;
            settings = {
              General = {
                AddressRandomization = "network";
              };
              Settings = {
                AutoConnect = true;
              };
            };
          };
        };
      }
      (lib.mkIf cfg.wireless {
        systemd.network.networks."25-wireless" = {
          matchConfig.Type = "wlan";
          networkConfig = {
            DHCP = "yes";
            IPv6PrivacyExtensions = "yes";
            IgnoreCarrierLoss = "3s";
          };
        };

        boot.extraModprobeConfig = ''
          options mt7925e disable_aspm=1
          options mt7925e power_save=0
        '';
      })
      (lib.mkIf cfg.resolved {
        networking.nameservers = [
          "1.1.1.1#cloudflare-dns.com"
          "2606:4700:4700::1111#cloudflare-dns.com"
          "1.0.0.1#cloudflare-dns.com"
          "2606:4700:4700::1001#cloudflare-dns.com"
        ];
        services.resolved = {
          enable = true;
          settings.Resolve = {
            DNSOverTLS = true;
            DNSSEC = "allow-downgrade";
            FallbackDNS = "";
            # Prioritaire sur les DNS poussés par un lien
            Domains = [ "~." ];
          };
        };
        systemd.network.networks = lib.genAttrs (
          [
            "99-ethernet-default-dhcp"
            "99-wireless-client-dhcp"
          ]
          ++ lib.optional cfg.wireless "25-wireless"
          ++ lib.optional cfg.version6.enable "40-${cfg.version6.interface}"
        ) (_: {
          dhcpV4Config.UseDNS = false;
          dhcpV6Config.UseDNS = false;
          ipv6AcceptRAConfig.UseDNS = false;
        });
      })
    ]
  );
}
