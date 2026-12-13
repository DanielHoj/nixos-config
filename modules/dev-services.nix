{ pkgs, ... }:
{
  programs.nix-ld.enable = true;
  virtualisation.docker.enable = true;
  virtualisation.docker.enableOnBoot = false; # socket activation
  users.users.danielh.extraGroups = [ "docker" ];
  environment.systemPackages = [ pkgs.docker-compose ];  # `docker compose` v2
}
