{ config, pkgs, ... }:

{
  sops = {
    defaultSopsFile = ../secrets/secrets.yaml;
    defaultSopsFormat = "yaml";

    age.keyFile = "/home/patroclus/.config/sops/age/keys.txt";

    # Explicitly declare host SSH key path for sops-nix service
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];

    secrets.wireguard_private_key = { };

    secrets.hardcover_calibre_api_key = { };

    secrets.homarr_secret_encryption_key = { };
  };
}
