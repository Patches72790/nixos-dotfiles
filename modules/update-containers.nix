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

    services_to_restart=()

    ${lib.concatStringsSep "\n" (lib.mapAttrsToList (name: cfg: ''
      echo "Checking ${name} (${cfg.image})..."
      old_id=$(${pkgs.docker}/bin/docker image inspect --format '{{.Id}}' "${cfg.image}" 2>/dev/null || true)

      if ! ${pkgs.docker}/bin/docker pull "${cfg.image}"; then
        echo "Warning: Failed to pull ${cfg.image}" >&2
        exit 1
      fi

      new_id=$(${pkgs.docker}/bin/docker image inspect --format '{{.Id}}' "${cfg.image}" 2>/dev/null || true)

      if [ -n "$new_id" ] && [ "$old_id" != "$new_id" ]; then
        echo "-> Update queued for ${name} ($old_id -> $new_id)"
        services_to_restart+=("docker-${name}.service")
      else
        echo "-> ${name} is already up to date."
      fi
    '') selectedContainers)}

    if [ ''${#services_to_restart[@]} -gt 0 ]; then
      echo "Restarting updated services together: ''${services_to_restart[*]}..."
      systemctl restart "''${services_to_restart[@]}"
    else
      echo "No updates found. All containers left running."
    fi

    echo "Pruning old dangling images..."
    ${pkgs.docker}/bin/docker image prune -f || true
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
    wants = [ "network-online.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe updateScript;
    };
  };

  systemd.timers.update-containers = {
    description = "Schedule background OCI container updates";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "weekly"; # Or "daily", or "Sun *-*-* 03:00:00"
      Persistent = true;     # Runs on next boot if the server was off during the scheduled time
      RandomizedDelaySec = "15m";
    };
  };

  # add shell alias for easier running
  environment.shellAliases = {
    update-servarr-containers = "sudo systemctl start --no-block update-servarr-containers";
  };
}
