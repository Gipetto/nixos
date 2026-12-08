{ config, pkgs, ... }:
{
  imports = [ ./common.nix ];

  home = {
    username = "shawn";
    homeDirectory = "/home/shawn";
    stateVersion = "23.11";
  };

  home.packages = with pkgs; [];

  programs.zsh.shellAliases.hs = "docker compose exec headscale headscale";
}
