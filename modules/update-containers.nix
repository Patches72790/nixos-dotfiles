{
  config,
  pkgs,
  lib,
  ...
}:
let
  targetContainers = [
    "jellyfin"
    "sonarr"
    "radarr"
    "bazaar"
    "calibre"
    "flaresolverr"
    "prowlarr"
    "transmission"
    "vpn"
  ];

  selectedContainers = lib.filterAttrs (
    name: _: builtins.elem name targetContainers
  ) config.virtualisation.oci-containers.containers;

  updateScript = pkgs.writeShellScriptBin "update-servarr-containers" ''
    	    set -euo pipefail

        ${lib.concatStringsSep "\n" (
          lib.mapAttrsToList (name: cfg: ''
            echo "Checking ${name} (${cfg.image})..."
            old_id=$(${pkgs.docker}/bin/docker image inspect --format '{{.Id}}' "${cfg.image}" 2>/dev/null || echo "none")
            ${pkgs.docker}/bin/docker pull "${cfg.image}"
            new_id=$(${pkgs.docker}/bin/docker image inspect --format '{{.Id}}' "${cfg.image}")

            if [ "$old_id" != "$new_id" ]; then
              echo "-> New image pulled for ${name}. Restarting docker-${name}.service..."
              systemctl restart "docker-${name}.service"
            else
              echo "-> ${name} is already up to date."
            fi
          '') selectedContainers
        )}

        echo "Pruning old dangling images..."
        ${pkgs.docker}/bin/docker image prune -f

    	'';
in
{
  systemd.services.update-servarr-containers = {
    description = "Pull latest docker images for servarr project";
    after = [
      "docker.service"
      "network-online.target"
    ];
    requires = [ "docker.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe updateScript;
    };
  };
}
