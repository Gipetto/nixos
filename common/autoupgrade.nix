{ config, ... }:
{
  # Builds the pushed state of this repo, so nightly upgrades apply whatever
  # flake.lock is on main. Update inputs with `make update` and push to roll
  # the server forward. (A local checkout can't be used: the service runs as
  # root and Git refuses to open a repository owned by another user.)
  system.autoUpgrade = {
    enable = true;
    flake = "github:Gipetto/nixos#${config.networking.hostName}";
    flags = [
      "-L" # print build logs
    ];
    dates = "02:00";
    randomizedDelaySec = "15min";
  };
}
