{
  inputs,
  config,
  pkgs,
  lib,
  ...
}:

let
  portefolio = import ./portefolio.nix {
    inherit
      inputs
      config
      pkgs
      lib
      ;
  };
  cfg = config.service.web;
in
{
  imports = [
    portefolio
    ./redirects.nix
  ];

  config = {
    services.nginx = {
      enable = true;
      recommendedGzipSettings = true;
      recommendedProxySettings = true;
      commonHttpConfig = ''
        proxy_headers_hash_max_size 1024;
      '';
    };
    security.acme = {
      acceptTerms = true;
      defaults.email = "no-reply@enium.eu";
      certs = {
        "raphael.parodi.pro" = { };
      };
    };
  };
  options.service.web = {
    portefolio = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable the portefolio";
    };
  };
}
