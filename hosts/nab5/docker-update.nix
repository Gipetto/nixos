{ config, pkgs, ... }:

{
  # Deploys docker-configs' main branch and updates its containers. The script
  # and its documentation live in that repo.
  systemd.services.docker-update = {
    description = "Update the docker-configs stacks";
    after = [ "docker.service" "network-online.target" ];
    wants = [ "network-online.target" ];
    # A rebuild must not interrupt an update that is already running.
    restartIfChanged = false;
    path = [
      config.virtualisation.docker.package
    ] ++ (with pkgs; [
      bash
      curl
      git
      gnumake
      jq
      openssh
      sqlite
    ]);
    serviceConfig = {
      Type = "oneshot";
      # Owns the checkout and the GitHub key, and is in the docker group.
      User = "shawn";
      ExecStart = "/srv/docker/scripts/update";
      StateDirectory = "docker-update";
      StateDirectoryMode = "0700";
      # Optional: KUMA_PUSH_URL, for alerts.
      EnvironmentFile = "-/etc/docker-update.env";
      TimeoutStartSec = "2h";
    };
  };

  # After the 02:00 NixOS upgrade. Not persistent: a missed run waits for the
  # next night instead of interrupting people during the day.
  systemd.timers.docker-update = {
    wantedBy = [ "timers.target" ];
    timerConfig.OnCalendar = "03:30";
  };
}
