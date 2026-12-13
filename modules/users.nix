{ config, pkgs, ... }:

{

  users.groups.dotfiles = { };
  users.groups.nas-users = { };
  users.users.root.initialPassword = "nixos";

  users.users.patroclus = {
    isNormalUser = true;
    description = "Orpheus NAS Primary User (Me)";
    extraGroups = [
      "wheel"
      "dotfiles"
      "nas-users"
      "docker"
      "servarr"
    ];
  };

  users.groups.servarr = {
    gid = 990;
  };

  users.users.servarr = {
    isSystemUser = true;
    group = "servarr";
    uid = 990;
    extraGroups = [
      "docker"
      "nas-users"
    ];
  };

}
