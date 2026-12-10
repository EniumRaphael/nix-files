{
  config,
  inputs,
  lib,
  nixName,
  pkgs,
  ...
}:

let
in
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/games/default.nix
    ../../modules/graphical/default.nix
    ../../modules/hardware/default.nix
    ../../modules/users/default.nix
    ../../modules/applications/default.nix
    ../../modules/security/default.nix
  ];

  networking = {
    hostName = "framework";
    hostId = "790a9e11";
    nameservers = [
      "194.242.2.3"
      "2a07:e340::3"
      "194.242.2.4"
      "2a07:e340::4"
    ];
  };

  config-user = {
    raphael = true;
  };

  config-sec = {
    apparmor = false;
    autorun = false;
    fail2ban = false;
    kernel = true;
    nginx = false;
  };

  graphical = {
    enable = true;
    greetd = true;
    mail = true;
  };

  config-hw = {
    network = {
      enable = true;
      wireless = true;
      resolved = true;
      wireguard.enable = true;
    };
    avahi = true;
    bluetooth = true;
    fingerprint = false;
    streamdeck = true;
    printer = true;
    nix-settings = true;
    keyboard = true;
    nvidia = true;
  };

  applications = {
    docker = true;
    man = true;
    mullvad = true;
    ssh = false;
  };

  games = {
    lutris = false;
    steam = {
      enable = true;
      bp = false;
    };
  };

  nixpkgs.config.permittedInsecurePackages = [
    "electron-39.8.10"
  ];

  system.stateVersion = "24.05";
}
