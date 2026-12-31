# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{ config, pkgs, lib, home-manager, ... }:

{
  imports = [
    ../../common/locale.nix
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./docker-update.nix
    ./headscale-acme.nix
  ];

  # Bootloader
  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
    kernel.sysctl = {
      "vm.swappiness" = 10;
    };
    kernelParams = [ "i915.fastboot=1" ];
    kernelPackages = pkgs.linuxPackages_latest;
    initrd.kernelModules = [ "i915" ];
    blacklistedKernelModules = [
      # Lazier than uninstalling the MT7921K Wi-Fi/Bluetooth card
      "mt7921e" # Wi-Fi
      "btusb" # Bluetooth
    ];
  };

  hardware = {
    bluetooth.enable = false;
    graphics = {
      enable = true;
      extraPackages = with pkgs; [
        intel-media-driver
      ];
    };
  };

  # Let intel_pstate scale clocks (hardware-configuration.nix defaults to
  # powersave, which still boosts on demand); thermald manages the mobile
  # CPU's thermal limits before it hard-throttles under sustained load.
  services.thermald.enable = true;
  # This next line doesn't appear to work

  systemd.sleep.settings.Sleep = {
    AllowHibernation = false;
    AllowSuspend = false;
  };

  networking = {
    networkmanager.enable = true;
    hostName = "nab5";
    wireless.enable = lib.mkForce false;
    # Keep this on: NetworkManager brings IPv6 up on the LAN regardless, and
    # `false` only makes NixOS omit the ip6tables firewall rules.
    enableIPv6 = true;
  };

  # Unprivileged owner for container files (PUID/PGID in docker-configs).
  # Docker itself runs rootful; the IDs are fixed because docker-configs
  # hard-codes them in its .env files.
  users = {
    users.rootless = {
      isSystemUser = true;
      uid = 994;
      group = "rootless";
      description = "Docker container file owner";
      extraGroups = [ "video" "render" ];
    };

    groups.rootless = {
      gid = 993;
      members = [ "shawn" ];
    };
  };

  nix = {
    # Keep upgrades, GC and store optimisation from competing with Plex.
    daemonCPUSchedPolicy = "batch";
    daemonIOSchedClass = "idle";
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
  };

  boot = {
    tmp.cleanOnBoot = true;
  };

  console = {
    earlySetup = true;
    font = "${pkgs.kbd}/share/consolefonts/Lat2-Terminus16.psfu.gz";
  };

  # Packages
  environment = {
    systemPackages = with pkgs; [
      curl
      dmidecode
      mesa-demos
      gnumake
      hdparm
      inxi
      intel-gpu-tools
      lm_sensors
      pciutils
      rsync
      smartmontools
    ];

    shells = with pkgs; [ zsh ];
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:
  # Password login stays on as a fallback: nab5 is headless, so a broken key
  # would otherwise lock it out. Keys live in ~/.ssh/authorized_keys, not Nix.
  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "no";
  };
  services.avahi.enable = true;

  # SSH and mDNS ports come from their modules' openFirewall defaults. Docker
  # publishes container ports through FORWARD, so the INPUT firewall does not
  # filter them; only host-network containers need rules here.
  networking.firewall.enable = true;

  # Plex runs with network_mode "host" (docker-configs media/docker-compose.yaml:41),
  # so all documented LAN ports are open; tailnet access is limited by the
  # Headscale policy (docker-configs web/headscale/policy.hujson).
  networking.firewall.allowedTCPPorts = [ 32400 32469 8324 3005 ];
  networking.firewall.allowedUDPPorts = [ 1900 32410 32412 32413 32414 ];

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "23.05"; # Did you read the comment?

  virtualisation.docker = {
    enable = true;
    liveRestore = false;
    autoPrune.enable = true;
    autoPrune.dates = "weekly";
    daemon.settings = {
      experimental = false;
      userland-proxy = false;
      # Rotated, compressed, size-capped container logs (applies to
      # containers created after the change).
      log-driver = "local";
      dns = [
        "192.168.1.1"
      ];
    };
    #rootless = {
    #  enable = true;
    #  setSocketVariable = true;
    #};
  };

  # No continuous `discard`: services.fstrim (on by default) trims weekly.
  fileSystems."/".options = [ "noatime" ];
  fileSystems."/mnt/data".options = [ "noatime" ];
#  fileSystems."/mnt/diskface".options = [ "noatime" "discard" "nodev" ];

  # Stupid n00b hack to list all installed packages in /etc/current-system-packages
  environment.etc."current-system-packages".text = let
    packages = builtins.map (p: "${p.name}") config.environment.systemPackages;
    sortedUnique = builtins.sort builtins.lessThan (lib.unique packages);
    formatted = builtins.concatStringsSep "\n" sortedUnique;
  in formatted;

  # Lets the webapp cron job (as shawn) read drive SMART data unattended.
  security.sudo.extraRules = [
    {
      users = [ "shawn" ];
      commands = [
        {
          command = "/run/current-system/sw/bin/smartctl";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  services.cron = {
    enable = true;
    systemCronJobs = [
      "*/15 * * * * shawn /srv/docker/web/webapp/scripts/crontab >> /tmp/cron.log"
    ];
  };
}
