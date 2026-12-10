let
  main-server = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPgMdbjhUzi2VMEVNS/YHOwl9XgCsUKI6316b6gUS9ub root@nixos";
  fix = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPrmkDjJAS2BJ2hLuBav0grgRLsD0TbKgKDBNooyiquf root@nixos";
  framework = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMsT0QgPJmSnYheAXssucyttEnn2p1YwNtRjR1Untw6n root@framework";
  systems = [
    fix
    framework
    main-server
  ];

  root = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBr42DzbasU7IjbujPC76Ngp8S3zlhDmMTHjjdl26GuW root@nixos-server";
  users = [
    root
  ];

  serverSecrets = users ++ [ main-server ];
  desktopSecrets = users ++ [
    fix
    framework
  ];
  allHosts = users ++ systems;
in
{
  "arr-api-keys.age".publicKeys = serverSecrets;
  "cachix-key.age".publicKeys = allHosts;
  "wireguard-secret.age".publicKeys = serverSecrets;
  "mail-perso-pro-password.age".publicKeys = desktopSecrets;
  "mail-perso-tech-password.age".publicKeys = desktopSecrets;
  "mail-enium-password.age".publicKeys = desktopSecrets;
  "mail-icloud-password.age".publicKeys = desktopSecrets;
  "alert-mail-password.age".publicKeys = serverSecrets;
  "nextcloud-database.age".publicKeys = serverSecrets;
  "nextcloud-oidc-secret.age".publicKeys = serverSecrets;
  "nextcloud-mail-password.age".publicKeys = serverSecrets;
  "nextcloud-calendar.age".publicKeys = desktopSecrets;
  "matrix-oidc-secret.age".publicKeys = serverSecrets;
  "matrix-registration-token.age".publicKeys = serverSecrets;
  "matrix-turn-secret.age".publicKeys = serverSecrets;
  "livekit-keys.age".publicKeys = serverSecrets;
  "grafana-oidc-secret.age".publicKeys = serverSecrets;
  "grafana-secret-key.age".publicKeys = serverSecrets;
  "grafana-mail-password.age".publicKeys = serverSecrets;
  "forgejo-oidc-secret.age".publicKeys = serverSecrets;
  "forgejo-runner-docker-token.age".publicKeys = serverSecrets;
  "forgejo-runner-generic-1-token.age".publicKeys = serverSecrets;
  "forgejo-runner-generic-2-token.age".publicKeys = serverSecrets;
  "forgejo-runner-generic-4-token.age".publicKeys = serverSecrets;
  "forgejo-runner-nix-token.age".publicKeys = serverSecrets;
  "forgejo-runner-generic-3-token.age".publicKeys = serverSecrets;
  "forgejo-mail-password.age".publicKeys = serverSecrets;
  "immich-mail-password.age".publicKeys = serverSecrets;
  "immich-oidc-secret.age".publicKeys = serverSecrets;
  "kandim-admin.age".publicKeys = serverSecrets;
  "kandim-idmAdmin.age".publicKeys = serverSecrets;
  "vault-secret-env.age".publicKeys = serverSecrets;
  "vault-oidc-secret.age".publicKeys = serverSecrets;
  "restic-password.age".publicKeys = serverSecrets;
  "restic-s3-env.age".publicKeys = serverSecrets;
  "ovh-dns.age".publicKeys = serverSecrets;
}
