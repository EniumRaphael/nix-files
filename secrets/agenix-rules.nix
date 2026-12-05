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
in
{
  "arr-api-keys.age".publicKeys = users ++ systems;
  "cachix-key.age".publicKeys = users ++ systems;
  "wireguard-secret.age".publicKeys = users ++ systems;
  "mail-perso-pro-password.age".publicKeys = users ++ systems;
  "mail-perso-tech-password.age".publicKeys = users ++ systems;
  "mail-enium-password.age".publicKeys = users ++ systems;
  "mail-icloud-password.age".publicKeys = users ++ systems;
  "mailjet-user.age".publicKeys = users ++ systems;
  "mailjet-pass.age".publicKeys = users ++ systems;
  "alert-mail-password.age".publicKeys = users ++ systems;
  "nextcloud-admin-pass.age".publicKeys = users ++ systems;
  "nextcloud-database.age".publicKeys = users ++ systems;
  "nextcloud-oidc-secret.age".publicKeys = users ++ systems;
  "nextcloud-mail-password.age".publicKeys = users ++ systems;
  "nextcloud-calendar.age".publicKeys = users ++ systems;
  "matrix-oidc-secret.age".publicKeys = users ++ systems;
  "matrix-registration-token.age".publicKeys = users ++ systems;
  "matrix-turn-secret.age".publicKeys = users ++ systems;
  "livekit-keys.age".publicKeys = users ++ systems;
  "grafana-oidc-secret.age".publicKeys = users ++ systems;
  "grafana-secret-key.age".publicKeys = users ++ systems;
  "grafana-mail-password.age".publicKeys = users ++ systems;
  "forgejo-oidc-secret.age".publicKeys = users ++ systems;
  "forgejo-runner-token.age".publicKeys = users ++ systems;
  "forgejo-runner-docker-token.age".publicKeys = users ++ systems;
  "forgejo-runner-generic-1-token.age".publicKeys = users ++ systems;
  "forgejo-runner-generic-2-token.age".publicKeys = users ++ systems;
  "forgejo-runner-generic-4-token.age".publicKeys = users ++ systems;
  "forgejo-runner-nix-token.age".publicKeys = users ++ systems;
  "forgejo-runner-generic-3-token.age".publicKeys = users ++ systems;
  "forgejo-mail-password.age".publicKeys = users ++ systems;
  "immich-mail-password.age".publicKeys = users ++ systems;
  "immich-oidc-secret.age".publicKeys = users ++ systems;
  "kandim-admin.age".publicKeys = users ++ systems;
  "kandim-idmAdmin.age".publicKeys = users ++ systems;
  "vault-secret-env.age".publicKeys = users ++ systems;
  "vault-oidc-secret.age".publicKeys = users ++ systems;
  "restic-password.age".publicKeys = users ++ systems;
  "restic-s3-env.age".publicKeys = users ++ systems;
  "ovh-dns.age".publicKeys = users ++ systems;
}
