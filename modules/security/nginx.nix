{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.config-sec.nginx;
in
{
  config = lib.mkIf cfg {
    services.nginx = {
      recommendedGzipSettings = true;
      recommendedOptimisation = true;
      recommendedProxySettings = true;
      recommendedTlsSettings = true;
      appendHttpConfig = ''
        map $http_user_agent $bad_bot {
          default                   0;
          ""                        1;
          "~*zgrab"                 1;
          "~*masscan"               1;
          "~*nikto"                 1;
          "~*sqlmap"                1;
          "~*nmap"                  1;
          "~*python-requests"       1;
          "~*go-http-client"        1;
        }
      '';
      sslCiphers = "ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305";
      sslProtocols = "TLSv1.2 TLSv1.3";
    };
  };
}
