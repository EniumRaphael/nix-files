{
  config,
  lib,
  ...
}:

let
  cfg = config.service.web;
  inherit (lib)
    concatMap
    escapeRegex
    hasPrefix
    hasSuffix
    listToAttrs
    mkIf
    mkOption
    nameValuePair
    types
    ;

  entries = concatMap (
    group:
    map (source: {
      inherit source;
      inherit (group) target;
    }) group.sources
  ) cfg.redirects;

  vhostName = source: "redirect-${source}";

  mkVhost =
    { source, target }:
    nameValuePair (vhostName source) {
      serverName = "~^(?<sub>.+\\.)?${escapeRegex source}$";
      useACMEHost = source;
      addSSL = true;
      locations."/" = {
        return = "301 https://\${sub}${target}$request_uri";
      };
    };

  mkCert =
    { source, ... }:
    nameValuePair source {
      domain = source;
      extraDomainNames = [
        "*.${source}"
      ]
      ++ map (level: "*.${level}.${source}") cfg.redirectsExtraLevels;
      dnsProvider = "ovh";
      environmentFile = config.age.secrets."ovh-dns".path;
      group = "nginx";
    };

  sources = map (e: e.source) entries;
in
{
  options.service.web = {
    redirects = mkOption {
      type = types.listOf (
        types.submodule {
          options = {
            target = mkOption {
              type = types.str;
              description = "Domain the sources are redirected to (301)";
              example = "enium.eu";
            };
            sources = mkOption {
              type = types.listOf types.str;
              description = "Domains (apex and every sub-domain) redirected to the target";
              example = [ "enium.fr" ];
            };
          };
        }
      );
      default = [ ];
      description = "Wildcard 301 redirects, sub-domain, path and query are kept";
    };
    redirectsExtraLevels = mkOption {
      type = types.listOf types.str;
      default = [ "infra" ];
      description = "Second-level labels also covered by a wildcard certificate (*.<level>.<source>)";
    };
  };

  config = mkIf (cfg.redirects != [ ]) {
    assertions = [
      {
        assertion =
          let
            declared = lib.filter (n: !(hasPrefix "redirect-" n)) (
              lib.attrNames config.services.nginx.virtualHosts
            );
          in
          lib.all (name: lib.all (s: name != s && !(hasSuffix ".${s}" name)) sources) declared;
        message = "service.web.redirects: a nginx virtualHost is declared on a redirected source domain";
      }
    ];

    age.secrets."ovh-dns" = {
      file = ../../secrets/ovh-dns.age;
      owner = "root";
      group = "root";
      mode = "0400";
    };

    security.acme.certs = listToAttrs (map mkCert entries);

    services.nginx.virtualHosts = listToAttrs (map mkVhost entries);

    networking.firewall.allowedTCPPorts = [
      80
      443
    ];
  };
}
