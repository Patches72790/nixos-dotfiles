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

    # 1. Pull all images first without interrupting running containers
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: cfg: ''
        echo "Checking ${name} (${cfg.image})..."
        old_id=$(${pkgs.docker}/bin/docker image inspect --format '{{.Id}}' "${cfg.image}" 2>/dev/null || echo "none")
        ${pkgs.docker}/bin/docker pull "${cfg.image}"
        new_id=$(${pkgs.docker}/bin/docker image inspect --format '{{.Id}}' "${cfg.image}")

        if [ "$old_id" != "$new_id" ]; then
          echo "-> Update queued for ${name}"
          services_to_restart+=("docker-${name}.service")
        else
          echo "-> ${name} is already up to date."
        fi
      '') selectedContainers
    )}

    # 2. Restart all updated services together in one command
    if [ ''${#services_to_restart[@]} -gt 0 ]; then
      echo "Restarting updated stack services together: ''${services_to_restart[*]}..."
      systemctl restart "''${services_to_restart[@]}"
    else
      echo "No updates found. All containers left running."
    fi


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
    wants = [ "network-oneline.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe updateScript;
    };
  };

  # add shell alias for easier running
  environment.shellAliases = {
    update-servarr-containers = "sudo systemctl start --no-block update-servarr-containers";
  };
}
